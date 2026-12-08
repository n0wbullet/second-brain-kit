---
name: brain-evolve
description: >-
  Maintainer-only skill to evolve second-brain-kit skills/templates in both Thai and English, test locally, sanitize leaks, and publish new releases to Public GitHub.
  Use when the user says "evolve kit", "publish kit", "อัปเกรด kit", "ปล่อยอัปเดต", or "@brain-evolve".
---

# Brain Evolve (Maintainer Kit Evolution & Release)

> **Maintainer Boundary:** This skill modifies the public distributable engine (`enginePath`) and never mixes private notes from `vaultPath` into `enginePath`.

## Mode A: Evolve Kit Locally (`"evolve kit"` / `"อัปเกรด kit"`)

1. Read `~/.second-brain/config.json` to locate `enginePath`.
2. Inspect the relevant files in `<enginePath>/skills/core/*`, `<enginePath>/templates/th/*`, `<enginePath>/templates/en/*`, `<enginePath>/scripts/*`, and `<enginePath>/README*.md`.
3. Apply the requested style or workflow improvement to **both** `templates/th/` and `templates/en/` (when touching templates/rules) so bilingual users get the exact same capability.
4. Update `<enginePath>/CHANGELOG.md` under an `[Unreleased]` or next version heading.
5. Apply changes locally for live dogfooding **without pushing to GitHub**:
   - Windows: `powershell -ExecutionPolicy Bypass -File "<enginePath>\update.ps1" -LocalOnly`
   - macOS / Linux: `sh "<enginePath>/update.sh" --local-only`
6. Confirm that the user's local Vault (`AGENTS.md`) and AI agent skills are now updated for real-world testing. Remind them to say `"publish kit"` / `"ปล่อยอัปเดต"` when ready to release publicly.

## Mode B: Publish Release (`"publish kit"` / `"ปล่อยอัปเดต"`)

1. Ask or check what version bump is desired (`patch`, `minor`, or `major`, defaulting to `patch`) and confirm the commit message.
2. Run the sanitization & release script:
   - Windows:
     `powershell -ExecutionPolicy Bypass -File "<enginePath>\scripts\publish-kit.ps1" -Bump <patch|minor|major> -Message "<commit-message>" -Push`
   - macOS / Linux:
     `sh "<enginePath>/scripts/publish-kit.sh" --bump <patch|minor|major> --message "<commit-message>" --push`
   - *(Note: `publish-kit` automatically replaces `<your-username>` if a GitHub `origin` remote is configured, blocks execution if any secret, OS username, hostname, drive-letter Vault path, or private project name leaks into `enginePath`, bumps `VERSION`, commits, and pushes if `origin` exists.)*
3. If `publish-kit` exits with code `2`, inspect the reported file/line, remove the personal reference or secret immediately, and re-run.
