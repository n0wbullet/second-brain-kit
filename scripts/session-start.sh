#!/usr/bin/env sh
set -eu

AGENT="antigravity"
while [ $# -gt 0 ]; do
  case "$1" in
    --agent) AGENT="$2"; shift 2 ;;
    *) shift ;;
  esac
done

USER_HOME="${SECOND_BRAIN_HOME:-$HOME}"
CONFIG_PATH="$USER_HOME/.second-brain/config.json"

PY_BIN=""
if python3 -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python3"
elif python -c "import sys; raise SystemExit(0 if sys.version_info[0] >= 3 else 1)" >/dev/null 2>&1; then
  PY_BIN="python"
fi

if [ -z "$PY_BIN" ]; then
  if [ "$AGENT" = "antigravity" ]; then
    printf '{"injectSteps":[]}'
  else
    printf '{"systemMessage":"","hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":""}}'
  fi
  exit 0
fi

"$PY_BIN" - "$AGENT" "$USER_HOME" "$CONFIG_PATH" <<'PYEOF'
import json
import os
import re
import subprocess
import sys
from datetime import datetime, timezone

agent = sys.argv[1]
user_home = sys.argv[2]
config_path = sys.argv[3]

def emit(banner, model_ctx):
    if agent == "antigravity":
        payload = {
            "injectSteps": [
                {
                    "systemMessage": {
                        "systemMessage": model_ctx,
                        "metadata": {"user_markdown": banner},
                    }
                }
            ]
        }
    else:
        payload = {
            "systemMessage": banner,
            "hookSpecificOutput": {
                "hookEventName": "SessionStart",
                "additionalContext": model_ctx,
            },
        }
    sys.stdout.write(json.dumps(payload, ensure_ascii=False))

def run_git(args, timeout=8):
    env = os.environ.copy()
    env["GIT_TERMINAL_PROMPT"] = "0"
    try:
        res = subprocess.run(
            ["git"] + args,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            timeout=timeout,
            env=env,
        )
        return res.returncode == 0, res.stdout.strip()
    except Exception:
        return False, ""

if not os.path.isfile(config_path):
    emit("", "")
    sys.exit(0)

with open(config_path, "r", encoding="utf-8") as f:
    cfg = json.load(f)

vault_path = os.path.expanduser(str(cfg.get("vaultPath") or ""))
engine_path = os.path.expanduser(str(cfg.get("enginePath") or ""))
machine_name = str(cfg.get("machineName") or os.uname().nodename)
auto_update = bool(cfg.get("autoUpdateEngine", False))

if not vault_path or not os.path.isdir(vault_path):
    emit(f"> \u26a0 **Second Brain Offline** (`{machine_name}`): Vault path `{vault_path}` not found", "")
    sys.exit(0)

vcfg_path = os.path.join(vault_path, ".second-brain.json")
startup_mode = "banner"
lang = "en"
if os.path.isfile(vcfg_path):
    with open(vcfg_path, "r", encoding="utf-8") as f:
        vcfg = json.load(f)
        startup_mode = str(vcfg.get("startupMode") or "banner")
        lang = str(vcfg.get("language") or "en")

if startup_mode == "manual":
    if agent == "antigravity":
        sys.stdout.write("{}")
    else:
        emit("", "")
    sys.exit(0)

if os.path.isdir(os.path.join(vault_path, ".git")):
    ok, _ = run_git(["-C", vault_path, "remote", "get-url", "origin"], timeout=2)
    if ok:
        run_git(["-C", vault_path, "pull", "--rebase", "--autostash"], timeout=8)

check_file = os.path.join(user_home, ".second-brain", "last-kit-check.json")
should_check = True
kit_update_avail = False
if os.path.isfile(check_file):
    try:
        with open(check_file, "r", encoding="utf-8") as f:
            chk = json.load(f)
        last_ts = datetime.fromisoformat(str(chk["checkedAt"]).replace("Z", "+00:00"))
        if (datetime.now(timezone.utc) - last_ts).total_seconds() < 86400:
            should_check = False
            kit_update_avail = bool(chk.get("kitUpdateAvailable", False))
    except Exception:
        pass

if should_check and engine_path and os.path.isdir(os.path.join(engine_path, ".git")):
    ok, _ = run_git(["-C", engine_path, "remote", "get-url", "origin"], timeout=2)
    if ok:
        if auto_update:
            upd_sh = os.path.join(engine_path, "update.sh")
            if os.path.isfile(upd_sh):
                subprocess.run(["sh", upd_sh, "--quiet"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=12)
            kit_update_avail = False
        else:
            fetched, _ = run_git(["-C", engine_path, "fetch", "--quiet", "origin"], timeout=3)
            if fetched:
                ok_b, behind = run_git(["-C", engine_path, "rev-list", "--count", "HEAD..@{u}"], timeout=2)
                if ok_b and behind.isdigit() and int(behind) > 0:
                    kit_update_avail = True
    with open(check_file, "w", encoding="utf-8", newline="\n") as f:
        json.dump({"checkedAt": datetime.now(timezone.utc).isoformat(), "kitUpdateAvailable": kit_update_avail}, f)

kit_note = ""
if kit_update_avail:
    if lang == "th":
        kit_note = " | \u2b06 มีอัปเดต Kit ใหม่ (พิมพ์ `update kit`)"
    else:
        kit_note = " | \u2b06 Kit update available (say `update kit`)"

last_log = "-"
log_path = os.path.join(vault_path, "log.md")
if os.path.isfile(log_path):
    with open(log_path, "r", encoding="utf-8") as f:
        entries = [ln.strip()[2:].strip() for ln in f if re.match(r"^-\s+\d{4}-\d{2}-\d{2}", ln)]
    if entries:
        last_log = entries[-1]
        if len(last_log) > 80:
            last_log = last_log[:77] + "..."

inbox_count = 0
inbox_path = os.path.join(vault_path, "00-Inbox.md")
if os.path.isfile(inbox_path):
    with open(inbox_path, "r", encoding="utf-8") as f:
        for ln in f:
            if re.match(r"^\s*-\s*\[\s\]\s+", ln) and "(Example)" not in ln and "(ตัวอย่าง)" not in ln:
                inbox_count += 1

model_ctx = ""
if startup_mode == "inject":
    cf_path = os.path.join(vault_path, "active", "current-focus.md")
    if os.path.isfile(cf_path):
        with open(cf_path, "r", encoding="utf-8") as f:
            model_ctx = f"Second Brain Context (Vault: {vault_path} | Machine: {machine_name}):\n\n{f.read()}"

if lang == "th":
    prefix = f"> \U0001f9e0 **Second Brain Synced** (`{machine_name}`) | ล่าสุด: `{last_log}` | Inbox มือถือ: `{inbox_count}` รายการ"
    suffix = " — โหลดบริบทเข้าแชทแล้ว" if startup_mode == "inject" else " — พิมพ์ **`resume`** หรือ **`โหลดสมอง`** เพื่อดึงบริบท"
else:
    prefix = f"> \U0001f9e0 **Second Brain Synced** (`{machine_name}`) | Last: `{last_log}` | Inbox: `{inbox_count}` items"
    suffix = " - Context injected" if startup_mode == "inject" else " - Say **`resume`** to load context"

emit(prefix + kit_note + suffix, model_ctx)
PYEOF
