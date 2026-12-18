#!/usr/bin/env bash
# ci_guards_test.sh — the CI syntax check and dependency guard must FAIL on bad input, and each
# dependency check must fail on its own.
set -uo pipefail
ROOT="${GLAW_ROOT:-$(git -C "$(dirname "$0")" rev-parse --show-toplevel)}"
SYN="$ROOT/scripts/ci/syntax-check.sh"; DEP="$ROOT/scripts/ci/dependency-guard.sh"
pass=0; fail=0
ok(){ if [ "$1" = 1 ]; then pass=$((pass+1)); echo "  ✓ $2"; else fail=$((fail+1)); echo "  ✗ FAIL: $2"; fi; }
fixture(){ F="$(mktemp -d)"; mkdir -p "$F/bin" "$F/lib"; printf '#!/usr/bin/env python3\nprint("ok")\n' > "$F/bin/good-py"; printf '#!/usr/bin/env bash\necho ok\n' > "$F/bin/good-sh"; echo "$F"; }

F=$(fixture); bash "$SYN" "$F" >/dev/null 2>&1 && ok 1 "syntax: clean fixture passes" || ok 0 "syntax: clean fixture should pass"
F=$(fixture); printf '#!/usr/bin/env python3\ndef broken(:\n' > "$F/bin/bad-py"
bash "$SYN" "$F" >/dev/null 2>&1 && ok 0 "syntax: invalid Python in bin/ must fail" || ok 1 "syntax: invalid Python in bin/ fails"
F=$(fixture); printf 'x = (\n' > "$F/lib/bad.py"
bash "$SYN" "$F" >/dev/null 2>&1 && ok 0 "syntax: invalid lib/*.py must fail" || ok 1 "syntax: invalid lib/*.py fails"
F=$(fixture); printf '#!/usr/bin/env bash\nif then fi\n' > "$F/bin/bad-sh"
bash "$SYN" "$F" >/dev/null 2>&1 && ok 0 "syntax: invalid bash must fail" || ok 1 "syntax: invalid bash fails"
F=$(fixture); printf '#!/usr/bin/env python3\ndef broken(:\n' > "$F/bin/bad-py"; bash "$SYN" "$F" >/dev/null 2>&1; [ ! -d "$F/bin/__pycache__" ] && ok 1 "syntax: writes no __pycache__" || ok 0 "syntax wrote __pycache__"

A="$(mktemp)"; printf 'apps/web\n' > "$A"
F=$(fixture); mkdir -p "$F/apps/web"; echo '{}' > "$F/apps/web/package.json"
DEP_GUARD_ALLOWLIST="$A" bash "$DEP" "$F" >/dev/null 2>&1 && ok 1 "deps: allowed side-app manifest passes" || ok 0 "deps: allowed manifest should pass"
F=$(fixture); echo '{}' > "$F/lib/package.json"
DEP_GUARD_ALLOWLIST="$A" bash "$DEP" "$F" >/dev/null 2>&1 && ok 0 "deps: manifest in core must fail" || ok 1 "deps: manifest outside allowlist fails (no bad imports present)"
F=$(fixture); echo 'flask' > "$F/requirements.txt"
DEP_GUARD_ALLOWLIST="$A" bash "$DEP" "$F" >/dev/null 2>&1 && ok 0 "deps: root requirements.txt must fail" || ok 1 "deps: root requirements.txt fails"
F=$(fixture); printf 'import requests\n' > "$F/lib/x.py"
DEP_GUARD_ALLOWLIST="$A" bash "$DEP" "$F" >/dev/null 2>&1 && ok 0 "deps: third-party import must fail" || ok 1 "deps: third-party import fails on its own (manifests clean)"
F=$(fixture); mkdir -p "$F/apps/web/node_modules/x"; echo '{}' > "$F/apps/web/node_modules/x/package.json"; echo '{}' > "$F/apps/web/package.json"
DEP_GUARD_ALLOWLIST="$A" bash "$DEP" "$F" >/dev/null 2>&1 && ok 1 "deps: node_modules ignored" || ok 0 "deps: node_modules should be ignored"
bash "$DEP" "$ROOT" >/dev/null 2>&1 && ok 1 "deps: the real repo passes" || ok 0 "deps: the real repo fails"
bash "$SYN" "$ROOT" >/dev/null 2>&1 && ok 1 "syntax: the real repo passes" || ok 0 "syntax: the real repo fails"
echo "ci_guards: $pass passed, $fail failed"
[ "$fail" = 0 ]
