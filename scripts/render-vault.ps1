param(
    [Parameter(Mandatory = $true)]
    [string]$VaultPath,
    [string]$EnginePath = ""
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($EnginePath)) {
    $EnginePath = Split-Path -Parent $PSScriptRoot
}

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

function Copy-FileIfMissing {
    param([string]$Src, [string]$Dst)
    if (-not (Test-Path -LiteralPath $Dst)) {
        $parent = Split-Path -Parent $Dst
        if ($parent -and -not (Test-Path -LiteralPath $parent)) {
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }
        $txt = Read-Utf8Text $Src
        Write-Utf8NoBom -Path $Dst -Content $txt
    }
}

function Copy-FileAlways {
    param([string]$Src, [string]$Dst)
    $parent = Split-Path -Parent $Dst
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $txt = Read-Utf8Text $Src
    Write-Utf8NoBom -Path $Dst -Content $txt
}

if (-not (Test-Path -LiteralPath $VaultPath)) {
    New-Item -ItemType Directory -Path $VaultPath -Force | Out-Null
}

$VaultJsonPath = Join-Path $VaultPath ".second-brain.json"
$KitVersion = "0.1.0"
$VersionFile = Join-Path $EnginePath "VERSION"
if (Test-Path -LiteralPath $VersionFile) {
    $KitVersion = (Read-Utf8Text $VersionFile).Trim()
}

if (Test-Path -LiteralPath $VaultJsonPath) {
    $vcfg = (Read-Utf8Text $VaultJsonPath) | ConvertFrom-Json
} else {
    $vcfg = [PSCustomObject]@{
        schemaVersion      = 1
        kitVersion         = $KitVersion
        profile            = "dev"
        wikiFolders        = @("decisions", "playbooks", "preferences")
        startupMode        = "banner"
        language           = "en"
        noteTone           = "concise"
        codeGitGuard       = $true
        obsidianDesktopMode = "readonly"
    }
    Write-Utf8NoBom -Path $VaultJsonPath -Content ($vcfg | ConvertTo-Json -Depth 6)
}

$lang = if ($vcfg.language -eq "th") { "th" } else { "en" }
$profile = if ($vcfg.profile) { [string]$vcfg.profile } else { "dev" }
$startupMode = if ($vcfg.startupMode) { [string]$vcfg.startupMode } else { "banner" }
$noteTone = if ($vcfg.noteTone) { [string]$vcfg.noteTone } else { "concise" }
$codeGitGuard = if ($null -ne $vcfg.codeGitGuard) { [bool]$vcfg.codeGitGuard } else { ($profile -eq "dev") }
$obsidianMode = if ($vcfg.obsidianDesktopMode) { [string]$vcfg.obsidianDesktopMode } else { "readonly" }
$wikiFolders = @()
if ($vcfg.wikiFolders) {
    foreach ($wf in $vcfg.wikiFolders) {
        $clean = ([string]$wf).Trim()
        if ($clean) { $wikiFolders += $clean }
    }
}
if ($wikiFolders.Count -eq 0) {
    $wikiFolders = @("preferences")
}
if (-not ($wikiFolders -contains "preferences")) {
    $wikiFolders += "preferences"
}

foreach ($relDir in @("active", "active\projects", "wiki", "raw", "_local", "_custom", "_custom\skills")) {
    $full = Join-Path $VaultPath $relDir
    if (-not (Test-Path -LiteralPath $full)) {
        New-Item -ItemType Directory -Path $full -Force | Out-Null
    }
}

foreach ($wf in $wikiFolders) {
    $wDir = Join-Path (Join-Path $VaultPath "wiki") $wf
    if (-not (Test-Path -LiteralPath $wDir)) {
        New-Item -ItemType Directory -Path $wDir -Force | Out-Null
    }
    $gk = Join-Path $wDir ".gitkeep"
    if (-not (Test-Path -LiteralPath $gk) -and ((Get-ChildItem -LiteralPath $wDir -Force | Measure-Object).Count -eq 0)) {
        Write-Utf8NoBom -Path $gk -Content ""
    }
}

$rawGk = Join-Path (Join-Path $VaultPath "raw") ".gitkeep"
if (-not (Test-Path -LiteralPath $rawGk) -and ((Get-ChildItem -LiteralPath (Join-Path $VaultPath "raw") -Force | Measure-Object).Count -eq 0)) {
    Write-Utf8NoBom -Path $rawGk -Content ""
}

$commonDir = Join-Path $EnginePath "templates\common"
Copy-FileAlways -Src (Join-Path $commonDir ".gitattributes") -Dst (Join-Path $VaultPath ".gitattributes")
Copy-FileAlways -Src (Join-Path $commonDir ".gitignore") -Dst (Join-Path $VaultPath ".gitignore")
Copy-FileAlways -Src (Join-Path $commonDir "CLAUDE.md") -Dst (Join-Path $VaultPath "CLAUDE.md")

$tmplDir = Join-Path $EnginePath ("templates\" + $lang)
$starterDir = Join-Path $tmplDir "starter"

$wikiListText = ($wikiFolders | ForEach-Object { "``wiki/$_/``" }) -join ", "

if ($lang -eq "th") {
    if ($noteTone -eq "detailed") {
        $noteToneRule = [regex]::Unescape("\u0e40\u0e02\u0e35\u0e22\u0e19\u0e23\u0e32\u0e22\u0e25\u0e30\u0e40\u0e2d\u0e35\u0e22\u0e14\u0e20\u0e32\u0e29\u0e32\u0e44\u0e17\u0e22\u0e04\u0e23\u0e1a\u0e16\u0e49\u0e27\u0e19 \u0e1c\u0e2a\u0e21\u0e28\u0e31\u0e1e\u0e17\u0e4c\u0e40\u0e17\u0e04\u0e19\u0e34\u0e04/\u0e0a\u0e37\u0e48\u0e2d\u0e44\u0e1f\u0e25\u0e4c\u0e20\u0e32\u0e29\u0e32\u0e2d\u0e31\u0e07\u0e01\u0e24\u0e29 \u0e1e\u0e23\u0e49\u0e2d\u0e21\u0e1a\u0e23\u0e34\u0e1a\u0e17\u0e41\u0e25\u0e30\u0e40\u0e2b\u0e15\u0e38\u0e1c\u0e25\u0e43\u0e19\u0e41\u0e15\u0e48\u0e25\u0e30\u0e02\u0e49\u0e2d")
    } else {
        $noteToneRule = [regex]::Unescape("\u0e40\u0e02\u0e35\u0e22\u0e19\u0e20\u0e32\u0e29\u0e32\u0e44\u0e17\u0e22\u0e01\u0e23\u0e30\u0e0a\u0e31\u0e1a\u0e40\u0e1b\u0e47\u0e19\u0e02\u0e49\u0e2d\u0e46 \u0e17\u0e31\u0e1a\u0e28\u0e31\u0e1e\u0e17\u0e4c\u0e40\u0e17\u0e04\u0e19\u0e34\u0e04/\u0e0a\u0e37\u0e48\u0e2d\u0e44\u0e1f\u0e25\u0e4c\u0e40\u0e1b\u0e47\u0e19\u0e2d\u0e31\u0e07\u0e01\u0e24\u0e29 \u0e40\u0e1e\u0e37\u0e48\u0e2d\u0e43\u0e2b\u0e49\u0e2d\u0e48\u0e32\u0e19\u0e1a\u0e19\u0e08\u0e2d\u0e21\u0e37\u0e2d\u0e16\u0e37\u0e2d\u0e40\u0e02\u0e49\u0e32\u0e43\u0e08\u0e44\u0e27")
    }

    if ($codeGitGuard) {
        $codeGuardSection = [regex]::Unescape("## 3.1 Code Repo Sync Guard (\u0e40\u0e1b\u0e34\u0e14\u0e43\u0e0a\u0e49\u0e07\u0e32\u0e19)`n- \u0e15\u0e2d\u0e19 ``handoff``: \u0e2b\u0e32\u0e01\u0e40\u0e1b\u0e34\u0e14\u0e42\u0e1f\u0e25\u0e40\u0e14\u0e2d\u0e23\u0e4c\u0e42\u0e04\u0e49\u0e14 Git \u0e2d\u0e22\u0e39\u0e48 \u0e43\u0e2b\u0e49\u0e08\u0e14 Branch + Commit HEAD + \u0e44\u0e1f\u0e25\u0e4c\u0e2a\u0e33\u0e04\u0e31\u0e0d\u0e25\u0e07\u0e43\u0e19 ``current-focus.md`` \u0e41\u0e25\u0e30\u0e40\u0e15\u0e37\u0e2d\u0e19\u0e16\u0e49\u0e32\u0e22\u0e31\u0e07\u0e44\u0e21\u0e48\u0e44\u0e14\u0e49 ``git push```n- \u0e15\u0e2d\u0e19 ``resume``: \u0e40\u0e17\u0e35\u0e22\u0e1a Branch/HEAD \u0e02\u0e2d\u0e07\u0e42\u0e1f\u0e25\u0e40\u0e14\u0e2d\u0e23\u0e4c\u0e42\u0e04\u0e49\u0e14\u0e1b\u0e31\u0e08\u0e08\u0e38\u0e1a\u0e31\u0e19\u0e01\u0e31\u0e1a\u0e17\u0e35\u0e48\u0e08\u0e14\u0e44\u0e27\u0e49 \u0e16\u0e49\u0e32\u0e44\u0e21\u0e48\u0e15\u0e23\u0e07\u0e43\u0e2b\u0e49\u0e40\u0e15\u0e37\u0e2d\u0e19 ``git pull`` \u0e01\u0e48\u0e2d\u0e19\u0e40\u0e23\u0e34\u0e48\u0e21\u0e41\u0e01\u0e49\u0e42\u0e04\u0e49\u0e14")
    } else {
        $codeGuardSection = [regex]::Unescape("## 3.1 Code Repo Sync Guard (\u0e1b\u0e34\u0e14\u0e44\u0e27\u0e49\u0e2a\u0e33\u0e2b\u0e23\u0e31\u0e1a\u0e07\u0e32\u0e19\u0e17\u0e31\u0e48\u0e27\u0e44\u0e1b)`n- \u0e42\u0e1f\u0e01\u0e31\u0e2a\u0e17\u0e35\u0e48\u0e2a\u0e23\u0e38\u0e1b\u0e07\u0e32\u0e19 \u0e01\u0e32\u0e23\u0e15\u0e31\u0e14\u0e2a\u0e34\u0e19\u0e43\u0e08 \u0e41\u0e25\u0e30 Action Items \u0e42\u0e14\u0e22\u0e44\u0e21\u0e48\u0e15\u0e49\u0e2d\u0e07\u0e40\u0e0a\u0e47\u0e01 Git \u0e02\u0e2d\u0e07\u0e42\u0e1f\u0e25\u0e40\u0e14\u0e2d\u0e23\u0e4c\u0e42\u0e04\u0e49\u0e14")
    }

    if ($obsidianMode -eq "active-writer") {
        $obsidianNote = [regex]::Unescape("**active-writer:** \u0e1c\u0e39\u0e49\u0e43\u0e0a\u0e49\u0e2d\u0e32\u0e08\u0e1e\u0e34\u0e21\u0e1e\u0e4c\u0e41\u0e01\u0e49\u0e42\u0e19\u0e49\u0e15\u0e43\u0e19 Obsidian Desktop \u0e40\u0e2d\u0e07\u0e14\u0e49\u0e27\u0e22 (\u0e04\u0e39\u0e48\u0e01\u0e31\u0e1a Obsidian Git) \u0e2a\u0e04\u0e23\u0e34\u0e1b\u0e15\u0e4c ``git pull --rebase --autostash`` \u0e08\u0e30\u0e0a\u0e48\u0e27\u0e22\u0e23\u0e27\u0e21\u0e01\u0e32\u0e23\u0e41\u0e01\u0e49\u0e44\u0e02\u0e43\u0e2b\u0e49\u0e44\u0e21\u0e48\u0e0a\u0e19\u0e01\u0e31\u0e19")
    } else {
        $obsidianNote = [regex]::Unescape("**readonly:** Obsidian Desktop \u0e43\u0e0a\u0e49\u0e40\u0e1b\u0e34\u0e14\u0e2d\u0e48\u0e32\u0e19\u0e2d\u0e22\u0e48\u0e32\u0e07\u0e40\u0e14\u0e35\u0e22\u0e27 \u0e43\u0e2b\u0e49 AI Agent \u0e40\u0e1b\u0e47\u0e19\u0e15\u0e31\u0e27\u0e0b\u0e34\u0e07\u0e04\u0e4c Git \u0e1a\u0e19\u0e04\u0e2d\u0e21\u0e1e\u0e34\u0e27\u0e40\u0e15\u0e2d\u0e23\u0e4c\u0e41\u0e15\u0e48\u0e40\u0e1e\u0e35\u0e22\u0e07\u0e1c\u0e39\u0e49\u0e40\u0e14\u0e35\u0e22\u0e27 (\u0e44\u0e21\u0e48\u0e41\u0e22\u0e48\u0e07 Lock .git)")
    }
} else {
    if ($noteTone -eq "detailed") {
        $noteToneRule = "Write thorough, well-structured notes capturing full context, reasoning, and technical details."
    } else {
        $noteToneRule = "Write concise, scannable bullet points optimized for fast reading on mobile screens."
    }

    if ($codeGitGuard) {
        $codeGuardSection = "## 3.1 Code Repo Sync Guard (Enabled)`n- On ``handoff``: If working inside a code Git repo, record Branch, ``HEAD`` commit, and touched files in ``current-focus.md`` and warn if uncommitted/unpushed code remains.`n- On ``resume``: Compare the active code repo's Branch/HEAD against the handoff note and warn if ``git pull`` is needed before editing."
    } else {
        $codeGuardSection = "## 3.1 Code Repo Sync Guard (Disabled for General Profile)`n- Focus on work summaries, decisions, and action items without checking code Git repositories."
    }

    if ($obsidianMode -eq "active-writer") {
        $obsidianNote = "**active-writer:** User also edits directly in Obsidian Desktop (with Obsidian Git); ``git pull --rebase --autostash`` keeps edits compatible."
    } else {
        $obsidianNote = "**readonly:** Obsidian Desktop is used for reading; AI agents own all Git sync operations on desktop to avoid lock contention."
    }
}

$agentsTmpl = Read-Utf8Text (Join-Path $tmplDir "AGENTS.md.tmpl")
$agentsOut = $agentsTmpl.Replace("{{KIT_VERSION}}", $KitVersion).
    Replace("{{PROFILE}}", $profile).
    Replace("{{STARTUP_MODE}}", $startupMode).
    Replace("{{WIKI_FOLDERS_LIST}}", $wikiListText).
    Replace("{{NOTE_TONE_RULE}}", $noteToneRule).
    Replace("{{CODE_GIT_GUARD_SECTION}}", $codeGuardSection).
    Replace("{{OBSIDIAN_MODE_NOTE}}", $obsidianNote)

Write-Utf8NoBom -Path (Join-Path $VaultPath "AGENTS.md") -Content $agentsOut

foreach ($rel in @("00-Dashboard.md", "00-Inbox.md", "index.md", "log.md", "_local\README.md", "_custom\skills\README.md", "active\current-focus.md", "wiki\preferences\my-style.md")) {
    Copy-FileIfMissing -Src (Join-Path $starterDir $rel) -Dst (Join-Path $VaultPath $rel)
}

Copy-FileAlways -Src (Join-Path $starterDir "active\projects\_template.md") -Dst (Join-Path $VaultPath "active\projects\_template.md")

$playbookTargetDir = if ($wikiFolders -contains "playbooks") { "wiki\playbooks" } else { "wiki" }
foreach ($pb in @("multi-os-setup.md", "obsidian-mobile-setup.md")) {
    Copy-FileAlways -Src (Join-Path $starterDir ("wiki\playbooks\" + $pb)) -Dst (Join-Path $VaultPath (Join-Path $playbookTargetDir $pb))
}

Write-Output "Rendered Vault at: $VaultPath (lang=$lang, profile=$profile)"
