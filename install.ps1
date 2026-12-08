param(
    [string]$VaultPath = "",
    [string]$MachineName = "",
    [string]$Agents = "",
    [ValidateSet("", "dev", "general", "minimal", "custom")]
    [string]$Profile = "",
    [string]$WikiFolders = "",
    [ValidateSet("", "banner", "inject", "manual")]
    [string]$StartupMode = "",
    [ValidateSet("", "th", "en")]
    [string]$Language = "",
    [ValidateSet("", "concise", "detailed")]
    [string]$NoteTone = "",
    [ValidateSet("", "readonly", "active-writer")]
    [string]$ObsidianMode = "",
    [switch]$AutoUpdate,
    [switch]$Maintainer,
    [switch]$Reconfigure,
    [switch]$Yes
)

$ErrorActionPreference = "Stop"

$EnginePath = $PSScriptRoot
$UserHome = if ($env:SECOND_BRAIN_HOME) { $env:SECOND_BRAIN_HOME } else { $HOME }
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    [System.IO.File]::WriteAllText($Path, $Content, $Utf8NoBom)
}

function Read-Utf8Text {
    param([string]$Path)
    return [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    $gitCandidates = @(
        "C:\Program Files\Git\cmd",
        "$env:LOCALAPPDATA\Programs\Git\cmd",
        "$env:LOCALAPPDATA\Microsoft\WinGet\Links",
        "C:\Program Files (x86)\Git\cmd"
    )
    $minGitDirs = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\Git.MinGit*" -Directory -ErrorAction SilentlyContinue
    foreach ($mg in $minGitDirs) {
        $gitCandidates += (Join-Path $mg.FullName "cmd")
    }
    foreach ($d in $gitCandidates) {
        if ($d -and (Test-Path (Join-Path $d "git.exe"))) {
            $env:PATH = "$d;$env:PATH"
            break
        }
    }
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "Git is not installed or not found on PATH. Please install Git (e.g. winget install Git.MinGit) and re-run."
}

function Resolve-FullPathClean {
    param([string]$RawPath)
    if ($RawPath.StartsWith("~/") -or $RawPath.StartsWith("~\")) {
        $RawPath = Join-Path $UserHome $RawPath.Substring(2)
    }
    return [System.IO.Path]::GetFullPath($RawPath)
}

function Prompt-WithDefault {
    param([string]$Prompt, [string]$DefaultValue)
    $ans = Read-Host "$Prompt [$DefaultValue]"
    if ([string]::IsNullOrWhiteSpace($ans)) { return $DefaultValue }
    return $ans.Trim()
}

$KitVersion = "0.1.0"
$VerFile = Join-Path $EnginePath "VERSION"
if (Test-Path -LiteralPath $VerFile) {
    $KitVersion = (Read-Utf8Text $VerFile).Trim()
}

Write-Output "=== Second Brain Kit v$KitVersion Setup (Windows) ==="

# Step 1: Vault Path & Machine Name
$DefaultVault = Join-Path $UserHome "second-brain"
if ([string]::IsNullOrWhiteSpace($VaultPath)) {
    if ($Yes) {
        $VaultPath = $DefaultVault
    } else {
        $VaultPath = Prompt-WithDefault -Prompt "Step 1/6 - Vault Path" -DefaultValue $DefaultVault
    }
}
$VaultPath = Resolve-FullPathClean $VaultPath

$DefaultMachine = if ($env:COMPUTERNAME) { $env:COMPUTERNAME } else { [System.Net.Dns]::GetHostName() }
if ([string]::IsNullOrWhiteSpace($MachineName)) {
    if ($Yes) {
        $MachineName = $DefaultMachine
    } else {
        $MachineName = Prompt-WithDefault -Prompt "Step 1/6 - Machine Name" -DefaultValue $DefaultMachine
    }
}

# Check for existing .second-brain.json (Computer 2-3 automatic inheritance)
$VaultJsonPath = Join-Path $VaultPath ".second-brain.json"
$Inherited = $null
if ((Test-Path -LiteralPath $VaultJsonPath) -and (-not $Reconfigure)) {
    try {
        $Inherited = (Read-Utf8Text $VaultJsonPath) | ConvertFrom-Json
        Write-Output "Detected existing .second-brain.json in Vault -> inheriting settings automatically (use -Reconfigure to override)."
    } catch {}
}

# Step 2: AI Agents
$DetectedAgents = @()
if (Test-Path -LiteralPath (Join-Path $UserHome ".gemini\config")) { $DetectedAgents += "antigravity" }
if (Test-Path -LiteralPath (Join-Path $UserHome ".claude")) { $DetectedAgents += "claude" }
if (Test-Path -LiteralPath (Join-Path $UserHome ".codex")) { $DetectedAgents += "codex" }
if ($DetectedAgents.Count -eq 0) { $DetectedAgents = @("antigravity") }
$DefaultAgentsStr = $DetectedAgents -join ","

if ([string]::IsNullOrWhiteSpace($Agents)) {
    if ($Yes) {
        $Agents = $DefaultAgentsStr
    } else {
        $Agents = Prompt-WithDefault -Prompt "Step 2/6 - AI Agents (comma-separated: antigravity,claude,codex)" -DefaultValue $DefaultAgentsStr
    }
}
$AgentList = @()
foreach ($a in ($Agents -split ",")) {
    $cleanA = $a.Trim().ToLowerInvariant()
    if ($cleanA -in @("antigravity", "claude", "codex") -and -not ($AgentList -contains $cleanA)) {
        $AgentList += $cleanA
    }
}
if ($AgentList.Count -eq 0) { $AgentList = @("antigravity") }

if ($Inherited -and -not $Reconfigure) {
    $Profile = if ($Profile) { $Profile } else { [string]$Inherited.profile }
    $StartupMode = if ($StartupMode) { $StartupMode } else { [string]$Inherited.startupMode }
    $Language = if ($Language) { $Language } else { [string]$Inherited.language }
    $NoteTone = if ($NoteTone) { $NoteTone } else { [string]$Inherited.noteTone }
    $ObsidianMode = if ($ObsidianMode) { $ObsidianMode } else { [string]$Inherited.obsidianDesktopMode }
    if ([string]::IsNullOrWhiteSpace($WikiFolders) -and $Inherited.wikiFolders) {
        $WikiFolders = ($Inherited.wikiFolders -join ",")
    }
    $CodeGitGuard = if ($null -ne $Inherited.codeGitGuard) { [bool]$Inherited.codeGitGuard } else { ($Profile -eq "dev") }
} else {
    # Step 3: Profile & wiki/ folders
    if ([string]::IsNullOrWhiteSpace($Profile)) {
        if ($Yes) {
            $Profile = "dev"
        } else {
            $Profile = (Prompt-WithDefault -Prompt "Step 3/6 - Profile (dev / general / minimal / custom)" -DefaultValue "dev").ToLowerInvariant()
            if ($Profile -notin @("dev", "general", "minimal", "custom")) { $Profile = "dev" }
        }
    }

    $DefaultWiki = switch ($Profile) {
        "dev"     { "decisions,playbooks,preferences" }
        "general" { "notes,playbooks,preferences" }
        "minimal" { "preferences" }
        default   { "decisions,playbooks,preferences" }
    }
    if ([string]::IsNullOrWhiteSpace($WikiFolders)) {
        if ($Yes -or $Profile -ne "custom") {
            $WikiFolders = $DefaultWiki
        } else {
            $WikiFolders = Prompt-WithDefault -Prompt "Step 3b/6 - Custom wiki/ subfolders (comma-separated)" -DefaultValue $DefaultWiki
        }
    }
    $CodeGitGuard = ($Profile -eq "dev")

    # Step 4: Startup Mode
    if ([string]::IsNullOrWhiteSpace($StartupMode)) {
        if ($Yes) {
            $StartupMode = "banner"
        } else {
            $StartupMode = (Prompt-WithDefault -Prompt "Step 4/6 - Startup Mode (banner / inject / manual)" -DefaultValue "banner").ToLowerInvariant()
            if ($StartupMode -notin @("banner", "inject", "manual")) { $StartupMode = "banner" }
        }
    }

    # Step 5: Language & Note Tone
    if ([string]::IsNullOrWhiteSpace($Language)) {
        if ($Yes) {
            $Language = "en"
        } else {
            $Language = (Prompt-WithDefault -Prompt "Step 5a/6 - Primary Language (en / th)" -DefaultValue "en").ToLowerInvariant()
            if ($Language -notin @("en", "th")) { $Language = "en" }
        }
    }
    if ([string]::IsNullOrWhiteSpace($NoteTone)) {
        if ($Yes) {
            $NoteTone = "concise"
        } else {
            $NoteTone = (Prompt-WithDefault -Prompt "Step 5b/6 - Note Tone (concise / detailed)" -DefaultValue "concise").ToLowerInvariant()
            if ($NoteTone -notin @("concise", "detailed")) { $NoteTone = "concise" }
        }
    }

    # Step 6: Obsidian Desktop Mode
    if ([string]::IsNullOrWhiteSpace($ObsidianMode)) {
        if ($Yes) {
            $ObsidianMode = "readonly"
        } else {
            $ObsidianMode = (Prompt-WithDefault -Prompt "Step 6/6 - Obsidian Desktop Mode (readonly / active-writer)" -DefaultValue "readonly").ToLowerInvariant()
            if ($ObsidianMode -notin @("readonly", "active-writer")) { $ObsidianMode = "readonly" }
        }
    }
}

$WikiFolderArray = @()
foreach ($w in ($WikiFolders -split ",")) {
    $cleanW = $w.Trim()
    if ($cleanW -and -not ($WikiFolderArray -contains $cleanW)) {
        $WikiFolderArray += $cleanW
    }
}
if ($WikiFolderArray.Count -eq 0) { $WikiFolderArray = @("preferences") }
if (-not ($WikiFolderArray -contains "preferences")) { $WikiFolderArray += "preferences" }

function Invoke-GitQuiet {
    param([string[]]$GitArgs)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        return (& git @GitArgs 2>$null)
    } finally {
        $ErrorActionPreference = $prev
    }
}

# Register safe.directory for both EnginePath and VaultPath (exFAT support)
$EngineFwd = $EnginePath.Replace("\", "/")
$VaultFwd = $VaultPath.Replace("\", "/")
if (-not $env:SECOND_BRAIN_HOME) {
    $existingSafe = @(Invoke-GitQuiet -GitArgs @("config", "--global", "--get-all", "safe.directory"))
    if (-not ($existingSafe -contains $EngineFwd)) {
        & git config --global --add safe.directory $EngineFwd
    }
    if (-not ($existingSafe -contains $VaultFwd)) {
        & git config --global --add safe.directory $VaultFwd
    }
}

if (-not (Test-Path -LiteralPath $VaultPath)) {
    New-Item -ItemType Directory -Path $VaultPath -Force | Out-Null
}

if (-not (Test-Path -LiteralPath (Join-Path $VaultPath ".git"))) {
    & git -C $VaultPath init -b main
}
& git -C $VaultPath config core.fileMode false
& git -C $VaultPath config core.quotepath false

$VaultConfigObj = [ordered]@{
    schemaVersion       = 1
    kitVersion          = $KitVersion
    profile             = $Profile
    wikiFolders         = @($WikiFolderArray)
    startupMode         = $StartupMode
    language            = $Language
    noteTone            = $NoteTone
    codeGitGuard        = [bool]$CodeGitGuard
    obsidianDesktopMode = $ObsidianMode
}
Write-Utf8NoBom -Path $VaultJsonPath -Content (($VaultConfigObj | ConvertTo-Json -Depth 6) + "`n")

$GlobalConfigPath = Join-Path $UserHome ".second-brain\config.json"
$GlobalConfigObj = [ordered]@{
    schemaVersion    = 1
    version          = $KitVersion
    enginePath       = $EngineFwd
    vaultPath        = $VaultFwd
    machineName      = $MachineName
    os               = "windows"
    agents           = @($AgentList)
    autoUpdateEngine = [bool]$AutoUpdate
    maintainerMode   = [bool]$Maintainer
}
Write-Utf8NoBom -Path $GlobalConfigPath -Content (($GlobalConfigObj | ConvertTo-Json -Depth 6) + "`n")

& (Join-Path $EnginePath "scripts\render-vault.ps1") -VaultPath $VaultPath -EnginePath $EnginePath
& (Join-Path $EnginePath "scripts\sync-agents.ps1") -EnginePath $EnginePath

# Initial commit in Vault if HEAD does not exist yet
$headSha = (Invoke-GitQuiet -GitArgs @("-C", $VaultPath, "rev-parse", "--verify", "HEAD")) -join ""
if ([string]::IsNullOrWhiteSpace($headSha)) {
    $uName = (Invoke-GitQuiet -GitArgs @("-C", $VaultPath, "config", "user.name")) -join ""
    if ([string]::IsNullOrWhiteSpace($uName)) { & git -C $VaultPath config user.name "$MachineName" }
    $uEmail = (Invoke-GitQuiet -GitArgs @("-C", $VaultPath, "config", "user.email")) -join ""
    if ([string]::IsNullOrWhiteSpace($uEmail)) { & git -C $VaultPath config user.email "$MachineName@users.noreply.github.com" }
    & git -C $VaultPath add -A
    & git -C $VaultPath commit -m "feat: initialize second-brain vault (v$KitVersion)"
}

Write-Output ""
Write-Output "Setup complete!"
Write-Output "  Engine : $EnginePath"
Write-Output "  Vault  : $VaultPath"
Write-Output "  Machine: $MachineName | Agents: $($AgentList -join ', ') | Lang: $Language | Profile: $Profile"
if ($AgentList -contains "codex") {
    Write-Output "  NOTE (Codex CLI): Run /hooks inside Codex CLI once to trust the SessionStart hook."
}
