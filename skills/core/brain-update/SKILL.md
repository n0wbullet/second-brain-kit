---
name: brain-update
description: >-
  Pull the latest second-brain-kit updates from GitHub and sync upgraded core skills and templates without overwriting user notes, my-style.md, or _custom/skills/.
  Use when the user says "update kit", "update second brain", "อัปเดตระบบสมอง", "อัปเดต kit", or "@brain-update".
---

# Brain Update (Safely Upgrade Kit Engine)

## Steps

1. **Locate Engine:**
   - Read `~/.second-brain/config.json` to get `enginePath` and `vaultPath`.
   - Record the current version from `<enginePath>/VERSION`.

2. **Run Safe Update Script:**
   - On Windows:
     `powershell -ExecutionPolicy Bypass -File "<enginePath>\update.ps1"`
   - On macOS / Linux:
     `sh "<enginePath>/update.sh"`

3. **Report Results:**
   - Read the updated `<enginePath>/VERSION` and top section of `<enginePath>/CHANGELOG.md`.
   - Report the version change and highlights to the user.
   - Confirm that `<vaultPath>` notes, `wiki/preferences/my-style.md`, `.second-brain.json` choices, and `<vaultPath>/_custom/skills/` were preserved intact.
