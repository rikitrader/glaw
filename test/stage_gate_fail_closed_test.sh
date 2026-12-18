#!/usr/bin/env bash
# stage_gate_fail_closed_test.sh — `glaw stage` must never advance when the compliance checker
# (bin/glaw-gate) is missing, not executable, or rejects the move. The stage stays unchanged.
set -uo pipefail
ROOT="${GLAW_ROOT:-$(git -C "$(dirname "$0")" rev-parse --show-toplevel)}"
pass=0; fail=0
ok(){ if [ "$1" = 1 ]; then pass=$((pass+1)); echo "  ✓ $2"; else fail=$((fail+1)); echo "  ✗ FAIL: $2"; fi; }
setup(){
  W="$(mktemp -d)"; cp -R "$ROOT/bin" "$W/bin"; ln -s "$ROOT/lib" "$W/lib"
  export GLAW_HOME="$W/home"; mkdir -p "$GLAW_HOME"
  "$W/bin/glaw" matter new "fail closed test" >/dev/null 2>&1
  SLUG="$(cat "$GLAW_HOME/.active")"; ST="$GLAW_HOME/matters/$SLUG/.stage"
  echo intake > "$ST"
}
try(){ "$W/bin/glaw" stage "$1" >/dev/null 2>&1; echo $?; }

setup; rm -f "$W/bin/glaw-gate"
rc=$(try structure)
[ "$rc" != 0 ] && [ "$(cat "$ST")" = intake ] && ok 1 "missing checker: refused, stage unchanged (unguarded target)" || ok 0 "missing checker must refuse (rc=$rc, stage=$(cat "$ST"))"
rc=$(try strategy)
[ "$rc" != 0 ] && [ "$(cat "$ST")" = intake ] && ok 1 "missing checker: refused, stage unchanged (guarded target)" || ok 0 "missing checker, guarded (rc=$rc)"

setup; chmod -x "$W/bin/glaw-gate"
rc=$(try structure)
[ "$rc" != 0 ] && [ "$(cat "$ST")" = intake ] && ok 1 "non-executable checker: refused, stage unchanged" || ok 0 "non-executable checker must refuse (rc=$rc, stage=$(cat "$ST"))"

setup
rc=$(try strategy)
[ "$rc" != 0 ] && [ "$(cat "$ST")" = intake ] && ok 1 "rejected check (no conflicts cleared): refused, stage unchanged" || ok 0 "rejected check must refuse (rc=$rc)"
rc=$(try structure)
[ "$rc" = 0 ] && [ "$(cat "$ST")" = structure ] && ok 1 "working checker + unguarded stage: advances" || ok 0 "working checker should allow unguarded stage (rc=$rc, stage=$(cat "$ST"))"

echo "stage_gate_fail_closed: $pass passed, $fail failed"
[ "$fail" = 0 ]
