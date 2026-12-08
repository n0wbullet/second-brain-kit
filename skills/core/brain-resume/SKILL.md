---
name: brain-resume
description: >-
  Load the user's Second Brain context across devices and coding agents (Antigravity, Claude Code, Codex).
  Use when the user says "resume", "load brain", "continue work", "โหลดสมอง", "ทำต่อจากเครื่องเดิม", or "@brain-resume".
---

# Brain Resume (Load Context & Check Code Sync)

## Steps

1. **Locate Vault & Config:**
   - Read `~/.second-brain/config.json` (or `$SECOND_BRAIN_HOME/.second-brain/config.json` if set) to get `vaultPath`, `enginePath`, and `machineName`.
   - If `vaultPath` does not exist on disk (e.g., external drive unplugged), tell the user clearly and stop without guessing.
   - Read `<vaultPath>/.second-brain.json` and `<vaultPath>/AGENTS.md` + `<vaultPath>/wiki/preferences/my-style.md` (user style rules in `my-style.md` always override base rules).

2. **Load Relevant Context (Slug + `Folder Aliases` + Ask-to-Link):**
   - Determine the current workspace folder name (`<folder-name>`, basename of CWD) and `<machineName>` from `config.json`. (If CWD is `vaultPath`, `enginePath`, or the user's home directory, treat this as a general Vault view rather than a project folder.)
   - Scan `<vaultPath>/active/projects/*.md` (excluding `_template.md`):
     - Check if `<folder-name>.md` exists (case-insensitive check on Windows), **OR**
     - Read the **`Folder Aliases:`** line of each project file to check whether `<machineName>: <folder-name>` (or `<folder-name>`) is listed.
   - **If matched:** Read that matched `<project-slug>.md` as the primary focus alongside `<vaultPath>/active/current-focus.md` (even if `current-focus.md` was last updated by another machine working on a different project).
   - **If NOT matched:** Read `<vaultPath>/active/current-focus.md` and `<vaultPath>/00-Dashboard.md`. If CWD is a project folder and one or more projects already exist in `active/projects/`, list those existing projects briefly and **ask the user** whether `<folder-name>` on `<machineName>` is the same as one of the existing projects (if confirmed, append `<machineName>: <folder-name>` to that project's `Folder Aliases:` line immediately and load it) or should be tracked as a brand-new project.
   - If `00-Inbox.md` has unchecked `- [ ]` items (other than `(Example)` / `(ตัวอย่าง)`), briefly mention how many inbox items are waiting for `ingest`.

3. **Code Repo Sync Guard (when `codeGitGuard` is `true` in `.second-brain.json`):**
   - Run this step **only if CWD contains a `.git` directory** and is **not** `vaultPath` and **not** `enginePath`. If the project does not use Git, skip Step 3 silently without error.
   - Run `git branch --show-current`, `git rev-parse --short HEAD`, and `git status -sb`.
   - Compare the current branch and `HEAD` SHA against the recorded `Branch` and `Commit (HEAD)` in the loaded project note or `current-focus.md`.
   - If they differ or local repo is behind upstream, **warn the user immediately** before editing any code (suggest running `git pull` or switching branches).

4. **Respond Concisely:**
   - Follow the language and tone configured in `.second-brain.json` + `my-style.md`.
   - Summarize in 3–5 bullet points: **Focused Project**, **Last Machine & AI Agent**, **Where things stopped**, and **Immediate Next Step**.
   - Proceed immediately with the user's request if they included one.
