# What CI runs (GLAW Doctor workflow)

Every push to main and every pull request runs `.github/workflows/ci.yml`. Each step fails the
build on its own; nothing is swallowed with `|| true` or a negated pipeline.

| Step | What it proves | Fails when |
|---|---|---|
| Syntax check (`scripts/ci/syntax-check.sh`) | EVERY tracked shell and Python source file parses (`git ls-files`: `.sh`/`.bash`/`.py`, plus extensionless files with a bash/sh/python shebang; 199 shell + 419 Python on 2026-12-18). Exclusions only in `scripts/ci/syntax-exclude.txt` with a reason, printed every run (none today) | any file does not parse, git can't list the files, or zero files are found |
| Deploy skills + `glaw-doctor` (core) | skills install to `~/.claude/skills` and `~/.codex/skills`; doctor's skill, tool-smoke and dangling-reference checks | doctor reports a failure, or `glaw-setup` finds two definitions for one install name |
| Policy contract gate | `bin/glaw-policy check` | policy contract broken |
| Bookkeeping doctor + engine tests | `bin/glaw-bookkeeping-doctor`, `lib/bookkeeping/test_*.py` | any bookkeeping check or test fails |
| Zero third-party package guard (`scripts/ci/dependency-guard.sh`) | package manifests only in the side apps listed in `scripts/ci/package-manifest-allowlist.txt`; no third-party Python imports in the core | either check fails (independently), or a scan itself errors (`find` or `grep` exit > 1, missing allowlist, no core directory): a scanner failure is never read as "nothing found" |
| npm side apps (job `npm-apps`, one per app, Node 24) | `npm ci` from the lockfile (an app with dependencies and no lockfile fails), then: control-plane `astro check` + `astro build`; x402 `node --test`; judicial-mesh Worker `tsc --noEmit` + `vitest run`; its dashboard `astro check` + `astro build`; hanke-economics `tsc --noEmit` + `node --test`; property-claims `tsc --noEmit` + `node --test`; training-gym `node --test` | install, type check, build or a test fails |
| Full regression suite (`test/run-all.sh`) | every `test/*.sh`, each with its own scratch `HOME` and `GLAW_HOME` | any test fails |

`glaw-doctor` (core mode) also runs a subset of `test/*.sh`; the full suite runs them all again
with isolated state, so a test is never covered only indirectly.

Skipping a test in CI needs a line in `test/SKIP_IN_CI.txt`: `<file>  <reason>`. Skipped tests are
printed with the reason on every run. As of 2026-12-17 the list is empty: all tests run.

Not run in CI: `evals/operations/*` (load, chaos and restore runners that need a live target) and the
npm apps' local Wrangler smoke tests (`control-plane` `test:local`, judicial-mesh `smoke:local`), which
need a running local Worker.

Proof the gates fail: `test/ci_guards_test.sh` (syntax and dependency guards on bad fixtures),
`test/run_all_propagates_test.sh` (one failing test fails the run), `test/setup_conflict_test.sh`
(two definitions of one name fail setup), `test/stage_gate_fail_closed_test.sh` (no checker, no
stage change).
