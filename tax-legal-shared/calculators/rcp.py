#!/usr/bin/env python3
"""Offer-in-Compromise Reasonable Collection Potential (RCP) estimator.

RCP = net realizable equity in assets + (monthly disposable income × multiplier).
The IRS generally accepts an offer >= RCP. If RCP >= total debt, an OIC will be rejected
(use IA/PPIA/CNC instead). Allowable expenses should follow IRS Collection Financial
Standards, NOT actual spending. Estimate only. See ../current-figures.md.

Usage:
  python3 rcp.py --assets <net_realizable_equity> --income <monthly_gross> \
                 --expenses <monthly_allowable> [--debt <total_debt>] [--periodic]
  (--periodic uses the 24x multiplier; default is the 12x lump-sum multiplier.)
"""
import sys

def parse(args):
    d = {"assets":0.0,"income":0.0,"expenses":0.0,"debt":None,"mult":12}
    i=0
    while i < len(args):
        a=args[i]
        if a=="--assets": d["assets"]=float(args[i+1]); i+=2
        elif a=="--income": d["income"]=float(args[i+1]); i+=2
        elif a=="--expenses": d["expenses"]=float(args[i+1]); i+=2
        elif a=="--debt": d["debt"]=float(args[i+1]); i+=2
        elif a=="--periodic": d["mult"]=24; i+=1
        else: i+=1
    return d

def main():
    if len(sys.argv) < 2:
        print(__doc__); return 2
    d=parse(sys.argv[1:])
    disposable=max(0.0, d["income"]-d["expenses"])
    future=disposable*d["mult"]
    rcp=d["assets"]+future
    print(f"Net realizable asset equity:     ${d['assets']:,.2f}")
    print(f"Monthly disposable income:       ${disposable:,.2f}  (${d['income']:,.0f} - ${d['expenses']:,.0f})")
    print(f"Future-income component (x{d['mult']}):   ${future:,.2f}")
    print(f"=> Reasonable Collection Potential (RCP): ${rcp:,.2f}")
    print(f"   Suggested minimum offer ≈ ${rcp:,.2f}")
    if d["debt"] is not None:
        if rcp < d["debt"]:
            print(f"   RCP < debt (${d['debt']:,.0f}) → OIC is PLAUSIBLE; offer ≈ RCP.")
        else:
            print(f"   RCP ≥ debt (${d['debt']:,.0f}) → OIC will likely be REJECTED; use IA/PPIA/CNC.")
    print("Cite: IRM 5.8; Form 656/433-A(OIC). Use Collection Financial Standards for expenses. Estimate only.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
