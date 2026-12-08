#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ENGINE_PATH=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
VAULT_PATH=""

while [ $# -gt 0 ]; do
  case "$1" in
    --vault-path) VAULT_PATH="$2"; shift 2 ;;
    --engine-path) ENGINE_PATH="$2"; shift 2 ;;
    *) shift ;;
  esac
done

if [ -z "$VAULT_PATH" ]; then
  echo "Usage: render-vault.sh --vault-path <path> [--engine-path <path>]" >&2
  exit 1
fi

mkdir -p "$VAULT_PATH"

PY_BIN=""
if python3 -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python3"
elif python -c "import sys; raise SystemExit(0 if sys.version_info[0] >= 3 else 1)" >/dev/null 2>&1; then
  PY_BIN="python"
else
  echo "python3 is required on macOS/Linux to render JSON config and templates." >&2
  exit 1
fi

"$PY_BIN" - "$VAULT_PATH" "$ENGINE_PATH" <<'PYEOF'
import json
import os
import shutil
import sys

vault_path = os.path.abspath(sys.argv[1])
engine_path = os.path.abspath(sys.argv[2])

ver_file = os.path.join(engine_path, "VERSION")
kit_version = "0.1.0"
if os.path.isfile(ver_file):
    with open(ver_file, "r", encoding="utf-8") as f:
        kit_version = f.read().strip() or "0.1.0"

vcfg_path = os.path.join(vault_path, ".second-brain.json")
if os.path.isfile(vcfg_path):
    with open(vcfg_path, "r", encoding="utf-8") as f:
        vcfg = json.load(f)
else:
    vcfg = {
        "schemaVersion": 1,
        "kitVersion": kit_version,
        "profile": "dev",
        "wikiFolders": ["decisions", "playbooks", "preferences"],
        "startupMode": "banner",
        "language": "en",
        "noteTone": "concise",
        "codeGitGuard": True,
        "obsidianDesktopMode": "readonly",
    }
    with open(vcfg_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(vcfg, f, indent=2, ensure_ascii=False)
        f.write("\n")

lang = "th" if vcfg.get("language") == "th" else "en"
profile = str(vcfg.get("profile") or "dev")
startup_mode = str(vcfg.get("startupMode") or "banner")
note_tone = str(vcfg.get("noteTone") or "concise")
code_git_guard = bool(vcfg.get("codeGitGuard", profile == "dev"))
obsidian_mode = str(vcfg.get("obsidianDesktopMode") or "readonly")
wiki_folders = [str(w).strip() for w in (vcfg.get("wikiFolders") or []) if str(w).strip()]
if not wiki_folders:
    wiki_folders = ["preferences"]
if "preferences" not in wiki_folders:
    wiki_folders.append("preferences")

for rel in ["active", "active/projects", "wiki", "raw", "_local", "_custom", "_custom/skills"]:
    os.makedirs(os.path.join(vault_path, rel), exist_ok=True)

for wf in wiki_folders:
    wdir = os.path.join(vault_path, "wiki", wf)
    os.makedirs(wdir, exist_ok=True)
    gk = os.path.join(wdir, ".gitkeep")
    if not os.listdir(wdir) and not os.path.exists(gk):
        with open(gk, "w", encoding="utf-8", newline="\n") as f:
            f.write("")

raw_dir = os.path.join(vault_path, "raw")
raw_gk = os.path.join(raw_dir, ".gitkeep")
if not os.listdir(raw_dir) and not os.path.exists(raw_gk):
    with open(raw_gk, "w", encoding="utf-8", newline="\n") as f:
        f.write("")

common_dir = os.path.join(engine_path, "templates", "common")
for fname in [".gitattributes", ".gitignore", "CLAUDE.md"]:
    shutil.copyfile(os.path.join(common_dir, fname), os.path.join(vault_path, fname))

tmpl_dir = os.path.join(engine_path, "templates", lang)
starter_dir = os.path.join(tmpl_dir, "starter")
wiki_list_text = ", ".join(f"`wiki/{wf}/`" for wf in wiki_folders)

if lang == "th":
    if note_tone == "detailed":
        note_tone_rule = "เขียนรายละเอียดภาษาไทยครบถ้วน ผสมศัพท์เทคนิค/ชื่อไฟล์ภาษาอังกฤษ พร้อมบริบทและเหตุผลในแต่ละข้อ"
    else:
        note_tone_rule = "เขียนภาษาไทยกระชับเป็นข้อๆ ทับศัพท์เทคนิค/ชื่อไฟล์เป็นอังกฤษ เพื่อให้อ่านบนจอมือถือเข้าใจไว"
    if code_git_guard:
        code_guard_section = (
            "## 3.1 Code Repo Sync Guard (เปิดใช้งาน)\n"
            "- ตอน `handoff`: หากเปิดโฟลเดอร์โค้ด Git อยู่ ให้จด Branch + Commit HEAD + ไฟล์สำคัญลงใน `current-focus.md` และเตือนถ้ายังไม่ได้ `git push`\n"
            "- ตอน `resume`: เทียบ Branch/HEAD ของโฟลเดอร์โค้ดปัจจุบันกับที่จดไว้ ถ้าไม่ตรงให้เตือน `git pull` ก่อนเริ่มแก้โค้ด"
        )
    else:
        code_guard_section = (
            "## 3.1 Code Repo Sync Guard (ปิดไว้สำหรับงานทั่วไป)\n"
            "- โฟกัสที่สรุปงาน การตัดสินใจ และ Action Items โดยไม่ต้องเช็ก Git ของโฟลเดอร์โค้ด"
        )
    if obsidian_mode == "active-writer":
        obsidian_note = "**active-writer:** ผู้ใช้อาจพิมพ์แก้โน้ตใน Obsidian Desktop เองด้วย (คู่กับ Obsidian Git) สคริปต์ `git pull --rebase --autostash` จะช่วยรวมการแก้ไขให้ไม่ชนกัน"
    else:
        obsidian_note = "**readonly:** Obsidian Desktop ใช้เปิดอ่านอย่างเดียว ให้ AI Agent เป็นตัวซิงค์ Git บนคอมพิวเตอร์แต่เพียงผู้เดียว (ไม่แย่ง Lock .git)"
else:
    if note_tone == "detailed":
        note_tone_rule = "Write thorough, well-structured notes capturing full context, reasoning, and technical details."
    else:
        note_tone_rule = "Write concise, scannable bullet points optimized for fast reading on mobile screens."
    if code_git_guard:
        code_guard_section = (
            "## 3.1 Code Repo Sync Guard (Enabled)\n"
            "- On `handoff`: If working inside a code Git repo, record Branch, `HEAD` commit, and touched files in `current-focus.md` and warn if uncommitted/unpushed code remains.\n"
            "- On `resume`: Compare the active code repo's Branch/HEAD against the handoff note and warn if `git pull` is needed before editing."
        )
    else:
        code_guard_section = (
            "## 3.1 Code Repo Sync Guard (Disabled for General Profile)\n"
            "- Focus on work summaries, decisions, and action items without checking code Git repositories."
        )
    if obsidian_mode == "active-writer":
        obsidian_note = "**active-writer:** User also edits directly in Obsidian Desktop (with Obsidian Git); `git pull --rebase --autostash` keeps edits compatible."
    else:
        obsidian_note = "**readonly:** Obsidian Desktop is used for reading; AI agents own all Git sync operations on desktop to avoid lock contention."

with open(os.path.join(tmpl_dir, "AGENTS.md.tmpl"), "r", encoding="utf-8") as f:
    agents_tmpl = f.read()

agents_out = (
    agents_tmpl.replace("{{KIT_VERSION}}", kit_version)
    .replace("{{PROFILE}}", profile)
    .replace("{{STARTUP_MODE}}", startup_mode)
    .replace("{{WIKI_FOLDERS_LIST}}", wiki_list_text)
    .replace("{{NOTE_TONE_RULE}}", note_tone_rule)
    .replace("{{CODE_GIT_GUARD_SECTION}}", code_guard_section)
    .replace("{{OBSIDIAN_MODE_NOTE}}", obsidian_note)
)

with open(os.path.join(vault_path, "AGENTS.md"), "w", encoding="utf-8", newline="\n") as f:
    f.write(agents_out)

starter_once = [
    "00-Dashboard.md",
    "00-Inbox.md",
    "index.md",
    "log.md",
    "_local/README.md",
    "_custom/skills/README.md",
    "active/current-focus.md",
    "wiki/preferences/my-style.md",
]
for rel in starter_once:
    src = os.path.join(starter_dir, rel)
    dst = os.path.join(vault_path, rel)
    if not os.path.exists(dst) and os.path.exists(src):
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copyfile(src, dst)

tmpl_dst = os.path.join(vault_path, "active/projects/_template.md")
os.makedirs(os.path.dirname(tmpl_dst), exist_ok=True)
shutil.copyfile(os.path.join(starter_dir, "active/projects/_template.md"), tmpl_dst)

pb_target = "wiki/playbooks" if "playbooks" in wiki_folders else "wiki"
os.makedirs(os.path.join(vault_path, pb_target), exist_ok=True)
for pb in ["multi-os-setup.md", "obsidian-mobile-setup.md"]:
    shutil.copyfile(os.path.join(starter_dir, "wiki/playbooks", pb), os.path.join(vault_path, pb_target, pb))

print(f"Rendered Vault at: {vault_path} (lang={lang}, profile={profile})")
PYEOF
