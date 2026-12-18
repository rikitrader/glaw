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

# Coverage outside bin/ (review 2026-12-18): any tracked-style path, extensionless shebang files too.
F=$(fixture); mkdir -p "$F/scripts/deep"; printf 'if then fi\n' > "$F/scripts/deep/bad.sh"
bash "$SYN" "$F" >/dev/null 2>&1 && ok 0 "syntax: invalid scripts/deep/*.sh must fail" || ok 1 "syntax: invalid shell outside bin/ fails"
F=$(fixture); mkdir -p "$F/departments/x"; printf 'def f(:\n' > "$F/departments/x/tool.py"
bash "$SYN" "$F" >/dev/null 2>&1 && ok 0 "syntax: invalid departments/*.py must fail" || ok 1 "syntax: invalid Python outside bin/lib fails"
F=$(fixture); mkdir -p "$F/skills/y"; printf '#!/bin/sh\nif then fi\n' > "$F/skills/y/run"
bash "$SYN" "$F" >/dev/null 2>&1 && ok 0 "syntax: extensionless sh-shebang file must fail" || ok 1 "syntax: extensionless shebang file outside bin/ fails"
F=$(fixture); mkdir -p "$F/node_modules/z"; printf 'def f(:\n' > "$F/node_modules/z/x.py"
bash "$SYN" "$F" >/dev/null 2>&1 && ok 1 "syntax: node_modules ignored" || ok 0 "syntax: node_modules should be ignored"
F=$(fixture); mkdir -p "$F/vendor"; printf 'def f(:\n' > "$F/vendor/old.py"; X="$(mktemp)"; printf 'vendor/*  third-party copy\n' > "$X"
out="$(SYNTAX_EXCLUDE="$X" bash "$SYN" "$F" 2>&1)" && echo "$out" | grep -q "excluded: vendor/old.py" && ok 1 "syntax: a listed exclusion is skipped and printed" || ok 0 "syntax: exclusion should be skipped and printed"
F="$(mktemp -d)"; printf 'just text\n' > "$F/README"
bash "$SYN" "$F" >/dev/null 2>&1 && ok 0 "syntax: zero files must fail" || ok 1 "syntax: finding no files fails"
F=$(fixture); (cd "$F" && git init -q && printf 'def f(:\n' > lib/tracked.py && git add -A) 
out="$(bash "$SYN" "$F" 2>&1)"; rc=$?; [ "$rc" != 0 ] && grep -q "git ls-files" <<<"$out" && ok 1 "syntax: git checkout uses git ls-files and fails on a bad tracked file" || ok 0 "syntax: git mode should list tracked files and fail"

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
# Fail closed when a scan errors (review 2026-12-18). Skipped as root (root reads 000 files).
if [ "$(id -u)" != 0 ]; then
  F=$(fixture); printf 'x = 1\n' > "$F/lib/locked.py"; chmod 000 "$F/lib/locked.py"
  DEP_GUARD_ALLOWLIST="$A" bash "$DEP" "$F" >/dev/null 2>&1 && ok 0 "deps: unreadable core file (grep error, no output) must fail" || ok 1 "deps: grep scan error fails closed"
  chmod 644 "$F/lib/locked.py"
  F=$(fixture); mkdir -p "$F/sealed"; chmod 000 "$F/sealed"
  DEP_GUARD_ALLOWLIST="$A" bash "$DEP" "$F" >/dev/null 2>&1 && ok 0 "deps: find error must fail" || ok 1 "deps: manifest scan (find) error fails closed"
  chmod 755 "$F/sealed"
fi
F=$(fixture); DEP_GUARD_ALLOWLIST="/nonexistent/allow.txt" bash "$DEP" "$F" >/dev/null 2>&1 && ok 0 "deps: missing allowlist must fail" || ok 1 "deps: missing allowlist fails closed"
F="$(mktemp -d)"; DEP_GUARD_ALLOWLIST="$A" bash "$DEP" "$F" >/dev/null 2>&1 && ok 0 "deps: no core dirs must fail" || ok 1 "deps: nothing to scan fails closed"
F=$(fixture); (cd /tmp && bash "$DEP" "$F" >/dev/null 2>&1) && ok 1 "deps: default allowlist found when run from another folder" || ok 0 "deps: default allowlist lost when run from another folder"
F=$(fixture); mkdir -p "$F/third_party"; printf 'def f(:\n' > "$F/third_party/x.py"
out="$(cd /tmp && bash "$SYN" "$F" 2>&1)"; rc=$?; [ "$rc" != 0 ] && grep -q "FAIL (python): third_party/x.py" <<<"$out" && ok 1 "syntax: run from another folder still finds and fails the bad file" || ok 0 "syntax: run from another folder should fail the bad file"
:  || ok 1 "deps: nothing to scan fails closed"
bash "$DEP" "$ROOT" >/dev/null 2>&1 && ok 1 "deps: the real repo passes" || ok 0 "deps: the real repo fails"
bash "$SYN" "$ROOT" >/dev/null 2>&1 && ok 1 "syntax: the real repo passes" || ok 0 "syntax: the real repo fails"
echo "ci_guards: $pass passed, $fail failed"
[ "$fail" = 0 ]
