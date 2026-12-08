#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ENGINE_PATH=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
BUMP="none"
MESSAGE=""
DO_PUSH="0"
CHECK_ONLY="0"

while [ $# -gt 0 ]; do
  case "$1" in
    --bump) BUMP="$2"; shift 2 ;;
    --message) MESSAGE="$2"; shift 2 ;;
    --push) DO_PUSH="1"; shift ;;
    --check-only) CHECK_ONLY="1"; shift ;;
    --engine-path) ENGINE_PATH="$2"; shift 2 ;;
    *) shift ;;
  esac
done

USER_HOME="${SECOND_BRAIN_HOME:-$HOME}"
PY_BIN=""
if python3 -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python3"
elif python -c "import sys; raise SystemExit(0 if sys.version_info[0] >= 3 else 1)" >/dev/null 2>&1; then
  PY_BIN="python"
else
  echo "python3 is required for publish-kit.sh" >&2
  exit 1
fi

"$PY_BIN" - "$ENGINE_PATH" "$USER_HOME" "$BUMP" "$MESSAGE" "$DO_PUSH" "$CHECK_ONLY" <<'PYEOF'
import json
import os
import re
import subprocess
import sys

engine_path = os.path.abspath(sys.argv[1])
user_home = os.path.abspath(sys.argv[2])
bump = sys.argv[3]
message = sys.argv[4]
do_push = sys.argv[5] == "1"
check_only = sys.argv[6] == "1"

leak_terms = []
for cand in [os.environ.get("USER", ""), os.uname().nodename.split(".")[0]]:
    if cand and len(cand) >= 3:
        leak_terms.append(cand)

gcfg_path = os.path.join(user_home, ".second-brain", "config.json")
if os.path.isfile(gcfg_path):
    try:
        with open(gcfg_path, "r", encoding="utf-8") as f:
            gcfg = json.load(f)
        mn = str(gcfg.get("machineName") or "")
        if len(mn) >= 3:
            leak_terms.append(mn)
        vp = os.path.expanduser(str(gcfg.get("vaultPath") or ""))
        if vp:
            leak_terms.append(vp)
            proj_dir = os.path.join(vp, "active", "projects")
            if os.path.isdir(proj_dir):
                for fn in os.listdir(proj_dir):
                    if fn.endswith(".md") and fn != "_template.md":
                        stem = fn[:-3]
                        if len(stem) >= 3 and stem not in ("second-brain", "second-brain-kit"):
                            leak_terms.append(stem)
    except Exception:
        pass

leak_terms = sorted(set(leak_terms))

origin_res = subprocess.run(["git", "-C", engine_path, "remote", "get-url", "origin"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
origin_url = origin_res.stdout.strip() if origin_res.returncode == 0 else ""

m = re.search(r"github\.com[:/]([^/]+)/([^/.]+?)(?:\.git)?$", origin_url)
if not check_only and m:
    owner, repo = m.group(1), m.group(2)
    for rel in [
        "README.md",
        "README.th.md",
        "INSTALL_FOR_AGENTS.md",
        "LICENSE",
        "adapters/antigravity/plugin.json",
        "templates/th/starter/wiki/playbooks/multi-os-setup.md",
        "templates/en/starter/wiki/playbooks/multi-os-setup.md",
    ]:
        fp = os.path.join(engine_path, rel)
        if os.path.isfile(fp):
            with open(fp, "r", encoding="utf-8") as f:
                txt = f.read()
            upd = txt.replace("<your-username>/second-brain-kit", f"{owner}/{repo}").replace("<your-username>", owner)
            if upd != txt:
                with open(fp, "w", encoding="utf-8", newline="\n") as f:
                    f.write(upd)
                print(f"Rewrote GitHub owner placeholder in {rel} -> {owner}")

secret_patterns = [
    r"sk-[A-Za-z0-9_-]{20,}",
    r"sk-ant-[A-Za-z0-9_-]{20,}",
    r"github_pat_[A-Za-z0-9_]{20,}",
    r"ghp_[A-Za-z0-9]{20,}",
    r"AIza[0-9A-Za-z_-]{30,}",
    r"AKIA[0-9A-Z]{16}",
    r"-----BEGIN [A-Z ]*PRIVATE KEY-----",
]

violations = []
for root, dirs, files in os.walk(engine_path):
    dirs[:] = [d for d in dirs if d != ".git" and not d.startswith("_test")]
    for fn in files:
        if fn in ("publish-kit.ps1", "publish-kit.sh"):
            continue
        fp = os.path.join(root, fn)
        try:
            with open(fp, "r", encoding="utf-8") as f:
                content = f.read()
        except Exception:
            continue
        for sp in secret_patterns:
            if re.search(sp, content):
                violations.append(f"SECRET ({sp}) in {fp}")
        for lt in leak_terms:
            if lt in content:
                violations.append(f"PERSONAL LEAK ({lt}) in {fp}")

if violations:
    sys.stderr.write("BLOCKED: Sanitization check failed!\n" + "\n".join(violations) + "\n")
    sys.exit(2)

print("Sanitization check passed: 0 secrets and 0 personal leaks found.")
if check_only:
    sys.exit(0)

ver_path = os.path.join(engine_path, "VERSION")
with open(ver_path, "r", encoding="utf-8") as f:
    cur_ver = f.read().strip()

if bump in ("patch", "minor", "major"):
    maj, min_, pat = [int(x) for x in cur_ver.split(".")]
    if bump == "major":
        maj, min_, pat = maj + 1, 0, 0
    elif bump == "minor":
        min_, pat = min_ + 1, 0
    else:
        pat += 1
    cur_ver = f"{maj}.{min_}.{pat}"
    with open(ver_path, "w", encoding="utf-8", newline="\n") as f:
        f.write(cur_ver + "\n")
    plug_path = os.path.join(engine_path, "adapters/antigravity/plugin.json")
    if os.path.isfile(plug_path):
        with open(plug_path, "r", encoding="utf-8") as f:
            pobj = json.load(f)
        pobj["version"] = cur_ver
        with open(plug_path, "w", encoding="utf-8", newline="\n") as f:
            json.dump(pobj, f, indent=2, ensure_ascii=False)
            f.write("\n")
    print(f"Bumped VERSION to {cur_ver}")

for cfg_k, cfg_v in [("user.name", "Second Brain Maintainer"), ("user.email", "maintainer@users.noreply.github.com")]:
    r = subprocess.run(["git", "-C", engine_path, "config", cfg_k], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    if not r.stdout.strip():
        subprocess.run(["git", "-C", engine_path, "config", cfg_k, cfg_v], check=True)

subprocess.run(["git", "-C", engine_path, "add", "-A"], check=True)
for root, _, files in os.walk(engine_path):
    if "/.git" in root:
        continue
    for fn in files:
        if fn.endswith(".sh"):
            rel_sh = os.path.relpath(os.path.join(root, fn), engine_path).replace(os.sep, "/")
            subprocess.run(["git", "-C", engine_path, "update-index", "--chmod=+x", rel_sh], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

staged = subprocess.run(["git", "-C", engine_path, "diff", "--cached", "--name-only"], stdout=subprocess.PIPE, text=True).stdout.strip()
if staged:
    c_msg = message or f"release: v{cur_ver}"
    subprocess.run(["git", "-C", engine_path, "commit", "-m", c_msg], check=True)

if do_push and origin_url:
    subprocess.run(["git", "-C", engine_path, "push", "-u", "origin", "HEAD"], check=True)
    print(f"Pushed second-brain-kit v{cur_ver} to origin.")
elif do_push:
    sys.stderr.write(f"WARNING: No git remote 'origin' configured yet on {engine_path}. Commit saved locally.\n")
PYEOF
