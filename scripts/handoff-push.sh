#!/usr/bin/env sh
set -eu

SUMMARY="chore(brain): handoff update"
AGENT="antigravity"
VAULT_PATH=""

while [ $# -gt 0 ]; do
  case "$1" in
    --summary) SUMMARY="$2"; shift 2 ;;
    --agent) AGENT="$2"; shift 2 ;;
    --vault-path) VAULT_PATH="$2"; shift 2 ;;
    *) shift ;;
  esac
done

USER_HOME="${SECOND_BRAIN_HOME:-$HOME}"
MACHINE_NAME=$(hostname -s 2>/dev/null || hostname)

if [ -z "$VAULT_PATH" ]; then
  CFG_PATH="$USER_HOME/.second-brain/config.json"
  if [ ! -f "$CFG_PATH" ]; then
    echo "Missing config at $CFG_PATH" >&2
    exit 1
  fi
  PY_BIN=""
  if python3 -c "import sys" >/dev/null 2>&1; then
    PY_BIN="python3"
  elif python -c "import sys; raise SystemExit(0 if sys.version_info[0] >= 3 else 1)" >/dev/null 2>&1; then
    PY_BIN="python"
  fi
  if [ -n "$PY_BIN" ]; then
    VAULT_PATH=$("$PY_BIN" -c 'import json,os,sys; d=json.load(open(sys.argv[1])); print(os.path.expanduser(d["vaultPath"]))' "$CFG_PATH")
    MACHINE_NAME=$("$PY_BIN" -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("machineName") or "")' "$CFG_PATH")
  else
    echo "python3 is required or pass --vault-path explicitly." >&2
    exit 1
  fi
fi

if [ ! -d "$VAULT_PATH/.git" ]; then
  echo "Vault at $VAULT_PATH is not a Git repository." >&2
  exit 1
fi

if [ -z "$(git -C "$VAULT_PATH" config user.name || true)" ]; then
  git -C "$VAULT_PATH" config user.name "$MACHINE_NAME"
fi
if [ -z "$(git -C "$VAULT_PATH" config user.email || true)" ]; then
  git -C "$VAULT_PATH" config user.email "$MACHINE_NAME@users.noreply.github.com"
fi

git -C "$VAULT_PATH" add -A
STAGED=$(git -C "$VAULT_PATH" diff --cached --name-only)
if [ -z "$STAGED" ]; then
  echo "No changes to commit in $VAULT_PATH."
  exit 0
fi

SECRET_HIT=$(git -C "$VAULT_PATH" diff --cached --unified=0 | grep -E '^\+[^+]' | grep -E '(sk-[A-Za-z0-9_-]{20,}|sk-ant-[A-Za-z0-9_-]{20,}|github_pat_[A-Za-z0-9_]{20,}|ghp_[A-Za-z0-9]{20,}|gho_[A-Za-z0-9]{20,}|AIza[0-9A-Za-z_-]{30,}|xox[baprs]-[0-9A-Za-z-]{10,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----)' || true)

if [ -n "$SECRET_HIT" ]; then
  git -C "$VAULT_PATH" reset HEAD --quiet
  echo "BLOCKED: Potential secret detected in Vault changes! Unstaged all changes." >&2
  exit 2
fi

git -C "$VAULT_PATH" commit -m "handoff($MACHINE_NAME/$AGENT): $SUMMARY"

ORIGIN_URL=$(git -C "$VAULT_PATH" remote get-url origin 2>/dev/null || true)
if [ -n "$ORIGIN_URL" ]; then
  if git -C "$VAULT_PATH" ls-remote --heads origin main 2>/dev/null | grep -q "refs/heads/main"; then
    git -C "$VAULT_PATH" pull --rebase --autostash origin main
  fi
  git -C "$VAULT_PATH" push -u origin HEAD
  echo "Vault committed and pushed cleanly to origin."
else
  echo "Vault committed locally (no git remote 'origin' configured yet)."
fi
