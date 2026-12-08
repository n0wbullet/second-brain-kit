#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ENGINE_PATH="$SCRIPT_DIR"
USER_HOME="${SECOND_BRAIN_HOME:-$HOME}"
LOCAL_ONLY="0"
QUIET="0"

while [ $# -gt 0 ]; do
  case "$1" in
    --local-only) LOCAL_ONLY="1"; shift ;;
    --quiet) QUIET="1"; shift ;;
    *) shift ;;
  esac
done

CFG_PATH="$USER_HOME/.second-brain/config.json"
if [ ! -f "$CFG_PATH" ]; then
  echo "Missing config at $CFG_PATH. Run install.sh first." >&2
  exit 1
fi

if [ "$LOCAL_ONLY" = "0" ] && [ -d "$ENGINE_PATH/.git" ]; then
  ORIGIN_URL=$(git -C "$ENGINE_PATH" remote get-url origin 2>/dev/null || true)
  if [ -n "$ORIGIN_URL" ]; then
    GIT_TERMINAL_PROMPT=0 git -C "$ENGINE_PATH" pull --rebase --autostash
  fi
fi

KIT_VERSION="0.1.0"
if [ -f "$ENGINE_PATH/VERSION" ]; then
  KIT_VERSION=$(tr -d '[:space:]' < "$ENGINE_PATH/VERSION")
fi

PY_BIN=""
if python3 -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python3"
elif python -c "import sys; raise SystemExit(0 if sys.version_info[0] >= 3 else 1)" >/dev/null 2>&1; then
  PY_BIN="python"
else
  echo "python3 is required for update.sh." >&2
  exit 1
fi

VAULT_PATH=$("$PY_BIN" - "$CFG_PATH" "$USER_HOME" "$KIT_VERSION" <<'PYEOF'
import json, os, sys
from datetime import datetime, timezone

cfg_path, user_home, kit_ver = sys.argv[1], sys.argv[2], sys.argv[3]
with open(cfg_path, "r", encoding="utf-8") as f:
    gcfg = json.load(f)
gcfg["version"] = kit_ver
with open(cfg_path, "w", encoding="utf-8", newline="\n") as f:
    json.dump(gcfg, f, indent=2, ensure_ascii=False)
    f.write("\n")

vp = os.path.expanduser(str(gcfg["vaultPath"]))
vcfg_path = os.path.join(vp, ".second-brain.json")
if os.path.isfile(vcfg_path):
    with open(vcfg_path, "r", encoding="utf-8") as f:
        vcfg = json.load(f)
    vcfg["kitVersion"] = kit_ver
    with open(vcfg_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(vcfg, f, indent=2, ensure_ascii=False)
        f.write("\n")

chk_path = os.path.join(user_home, ".second-brain", "last-kit-check.json")
with open(chk_path, "w", encoding="utf-8", newline="\n") as f:
    json.dump({"checkedAt": datetime.now(timezone.utc).isoformat(), "kitUpdateAvailable": False}, f)
print(vp)
PYEOF
)

if [ -d "$VAULT_PATH" ]; then
  sh "$ENGINE_PATH/scripts/render-vault.sh" --vault-path "$VAULT_PATH" --engine-path "$ENGINE_PATH" >/dev/null
fi
sh "$ENGINE_PATH/scripts/sync-agents.sh" --engine-path "$ENGINE_PATH" >/dev/null

if [ "$QUIET" = "0" ]; then
  echo "Updated second-brain-kit to v$KIT_VERSION (Vault customizations & user notes preserved)."
fi
