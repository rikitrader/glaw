#!/usr/bin/env python3
"""QSBS §1202 gain-exclusion estimator (OBBBA-aware).

Stock acquired AFTER 7/4/2025: tiered exclusion 50% (3 yr) / 75% (4 yr) / 100% (5 yr);
per-issuer cap = greater of $15M (indexed after 2026) or 10x aggregate basis.
Stock acquired ON/BEFORE 7/4/2025: 100% only at 5 yr; cap = greater of $10M or 10x basis.
Excluded gain is also AMT/NIIT-favored at 100%; unexcluded gain at 3–4 yr is taxed at 28%.
Estimate only; verify in ../current-figures.md.

Usage: python3 qsbs.py <gain> <basis> <years_held> [--post] [--pre]
   (--post = acquired after 7/4/2025 [default]; --pre = on/before 7/4/2025)
"""
import sys

def pct(years, post):
    if post:
        if years>=5: return 1.00
        if years>=4: return 0.75
        if years>=3: return 0.50
        return 0.0
    else:
        return 1.00 if years>=5 else 0.0

def main():
    if len(sys.argv) < 4:
        print(__doc__); return 2
    gain=float(sys.argv[1]); basis=float(sys.argv[2]); years=float(sys.argv[3])
    post = "--pre" not in sys.argv
    base_cap = 15_000_000 if post else 10_000_000
    cap = max(base_cap, 10*basis)
    p = pct(years, post)
    eligible = min(gain, cap)
    excluded = eligible * p
    taxable = gain - excluded
    print(f"Regime:              {'post-7/4/2025 (tiered)' if post else 'pre-7/4/2025 (100% at 5yr)'}")
    print(f"Gain:                ${gain:,.2f}   Basis: ${basis:,.2f}   Held: {years} yr")
    print(f"Per-issuer cap:      ${cap:,.2f}  (greater of ${base_cap:,.0f} or 10x basis)")
    print(f"Exclusion %:         {p*100:.0f}%")
    print(f"Excluded gain:       ${excluded:,.2f}")
    print(f"Taxable gain:        ${taxable:,.2f}   (3–4 yr unexcluded portion taxed at 28%)")
    if not post and years<5:
        print("   NOTE: pre-7/4/2025 stock gets NO exclusion before 5 years.")
    print("   TIP: stacking via separate non-grantor trusts multiplies the per-issuer cap.")
    print("Cite: IRC §1202 (OBBBA 2025). Estimate only; verify in current-figures.md.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
