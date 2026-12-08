#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ENGINE_PATH=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
USER_HOME="${SECOND_BRAIN_HOME:-$HOME}"

while [ $# -gt 0 ]; do
  case "$1" in
    --engine-path) ENGINE_PATH="$2"; shift 2 ;;
    *) shift ;;
  esac
done

PY_BIN=""
if python3 -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python3"
elif python -c "import sys; raise SystemExit(0 if sys.version_info[0] >= 3 else 1)" >/dev/null 2>&1; then
  PY_BIN="python"
else
  echo "python3 is required on macOS/Linux to sync agent configurations." >&2
  exit 1
fi

"$PY_BIN" - "$ENGINE_PATH" "$USER_HOME" <<'PYEOF'
import json
import os
import shutil
import stat
import sys
from datetime import datetime, timezone

engine_path = os.path.abspath(sys.argv[1])
user_home = os.path.abspath(sys.argv[2])

gcfg_path = os.path.join(user_home, ".second-brain", "config.json")
if not os.path.isfile(gcfg_path):
    raise SystemExit(f"Missing global config at {gcfg_path}. Run install.sh first.")

with open(gcfg_path, "r", encoding="utf-8") as f:
    gcfg = json.load(f)

vault_path = os.path.expanduser(str(gcfg["vaultPath"]))
maintainer_mode = bool(gcfg.get("maintainerMode", False))
agents = [str(a).strip().lower() for a in (gcfg.get("agents") or []) if str(a).strip()]

kit_version = "0.1.0"
ver_file = os.path.join(engine_path, "VERSION")
if os.path.isfile(ver_file):
    with open(ver_file, "r", encoding="utf-8") as f:
        kit_version = f.read().strip() or "0.1.0"

vault_lang = "en"
vcfg_path = os.path.join(vault_path, ".second-brain.json")
if os.path.isfile(vcfg_path):
    with open(vcfg_path, "r", encoding="utf-8") as f:
        vault_lang = str(json.load(f).get("language") or "en")

skill_sources = {}
for group in (["core", "maintainer"] if maintainer_mode else ["core"]):
    gdir = os.path.join(engine_path, "skills", group)
    if os.path.isdir(gdir):
        for name in sorted(os.listdir(gdir)):
            full = os.path.join(gdir, name)
            if os.path.isdir(full) and os.path.isfile(os.path.join(full, "SKILL.md")):
                skill_sources[name] = full

custom_dir = os.path.join(vault_path, "_custom", "skills")
if os.path.isdir(custom_dir):
    for name in sorted(os.listdir(custom_dir)):
        full = os.path.join(custom_dir, name)
        if os.path.isdir(full) and os.path.isfile(os.path.join(full, "SKILL.md")):
            skill_sources[name] = full

manifest_path = os.path.join(user_home, ".second-brain", "managed-skills.json")
prev_managed = []
if os.path.isfile(manifest_path):
    with open(manifest_path, "r", encoding="utf-8") as f:
        prev_managed = [str(s) for s in (json.load(f).get("skills") or [])]

current_names = sorted(skill_sources.keys())

def copy_skills(target_skills_dir):
    os.makedirs(target_skills_dir, exist_ok=True)
    for old in prev_managed:
        if old not in skill_sources:
            old_p = os.path.join(target_skills_dir, old)
            if os.path.isdir(old_p):
                shutil.rmtree(old_p)
    for name in current_names:
        dst = os.path.join(target_skills_dir, name)
        if os.path.exists(dst):
            shutil.rmtree(dst)
        shutil.copytree(skill_sources[name], dst)

def copy_session_script(target_scripts_dir):
    os.makedirs(target_scripts_dir, exist_ok=True)
    src = os.path.join(engine_path, "scripts", "session-start.sh")
    dst = os.path.join(target_scripts_dir, "session-start.sh")
    shutil.copyfile(src, dst)
    st = os.stat(dst)
    os.chmod(dst, st.st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    return dst

if "antigravity" in agents:
    agy_dir = os.path.join(user_home, ".gemini", "config", "plugins", "second-brain")
    os.makedirs(os.path.join(agy_dir, "assets"), exist_ok=True)
    with open(os.path.join(engine_path, "adapters", "antigravity", "plugin.json"), "r", encoding="utf-8") as f:
        pjson = json.load(f)
    pjson["version"] = kit_version
    if vault_lang == "th":
        pjson["suggestedPrompts"] = ["โหลดสมอง", "ย้ายเครื่อง", "ปรับสไตล์สมอง"]
    else:
        pjson["suggestedPrompts"] = ["resume", "handoff", "customize brain"]
    with open(os.path.join(agy_dir, "plugin.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(pjson, f, indent=2, ensure_ascii=False)
        f.write("\n")

    logo_src = os.path.join(engine_path, "adapters", "antigravity", "assets", "logo.svg")
    if os.path.isfile(logo_src):
        shutil.copyfile(logo_src, os.path.join(agy_dir, "assets", "logo.svg"))

    copy_session_script(os.path.join(agy_dir, "scripts"))
    hooks_obj = {
        "second-brain-sync": {
            "SessionStart": [
                {
                    "type": "command",
                    "command": "sh ./scripts/session-start.sh --agent antigravity",
                    "timeout": 15,
                }
            ]
        }
    }
    with open(os.path.join(agy_dir, "hooks.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(hooks_obj, f, indent=2, ensure_ascii=False)
        f.write("\n")
    copy_skills(os.path.join(agy_dir, "skills"))

if "claude" in agents:
    claude_dir = os.path.join(user_home, ".claude")
    copy_skills(os.path.join(claude_dir, "skills"))
    hook_script = copy_session_script(os.path.join(claude_dir, "second-brain", "scripts"))
    settings_path = os.path.join(claude_dir, "settings.json")
    c_settings = {}
    if os.path.isfile(settings_path):
        with open(settings_path, "r", encoding="utf-8") as f:
            c_settings = json.load(f)
    c_settings.setdefault("hooks", {})
    existing = [e for e in (c_settings["hooks"].get("SessionStart") or []) if "second-brain" not in json.dumps(e)]
    existing.append({
        "matcher": "startup|resume",
        "hooks": [{"type": "command", "command": f'sh "{hook_script}" --agent claude'}],
    })
    c_settings["hooks"]["SessionStart"] = existing
    with open(settings_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(c_settings, f, indent=2, ensure_ascii=False)
        f.write("\n")

if "codex" in agents:
    codex_dir = os.path.join(user_home, ".codex")
    copy_skills(os.path.join(codex_dir, "skills"))
    hook_script = copy_session_script(os.path.join(codex_dir, "second-brain", "scripts"))
    hooks_path = os.path.join(codex_dir, "hooks.json")
    x_hooks = {}
    if os.path.isfile(hooks_path):
        with open(hooks_path, "r", encoding="utf-8") as f:
            x_hooks = json.load(f)
    existing = [e for e in (x_hooks.get("SessionStart") or []) if "second-brain" not in json.dumps(e)]
    existing.append({
        "matcher": "startup|resume",
        "hooks": [{"type": "command", "command": f'sh "{hook_script}" --agent codex', "onFailure": "warn"}],
    })
    x_hooks["SessionStart"] = existing
    with open(hooks_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(x_hooks, f, indent=2, ensure_ascii=False)
        f.write("\n")

os.makedirs(os.path.dirname(manifest_path), exist_ok=True)
with open(manifest_path, "w", encoding="utf-8", newline="\n") as f:
    json.dump({"updatedAt": datetime.now(timezone.utc).isoformat(), "skills": current_names}, f, indent=2)
    f.write("\n")

print(f"Synced {len(current_names)} skills ({', '.join(current_names)}) to agents: {', '.join(agents)}")
PYEOF
