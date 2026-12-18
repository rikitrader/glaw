#!/usr/bin/env bash
# run-all.sh [test-dir] — runs every *_test.sh / *.sh in test/ (not this runner), each with its own
# scratch HOME and GLAW_HOME so no test touches real matters or another test's state.
# Exits non-zero if ANY test fails. Tests listed in test/SKIP_IN_CI.txt (with a reason) are
# reported as skipped, never silently dropped.
set -uo pipefail
DIR="${1:-$(cd "$(dirname "$0")" && pwd)}"
ROOT="${GLAW_ROOT:-$(cd "$DIR/.." && pwd)}"
SKIP="$DIR/SKIP_IN_CI.txt"
LOGS="$(mktemp -d)"; pass=0; fail=0; skip=0; failed=""
for t in "$DIR"/*.sh; do
  name="$(basename "$t")"
  [ "$name" = "run-all.sh" ] && continue
  if [ -f "$SKIP" ] && grep -qE "^${name}[[:space:]]" "$SKIP"; then
    skip=$((skip+1)); echo "SKIP $name — $(grep -E "^${name}[[:space:]]" "$SKIP" | sed "s/^${name}[[:space:]]*//")"; continue
  fi
  sandbox="$(mktemp -d)"; mkdir -p "$sandbox/home" "$sandbox/glaw"
  if HOME="$sandbox/home" GLAW_HOME="$sandbox/glaw" GLAW_ROOT="$ROOT" timeout 600 bash "$t" >"$LOGS/$name.log" 2>&1; then
    pass=$((pass+1)); echo "PASS $name"
  else
    rc=$?; fail=$((fail+1)); failed="$failed $name"; echo "FAIL $name (exit $rc)"; tail -25 "$LOGS/$name.log" | sed 's/^/     /'
  fi
  rm -rf "$sandbox"
done
echo "run-all: $pass passed, $fail failed, $skip skipped"
[ "$fail" = 0 ] || { echo "failed:$failed"; exit 1; }
