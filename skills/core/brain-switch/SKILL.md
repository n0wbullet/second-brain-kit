---
name: brain-switch
description: >-
  Create a new project note in the Second Brain Vault or switch active focus to another project.
  Use when the user says "switch project", "new project", "create project", "สลับโปรเจกต์", "สร้างโปรเจกต์", or "@brain-switch".
---

# Brain Switch (Create or Switch Active Project)

## Steps

1. **Read Config & Style Rules:**
   - Read `~/.second-brain/config.json` (`vaultPath`, `machineName`) and `<vaultPath>/.second-brain.json`.
   - Respect language and tone in `wiki/preferences/my-style.md` and `.second-brain.json`.

2. **Check Existing Projects (Slug & `Folder Aliases`):**
   - Scan `<vaultPath>/active/projects/*.md` (excluding `_template.md`) for matching `<project-slug>.md` or matching entries in `Folder Aliases:`.
   - If the target project note does **not** exist:
     - Create `<vaultPath>/active/projects/<project-slug>.md` using `<vaultPath>/active/projects/_template.md` as the base structure.
     - Add a row for the project in `<vaultPath>/00-Dashboard.md` and an entry in `<vaultPath>/index.md`.
   - If CWD is a project workspace (`<folder-name>`, other than `vaultPath` / `enginePath`), automatically ensure `<machineName>: <folder-name>` is recorded on that project's `Folder Aliases:` line so future `resume` and `handoff` calls recognize this folder on `<machineName>` automatically.

3. **Update Active Focus:**
   - Update `<vaultPath>/active/current-focus.md` so **Focused Project** points to `[[active/projects/<project-slug>|<Project Name>]]`, carrying over its latest status and next actions (keep under 60 lines).
   - If CWD is a code Git repo matching this project and `codeGitGuard` is `true`, record its current `Branch` and `HEAD`.

4. **Commit Switch (Optional if User Wants Sync Immediately):**
   - Ask or run `handoff-push` if the user wants the project switch pushed right away, or summarize the active project context and begin working.
