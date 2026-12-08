# Changelog

All notable changes to `second-brain-kit` are documented in this file.

## [0.1.0] - 2026-12-08

### Added
- **6-Step Interactive CLI Wizard** (`install.ps1` / `install.sh`) with `--yes` fast-path for creator defaults, full CLI flag support, `--reconfigure`, and automatic `.second-brain.json` inheritance when adding Computer 2–3.
- **Multi-Agent Support** for **Google Antigravity** (Native Plugin), **Claude Code** (`~/.claude/skills` + `settings.json` `SessionStart`), and **OpenAI Codex CLI** (`~/.codex/skills` + `hooks.json` `SessionStart`).
- **6 Core Universal Skills**: `brain-resume`, `brain-handoff`, `brain-switch`, `brain-ingest`, `brain-customize`, and `brain-update`.
- **Maintainer Mode (`--maintainer`)**: `brain-evolve` skill + `publish-kit` sanitization, automatic GitHub username rewriting from `origin`, and version bumping.
- **Layered Customization**: `wiki/preferences/my-style.md` and `_custom/skills/` survive `update` completely intact.
- **Code Repo Sync Guard**: Tracks project Git branch, `HEAD` commit, and dirty/unpushed status across devices and agents.
- **Cross-OS & exFAT Resilience**: `Offline Drive Guard` on `SessionStart`, 24-hour kit update check + optional `autoUpdateEngine`, secret scanner before Vault push, and `LF`/`CRLF` `.gitattributes` rules.
- **Bilingual Documentation**: `README.md` (EN), `README.th.md` (TH), and `INSTALL_FOR_AGENTS.md` (1-paste AI setup), plus Obsidian Mobile (`Fit` plugin over HTTPS Port 443) playbook.
