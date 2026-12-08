param(
    [ValidateSet("none", "patch", "minor", "major")]
    [string]$Bump = "none",
    [string]$Message = "",
    [switch]$Push,
    [switch]$CheckOnly,
    [string]$EnginePath = ""
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($EnginePath)) {
    $EnginePath = Split-Path -Parent $PSScriptRoot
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

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
function Read-Utf8Text { param([string]$Path) return [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8) }
function Write-Utf8NoBom { param([string]$Path, [string]$Content) [System.IO.File]::WriteAllText($Path, $Content, $Utf8NoBom) }

$UserHome = if ($env:SECOND_BRAIN_HOME) { $env:SECOND_BRAIN_HOME } else { $HOME }
$GlobalConfigPath = Join-Path $UserHome ".second-brain\config.json"

$LeakTerms = @()
if ($env:USERNAME -and $env:USERNAME.Length -ge 3) { $LeakTerms += $env:USERNAME }
if ($env:COMPUTERNAME -and $env:COMPUTERNAME.Length -ge 3) { $LeakTerms += $env:COMPUTERNAME }

if (Test-Path -LiteralPath $GlobalConfigPath) {
    try {
        $gcfg = (Read-Utf8Text $GlobalConfigPath) | ConvertFrom-Json
        if ($gcfg.machineName -and ([string]$gcfg.machineName).Length -ge 3) {
            $LeakTerms += [string]$gcfg.machineName
        }
        if ($gcfg.vaultPath) {
            $vp = [string]$gcfg.vaultPath
            if ($vp -match "^[A-Za-z]:\\") {
                $LeakTerms += $vp
                $LeakTerms += $vp.Replace("\", "/")
            }
            $projDir = Join-Path $vp "active\projects"
            if (Test-Path -LiteralPath $projDir) {
                foreach ($pf in (Get-ChildItem -LiteralPath $projDir -Filter "*.md")) {
                    if ($pf.BaseName -ne "_template" -and $pf.BaseName -notin @("second-brain", "second-brain-kit") -and $pf.BaseName.Length -ge 3) {
                        $LeakTerms += $pf.BaseName
                    }
                }
            }
        }
    } catch {}
}
$LeakTerms = @($LeakTerms | Select-Object -Unique)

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

$OriginUrl = (Invoke-GitQuiet -GitArgs @("-C", $EnginePath, "remote", "get-url", "origin")) -join ""
$DetectedOwner = ""
$DetectedRepo = ""
if ($OriginUrl -match "github\.com[:/]([^/]+)/([^/.]+?)(\.git)?$") {
    $DetectedOwner = $Matches[1]
    $DetectedRepo = $Matches[2]
}

if (-not $CheckOnly -and $DetectedOwner) {
    $filesToRewrite = @(
        "README.md",
        "README.th.md",
        "INSTALL_FOR_AGENTS.md",
        "LICENSE",
        "adapters\antigravity\plugin.json",
        "templates\th\starter\wiki\playbooks\multi-os-setup.md",
        "templates\en\starter\wiki\playbooks\multi-os-setup.md"
    )
    foreach ($rel in $filesToRewrite) {
        $fp = Join-Path $EnginePath $rel
        if (Test-Path -LiteralPath $fp) {
            $txt = Read-Utf8Text $fp
            $updated = $txt.Replace("<your-username>/second-brain-kit", "$DetectedOwner/$DetectedRepo").Replace("<your-username>", $DetectedOwner)
            if ($updated -ne $txt) {
                Write-Utf8NoBom -Path $fp -Content $updated
                Write-Output "Rewrote GitHub owner placeholder in $rel -> $DetectedOwner"
            }
        }
    }
}

$SecretPatterns = @(
    "sk-[A-Za-z0-9_-]{20,}",
    "sk-ant-[A-Za-z0-9_-]{20,}",
    "github_pat_[A-Za-z0-9_]{20,}",
    "ghp_[A-Za-z0-9]{20,}",
    "AIza[0-9A-Za-z_-]{30,}",
    "AKIA[0-9A-Z]{16}",
    "-----BEGIN [A-Z ]*PRIVATE KEY-----"
)

$Violations = @()
$AllFiles = Get-ChildItem -LiteralPath $EnginePath -Recurse -File | Where-Object {
    $_.FullName -notmatch "\\\.git(\\|$)" -and
    $_.FullName -notmatch "\\_test" -and
    $_.Name -ne "publish-kit.ps1" -and
    $_.Name -ne "publish-kit.sh"
}

foreach ($f in $AllFiles) {
    $content = Read-Utf8Text $f.FullName
    foreach ($sp in $SecretPatterns) {
        if ($content -match $sp) {
            $Violations += "SECRET ($sp) in $($f.FullName)"
        }
    }
    foreach ($lt in $LeakTerms) {
        $escaped = [regex]::Escape($lt)
        if ($content -match $escaped) {
            $Violations += "PERSONAL LEAK ('$lt') in $($f.FullName)"
        }
    }
}

if ($Violations.Count -gt 0) {
    [Console]::Error.WriteLine(("BLOCKED: Sanitization check failed!`n" + ($Violations -join "`n")))
    exit 2
}

Write-Output "Sanitization check passed: 0 secrets and 0 personal leaks found."
if ($CheckOnly) {
    exit 0
}

$VersionPath = Join-Path $EnginePath "VERSION"
$CurrentVer = (Read-Utf8Text $VersionPath).Trim()
if ($Bump -ne "none") {
    $parts = $CurrentVer.Split(".")
    $maj = [int]$parts[0]; $min = [int]$parts[1]; $pat = [int]$parts[2]
    if ($Bump -eq "major") { $maj++; $min = 0; $pat = 0 }
    elseif ($Bump -eq "minor") { $min++; $pat = 0 }
    else { $pat++ }
    $NewVer = "$maj.$min.$pat"
    Write-Utf8NoBom -Path $VersionPath -Content "$NewVer`n"

    $plugPath = Join-Path $EnginePath "adapters\antigravity\plugin.json"
    if (Test-Path -LiteralPath $plugPath) {
        $pObj = (Read-Utf8Text $plugPath) | ConvertFrom-Json
        $pObj.version = $NewVer
        Write-Utf8NoBom -Path $plugPath -Content (($pObj | ConvertTo-Json -Depth 6) + "`n")
    }
    $CurrentVer = $NewVer
    Write-Output "Bumped VERSION to $NewVer"
}

$uName = (Invoke-GitQuiet -GitArgs @("-C", $EnginePath, "config", "user.name")) -join ""
if ([string]::IsNullOrWhiteSpace($uName)) { & git -C $EnginePath config user.name "Second Brain Maintainer" }
$uEmail = (Invoke-GitQuiet -GitArgs @("-C", $EnginePath, "config", "user.email")) -join ""
if ([string]::IsNullOrWhiteSpace($uEmail)) { & git -C $EnginePath config user.email "maintainer@users.noreply.github.com" }

& git -C $EnginePath add -A
foreach ($shFile in (Get-ChildItem -LiteralPath $EnginePath -Filter "*.sh" -Recurse -File)) {
    $relSh = $shFile.FullName.Substring($EnginePath.Length + 1).Replace("\", "/")
    $null = Invoke-GitQuiet -GitArgs @("-C", $EnginePath, "update-index", "--chmod=+x", $relSh)
}

$staged = (& git -C $EnginePath diff --cached --name-only)
if ($staged) {
    $cMsg = if ([string]::IsNullOrWhiteSpace($Message)) { "release: v$CurrentVer" } else { $Message }
    & git -C $EnginePath commit -m $cMsg
}

if ($Push -and -not [string]::IsNullOrWhiteSpace($OriginUrl)) {
    & git -C $EnginePath push -u origin HEAD
    if ($LASTEXITCODE -ne 0) {
        throw "git push failed on $EnginePath (check repository existence or PAT permissions)."
    }
    Write-Output "Pushed second-brain-kit v$CurrentVer to origin."
} elseif ($Push) {
    Write-Warning "No git remote 'origin' configured yet on $EnginePath. Commit saved locally."
}
