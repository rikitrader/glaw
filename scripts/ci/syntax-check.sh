#!/usr/bin/env bash
# syntax-check.sh <repo-root> — EVERY tracked shell and Python source file must parse.
# Files: `git ls-files` in a git checkout (fails closed if git can't list), else every file under the
# root (fixtures, tarballs), always skipping node_modules/.git/.venv. A file is shell when it ends in
# .sh/.bash or starts with a bash/sh shebang; Python when it ends in .py or has a python shebang.
# Exclusions: scripts/ci/syntax-exclude.txt (path or glob + reason); every exclusion is printed.
# Python is compiled in memory (no __pycache__). Any failure, and finding zero files, fails the step.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"   # before cd: the script's own folder, however it was called
ROOT="${1:-.}"; cd "$ROOT" || { echo "syntax-check: cannot enter $ROOT" >&2; exit 2; }
EXCL="${SYNTAX_EXCLUDE:-$HERE/syntax-exclude.txt}"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1 && [ "$(git rev-parse --show-toplevel 2>/dev/null)" = "$(pwd -P)" ]; then
  list="$(git ls-files -z | tr '\0' '\n')" || { echo "syntax-check: git ls-files failed" >&2; exit 2; }
  mode="git ls-files"
else
  list="$(find . \( -name node_modules -o -name .git -o -name .venv \) -prune -o -type f -print | sed 's|^\./||')" || { echo "syntax-check: find failed" >&2; exit 2; }
  mode="find"
fi
LIST="$(mktemp)"; trap 'rm -f "$LIST"' EXIT
printf '%s\n' "$list" > "$LIST"
python3 - "$EXCL" "$mode" "$LIST" <<'PY'
import fnmatch, os, subprocess, sys
excl_file, mode, list_file = sys.argv[1], sys.argv[2], sys.argv[3]
rules = []
if os.path.isfile(excl_file):
    for line in open(excl_file, encoding="utf-8"):
        line = line.split("#", 1)[0].strip()
        if line: rules.append(line.split()[0])
sh, py, skipped = [], [], []
for f in (l.rstrip("\n") for l in open(list_file, encoding="utf-8")):
    if not f or "node_modules/" in f or not os.path.isfile(f): continue
    if any(fnmatch.fnmatch(f, r) for r in rules): skipped.append(f); continue
    if f.endswith(".py"): py.append(f); continue
    if f.endswith((".sh", ".bash")): sh.append(f); continue
    try: first = open(f, "rb").readline(200).decode("utf-8", "ignore")
    except OSError as e: print(f"FAIL (read): {f}: {e}", file=sys.stderr); sys.exit(1)
    if first.startswith("#!"):
        if "python" in first: py.append(f)
        elif "bash" in first or first.split()[0].endswith("/sh") or " sh" in first: sh.append(f)
fails = 0
for f in sh:
    r = subprocess.run(["bash", "-n", f], capture_output=True, text=True)
    if r.returncode: fails += 1; print(f"FAIL (bash): {f}\n  {r.stderr.strip()}", file=sys.stderr)
for f in py:
    try: compile(open(f, encoding="utf-8").read(), f, "exec")
    except Exception as e: fails += 1; print(f"FAIL (python): {f}\n  {e}", file=sys.stderr)
for f in skipped: print(f"excluded: {f}")
print(f"syntax-check ({mode}): {len(sh)} shell + {len(py)} python, {fails} failed, {len(skipped)} excluded")
if not (sh or py): print("syntax-check: found no shell or Python files; refusing to pass", file=sys.stderr); sys.exit(1)
sys.exit(1 if fails else 0)
PY
