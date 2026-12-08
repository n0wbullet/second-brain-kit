# Second Brain Kit

> [ภาษาไทย (Thai Guide)](./README.th.md) | [Agent-Assisted Setup (`INSTALL_FOR_AGENTS.md`)](./INSTALL_FOR_AGENTS.md)

A **customizable AI Second Brain builder tool** for **Google Antigravity**, **Claude Code**, and **OpenAI Codex CLI** across **Windows, macOS, and Linux** — with **Obsidian Desktop & Mobile (`Fit` plugin)** sync over HTTPS.

Start with an opinionated, battle-tested workflow (Karpathy's **LLM Wiki** + **Memory Bank** + **0-Token SessionStart Sync**), customize it to fit your own style through a **6-step CLI wizard** or natural-language skill (`brain-customize`), and pull future kit upgrades without ever overwriting your personal notes, style rules, or custom skills.

---

## Why `second-brain-kit`?

- **One Vault, Three AI Agents:** Write your memory once in plain Markdown. Use **Antigravity**, **Claude Code**, or **Codex CLI** interchangeably on the same project — every `handoff` logs which machine and agent touched it (`macbook [claude]`, `workstation [antigravity]`).
- **2-Repo Architecture (Zero Leak Risk):** Keeps this public `second-brain-kit` engine strictly separate from your private Second Brain Vault (`my-second-brain`).
- **Customizable Without Merge Pain:** Your choices live in `.second-brain.json`, your personal rules live in `wiki/preferences/my-style.md`, and your own skills live in `_custom/skills/`. Running `update` upgrades core skills and templates while leaving your customizations untouched.
- **0-Token Startup Banner:** On chat startup, `SessionStart` pulls your private Vault in the background and shows a lightweight user-only status banner (0 tokens sent to the model until you say `resume`). *(Or switch to auto-inject mode in the wizard!)*
- **Code Repo Sync Guard:** Optionally records your active code repo's Git branch & `HEAD` commit on `handoff`, and warns you on `resume` if you forgot to `git push` or `git pull` on another computer.
- **Firewall-Friendly Mobile Sync:** Syncs via **GitHub HTTPS (Port 443)** + Fine-grained PAT, avoiding corporate P2P blocks (like Syncthing) and working smoothly with Obsidian Mobile's **Fit** plugin.

---

## Quick Start

### Option A: 1-Paste AI Agent Setup (Antigravity / Claude Code / Codex)

Paste this prompt directly into your AI assistant:

> Clone `https://github.com/<your-username>/second-brain-kit.git` to `~/second-brain-kit`, read `INSTALL_FOR_AGENTS.md`, ask me if I want the defaults or custom options, and install my Second Brain.

---

### Option B: 6-Step Interactive CLI Wizard

**Windows (PowerShell):**
```powershell
git clone https://github.com/<your-username>/second-brain-kit.git $HOME\second-brain-kit
powershell -ExecutionPolicy Bypass -File $HOME\second-brain-kit\install.ps1
```

**macOS / Linux:**
```sh
git clone https://github.com/<your-username>/second-brain-kit.git ~/second-brain-kit
sh ~/second-brain-kit/install.sh
```

Want the creator's default style in one command? Pass `--yes` / `-Yes`:
```sh
sh ~/second-brain-kit/install.sh --yes
```

#### What the 6-Step Wizard Configures

| Step | Setting | Creator Default (`--yes`) | Custom Options |
| :--- | :--- | :--- | :--- |
| **1** | Vault Path & Machine Name | `~/second-brain` + OS hostname | Any custom path/drive *(auto-inherits `.second-brain.json` if joining an existing Vault on PC 2–3!)* |
| **2** | AI Agents on This Machine | Auto-detected / `antigravity` | Any combination of `antigravity`, `claude`, `codex` |
| **3** | Profile & `wiki/` Folders | `dev` (`decisions, playbooks, preferences` + Code Git Guard) | `general`, `minimal`, or `custom` folder list |
| **4** | Chat Startup Behavior | `banner` (0-token background pull + status line) | `inject` (auto-load focus) or `manual` |
| **5** | Language & Note Tone | `en` / `concise` (or `th` Thai+EN tech terms) | `th` / `en`, `concise` / `detailed` |
| **6** | Obsidian Desktop Mode | `readonly` (read in Obsidian, sync via AI) | `active-writer` (compatible with `Obsidian Git`) |

---

## Daily Workflow & Commands

All core skills are automatically discovered by Antigravity, Claude Code, and Codex CLI:

| Trigger Phrase (EN / TH) | Skill | What It Does |
| :--- | :--- | :--- |
| `resume` / `โหลดสมอง` | `brain-resume` | Loads `current-focus.md`, matching `active/projects/<name>.md`, `my-style.md`, and checks Code Repo Git sync |
| `handoff` / `ย้ายเครื่อง` | `brain-handoff` | Updates project status, `00-Dashboard.md`, `wiki/`, appends `log.md`, scans for secrets, and pushes Vault |
| `switch project` / `สลับโปรเจกต์` | `brain-switch` | Creates a new project from template or switches focus in `current-focus.md` |
| `ingest` / `ย่อยโน้ต` | `brain-ingest` | Processes mobile captures in `00-Inbox.md` and `raw/` into structured `wiki/` notes |
| `customize brain` / `ปรับสไตล์สมอง` | `brain-customize` | Updates `my-style.md`, reconfigures `.second-brain.json`, or creates `_custom/skills/` |
| `update kit` / `อัปเดตระบบสมอง` | `brain-update` | Pulls the latest `second-brain-kit` engine without touching your notes or customizations |

---

## Layered Architecture (How Customization Survives Updates)

```text
<your-vault>/
├── .second-brain.json            # Wizard choices (inherited automatically on PC 2 & PC 3)
├── AGENTS.md                     # Rendered from kit template + .second-brain.json
├── CLAUDE.md                     # Imports @AGENTS.md for Claude Code
├── 00-Dashboard.md               # Mobile-friendly project overview
├── 00-Inbox.md                   # Quick capture inbox (great for Obsidian Mobile)
├── index.md & log.md             # Knowledge catalog & append-only handoff log
├── _local/                       # Gitignored machine-only scratchpad
├── _custom/skills/               # YOUR personal skills (synced across your PCs & preserved on update!)
├── active/                       # Hot memory: current-focus.md + projects/*.md
├── wiki/                         # Cold memory: decisions/, playbooks/, preferences/my-style.md
└── raw/                          # Immutable source specs, logs, clippings
```

- **Override any rule:** Edit `wiki/preferences/my-style.md` (or ask your AI to `"customize brain"`). `AGENTS.md` instructs every agent to treat `my-style.md` as highest priority when rules conflict.
- **Add your own skills:** Put `<skill-name>/SKILL.md` inside `_custom/skills/` in your Vault. `sync-agents` installs them alongside core skills into Antigravity, Claude Code, and Codex CLI, and Git syncs them across all your computers.

---

## Multi-Computer & Obsidian Mobile (`Fit`) Setup

1. Create a **private** GitHub repository (e.g. `my-second-brain`) and create a **Fine-grained Personal Access Token (PAT)** scoped **only** to that repository with `Contents: Read and write`.
2. Link and push your Vault:
   ```sh
   git -C ~/second-brain remote add origin https://github.com/<your-user>/my-second-brain.git
   git -C ~/second-brain push -u origin main
   ```
3. **Computer 2 & 3:** Clone your private Vault to any path on Windows/macOS/Linux, clone `second-brain-kit`, and run `install` pointing `-VaultPath` / `--vault-path` to that cloned Vault. It automatically inherits `.second-brain.json`!
4. **Mobile (iOS / Android):** Install Obsidian, add the **Fit (`joshuakto/fit`)** community plugin, connect your private repo with your Fine-grained PAT, read `00-Dashboard.md`, and jot ideas into `00-Inbox.md`. Detailed guides live in `wiki/playbooks/` inside your Vault.

---

## Updating & Maintainer Mode

- **Check & Update:** `session-start` checks for upstream `second-brain-kit` updates at most once every 24 hours and notifies you on the 0-token banner. Run `update.ps1` / `update.sh` (or say `"update kit"`) anytime.
- **For Creators / Fork Maintainers (`--maintainer`):** Installing with `-Maintainer` / `--maintainer` enables the `brain-evolve` skill so you can evolve `skills/` and `templates/` as you use your own Second Brain daily, test locally with `-LocalOnly`, and run `scripts/publish-kit` (`"publish kit"`) to automatically rewrite `<your-username>` from `git remote origin`, scan for any secret or personal machine leak, bump `VERSION`, and push cleanly to GitHub.

---

## License

MIT License — see [LICENSE](./LICENSE).
