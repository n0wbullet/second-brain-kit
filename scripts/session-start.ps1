param(
    [ValidateSet("antigravity", "claude", "codex")]
    [string]$Agent = "antigravity"
)

$ErrorActionPreference = "SilentlyContinue"
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[Console]::OutputEncoding = $Utf8NoBom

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

$UserHome = if ($env:SECOND_BRAIN_HOME) { $env:SECOND_BRAIN_HOME } else { $HOME }

function Read-Utf8Text {
    param([string]$Path)
    return [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
}

function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    [System.IO.File]::WriteAllText($Path, $Content, $Utf8NoBom)
}

function Invoke-GitWithTimeout {
    param([string[]]$GitArgs, [int]$TimeoutMs = 8000)
    $gitCmd = Get-Command git -ErrorAction SilentlyContinue
    if (-not $gitCmd) { return $false }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $gitCmd.Source
    $psi.Arguments = ($GitArgs | ForEach-Object { if ($_ -match "\s") { "`"$_`"" } else { $_ } }) -join " "
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.EnvironmentVariables["GIT_TERMINAL_PROMPT"] = "0"
    $proc = [System.Diagnostics.Process]::Start($psi)
    if (-not $proc.WaitForExit($TimeoutMs)) {
        try { $proc.Kill() } catch {}
        return $false
    }
    return ($proc.ExitCode -eq 0)
}

function Emit-HookResult {
    param([string]$BannerText, [string]$ModelContext)
    if ($Agent -eq "antigravity") {
        $payload = [ordered]@{
            injectSteps = @(
                [ordered]@{
                    systemMessage = [ordered]@{
                        systemMessage = $ModelContext
                        metadata      = [ordered]@{
                            user_markdown = $BannerText
                        }
                    }
                }
            )
        }
    } else {
        $payload = [ordered]@{
            systemMessage      = $BannerText
            hookSpecificOutput = [ordered]@{
                hookEventName     = "SessionStart"
                additionalContext = $ModelContext
            }
        }
    }
    [Console]::Out.Write(($payload | ConvertTo-Json -Depth 8 -Compress))
}

$BrainIcon = [char]::ConvertFromUtf32(0x1F9E0)
$WarnIcon = [string][char]0x26A0
$UpIcon = [string][char]0x2B06

$ConfigPath = Join-Path $UserHome ".second-brain\config.json"
if (-not (Test-Path -LiteralPath $ConfigPath)) {
    Emit-HookResult -BannerText "" -ModelContext ""
    exit 0
}

$cfg = (Read-Utf8Text $ConfigPath) | ConvertFrom-Json
$VaultPath = [string]$cfg.vaultPath
$EnginePath = [string]$cfg.enginePath
$MachineName = if ($cfg.machineName) { [string]$cfg.machineName } else { $env:COMPUTERNAME }
$AutoUpdateEngine = [bool]$cfg.autoUpdateEngine

if (-not $VaultPath -or -not (Test-Path -LiteralPath $VaultPath)) {
    $msg = "> $WarnIcon **Second Brain Offline** (``$MachineName``): Vault path ``$VaultPath`` not found (drive disconnected?)"
    Emit-HookResult -BannerText $msg -ModelContext ""
    exit 0
}

$VaultJsonPath = Join-Path $VaultPath ".second-brain.json"
$StartupMode = "banner"
$Lang = "en"
if (Test-Path -LiteralPath $VaultJsonPath) {
    $vcfg = (Read-Utf8Text $VaultJsonPath) | ConvertFrom-Json
    if ($vcfg.startupMode) { $StartupMode = [string]$vcfg.startupMode }
    if ($vcfg.language) { $Lang = [string]$vcfg.language }
}

if ($StartupMode -eq "manual") {
    if ($Agent -eq "antigravity") {
        [Console]::Out.Write("{}")
    } else {
        Emit-HookResult -BannerText "" -ModelContext ""
    }
    exit 0
}

if (Test-Path -LiteralPath (Join-Path $VaultPath ".git")) {
    $hasOrigin = Invoke-GitWithTimeout -GitArgs @("-C", $VaultPath, "remote", "get-url", "origin") -TimeoutMs 2000
    if ($hasOrigin) {
        $null = Invoke-GitWithTimeout -GitArgs @("-C", $VaultPath, "pull", "--rebase", "--autostash") -TimeoutMs 8000
    }
}

$KitUpdateNote = ""
$CheckFile = Join-Path $UserHome ".second-brain\last-kit-check.json"
$ShouldCheckKit = $true
$KitUpdateAvailable = $false
if (Test-Path -LiteralPath $CheckFile) {
    try {
        $chk = (Read-Utf8Text $CheckFile) | ConvertFrom-Json
        $lastTs = [DateTimeOffset]::Parse([string]$chk.checkedAt)
        if ((([DateTimeOffset]::UtcNow) - $lastTs).TotalHours -lt 24) {
            $ShouldCheckKit = $false
            $KitUpdateAvailable = [bool]$chk.kitUpdateAvailable
        }
    } catch {}
}

if ($ShouldCheckKit -and $EnginePath -and (Test-Path -LiteralPath (Join-Path $EnginePath ".git"))) {
    $hasKitOrigin = Invoke-GitWithTimeout -GitArgs @("-C", $EnginePath, "remote", "get-url", "origin") -TimeoutMs 2000
    if ($hasKitOrigin) {
        if ($AutoUpdateEngine) {
            $updPs1 = Join-Path $EnginePath "update.ps1"
            if (Test-Path -LiteralPath $updPs1) {
                $null = & powershell -NoProfile -ExecutionPolicy Bypass -File $updPs1 -Quiet 2>$null
            }
            $KitUpdateAvailable = $false
        } else {
            $fetched = Invoke-GitWithTimeout -GitArgs @("-C", $EnginePath, "fetch", "--quiet", "origin") -TimeoutMs 2500
            if ($fetched) {
                $behind = (& git -C $EnginePath rev-list --count "HEAD..@{u}" 2>$null)
                if ($behind -and ([int]$behind -gt 0)) {
                    $KitUpdateAvailable = $true
                }
            }
        }
    }
    $chkOut = [ordered]@{
        checkedAt          = [DateTimeOffset]::UtcNow.ToString("o")
        kitUpdateAvailable = $KitUpdateAvailable
    }
    Write-Utf8NoBom -Path $CheckFile -Content ($chkOut | ConvertTo-Json -Depth 3)
}

if ($KitUpdateAvailable) {
    if ($Lang -eq "th") {
        $KitUpdateNote = [regex]::Unescape(" | $UpIcon \u0e21\u0e35\u0e2d\u0e31\u0e1b\u0e40\u0e14\u0e15 Kit \u0e43\u0e2b\u0e21\u0e48 (\u0e1e\u0e34\u0e21\u0e1e\u0e4c ``update kit``)")
    } else {
        $KitUpdateNote = " | $UpIcon Kit update available (say ``update kit``)"
    }
}

$LastLog = "-"
$LogPath = Join-Path $VaultPath "log.md"
if (Test-Path -LiteralPath $LogPath) {
    $lines = @((Read-Utf8Text $LogPath) -split "`r?`n" | Where-Object { $_ -match "^-\s+\d{4}-\d{2}-\d{2}" })
    if ($lines -and $lines.Count -gt 0) {
        $LastLog = ($lines[-1] -replace "^-\s+", "").Trim()
        if ($LastLog.Length -gt 80) {
            $LastLog = $LastLog.Substring(0, 77) + "..."
        }
    }
}

$InboxCount = 0
$InboxPath = Join-Path $VaultPath "00-Inbox.md"
if (Test-Path -LiteralPath $InboxPath) {
    $inboxLines = (Read-Utf8Text $InboxPath) -split "`r?`n"
    foreach ($il in $inboxLines) {
        if ($il -match "^\s*-\s*\[\s\]\s+" -and $il -notmatch "\(Example\)|\(\u0e15\u0e31\u0e27\u0e2d\u0e22\u0e48\u0e32\u0e07\)") {
            $InboxCount++
        }
    }
}

$ModelContext = ""
if ($StartupMode -eq "inject") {
    $cfPath = Join-Path $VaultPath "active\current-focus.md"
    if (Test-Path -LiteralPath $cfPath) {
        $cfText = Read-Utf8Text $cfPath
        $ModelContext = "Second Brain Context (Vault: $VaultPath | Machine: $MachineName):`n`n$cfText"
    }
}

if ($Lang -eq "th") {
    $Prefix = [regex]::Unescape("> $BrainIcon **Second Brain Synced** (``$MachineName``) | \u0e25\u0e48\u0e32\u0e2a\u0e38\u0e14: ``$LastLog`` | Inbox \u0e21\u0e37\u0e2d\u0e16\u0e37\u0e2d: ``$InboxCount`` \u0e23\u0e32\u0e22\u0e01\u0e32\u0e23")
    if ($StartupMode -eq "inject") {
        $Suffix = [regex]::Unescape(" \u2014 \u0e42\u0e2b\u0e25\u0e14\u0e1a\u0e23\u0e34\u0e1a\u0e17\u0e40\u0e02\u0e49\u0e32\u0e41\u0e0a\u0e17\u0e41\u0e25\u0e49\u0e27")
    } else {
        $Suffix = [regex]::Unescape(" \u2014 \u0e1e\u0e34\u0e21\u0e1e\u0e4c **``resume``** \u0e2b\u0e23\u0e37\u0e2d **``\u0e42\u0e2b\u0e25\u0e14\u0e2a\u0e21\u0e2d\u0e07``** \u0e40\u0e1e\u0e37\u0e48\u0e2d\u0e14\u0e36\u0e07\u0e1a\u0e23\u0e34\u0e1a\u0e17")
    }
} else {
    $Prefix = "> $BrainIcon **Second Brain Synced** (``$MachineName``) | Last: ``$LastLog`` | Inbox: ``$InboxCount`` items"
    if ($StartupMode -eq "inject") {
        $Suffix = " - Context injected"
    } else {
        $Suffix = " - Say **``resume``** to load context"
    }
}

$Banner = $Prefix + $KitUpdateNote + $Suffix
Emit-HookResult -BannerText $Banner -ModelContext $ModelContext
