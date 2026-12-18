#!/usr/bin/env bash
# setup_conflict_test.sh — glaw-setup must refuse two definitions of one install name
# (top-level X/ and seats/glaw-X/) instead of silently installing only one.
set -uo pipefail
ROOT="${GLAW_ROOT:-$(git -C "$(dirname "$0")" rev-parse --show-toplevel)}"
pass=0; fail=0
ok(){ if [ "$1" = 1 ]; then pass=$((pass+1)); echo "  ✓ $2"; else fail=$((fail+1)); echo "  ✗ FAIL: $2"; fi; }
mk(){ src="$(mktemp -d)"; mkdir -p "$src/bin" "$src/seats"; cp "$ROOT/bin/glaw-setup" "$src/bin/"; echo "$src"; }
skill(){ mkdir -p "$1"; printf -- '---\nname: %s\ndescription: %s\n---\n' "$2" "$3" > "$1/SKILL.md"; }

src=$(mk); dst=$(mktemp -d)
skill "$src/foo" glaw-foo "top-level foo"; skill "$src/seats/glaw-foo" glaw-foo "vendored foo, different"
out=$(GLAW_SKILL_DIR="$src" GLAW_SKILLS_ROOT="$dst" bash "$src/bin/glaw-setup" 2>&1); rc=$?
[ "$rc" != 0 ] && ok 1 "different definitions: setup fails (exit $rc)" || ok 0 "different definitions: setup should fail"
echo "$out" | grep -q "CONFLICT: /glaw-foo is defined twice with DIFFERENT content: foo/SKILL.md and seats/glaw-foo/SKILL.md" && ok 1 "names both files" || { ok 0 "conflict message"; echo "$out" | sed 's/^/      /'; }
[ ! -e "$dst/glaw-foo" ] && ok 1 "nothing installed for the conflicting name" || ok 0 "glaw-foo must not be installed"

src=$(mk); dst=$(mktemp -d)
skill "$src/foo" glaw-foo "same"; skill "$src/seats/glaw-foo" glaw-foo "same"
GLAW_SKILL_DIR="$src" GLAW_SKILLS_ROOT="$dst" bash "$src/bin/glaw-setup" >/dev/null 2>&1 && ok 0 "identical duplicate should also fail" || ok 1 "identical duplicate: setup fails"

src=$(mk); dst=$(mktemp -d)
skill "$src/foo" glaw-foo "only top"; skill "$src/seats/glaw-bar" glaw-bar "only seat"
GLAW_SKILL_DIR="$src" GLAW_SKILLS_ROOT="$dst" bash "$src/bin/glaw-setup" >/dev/null 2>&1 && ok 1 "no conflict: setup succeeds" || ok 0 "no conflict: setup should succeed"
[ -f "$dst/glaw-foo/SKILL.md" ] && [ -f "$dst/glaw-bar/SKILL.md" ] && ok 1 "both distinct names installed" || ok 0 "both names installed"

src="$ROOT"; dst=$(mktemp -d)
GLAW_SKILL_DIR="$ROOT" GLAW_SKILLS_ROOT="$dst" bash "$ROOT/bin/glaw-setup" >/dev/null 2>&1 && ok 1 "the real repo has no install-name conflicts" || ok 0 "the real repo has install-name conflicts"
echo "setup_conflict: $pass passed, $fail failed"
[ "$fail" = 0 ]
