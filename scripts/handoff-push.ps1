param(
    [string]$Summary = "chore(brain): handoff update",
    [string]$Agent = "antigravity",
    [string]$VaultPath = ""
)

$ErrorActionPreference = "Stop"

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
if ([string]::IsNullOrWhiteSpace($VaultPath)) {
    $cfgPath = Join-Path $UserHome ".second-brain\config.json"
    if (-not (Test-Path -LiteralPath $cfgPath)) {
        throw "Missing config at $cfgPath"
    }
    $cfg = ([System.IO.File]::ReadAllText($cfgPath, [System.Text.Encoding]::UTF8)) | ConvertFrom-Json
    $VaultPath = [string]$cfg.vaultPath
    $MachineName = [string]$cfg.machineName
} else {
    $MachineName = $env:COMPUTERNAME
}

if (-not (Test-Path -LiteralPath (Join-Path $VaultPath ".git"))) {
    throw "Vault at $VaultPath is not a Git repository."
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

$uName = (Invoke-GitQuiet -GitArgs @("-C", $VaultPath, "config", "user.name")) -join ""
if ([string]::IsNullOrWhiteSpace($uName)) {
    & git -C $VaultPath config user.name "$MachineName"
}
$uEmail = (Invoke-GitQuiet -GitArgs @("-C", $VaultPath, "config", "user.email")) -join ""
if ([string]::IsNullOrWhiteSpace($uEmail)) {
    & git -C $VaultPath config user.email "$MachineName@users.noreply.github.com"
}

& git -C $VaultPath add -A

$staged = (& git -C $VaultPath diff --cached --name-only)
if (-not $staged) {
    Write-Output "No changes to commit in $VaultPath."
    exit 0
}

$diffText = (& git -C $VaultPath diff --cached --unified=0)
$patterns = @(
    "sk-[A-Za-z0-9_-]{20,}",
    "sk-ant-[A-Za-z0-9_-]{20,}",
    "github_pat_[A-Za-z0-9_]{20,}",
    "ghp_[A-Za-z0-9]{20,}",
    "gho_[A-Za-z0-9]{20,}",
    "AIza[0-9A-Za-z_-]{30,}",
    "xox[baprs]-[0-9A-Za-z-]{10,}",
    "AKIA[0-9A-Z]{16}",
    "-----BEGIN [A-Z ]*PRIVATE KEY-----"
)

$foundSecrets = @()
foreach ($line in $diffText) {
    if ($line -match "^\+" -and $line -notmatch "^\+\+\+") {
        foreach ($pat in $patterns) {
            if ($line -match $pat) {
                $foundSecrets += "Matched secret pattern ($pat) in staged diff."
            }
        }
    }
}

if ($foundSecrets.Count -gt 0) {
    & git -C $VaultPath reset HEAD --quiet
    [Console]::Error.WriteLine(("BLOCKED: Potential secret detected in Vault changes! Unstaged all changes.`n" + ($foundSecrets -join "`n")))
    exit 2
}

$commitMsg = "handoff($MachineName/$Agent): $Summary"
& git -C $VaultPath commit -m $commitMsg
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

$originUrl = (Invoke-GitQuiet -GitArgs @("-C", $VaultPath, "remote", "get-url", "origin")) -join ""
if (-not [string]::IsNullOrWhiteSpace($originUrl)) {
    $hasRemoteMain = (Invoke-GitQuiet -GitArgs @("-C", $VaultPath, "ls-remote", "--heads", "origin", "main")) -join ""
    if (-not [string]::IsNullOrWhiteSpace($hasRemoteMain)) {
        & git -C $VaultPath pull --rebase --autostash origin main
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Committed locally, but git pull --rebase failed."
            exit $LASTEXITCODE
        }
    }
    & git -C $VaultPath push -u origin HEAD
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Committed locally, but git push failed. Check network or PAT."
        exit $LASTEXITCODE
    }
    Write-Output "Vault committed and pushed cleanly to origin."
} else {
    Write-Output "Vault committed locally (no git remote 'origin' configured yet)."
}
