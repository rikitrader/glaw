#!/usr/bin/env bash
# syntax-check.sh <repo-root> — every shell and Python file in bin/ (and every .py under bin/,
# lib/, tax-legal-shared/) must parse. Any failure fails the step; nothing is swallowed.
# Python is compiled in memory (no __pycache__ written).
set -uo pipefail
ROOT="${1:-.}"; cd "$ROOT" || exit 2
fails=0; n=0
check_sh(){ n=$((n+1)); bash -n "$1" 2>/tmp/syn.$$ || { echo "FAIL (bash): $1" >&2; sed 's/^/  /' /tmp/syn.$$ >&2; fails=$((fails+1)); }; }
check_py(){ n=$((n+1)); python3 -c 'import sys; compile(open(sys.argv[1], encoding="utf-8").read(), sys.argv[1], "exec")' "$1" 2>/tmp/syn.$$ || { echo "FAIL (python): $1" >&2; sed 's/^/  /' /tmp/syn.$$ >&2; fails=$((fails+1)); }; }
for f in bin/*; do
  [ -f "$f" ] || continue                       # regular files only (skip bin/matter-ops/)
  first="$(head -1 "$f")"
  case "$f" in *.py) check_py "$f"; continue ;; *.sh) check_sh "$f"; continue ;; esac
  case "$first" in
    *python*) check_py "$f" ;;
    *bash*|*/sh*) check_sh "$f" ;;
  esac
done
while IFS= read -r f; do check_py "$f"; done < <(find bin lib tax-legal-shared \( -name node_modules -o -name .venv \) -prune -o -name '*.py' -type f -print 2>/dev/null)
rm -f /tmp/syn.$$
echo "syntax-check: $n files, $fails failed"
[ "$fails" = 0 ]
