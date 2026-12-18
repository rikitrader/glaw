#!/usr/bin/env bash
# tax_legal_shared_vendored_test.sh — the Chief engine and tax calculators the seats cite must ship
# in the repo (they used to live only in a local ~/.claude/skills/tax-legal-shared).
set -uo pipefail
ROOT="${GLAW_ROOT:-$(git -C "$(dirname "$0")" rev-parse --show-toplevel)}"
T="$ROOT/tax-legal-shared"
pass=0; fail=0
ok(){ if [ "$1" = 1 ]; then pass=$((pass+1)); echo "  ✓ $2"; else fail=$((fail+1)); echo "  ✗ FAIL: $2"; fi; }
for f in chief-protocol.md adversarial.md guardrails.md current-figures.md \
         calculators/score.py calculators/qsbs.py calculators/de_franchise.py calculators/rcp.py calculators/penalties.py; do
  [ -f "$T/$f" ] && ok 1 "present: tax-legal-shared/$f" || ok 0 "missing: tax-legal-shared/$f"
done
run(){ out=$(python3 "$T/calculators/$1" "${@:3}" 2>&1); echo "$out" | grep -q "$2" && ok 1 "$1 → $2" || { ok 0 "$1 expected '$2'"; echo "$out" | sed 's/^/      /'; }; }
run score.py "Composite: 81.5/100" --legal 8 --facts 8 --cites 8 --adv 8 --substance 9
run score.py "PROCEED WITH CONDITIONS" --legal 9 --facts 9 --cites 9 --adv 3 --substance 9
run qsbs.py "Excluded gain:       \$1,000,000.00" 1000000 100000 5
run qsbs.py "Exclusion %:         50%" 1000000 100000 3
run de_franchise.py "Pay the LOWER:             \$400.00" --authorized 10000000 --issued 8000000 --gross_assets 500000
run rcp.py "RCP): \$22,000.00" --assets 10000 --income 5000 --expenses 4000 --debt 50000
run penalties.py "Failure-to-file:    \$2,250.00" 10000 6
# every calculator a seat names must exist
for c in $(grep -rhoE "calculators/[a-z_]+\.py" "$ROOT/seats" "$ROOT/lib/firm-roster.md" | sort -u); do
  [ -f "$T/$c" ] && ok 1 "seat reference resolves: $c" || ok 0 "seat reference broken: $c"
done
echo "tax_legal_shared_vendored: $pass passed, $fail failed"
[ "$fail" = 0 ]
