---
name: brain-ingest
description: >-
  Process raw notes or mobile quick captures from 00-Inbox.md and raw/ into structured wiki notes and active projects.
  Use when the user says "ingest", "process inbox", "organize notes", "ย่อยโน้ต", "จัดระเบียบอินบ็อกซ์", or "@brain-ingest".
---

# Brain Ingest (Process Mobile Inbox & Raw Sources)

## Steps

1. **Read Config & Vault State:**
   - Read `~/.second-brain/config.json` (`vaultPath`) and `<vaultPath>/.second-brain.json` (`wikiFolders`, `language`, `noteTone`).
   - Read `<vaultPath>/wiki/preferences/my-style.md` and `<vaultPath>/index.md`.

2. **Inspect Sources:**
   - Read `<vaultPath>/00-Inbox.md` for unchecked `- [ ]` captures from Obsidian Mobile.
   - Check `<vaultPath>/raw/` for any unprocessed files mentioned by the user or newly added (skip `.gitkeep`).
   - Never modify or delete source files in `raw/` (treat `raw/` as immutable source material).

3. **Synthesize & File:**
   - For each capture or raw item:
     - Route actionable project tasks into the matching `<vaultPath>/active/projects/<project>.md` (and update `00-Dashboard.md` if needed).
     - Route durable insights/guides/decisions into `<vaultPath>/wiki/<category>/` using one of the user's configured `wikiFolders` from `.second-brain.json`.
     - Add cross-links (`[[wikilinks]]`) and update `<vaultPath>/index.md`.
   - Remove or archive processed items from `Pending` in `<vaultPath>/00-Inbox.md` (leave a clean empty list or remaining unfiled items).
   - Append a summary line to `<vaultPath>/log.md`.

4. **Report:**
   - Summarize what was filed where, and ask if the user wants to run `handoff` (`handoff-push`) to sync the organized notes to GitHub.
