# Chief Protocol — adversarial debate + scorecard + decision, NON-BLOCKING, per workflow

Every workflow in the suite runs this loop and is driven to completion by its **Chief**. The
adversarial pass **informs** the decision; it **never halts** the workflow. The Chief always
delivers the end-to-end product, attaching conditions / sign-off flags where the scorecard is weak.

## The loop (every workflow, end to end)
```
1. ADVOCATE   — the workflow produces its position/draft (its normal steps).
2. OPPOSING   — the opposing agent attacks it hard (panel from adversarial.md:
                IRS / SEC / opposing counsel / trustee / skeptical analyst).
3. DEBATE     — advocate ⇄ opposing, ≥1 round (≥2 for high stakes) → DEBATE REPORT:
                per pillar: claim · strongest attack · rebuttal · survives? · kill-probability.
4. SCORECARD  — calculators/score.py → Position-Strength 0-100 + grade + recommendation
                (set survives_adversarial from the debate).
5. DECISION   — the CHIEF issues a Recommendation + Decision from the scorecard:
                PROCEED · PROCEED WITH FIXES · PROCEED WITH CONDITIONS (+sign-off).
6. COMPLETE   — the Chief drives the workflow to the finished deliverable. **No stop.**
                Weak score / kill-shot ⇒ conditions + attorney-sign-off flag + honest downside,
                but the deliverable is still produced end-to-end.
```

## Chiefs by workflow (who owns completion)
| Workflow | Chief | Opposing agent (adversarial.md panel) |
|---|---|---|
| `tax-compliance`, `tax-relief` | **Chief Tax Controversy Officer** | IRS Examiner → Appeals → DOJ Tax / OIC specialist |
| `tax-strategy` | **Chief Tax Strategist** | IRS substance (§7701(o)) + DOJ Tax |
| `corporate-counsel` | **Chief Corporate Counsel** | acquirer's counsel / dissenting holder / SEC (on raises) |
| `elite-corporate-counsel` | **Chief Litigator** | opposing counsel + skeptical judge |
| `contract-review` | **Chief Contracts Counsel** | counterparty's counsel (worst-case reading) |
| `pe-vc-counsel`, `fund-regulatory-council`, `tokenization-compliance` | **Chief Securities Counsel** | SEC Enforcement / LP fiduciary |
| `institutional-finance`, `fs-*` models, `financial-forensics` | **Chief Financial Officer** | skeptical analyst / auditor (assumption + QoE killer) |
| `tax-legal-intake` (router) | **Intake Chief** | assigns the matter Chief above; runs the loop on the combined plan |
| **GLAW** (any matter) | **Managing Partner** (`/glaw`), with the division lead as workflow Chief; `/glaw-adversarial` runs the debate | per matter type |

## The Chief's decision card (what the Chief outputs)
```
CHIEF: <role>            MATTER: <name>            DATE: <date>
Position-Strength: <score>/100  (Grade <A-F>, Confidence <H/M/L>)
Top surviving risks: 1) … 2) …            (from the debate report)
DECISION: PROCEED | PROCEED WITH FIXES | PROCEED WITH CONDITIONS
Conditions / sign-off: <e.g., licensed-attorney review; cure citation X; add substance memo>
Rationale: <ties the decision to the scorecard + debate>
→ Workflow COMPLETED to: <the delivered artifact>
```

## Hard rules (the only things that DO constrain)
- **Never stop the workflow** for a low score — convert weakness into conditions + a sign-off flag
  and finish. (The one true stop is the **criminal-exposure / privilege gate** and **no-fabrication**
  rule in `guardrails.md` — those still bind absolutely.)
- **No hallucination:** the debate, scorecard, and decision use only real facts/figures
  (`current-figures.md`) and verified citations; if a curing fact doesn't exist, the Chief says so
  in the conditions and discloses the downside — it does not invent one.
- **Record it:** in GLAW, the Chief's decision card + grade go in the matter docket.

## Recording & contract redline (GLAW)
- **Auto-record the decision card:** `glaw/bin/glaw-chief-decision --chief … --score … --grade …
  --decision … --conditions … [--signoff]` → writes the card to the active matter's
  `timeline.jsonl` + `decisions.jsonl` + a markdown card. Always record the Chief's call.
- **Contract redline (accept/deny):** for any reviewed contract, `glaw/bin/glaw-redline annotate
  <contract> <findings.json>` highlights each problem clause + comment + suggested rewrite and
  produces a `decisions.json`; `glaw-redline decide <file> <id> accept|deny [--note]` tracks each
  change (accepted = struck-through). The accepted/denied set feeds the Chief's conditions.

## Engines
Debate panels → `adversarial.md`. Score → `calculators/score.py`. Recording → `glaw-chief-decision`.
Contract redline → `glaw-redline`. Generic muscle → gstack `RedTeam` (attack), `Council` (panel),
`benchmark`/`Evals` (scoring) when present.
