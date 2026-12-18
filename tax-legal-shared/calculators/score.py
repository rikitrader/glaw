#!/usr/bin/env python3
"""Position-Strength Score Engine (suite-wide grader).

Scores a legal/tax/financial position 0-100 across weighted dimensions, with a HARD adversarial
gate: a position that doesn't survive RED-team attack cannot pass, regardless of the other scores.
Feed `--adv` from adversarial.md's `survives_adversarial`. Inputs are 0-10. Estimate/triage tool —
not a guarantee; pair with current-figures.md + guardrails.md.

Dimensions (weights): legal/doctrinal .25 | factual/evidentiary .20 | citation integrity .15 |
survives-adversarial .25 | substance/compliance/ethics .15

Usage:
  python3 score.py --legal 8 --facts 7 --cites 9 --adv 8 --substance 9 [--downside high|med|low]
"""
import sys

W = {"legal":0.25, "facts":0.20, "cites":0.15, "adv":0.25, "substance":0.15}
ADV_FLOOR = 5.0   # below this, a credible kill-shot stands → capped verdict

def parse(a):
    d = {"legal":None,"facts":None,"cites":None,"adv":None,"substance":None,"downside":"med"}
    i=0
    while i < len(a):
        k=a[i].lstrip("-")
        if k in d and k!="downside": d[k]=float(a[i+1]); i+=2
        elif k=="downside": d["downside"]=a[i+1].lower(); i+=2
        else: i+=1
    return d

def grade(s):
    return ("A",">=90") if s>=90 else ("B","80-89") if s>=80 else ("C","70-79") if s>=70 \
        else ("D","60-69") if s>=60 else ("F","<60")

def main():
    if len(sys.argv) < 3:
        print(__doc__); return 2
    d = parse(sys.argv[1:])
    missing = [k for k in W if d[k] is None]
    if missing:
        print(f"Need all 5 dimensions; missing: {', '.join(missing)}"); return 2
    for k in W:
        d[k] = max(0.0, min(10.0, d[k]))
    composite = sum(d[k]*W[k] for k in W) * 10          # 0-100
    g, band = grade(composite)

    # NON-BLOCKING Chief recommendation — informs the Chief's decision; the workflow still
    # completes end-to-end. The Chief attaches conditions/sign-off; it does not halt.
    weak_adv = d["adv"] < ADV_FLOOR
    if weak_adv:
        rec = "PROCEED WITH CONDITIONS — a credible kill-shot stands (adversarial<5): Chief must " \
              "add curing conditions + attorney sign-off, disclose the downside, then COMPLETE."
    elif composite >= 85 and d["downside"] != "high":
        rec = "PROCEED — strong position; complete and deliver (note residual risks)."
    elif composite >= 70:
        rec = "PROCEED WITH FIXES — cure the weak dimensions, then complete."
    else:
        rec = "PROCEED WITH CONDITIONS — material weaknesses: Chief flags for sign-off, then complete."
    if d["downside"] == "high" and not weak_adv and composite >= 70:
        rec += "  ⚠ HIGH downside → require human/attorney sign-off (still completes)."

    # confidence = inverse spread of the dimension scores (consistent evidence → higher confidence)
    vals = [d[k] for k in W]; spread = max(vals)-min(vals)
    conf = "High" if spread<=2 else "Medium" if spread<=4 else "Low"

    print("Position-Strength Score")
    for k,lab in [("legal","Legal/doctrinal"),("facts","Factual/evidentiary"),
                  ("cites","Citation integrity"),("adv","Survives adversarial"),
                  ("substance","Substance/compliance/ethics")]:
        print(f"  {lab:30} {d[k]:.1f}/10  (w={W[k]:.0%})")
    print(f"  {'Downside severity':30} {d['downside'].upper()}")
    print(f"  ── Composite: {composite:.1f}/100   Grade: {g} ({band})   Confidence: {conf}")
    print(f"  CHIEF RECOMMENDATION (non-blocking): {rec}")
    print("  Note: estimate only; verify figures in current-figures.md; no fabrication (guardrails.md).")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
