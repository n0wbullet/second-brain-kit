# Second Brain Kit — Agent-Assisted Installation Guide

> This file is designed for AI coding assistants (**Google Antigravity**, **Claude Code**, **OpenAI Codex CLI**). If a user pasted the setup prompt from `README.md`, follow these exact steps.

---

## Step 1: Verify Where `second-brain-kit` Is Cloned

Check if you are already inside the cloned `second-brain-kit` directory (it contains `install.ps1` and `install.sh`).
If not cloned yet, clone it to a permanent local engine directory (never inside a temporary folder):
- **Windows:** `~/second-brain-kit` (or ask the user if they want a custom drive/folder)
- **macOS / Linux:** `~/second-brain-kit`

```bash
git clone https://github.com/<your-username>/second-brain-kit.git ~/second-brain-kit
```

---

## Step 2: Check Existing Vault vs. New Vault (6-Step Options)

Ask the user concisely in **one message** (or use `--yes` immediately if the user explicitly asked for the default setup):

1. **Vault Path:** Where should the Second Brain folder live? *(Default: `~/second-brain` — if the user already has a cloned Second Brain repo on another computer, ask for its path; `install` will automatically inherit `.second-brain.json` from it!)*
2. **AI Agents:** Which AI coding agents are used on this machine? (`antigravity`, `claude`, `codex`, or comma-separated combination; detect which config dirs exist `~/.gemini/config`, `~/.claude`, `~/.codex` to suggest accurately).
3. **Profile & `wiki/` Categories:**
   - `dev` *(Default)*: `decisions`, `playbooks`, `preferences` + **Code Repo Sync Guard** enabled.
   - `general`: `notes`, `playbooks`, `preferences` (no code Git checks).
   - `minimal`: flat `wiki/` + `preferences`.
   - `custom`: ask for comma-separated `wiki/` folder names.
4. **Startup Behavior:**
   - `banner` *(Default)*: Background `git pull` + 0-token status banner; loads context when user says `resume`.
   - `inject`: Background `git pull` + auto-inject `active/current-focus.md` into every new chat.
   - `manual`: No startup hook; sync on demand.
5. **Language & Note Tone:**
   - Language: `en` or `th` (Thai concise + English technical terms).
   - Tone: `concise` *(Default)* or `detailed`.
6. **Obsidian Desktop Mode:**
   - `readonly` *(Default)*: Read in Obsidian on desktop, let AI handle Git sync (zero `.git` lock contention).
   - `active-writer`: User edits notes directly in Obsidian Desktop too (configure `Obsidian Git` separately).

---

## Step 3: Run the Non-Interactive Installer

Always pass explicit flags so the script does not wait on interactive stdin prompts!

**Windows (PowerShell):**
```powershell
powershell -ExecutionPolicy Bypass -File "<ENGINE_PATH>\install.ps1" `
  -VaultPath "<VAULT_PATH>" `
  -Agents "<antigravity,claude,codex>" `
  -Profile "<dev|general|minimal|custom>" `
  -WikiFolders "<decisions,playbooks,preferences>" `
  -StartupMode "<banner|inject|manual>" `
  -Language "<en|th>" `
  -NoteTone "<concise|detailed>" `
  -ObsidianMode "<readonly|active-writer>" `
  -Yes
```

**macOS / Linux (`sh`):**
```sh
sh "<ENGINE_PATH>/install.sh" \
  --vault-path "<VAULT_PATH>" \
  --agents "<antigravity,claude,codex>" \
  --profile "<dev|general|minimal|custom>" \
  --wiki-folders "<decisions,playbooks,preferences>" \
  --startup-mode "<banner|inject|manual>" \
  --language "<en|th>" \
  --note-tone "<concise|detailed>" \
  --obsidian-mode "<readonly|active-writer>" \
  --yes
```

*(Note: If the user is connecting Computer 2 or 3 to an existing Second Brain Vault that already contains `.second-brain.json`, omit `-Profile`, `-WikiFolders`, `-StartupMode`, `-Language`, `-NoteTone`, and `-ObsidianMode` unless the user wants `--reconfigure`, so the installer inherits their existing `.second-brain.json` settings automatically.)*

---

## Step 4: Verify & Guide Next Steps

1. Confirm `~/.second-brain/config.json` and `<VAULT_PATH>/.second-brain.json` were created cleanly.
2. If **`codex`** was selected, remind the user to run `/hooks` inside Codex CLI once to trust the `SessionStart` hook in `~/.codex/hooks.json`.
3. Remind the user how to connect their **Private GitHub Repo** (for multi-device sync + Obsidian Mobile `Fit` over HTTPS Port 443):
   - Create an empty **private** repository on GitHub (e.g. `my-second-brain`).
   - Run `git -C "<VAULT_PATH>" remote add origin https://github.com/<user>/my-second-brain.git && git -C "<VAULT_PATH>" push -u origin main`.
   - Point them to `<VAULT_PATH>/wiki/playbooks/obsidian-mobile-setup.md` for mobile `Fit` setup.
4. Explain that they can evolve their personal rules anytime in `<VAULT_PATH>/wiki/preferences/my-style.md` or say **`"customize brain"`** / **`"ปรับสไตล์สมอง"`**, and pull future kit updates anytime with **`"update kit"`** without losing any personal notes or custom skills.
