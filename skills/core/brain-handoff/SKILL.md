---
name: brain-handoff
description: >-
  Summarize current progress into the Second Brain Vault, record machine/agent/code-git state, scan for secrets, and push to GitHub.
  Use when the user says "handoff", "update brain", "sync brain", "save context", "ย้ายเครื่อง", "อัปเดตสมอง", "ส่งไม้ต่อ", or "@brain-handoff".
---

# Brain Handoff (Summarize, Guard & Push)

## Steps

1. **Read Config & Style Rules:**
   - Read `~/.second-brain/config.json` to locate `vaultPath`, `enginePath`, and `machineName`.
   - Read `<vaultPath>/.second-brain.json` and `<vaultPath>/wiki/preferences/my-style.md` (`my-style.md` wins on any formatting conflict).
   - Identify the current AI agent label (`antigravity`, `claude`, or `codex`).

2. **Code Repo Sync Guard (when `codeGitGuard` is `true` in `.second-brain.json`):**
   - Run this step **only if CWD contains a `.git` directory** (not `vaultPath` or `enginePath`). If the project does not use Git, skip cleanly without error.
   - Run `git branch --show-current`, `git rev-parse --short HEAD`, and `git status -sb`.
   - Check whether there are uncommitted changes or unpushed commits (`@{u}..HEAD`).
   - If uncommitted or unpushed code exists, **explicitly remind the user** in your reply (they may want to commit/push the code repo too before switching computers).

3. **Update Hot & Cold Memory in `<vaultPath>`:**
   - Ensure **no secrets, API keys, tokens, or passwords** are ever written into Markdown files.
   - Resolve the target `<project-slug>.md` by checking exact `<folder-name>.md` match **or** `Folder Aliases:` (`<machineName>: <folder-name>`) across `<vaultPath>/active/projects/*.md`.
   - **Ask-Before-Create Rule:** If CWD is a project workspace whose `<folder-name>` matches neither an existing project slug nor any `Folder Aliases:` entry, and other projects already exist in `active/projects/`, **ask the user first** whether `<folder-name>` on `<machineName>` belongs to an existing project in `00-Dashboard.md` or is a brand-new project — never silently create a duplicate project file.
   - Update `<vaultPath>/active/projects/<project-slug>.md` (create from `_template.md` if new), ensuring `<machineName>: <folder-name>` is recorded on its `Folder Aliases:` line, along with goal, Code Repo Sync (`Branch`, `HEAD`, touched files, or `-` if non-Git), completed work, blockers, and next actions.
   - Rewrite `<vaultPath>/active/current-focus.md` concisely (**keep under 60 lines**).
   - Update **only that project's row** in `<vaultPath>/00-Dashboard.md` for quick reading on Obsidian Mobile (leaving rows for other machines' projects untouched).
   - If durable knowledge emerged (architectural decision, hard bug fix, personal preference), file a structured note in `<vaultPath>/wiki/<category>/` and link it in `<vaultPath>/index.md`.
   - Append **one** line to `<vaultPath>/log.md`:
     `- YYYY-MM-DD HH:mm | <machineName> [<agent>] | <project> | <1-line summary>`

4. **Secret Scan, Commit & Push Vault:**
   - On Windows, run:
     `powershell -ExecutionPolicy Bypass -File "<enginePath>\scripts\handoff-push.ps1" -Summary "<short-summary>" -Agent "<agent>"`
   - On macOS / Linux, run:
     `sh "<enginePath>/scripts/handoff-push.sh" --summary "<short-summary>" --agent "<agent>"`
   - If the script exits with code `2` (secret pattern detected), stop, remove the secret from the Vault note, and re-run. Never bypass the secret scanner.

5. **Confirm to User:**
   - Confirm what files were updated, whether the Vault pushed cleanly (or was committed locally if no `origin` remote is set yet), and surface any Code Repo unpushed-work warning.
