param(
    [switch]$LocalOnly,
    [switch]$Quiet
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

$GlobalConfigPath = Join-Path $UserHome ".second-brain\config.json"
if (-not (Test-Path -LiteralPath $GlobalConfigPath)) {
    throw "Missing config at $GlobalConfigPath. Run install.ps1 first."
}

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

if (-not $LocalOnly -and (Test-Path -LiteralPath (Join-Path $EnginePath ".git"))) {
    $originUrl = (Invoke-GitQuiet -GitArgs @("-C", $EnginePath, "remote", "get-url", "origin")) -join ""
    if (-not [string]::IsNullOrWhiteSpace($originUrl)) {
        $env:GIT_TERMINAL_PROMPT = "0"
        & git -C $EnginePath pull --rebase --autostash
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to pull updates from $originUrl"
        }
    }
}

$KitVersion = "0.1.0"
$VerFile = Join-Path $EnginePath "VERSION"
if (Test-Path -LiteralPath $VerFile) {
    $KitVersion = (Read-Utf8Text $VerFile).Trim()
}

$gcfg = (Read-Utf8Text $GlobalConfigPath) | ConvertFrom-Json
$VaultPath = [string]$gcfg.vaultPath
$gcfg.version = $KitVersion
Write-Utf8NoBom -Path $GlobalConfigPath -Content (($gcfg | ConvertTo-Json -Depth 6) + "`n")

$VaultJsonPath = Join-Path $VaultPath ".second-brain.json"
if (Test-Path -LiteralPath $VaultJsonPath) {
    $vcfg = (Read-Utf8Text $VaultJsonPath) | ConvertFrom-Json
    $vcfg.kitVersion = $KitVersion
    Write-Utf8NoBom -Path $VaultJsonPath -Content (($vcfg | ConvertTo-Json -Depth 6) + "`n")
}

$CheckFile = Join-Path $UserHome ".second-brain\last-kit-check.json"
$chkOut = [ordered]@{
    checkedAt          = [DateTimeOffset]::UtcNow.ToString("o")
    kitUpdateAvailable = $false
}
Write-Utf8NoBom -Path $CheckFile -Content ($chkOut | ConvertTo-Json -Depth 3)

if (Test-Path -LiteralPath $VaultPath) {
    $null = & (Join-Path $EnginePath "scripts\render-vault.ps1") -VaultPath $VaultPath -EnginePath $EnginePath
}
$null = & (Join-Path $EnginePath "scripts\sync-agents.ps1") -EnginePath $EnginePath

if (-not $Quiet) {
    Write-Output "Updated second-brain-kit to v$KitVersion (Vault customizations & user notes preserved)."
}
