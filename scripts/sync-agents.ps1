param(
    [string]$EnginePath = ""
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($EnginePath)) {
    $EnginePath = Split-Path -Parent $PSScriptRoot
}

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

function Copy-DirClean {
    param([string]$Src, [string]$Dst)
    if (Test-Path -LiteralPath $Dst) {
        try {
            Remove-Item -LiteralPath $Dst -Recurse -Force -ErrorAction Stop
        } catch {
            Get-ChildItem -LiteralPath $Dst -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    if (-not (Test-Path -LiteralPath $Dst)) {
        New-Item -ItemType Directory -Path $Dst -Force | Out-Null
    }
    Copy-Item -Path (Join-Path $Src "*") -Destination $Dst -Recurse -Force
}

$GlobalConfigPath = Join-Path $UserHome ".second-brain\config.json"
if (-not (Test-Path -LiteralPath $GlobalConfigPath)) {
    throw "Missing global config at $GlobalConfigPath. Run install.ps1 first."
}

$gcfg = (Read-Utf8Text $GlobalConfigPath) | ConvertFrom-Json
$VaultPath = [string]$gcfg.vaultPath
$MaintainerMode = [bool]$gcfg.maintainerMode
$Agents = @()
foreach ($a in $gcfg.agents) {
    $Agents += ([string]$a).Trim().ToLowerInvariant()
}

$KitVersion = "0.1.0"
$VersionFile = Join-Path $EnginePath "VERSION"
if (Test-Path -LiteralPath $VersionFile) {
    $KitVersion = (Read-Utf8Text $VersionFile).Trim()
}

$VaultLang = "en"
$VaultJsonPath = Join-Path $VaultPath ".second-brain.json"
if (Test-Path -LiteralPath $VaultJsonPath) {
    $vcfg = (Read-Utf8Text $VaultJsonPath) | ConvertFrom-Json
    if ($vcfg.language) { $VaultLang = [string]$vcfg.language }
}

$SkillSources = @{}
$CoreSkillsDir = Join-Path $EnginePath "skills\core"
if (Test-Path -LiteralPath $CoreSkillsDir) {
    foreach ($dir in (Get-ChildItem -LiteralPath $CoreSkillsDir -Directory)) {
        if (Test-Path -LiteralPath (Join-Path $dir.FullName "SKILL.md")) {
            $SkillSources[$dir.Name] = $dir.FullName
        }
    }
}

if ($MaintainerMode) {
    $MaintSkillsDir = Join-Path $EnginePath "skills\maintainer"
    if (Test-Path -LiteralPath $MaintSkillsDir) {
        foreach ($dir in (Get-ChildItem -LiteralPath $MaintSkillsDir -Directory)) {
            if (Test-Path -LiteralPath (Join-Path $dir.FullName "SKILL.md")) {
                $SkillSources[$dir.Name] = $dir.FullName
            }
        }
    }
}

$CustomSkillsDir = Join-Path $VaultPath "_custom\skills"
if (Test-Path -LiteralPath $CustomSkillsDir) {
    foreach ($dir in (Get-ChildItem -LiteralPath $CustomSkillsDir -Directory)) {
        if (Test-Path -LiteralPath (Join-Path $dir.FullName "SKILL.md")) {
            $SkillSources[$dir.Name] = $dir.FullName
        }
    }
}

$ManagedManifestPath = Join-Path $UserHome ".second-brain\managed-skills.json"
$PrevManaged = @()
if (Test-Path -LiteralPath $ManagedManifestPath) {
    $mObj = (Read-Utf8Text $ManagedManifestPath) | ConvertFrom-Json
    if ($mObj.skills) {
        foreach ($s in $mObj.skills) { $PrevManaged += [string]$s }
    }
}
$CurrentSkillNames = @($SkillSources.Keys | Sort-Object)

if ($Agents -contains "antigravity") {
    $AgyPluginDir = Join-Path $UserHome ".gemini\config\plugins\second-brain"
    $AgySkillsDir = Join-Path $AgyPluginDir "skills"
    $AgyScriptsDir = Join-Path $AgyPluginDir "scripts"
    $AgyAssetsDir = Join-Path $AgyPluginDir "assets"

    New-Item -ItemType Directory -Path $AgyPluginDir, $AgySkillsDir, $AgyScriptsDir, $AgyAssetsDir -Force | Out-Null

    $PluginTemplate = (Read-Utf8Text (Join-Path $EnginePath "adapters\antigravity\plugin.json")) | ConvertFrom-Json
    $PluginTemplate.version = $KitVersion
    if ($VaultLang -eq "th") {
        $PluginTemplate.suggestedPrompts = @(
            [regex]::Unescape("\u0e42\u0e2b\u0e25\u0e14\u0e2a\u0e21\u0e2d\u0e07"),
            [regex]::Unescape("\u0e22\u0e49\u0e32\u0e22\u0e40\u0e04\u0e23\u0e37\u0e48\u0e2d\u0e07"),
            [regex]::Unescape("\u0e1b\u0e23\u0e31\u0e1a\u0e2a\u0e44\u0e15\u0e25\u0e4c\u0e2a\u0e21\u0e2d\u0e07")
        )
    } else {
        $PluginTemplate.suggestedPrompts = @("resume", "handoff", "customize brain")
    }
    Write-Utf8NoBom -Path (Join-Path $AgyPluginDir "plugin.json") -Content ($PluginTemplate | ConvertTo-Json -Depth 6)

    $LogoSrc = Join-Path $EnginePath "adapters\antigravity\assets\logo.svg"
    if (Test-Path -LiteralPath $LogoSrc) {
        Write-Utf8NoBom -Path (Join-Path $AgyAssetsDir "logo.svg") -Content (Read-Utf8Text $LogoSrc)
    }

    Write-Utf8NoBom -Path (Join-Path $AgyScriptsDir "session-start.ps1") -Content (Read-Utf8Text (Join-Path $EnginePath "scripts\session-start.ps1"))
    Write-Utf8NoBom -Path (Join-Path $AgyScriptsDir "session-start.sh") -Content ((Read-Utf8Text (Join-Path $EnginePath "scripts\session-start.sh")).Replace("`r`n", "`n"))

    $AgyHooks = [ordered]@{
        "second-brain-sync" = [ordered]@{
            "SessionStart" = @(
                [ordered]@{
                    "type"    = "command"
                    "command" = "powershell -NoProfile -ExecutionPolicy Bypass -File `"./scripts/session-start.ps1`" -Agent antigravity"
                    "timeout" = 15
                }
            )
        }
    }
    Write-Utf8NoBom -Path (Join-Path $AgyPluginDir "hooks.json") -Content ($AgyHooks | ConvertTo-Json -Depth 6)

    foreach ($oldName in $PrevManaged) {
        if (-not ($CurrentSkillNames -contains $oldName)) {
            $oldPath = Join-Path $AgySkillsDir $oldName
            if (Test-Path -LiteralPath $oldPath) { Remove-Item -LiteralPath $oldPath -Recurse -Force }
        }
    }
    foreach ($name in $CurrentSkillNames) {
        Copy-DirClean -Src $SkillSources[$name] -Dst (Join-Path $AgySkillsDir $name)
    }
}

if ($Agents -contains "claude") {
    $ClaudeDir = Join-Path $UserHome ".claude"
    $ClaudeSkillsDir = Join-Path $ClaudeDir "skills"
    $ClaudeScriptsDir = Join-Path $ClaudeDir "second-brain\scripts"
    New-Item -ItemType Directory -Path $ClaudeDir, $ClaudeSkillsDir, $ClaudeScriptsDir -Force | Out-Null

    $ClaudeHookScript = Join-Path $ClaudeScriptsDir "session-start.ps1"
    Write-Utf8NoBom -Path $ClaudeHookScript -Content (Read-Utf8Text (Join-Path $EnginePath "scripts\session-start.ps1"))
    Write-Utf8NoBom -Path (Join-Path $ClaudeScriptsDir "session-start.sh") -Content ((Read-Utf8Text (Join-Path $EnginePath "scripts\session-start.sh")).Replace("`r`n", "`n"))

    foreach ($oldName in $PrevManaged) {
        if (-not ($CurrentSkillNames -contains $oldName)) {
            $oldPath = Join-Path $ClaudeSkillsDir $oldName
            if (Test-Path -LiteralPath $oldPath) { Remove-Item -LiteralPath $oldPath -Recurse -Force }
        }
    }
    foreach ($name in $CurrentSkillNames) {
        Copy-DirClean -Src $SkillSources[$name] -Dst (Join-Path $ClaudeSkillsDir $name)
    }

    $ClaudeCmd = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$ClaudeHookScript`" -Agent claude"
    $ClaudeSettingsPath = Join-Path $ClaudeDir "settings.json"
    if (Test-Path -LiteralPath $ClaudeSettingsPath) {
        $cSettings = (Read-Utf8Text $ClaudeSettingsPath) | ConvertFrom-Json
    } else {
        $cSettings = [PSCustomObject]@{}
    }
    if (-not $cSettings.PSObject.Properties["hooks"]) {
        $cSettings | Add-Member -MemberType NoteProperty -Name "hooks" -Value ([PSCustomObject]@{})
    }
    $existingSession = @()
    if ($cSettings.hooks.PSObject.Properties["SessionStart"]) {
        foreach ($entry in $cSettings.hooks.SessionStart) {
            $jsonEntry = $entry | ConvertTo-Json -Depth 10 -Compress
            if ($jsonEntry -notmatch "second-brain") {
                $existingSession += $entry
            }
        }
    }
    $newClaudeEntry = [PSCustomObject]@{
        matcher = "startup|resume"
        hooks   = @(
            [PSCustomObject]@{
                type    = "command"
                command = $ClaudeCmd
            }
        )
    }
    $existingSession += $newClaudeEntry
    if ($cSettings.hooks.PSObject.Properties["SessionStart"]) {
        $cSettings.hooks.SessionStart = @($existingSession)
    } else {
        $cSettings.hooks | Add-Member -MemberType NoteProperty -Name "SessionStart" -Value @($existingSession)
    }
    Write-Utf8NoBom -Path $ClaudeSettingsPath -Content ($cSettings | ConvertTo-Json -Depth 10)
}

if ($Agents -contains "codex") {
    $CodexDir = Join-Path $UserHome ".codex"
    $CodexSkillsDir = Join-Path $CodexDir "skills"
    $CodexScriptsDir = Join-Path $CodexDir "second-brain\scripts"
    New-Item -ItemType Directory -Path $CodexDir, $CodexSkillsDir, $CodexScriptsDir -Force | Out-Null

    $CodexHookScript = Join-Path $CodexScriptsDir "session-start.ps1"
    Write-Utf8NoBom -Path $CodexHookScript -Content (Read-Utf8Text (Join-Path $EnginePath "scripts\session-start.ps1"))
    Write-Utf8NoBom -Path (Join-Path $CodexScriptsDir "session-start.sh") -Content ((Read-Utf8Text (Join-Path $EnginePath "scripts\session-start.sh")).Replace("`r`n", "`n"))

    foreach ($oldName in $PrevManaged) {
        if (-not ($CurrentSkillNames -contains $oldName)) {
            $oldPath = Join-Path $CodexSkillsDir $oldName
            if (Test-Path -LiteralPath $oldPath) { Remove-Item -LiteralPath $oldPath -Recurse -Force }
        }
    }
    foreach ($name in $CurrentSkillNames) {
        Copy-DirClean -Src $SkillSources[$name] -Dst (Join-Path $CodexSkillsDir $name)
    }

    $CodexCmd = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$CodexHookScript`" -Agent codex"
    $CodexHooksPath = Join-Path $CodexDir "hooks.json"
    if (Test-Path -LiteralPath $CodexHooksPath) {
        $xHooks = (Read-Utf8Text $CodexHooksPath) | ConvertFrom-Json
    } else {
        $xHooks = [PSCustomObject]@{}
    }
    $existingCodex = @()
    if ($xHooks.PSObject.Properties["SessionStart"]) {
        foreach ($entry in $xHooks.SessionStart) {
            $jsonEntry = $entry | ConvertTo-Json -Depth 10 -Compress
            if ($jsonEntry -notmatch "second-brain") {
                $existingCodex += $entry
            }
        }
    }
    $newCodexEntry = [PSCustomObject]@{
        matcher = "startup|resume"
        hooks   = @(
            [PSCustomObject]@{
                type      = "command"
                command   = $CodexCmd
                onFailure = "warn"
            }
        )
    }
    $existingCodex += $newCodexEntry
    if ($xHooks.PSObject.Properties["SessionStart"]) {
        $xHooks.SessionStart = @($existingCodex)
    } else {
        $xHooks | Add-Member -MemberType NoteProperty -Name "SessionStart" -Value @($existingCodex)
    }
    Write-Utf8NoBom -Path $CodexHooksPath -Content ($xHooks | ConvertTo-Json -Depth 10)
}

$manifestObj = [PSCustomObject]@{
    updatedAt = (Get-Date).ToString("o")
    skills    = @($CurrentSkillNames)
}
Write-Utf8NoBom -Path $ManagedManifestPath -Content ($manifestObj | ConvertTo-Json -Depth 4)

Write-Output ("Synced {0} skills ({1}) to agents: {2}" -f $CurrentSkillNames.Count, ($CurrentSkillNames -join ", "), ($Agents -join ", "))
