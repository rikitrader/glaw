#!/usr/bin/env python3
"""IRS failure-to-file / failure-to-pay penalty estimator (IRC §6651).

FTF 5%/mo (max 25%, i.e. 5 months); FTP 0.5%/mo (max 25%, i.e. 50 months); §6651(c)(1)
offset: in any month BOTH apply, FTF is reduced by that month's FTP (net FTF 4.5%/mo, so
FTF tops out at 22.5% after offset). Estimate only — excludes interest (§6601, quarterly).
Verify rates in ../current-figures.md.

Usage: python3 penalties.py <unpaid_tax> <months_late> [--ia]   (--ia: FTP 0.25% if return timely filed)
"""
import sys

def estimate(tax: float, months: int, ia: bool = False):
    months = max(0, int(months))
    ftp_rate = 0.0025 if ia else 0.005
    ftf_months = min(months, 5)            # FTF accrues 5%/mo, reaches 25% cap in 5 months
    ftp_months = min(months, 50)           # FTP accrues until the 25% cap
    ftf_pct = 0.05 * ftf_months
    ftp_pct = ftp_rate * ftp_months
    # §6651(c)(1): in months where BOTH run, FTF is reduced by that month's FTP
    overlap = min(ftf_months, ftp_months)
    ftf_pct = max(0.0, ftf_pct - ftp_rate * overlap)
    ftf_pct = min(ftf_pct, 0.25); ftp_pct = min(ftp_pct, 0.25)
    return tax * ftf_pct, tax * ftp_pct, ftf_pct, ftp_pct

def main():
    if len(sys.argv) < 3:
        print(__doc__); return 2
    tax = float(sys.argv[1]); months = int(sys.argv[2]); ia = "--ia" in sys.argv
    ftf, ftp, fp, pp = estimate(tax, months, ia)
    print(f"Unpaid tax:         ${tax:,.2f}")
    print(f"Months late:        {months}   {'(IA active → FTP 0.25%)' if ia else ''}")
    print(f"Failure-to-file:    ${ftf:,.2f}  ({fp*100:.1f}%)")
    print(f"Failure-to-pay:     ${ftp:,.2f}  ({pp*100:.1f}%)")
    print(f"Penalty subtotal:   ${ftf+ftp:,.2f}   (+ interest, not computed)")
    print("Cite: IRC §6651(a)(1)/(a)(2)/(c)(1). Estimate only; verify in current-figures.md.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
