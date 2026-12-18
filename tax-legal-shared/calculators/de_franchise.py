#!/usr/bin/env python3
"""Delaware C-corp franchise tax estimator — both methods (the corp pays the LOWER).

(1) Authorized Shares Method and (2) Assumed Par Value Capital Method. Startups with many
authorized shares often get a shocking Authorized-Shares bill but a small Assumed-Par-Value
bill — always compute both. Rates below are the long-standing DE schedule; **verify current
rates/min/max on the DE Division of Corporations site** (they change). Illustrative only.

Usage:
  python3 de_franchise.py --authorized <#> --issued <#> --gross_assets <$> [--par <$>]
"""
import sys

# Long-standing schedule — VERIFY current values before relying.
MIN_TAX = 175.0          # authorized-shares method minimum
MIN_TAX_APV = 400.0      # assumed-par-value method minimum (verify)
MAX_TAX = 200000.0       # standard max (large corp); verify
APV_RATE_PER_MM = 400.0  # $ per $1,000,000 of assumed par value capital (verify)

def authorized_shares_method(authorized):
    if authorized <= 5000: return MIN_TAX
    if authorized <= 10000: return 250.0
    # +$85 per additional 10,000 shares (or part) above 10,000
    extra = -(-(authorized-10000)//10000)  # ceil
    return 250.0 + 85.0*extra

def assumed_par_value_method(authorized, issued, gross_assets, par):
    if issued <= 0 or authorized <= 0:
        return MIN_TAX_APV
    assumed_par = gross_assets/issued           # assumed par per share
    assumed_par_capital = assumed_par*authorized
    tax = (assumed_par_capital/1_000_000)*APV_RATE_PER_MM
    return max(MIN_TAX_APV, tax)

def parse(a):
    d={"authorized":0,"issued":0,"gross_assets":0.0,"par":0.0}; i=0
    while i<len(a):
        if a[i]=="--authorized": d["authorized"]=int(float(a[i+1])); i+=2
        elif a[i]=="--issued": d["issued"]=int(float(a[i+1])); i+=2
        elif a[i]=="--gross_assets": d["gross_assets"]=float(a[i+1]); i+=2
        elif a[i]=="--par": d["par"]=float(a[i+1]); i+=2
        else: i+=1
    return d

def main():
    if len(sys.argv)<2:
        print(__doc__); return 2
    d=parse(sys.argv[1:])
    asm=min(authorized_shares_method(d["authorized"]), MAX_TAX)
    apv=min(assumed_par_value_method(d["authorized"],d["issued"],d["gross_assets"],d["par"]), MAX_TAX)
    print(f"Authorized shares:   {d['authorized']:,}   Issued: {d['issued']:,}   Gross assets: ${d['gross_assets']:,.0f}")
    print(f"Authorized-Shares method:     ${asm:,.2f}")
    print(f"Assumed-Par-Value method:     ${apv:,.2f}")
    print(f"=> Pay the LOWER:             ${min(asm,apv):,.2f}   (+ $50 annual report fee, verify)")
    print("Cite: 8 Del. C. §503. RATES CHANGE — verify on corp.delaware.gov. Illustrative only.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
