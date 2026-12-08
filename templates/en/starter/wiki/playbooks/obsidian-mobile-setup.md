# Obsidian Mobile Setup Guide (iOS / Android via Fit Plugin)

The **Fit (`joshuakto/fit`)** community plugin syncs directly via **GitHub REST API (HTTPS Port 443)**, making it fast and reliable on iOS/Android and compatible with restrictive corporate networks.

## Setup on Mobile (iOS / Android)
1. Install **Obsidian** on your phone and create a **new empty Vault** (e.g., `SecondBrain`).
2. Open **Settings → Community plugins → Turn on community plugins**.
3. Tap **Browse**, search for **`Fit`** (by `joshuakto`), then **Install** and **Enable** it.
4. Open **Fit** settings:
   - **GitHub Personal Access Token:** Paste your Vault-scoped Fine-grained PAT.
   - **Repository / Owner / Branch:** Select `my-second-brain` and `main`.
   - Configure auto-sync or tap the Fit sync icon when opening Obsidian and after jotting notes.
5. **Recommended Mobile Workflow:**
   - Read project progress in **`00-Dashboard.md`** and **`active/current-focus.md`**.
   - Jot quick ideas into **`00-Inbox.md`** (keeps mobile edits separate from AI handoff files to prevent conflicts), then say `"ingest"` when back on desktop.

## (Optional) Desktop `active-writer` Mode
If you selected `active-writer` because you frequently edit notes directly inside Obsidian Desktop, install the **Obsidian Git** community plugin on desktop with *Pull on startup* and *Auto commit-and-sync after stopping file edits (5 mins)*. The generated `.gitignore` already excludes `.obsidian/workspace*.json`.
