#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ENGINE_PATH="$SCRIPT_DIR"
USER_HOME="${SECOND_BRAIN_HOME:-$HOME}"

VAULT_PATH=""
MACHINE_NAME=""
AGENTS=""
PROFILE=""
WIKI_FOLDERS=""
STARTUP_MODE=""
LANGUAGE=""
NOTE_TONE=""
OBSIDIAN_MODE=""
AUTO_UPDATE="0"
MAINTAINER="0"
RECONFIGURE="0"
YES="0"

while [ $# -gt 0 ]; do
  case "$1" in
    --vault-path) VAULT_PATH="$2"; shift 2 ;;
    --machine-name) MACHINE_NAME="$2"; shift 2 ;;
    --agents) AGENTS="$2"; shift 2 ;;
    --profile) PROFILE="$2"; shift 2 ;;
    --wiki-folders) WIKI_FOLDERS="$2"; shift 2 ;;
    --startup-mode) STARTUP_MODE="$2"; shift 2 ;;
    --language) LANGUAGE="$2"; shift 2 ;;
    --note-tone) NOTE_TONE="$2"; shift 2 ;;
    --obsidian-mode) OBSIDIAN_MODE="$2"; shift 2 ;;
    --auto-update) AUTO_UPDATE="1"; shift ;;
    --maintainer) MAINTAINER="1"; shift ;;
    --reconfigure) RECONFIGURE="1"; shift ;;
    --yes|-y) YES="1"; shift ;;
    *) shift ;;
  esac
done

if ! command -v git >/dev/null 2>&1; then
  echo "git is not installed. Please install git first." >&2
  exit 1
fi
PY_BIN=""
if python3 -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python3"
elif python -c "import sys; raise SystemExit(0 if sys.version_info[0] >= 3 else 1)" >/dev/null 2>&1; then
  PY_BIN="python"
else
  echo "python3 is required for install.sh." >&2
  exit 1
fi

prompt_default() {
  p_msg="$1"
  p_def="$2"
  printf '%s [%s]: ' "$p_msg" "$p_def" >&2
  read -r p_ans || true
  if [ -z "$p_ans" ]; then
    printf '%s' "$p_def"
  else
    printf '%s' "$p_ans"
  fi
}

KIT_VERSION="0.1.0"
if [ -f "$ENGINE_PATH/VERSION" ]; then
  KIT_VERSION=$(tr -d '[:space:]' < "$ENGINE_PATH/VERSION")
fi

OS_NAME=$(uname -s | tr '[:upper:]' '[:lower:]')
if [ "$OS_NAME" = "darwin" ]; then OS_NAME="macos"; fi

echo "=== Second Brain Kit v$KIT_VERSION Setup ($OS_NAME) ==="

DEFAULT_VAULT="$USER_HOME/second-brain"
if [ -z "$VAULT_PATH" ]; then
  if [ "$YES" = "1" ]; then
    VAULT_PATH="$DEFAULT_VAULT"
  else
    VAULT_PATH=$(prompt_default "Step 1/6 - Vault Path" "$DEFAULT_VAULT")
  fi
fi
VAULT_PATH=$("$PY_BIN" -c 'import os,sys; print(os.path.abspath(os.path.expanduser(sys.argv[1])))' "$VAULT_PATH")

DEFAULT_MACHINE=$(hostname -s 2>/dev/null || hostname)
if [ -z "$MACHINE_NAME" ]; then
  if [ "$YES" = "1" ]; then
    MACHINE_NAME="$DEFAULT_MACHINE"
  else
    MACHINE_NAME=$(prompt_default "Step 1/6 - Machine Name" "$DEFAULT_MACHINE")
  fi
fi

INHERITED="0"
if [ -f "$VAULT_PATH/.second-brain.json" ] && [ "$RECONFIGURE" = "0" ]; then
  INHERITED="1"
  echo "Detected existing .second-brain.json in Vault -> inheriting settings automatically (use --reconfigure to override)."
fi

DETECTED=""
[ -d "$USER_HOME/.gemini/config" ] && DETECTED="${DETECTED:+$DETECTED,}antigravity"
[ -d "$USER_HOME/.claude" ] && DETECTED="${DETECTED:+$DETECTED,}claude"
[ -d "$USER_HOME/.codex" ] && DETECTED="${DETECTED:+$DETECTED,}codex"
[ -z "$DETECTED" ] && DETECTED="antigravity"

if [ -z "$AGENTS" ]; then
  if [ "$YES" = "1" ]; then
    AGENTS="$DETECTED"
  else
    AGENTS=$(prompt_default "Step 2/6 - AI Agents (comma-separated: antigravity,claude,codex)" "$DETECTED")
  fi
fi

if [ "$INHERITED" = "1" ]; then
  if [ -z "$PROFILE" ]; then PROFILE=$("$PY_BIN" -c 'import json,sys; print(json.load(open(sys.argv[1])).get("profile","dev"))' "$VAULT_PATH/.second-brain.json"); fi
  if [ -z "$WIKI_FOLDERS" ]; then WIKI_FOLDERS=$("$PY_BIN" -c 'import json,sys; print(",".join(json.load(open(sys.argv[1])).get("wikiFolders",["decisions","playbooks","preferences"])))' "$VAULT_PATH/.second-brain.json"); fi
  if [ -z "$STARTUP_MODE" ]; then STARTUP_MODE=$("$PY_BIN" -c 'import json,sys; print(json.load(open(sys.argv[1])).get("startupMode","banner"))' "$VAULT_PATH/.second-brain.json"); fi
  if [ -z "$LANGUAGE" ]; then LANGUAGE=$("$PY_BIN" -c 'import json,sys; print(json.load(open(sys.argv[1])).get("language","en"))' "$VAULT_PATH/.second-brain.json"); fi
  if [ -z "$NOTE_TONE" ]; then NOTE_TONE=$("$PY_BIN" -c 'import json,sys; print(json.load(open(sys.argv[1])).get("noteTone","concise"))' "$VAULT_PATH/.second-brain.json"); fi
  if [ -z "$OBSIDIAN_MODE" ]; then OBSIDIAN_MODE=$("$PY_BIN" -c 'import json,sys; print(json.load(open(sys.argv[1])).get("obsidianDesktopMode","readonly"))' "$VAULT_PATH/.second-brain.json"); fi
  CODE_GIT_GUARD=$("$PY_BIN" -c 'import json,sys; d=json.load(open(sys.argv[1])); print("1" if d.get("codeGitGuard", d.get("profile")=="dev") else "0")' "$VAULT_PATH/.second-brain.json")
else
  if [ -z "$PROFILE" ]; then
    if [ "$YES" = "1" ]; then PROFILE="dev"; else PROFILE=$(prompt_default "Step 3/6 - Profile (dev / general / minimal / custom)" "dev"); fi
  fi
  case "$PROFILE" in
    dev) DEF_WIKI="decisions,playbooks,preferences"; CODE_GIT_GUARD="1" ;;
    general) DEF_WIKI="notes,playbooks,preferences"; CODE_GIT_GUARD="0" ;;
    minimal) DEF_WIKI="preferences"; CODE_GIT_GUARD="0" ;;
    *) PROFILE="custom"; DEF_WIKI="decisions,playbooks,preferences"; CODE_GIT_GUARD="1" ;;
  esac
  if [ -z "$WIKI_FOLDERS" ]; then
    if [ "$YES" = "1" ] || [ "$PROFILE" != "custom" ]; then
      WIKI_FOLDERS="$DEF_WIKI"
    else
      WIKI_FOLDERS=$(prompt_default "Step 3b/6 - Custom wiki/ subfolders (comma-separated)" "$DEF_WIKI")
    fi
  fi
  if [ -z "$STARTUP_MODE" ]; then
    if [ "$YES" = "1" ]; then STARTUP_MODE="banner"; else STARTUP_MODE=$(prompt_default "Step 4/6 - Startup Mode (banner / inject / manual)" "banner"); fi
  fi
  if [ -z "$LANGUAGE" ]; then
    if [ "$YES" = "1" ]; then LANGUAGE="en"; else LANGUAGE=$(prompt_default "Step 5a/6 - Primary Language (en / th)" "en"); fi
  fi
  if [ -z "$NOTE_TONE" ]; then
    if [ "$YES" = "1" ]; then NOTE_TONE="concise"; else NOTE_TONE=$(prompt_default "Step 5b/6 - Note Tone (concise / detailed)" "concise"); fi
  fi
  if [ -z "$OBSIDIAN_MODE" ]; then
    if [ "$YES" = "1" ]; then OBSIDIAN_MODE="readonly"; else OBSIDIAN_MODE=$(prompt_default "Step 6/6 - Obsidian Desktop Mode (readonly / active-writer)" "readonly"); fi
  fi
fi

mkdir -p "$VAULT_PATH" "$USER_HOME/.second-brain"
if [ ! -d "$VAULT_PATH/.git" ]; then
  git -C "$VAULT_PATH" init -b main
fi
git -C "$VAULT_PATH" config core.fileMode false
git -C "$VAULT_PATH" config core.quotepath false

"$PY_BIN" - "$VAULT_PATH" "$ENGINE_PATH" "$USER_HOME" "$KIT_VERSION" "$MACHINE_NAME" "$OS_NAME" "$AGENTS" "$PROFILE" "$WIKI_FOLDERS" "$STARTUP_MODE" "$LANGUAGE" "$NOTE_TONE" "$CODE_GIT_GUARD" "$OBSIDIAN_MODE" "$AUTO_UPDATE" "$MAINTAINER" <<'PYEOF'
import json
import os
import sys

(
    vault_path, engine_path, user_home, kit_ver, machine, os_name,
    agents_str, profile, wiki_str, startup, lang, tone, code_guard, obs_mode,
    auto_upd, maint
) = sys.argv[1:]

wiki_list = []
for w in wiki_str.split(","):
    cw = w.strip()
    if cw and cw not in wiki_list:
        wiki_list.append(cw)
if not wiki_list:
    wiki_list = ["preferences"]
if "preferences" not in wiki_list:
    wiki_list.append("preferences")

agent_list = []
for a in agents_str.split(","):
    ca = a.strip().lower()
    if ca in ("antigravity", "claude", "codex") and ca not in agent_list:
        agent_list.append(ca)
if not agent_list:
    agent_list = ["antigravity"]

vcfg = {
    "schemaVersion": 1,
    "kitVersion": kit_ver,
    "profile": profile,
    "wikiFolders": wiki_list,
    "startupMode": startup,
    "language": lang if lang in ("en", "th") else "en",
    "noteTone": tone if tone in ("concise", "detailed") else "concise",
    "codeGitGuard": code_guard == "1",
    "obsidianDesktopMode": obs_mode if obs_mode in ("readonly", "active-writer") else "readonly",
}
with open(os.path.join(vault_path, ".second-brain.json"), "w", encoding="utf-8", newline="\n") as f:
    json.dump(vcfg, f, indent=2, ensure_ascii=False)
    f.write("\n")

gcfg = {
    "schemaVersion": 1,
    "version": kit_ver,
    "enginePath": engine_path,
    "vaultPath": vault_path,
    "machineName": machine,
    "os": os_name,
    "agents": agent_list,
    "autoUpdateEngine": auto_upd == "1",
    "maintainerMode": maint == "1",
}
with open(os.path.join(user_home, ".second-brain", "config.json"), "w", encoding="utf-8", newline="\n") as f:
    json.dump(gcfg, f, indent=2, ensure_ascii=False)
    f.write("\n")
PYEOF

sh "$ENGINE_PATH/scripts/render-vault.sh" --vault-path "$VAULT_PATH" --engine-path "$ENGINE_PATH"
sh "$ENGINE_PATH/scripts/sync-agents.sh" --engine-path "$ENGINE_PATH"

if ! git -C "$VAULT_PATH" rev-parse --verify HEAD >/dev/null 2>&1; then
  if [ -z "$(git -C "$VAULT_PATH" config user.name || true)" ]; then
    git -C "$VAULT_PATH" config user.name "$MACHINE_NAME"
  fi
  if [ -z "$(git -C "$VAULT_PATH" config user.email || true)" ]; then
    git -C "$VAULT_PATH" config user.email "$MACHINE_NAME@users.noreply.github.com"
  fi
  git -C "$VAULT_PATH" add -A
  git -C "$VAULT_PATH" commit -m "feat: initialize second-brain vault (v$KIT_VERSION)"
fi

echo ""
echo "Setup complete!"
echo "  Engine : $ENGINE_PATH"
echo "  Vault  : $VAULT_PATH"
echo "  Machine: $MACHINE_NAME | Agents: $AGENTS | Lang: $LANGUAGE | Profile: $PROFILE"
case ",$AGENTS," in
  *,codex,*) echo "  NOTE (Codex CLI): Run /hooks inside Codex CLI once to trust the SessionStart hook." ;;
esac
