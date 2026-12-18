# Adversarial Engine — aggressive debate + RED→BLUE (suite-wide)

The elite standard: **no position ships until it has survived a hostile attempt to destroy it.**
Every suite skill (`tax-*`, `corporate-counsel`, `elite-corporate-counsel`, GLAW seats, the
`fs-*` outputs) routes its draft through this before delivery. Pair with `calculators/score.py` —
the debate produces the `survives_adversarial` input the score engine gates on.

> Compose with the generic gstack engines when present: `RedTeam` (attack), `Council`
> (multi-perspective panel), `careful`/`guard` (discipline). This file is the **domain** layer
> (IRS/SEC/opposing counsel/trustee) those generic engines don't supply.

## Rules of engagement (be ruthless)
1. **The attacker's job is to WIN, not to be fair.** Argue the other side's strongest case; default
   every uncertain call **against** our position. No collegial softening.
2. **Attack facts, law, procedure, and numbers** — standing, statute of limitations, missing
   elements, weak citations, unsupported assumptions, economic-substance failure, arithmetic.
3. **Quantify the kill.** Each attack states: what it breaks, how likely it succeeds (High/Med/Low),
   and what evidence would change the call.
4. **Then rebuild (BLUE).** Keep only what survives; cut or fix the rest; restate the position with
   the weaknesses cured. **Nothing survives by default.**
5. **A neutral arbiter rules** on what the record actually proves vs. speculation, and applies the
   burden of proof.

## The panels (pick by matter type)

| Matter | RED attackers (aggressive) | Neutral arbiter |
|---|---|---|
| **Litigation / dispute** | Opposing counsel · trial judge (skeptical) · defense expert | Judge (rules on the record) |
| **Tax position / planning** | **IRS Examiner** → **IRS Appeals** → **DOJ Tax** (willfulness/§7701(o) substance, penalties) | Tax Court judge |
| **Tax relief / OIC** | IRS Offer Specialist (RCP attack — "you can pay more") | Settlement officer |
| **Corporate / governance / M&A** | Acquirer's counsel · dissenting shareholder · *Tornetta*-style fairness challenger | Chancellor |
| **Securities / fund** | **SEC Enforcement** · short-seller · LP fiduciary challenger | ALJ / examiner |
| **Restructuring / creditor** | Bankruptcy trustee (§548 avoidance) · creditors' committee | Bankruptcy judge |
| **Financial model / valuation** | Skeptical analyst / auditor (assumption-killer, QoE adjustments) | Investment-committee chair |
| **Contract** | Counterparty's counsel (worst-case reading of every clause) | Arbitrator |
| **Investigation / fraud** | Defense counsel trying to DESTROY the case (already `forensic-case-investigator`) | Grand-jury skeptic |

## The debate loop (multi-round, not one pass)
```
ROUND 1  RED: strongest attack on each pillar of the position (rank by kill-probability)
ROUND 2  BLUE: rebut or concede each attack; cite/evidence the rebuttal
ROUND 3  RED: counter the rebuttals; find the residual weakness
ARBITER: rule pillar-by-pillar → SURVIVES / WOUNDED / KILLED + the burden analysis
BLUE FINAL: rebuild the position using only SURVIVES/curable pillars; list the kill-shots removed
```
Run ≥2 RED rounds for high-stakes matters; escalate the panel (add DOJ Tax / SEC Enforcement) as
exposure rises. Use a **diverse-lens panel** (correctness, procedure, ethics, economics) rather
than N identical attackers.

## Output → feeds the score engine
Produce, per pillar: `claim · strongest attack · survives? (Y/WOUNDED/N) · kill-probability ·
what-would-change-it`. Then set **`survives_adversarial` (0–10)** for `score.py` (10 = unbroken
after 2 RED rounds; <5 = a credible kill stands → rework or KILL).

## Hard rule
If a kill-shot stands and can't be cured with real facts (no fabrication — `guardrails.md`), the
position **does not ship** — say so plainly and give the honest downside. Elite means losing the
argument *here*, in private, before a real adversary does.
