#!/usr/bin/env bash
# run_all_propagates_test.sh — test/run-all.sh must exit non-zero when any included test fails,
# zero when all pass, and must give each test its own GLAW_HOME.
set -uo pipefail
ROOT="${GLAW_ROOT:-$(git -C "$(dirname "$0")" rev-parse --show-toplevel)}"
pass=0; fail=0
ok(){ if [ "$1" = 1 ]; then pass=$((pass+1)); echo "  ✓ $2"; else fail=$((fail+1)); echo "  ✗ FAIL: $2"; fi; }
D="$(mktemp -d)"; cp "$ROOT/test/run-all.sh" "$D/"
printf '#!/usr/bin/env bash\nexit 0\n' > "$D/a_ok_test.sh"
printf '#!/usr/bin/env bash\ntouch "$GLAW_HOME/mark"; [ "$(ls "$GLAW_HOME")" = mark ]\n' > "$D/b_isolated_test.sh"
GLAW_ROOT="$ROOT" bash "$D/run-all.sh" "$D" >/dev/null 2>&1 && ok 1 "all passing: exit 0" || ok 0 "all passing should exit 0"
printf '#!/usr/bin/env bash\necho boom; exit 3\n' > "$D/c_broken_test.sh"
out=$(GLAW_ROOT="$ROOT" bash "$D/run-all.sh" "$D" 2>&1); rc=$?
[ "$rc" != 0 ] && ok 1 "one failing test: run-all exits non-zero ($rc)" || ok 0 "one failing test must fail the run"
echo "$out" | grep -q "FAIL c_broken_test.sh (exit 3)" && ok 1 "names the failing test" || ok 0 "failing test not named"
printf 'c_broken_test.sh  needs a licensed tool not on CI\n' > "$D/SKIP_IN_CI.txt"
out=$(GLAW_ROOT="$ROOT" bash "$D/run-all.sh" "$D" 2>&1); rc=$?
[ "$rc" = 0 ] && echo "$out" | grep -q "SKIP c_broken_test.sh — needs a licensed tool" && ok 1 "skip list is reported with its reason" || ok 0 "skip list handling"
echo "run_all_propagates: $pass passed, $fail failed"
[ "$fail" = 0 ]
