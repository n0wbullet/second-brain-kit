---
name: brain-customize
description: >-
  Customize the user's personal Second Brain style rules, wizard settings, wiki categories, or create personal custom skills in _custom/skills/.
  Use when the user says "customize brain", "change brain style", "create custom skill", "ปรับสไตล์สมอง", "แก้กฎสมอง", or "@brain-customize".
---

# Brain Customize (Personal Rules & Custom Skills)

> **Important Boundary:** Never edit files inside `enginePath` (`second-brain-kit`) when customizing a user's personal Vault. Always store user customizations inside `<vaultPath>` so future `update kit` runs preserve them 100%.

## Steps

1. **Inspect Current Customization State:**
   - Read `~/.second-brain/config.json` (`vaultPath`, `enginePath`) and `<vaultPath>/.second-brain.json`.
   - Read `<vaultPath>/wiki/preferences/my-style.md` and list `<vaultPath>/_custom/skills/`.

2. **Apply the Requested Customization:**
   - **Tone, formatting, or personal rules:** Update `<vaultPath>/wiki/preferences/my-style.md`.
   - **Profile, `wikiFolders`, `startupMode`, `language`, `noteTone`, `codeGitGuard`, or `obsidianDesktopMode`:**
     1. Update `<vaultPath>/.second-brain.json`.
     2. Re-render `AGENTS.md` and folder structure safely using:
        - Windows: `powershell -ExecutionPolicy Bypass -File "<enginePath>\scripts\render-vault.ps1" -VaultPath "<vaultPath>"`
        - macOS / Linux: `sh "<enginePath>/scripts/render-vault.sh" --vault-path "<vaultPath>"`
   - **New or updated personal skill:**
     1. Create or edit `<vaultPath>/_custom/skills/<skill-name>/SKILL.md` (with valid YAML frontmatter `name` matching `<skill-name>` and clear `description`).
     2. Deploy it to all configured AI agents immediately using:
        - Windows: `powershell -ExecutionPolicy Bypass -File "<enginePath>\scripts\sync-agents.ps1"`
        - macOS / Linux: `sh "<enginePath>/scripts/sync-agents.sh"`

3. **Verify & Remind:**
   - Confirm what changed inside `<vaultPath>` and remind the user that these customizations will sync to their other computers via their Private Vault Git repo (`handoff`) and survive any `update kit`.
