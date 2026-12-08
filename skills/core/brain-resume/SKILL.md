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

2. **Load Relevant Context:**
   - Determine the current workspace folder name (basename of CWD).
   - Check if `<vaultPath>/active/projects/<workspace-name>.md` exists (case-insensitive check on Windows):
     - If found: read `<vaultPath>/active/projects/<workspace-name>.md` and `<vaultPath>/active/current-focus.md`.
     - If not found: read `<vaultPath>/active/current-focus.md` and `<vaultPath>/00-Dashboard.md`.
   - If `00-Inbox.md` has unchecked `- [ ]` items (other than `(Example)` / `(ตัวอย่าง)`), briefly mention how many inbox items are waiting for `ingest`.

3. **Code Repo Sync Guard (when `codeGitGuard` is `true` in `.second-brain.json`):**
   - If CWD is inside a Git repository that is **not** `vaultPath` and **not** `enginePath`:
     - Run `git branch --show-current`, `git rev-parse --short HEAD`, and `git status -sb`.
     - Compare the current branch and `HEAD` SHA against the recorded `Branch` and `Commit (HEAD)` in the loaded project note or `current-focus.md`.
     - If they differ or local repo is behind upstream, **warn the user immediately** before editing any code (suggest running `git pull` or switching branches).

4. **Respond Concisely:**
   - Follow the language and tone configured in `.second-brain.json` + `my-style.md`.
   - Summarize in 3–5 bullet points: **Focused Project**, **Last Machine & AI Agent**, **Where things stopped**, and **Immediate Next Step**.
   - Proceed immediately with the user's request if they included one.
