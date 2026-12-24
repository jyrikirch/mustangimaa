# Approval gate: iteration 5
**VERDICT: PASS** · Date: 2026-12-24 · Decision ID: FDA813C5-4F2C-491E-826A-9D5834B543EB

## Justification
Iteration 5 is the extra round the human allowed (550D8D90) to repair the CI install script and correct the voice licence
records. Both are done, and I found no other change outside `.factory/`. The locked NFR-011 test was changed only as
the human allowed (776DBE82), and the lock matches. All local suites are green, the review scan is VERIFIED, and my own
scan is COMPLETE, identical and triaged. No critical finding is open. The only high finding is SEC-F-1, which the human
accepted for version 1 (B962569E). The UI review was skipped (no web interface), and I accept the stub under orchestrator
decision 2CBDA235-A54C-4DA3-95DE-00A20799F790.

**What this PASS does not prove:** the repaired install script has not run on GitHub, and the `release` job has never
run there. I read the script but did not run it; the only run is the developer's, on a Windows 11 PC. CI cannot run on
these changes before they are committed, so green CI is merge condition 2, not a rework item. The merge also waits for
the human's manual checks (condition 4).

## Verification performed (paste the commands and their summary output)
- **Change list.** `git diff --name-only cd67629` plus untracked files equals the orchestrator's list (compared before
  my own scan added files). Outside `.factory/`: `JUHEND.md`, `LICENSE` (already in commit e6a3832), `LITSENTSID.txt`,
  `RUNBOOK.md`, `assets/ASSETS.csv`, `tests/acceptance/.lock`, `tests/acceptance/static/content.test.mjs`,
  `tools/ci/install-godot.sh`, `tools/release/sbom.mjs`, `tools/voice/make_voice.py`. No game code, workflow, Renovate
  config or requirement changed.
- **Sign-off.** `signoff-hash.sh mustangimaa` printed
  `requirements_sha256=6968e5338d9759340194cbb0291ba1d1ee38db4386323bbb8967049202cdd04a` and `prototype_sha256=none`.
  Both equal SIGNOFF.json and human decision 968CBDD7. REQUIREMENTS.md is `SIGNED_OFF`, version 1. `review-edits/` is empty.
- **UI review stub: valid.** `state.json` has `web:false`. SIGNOFF.json has `web:false`, `prototype_sha256:"none"` and
  version 1, as in the stub. 24E51609 is orchestrator, stage `prototype`, 06:19:55Z, before `signed_at` 06:25:02Z.
  2CBDA235 is orchestrator, stage `review`, iteration 5. The heading names iteration 5, and Findings reads
  `None (critical=0, high=0)`.
- **Order (local time).** Dev report 09:39:12; ui 09:42:06; ux 09:43:26; code 09:45:03; security 09:45:57;
  architecture 09:47:13.
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 17 of 17 `OK`. The lock diff changes one hash, `content.test.mjs`.
- **Lint/typecheck.** `checked 28 scripts, 0 with errors` (Godot `4.8.stable.official.6b1d9928d`).
- **Unit.** `==== Unit tests: 46 tests, 0 failed checks ====`
- **Acceptance (game).** `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====` (rc=0)
- **Acceptance (static).** `tests 27 · pass 26 · fail 0 · skipped 1` (NFR-007, exe size, runs in the release job).
- **Voice guard.** `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders` (rc=0)
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest,
  so the audit does not apply; the scan agrees (`npm-audit not_applicable`).
- **Review scan.** `scan.mjs --verify …/scans/review`:
  `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `scan.mjs … --out …/scans/gate`: `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1
  and trivy 0.77.0 ran at their pins, canaries detected; tree `45c1be125a1a`, config `4be08d7bc10a`.
- **Compare.** `only in …/review: none` · `only in …/gate: none`
- **Triage.** `TRIAGED: every finding ID appears in the report`
- **SCAN-133d25ca (blocking), checked by me: false positive.** `.github/security-scan/scan.mjs:46` calls `spawnSync` with an
  argument array and no shell option. The file's sha256 `39952487f189…` equals the factory copy's.
- **`ci-scan-*` findings:** 0.
- **Cloudflare guides.** `shasum -a 256 -c SHA256SUMS`: all 9 files `OK`.
- **CI on pull request 1** (`gh pr view 1`): head `e6a3832`, `test` FAILURE, `scan` SUCCESS, `release` SKIPPED. This is the
  run before the fix. It also confirms the evidence for closing SEC-F-10.
- **Install script (read, not run).** Both SHA-512 checks still come before extraction, under `set -euo pipefail`. `tar.exe`
  is called by its System32 path; on this PC it is `bsdtar 3.8.9`. The launcher uses `exec` and `"$@"`, so exit codes pass
  through. Every CI step that calls `godot` uses bash.
- **Licence test (read).** The exception needs the path to be exactly `voice/` and the licence exactly `CC-BY-NC-SA-4.0`.
- **Licence records.** All project records name CC-BY-NC-SA-4.0. `TO BE CONFIRMED` is gone from `ASSETS.csv` and
  `LITSENTSID.txt`. `sbom.mjs` prints `"id": "CC-BY-NC-SA-4.0"`. I did not check the online model card.
- **Decisions log.** Every high-risk decision has a rationale or a human answer. The voice licence risk is accepted in
  389EC9B3.
- **Not checked.** The guard blocks `gh api` for this role, so branch protection rests on 7E203B08 (condition 3).

## Process checklist
- [x] Requirements signed off
- [x] Traceability complete (the NFR-011 row does not yet mention the voice exception: CODE-14, low)
- [x] Lock intact
- [x] Dev report, covering both rework items (the iteration-4 verdict was PASS, so it had no rework list)
- [x] 5 reviews for this iteration. Four are substantive; the UI review is a valid stub. The security review has the full
  findings table, OWASP A01-A10, SMB-AI-1 to 8 and the Cloudflare coverage. The UX review ran no new playtest, which is
  acceptable because no game code changed.
- [x] Tests green locally
- [x] No unaccepted MUST failures. SMB-APP-4 fails and is accepted for version 1 (B962569E).

## Open critical/high findings
| Source ID | Reviewer | Status | Severity | Summary |
|---|---|---|---|---|
| SEC-F-1 | security | confirmed, risk accepted by the human for version 1 (B962569E) | high, not blocking | No written threat model (SMB-APP-4). |

No critical finding, and no high `needs_validation` finding now or in iteration 4. I checked the medium findings against the
SEV scale and agree with their levels.

## Remediation Checklist (REWORK)
Not applicable: the verdict is PASS.

Coverage: SEC-F-1 and SMB-APP-4 are human-accepted. No test fails locally. The CI `test` failure on `e6a3832` is addressed in
this iteration and settled by merge condition 2.

## Merge conditions
| # | Condition | How the orchestrator checks it | Needs the human? |
|---|---|---|---|
| 1 | The committed files are the ones this gate checked | `git status --porcelain -- . ':!.factory'` is empty. `git diff --name-only e6a3832 HEAD -- . ':!.factory'` lists exactly the nine files below, and `git rev-parse HEAD:<file>` starts with the given blob ID for each. | no |
| 2 | CI is green on that commit | The PR's `headRefOid` equals the pushed commit, and `gh pr checks <pr>` shows `test` and `scan` passing. The work is on branch `iteration-5`; the head of PR 1 was still `e6a3832`. | no |
| 3 | `main` requires `test` and `scan` | `gh api repos/jyrikirch/mustangimaa/branches/main/protection --jq .required_status_checks.contexts` lists both | no |
| 4 | The manual release checks are done:<ul><li>physical gamepad: walking, Y for the menu, A to jump without pausing</li><li>real-mouse hover read-aloud after 0.5 s</li><li>NFR-008 frame rate on the minimum PC</li><li>a kill during autosave</li><li>a read-only USB stick</li><li>a second PC</li><li>listening to voice samples, hooves, music and ambience</li><li>a Windows 10/11 smoke test</li></ul> | A human decision newer than 348824AB says the checks are done and gives the result of each. The licence part of 348824AB is settled by 389EC9B3. | **needs the human**: hardware and listening; 348824AB says to wait |

Blob IDs for condition 1: `JUHEND.md` 9e031533 · `LITSENTSID.txt` c86eb65d · `RUNBOOK.md` 2b975339 · `assets/ASSETS.csv`
ca0c588e · `tests/acceptance/.lock` 2e53e870 · `tests/acceptance/static/content.test.mjs` fd3a4f7c ·
`tools/ci/install-godot.sh` 0cd4e110 · `tools/release/sbom.mjs` 9bdb35c1 · `tools/voice/make_voice.py` f580825e

**If CI fails again:** 550D8D90 already allows further small CI fixes in this round. This PASS does not cover the changed
files, so the reviews and this gate must run again after such a fix.

**After the merge (not a condition):** the first `release` run is unproven. Check that it publishes all five files:
the exe, its `.sha256`, the SBOM, `LITSENTSID.txt` and `JUHEND.md`. A failure there leaves `main` without a release.

## Escalation (ESCALATE): a decision card
Not applicable: the verdict is PASS.

## Follow-ups accepted (medium/low)
New in iteration 5:
- **UX-24 (medium):** the guide's download steps leave out `LITSENTSID.txt`, so the game folder can lack the licence and
  attribution that NFR-011 expects there. Do this first; it matters more with the new voice licence.
- **CODE-13 = ARCH-23 (low):** `sbom.mjs:36` lost `CC-BY-4.0` when the new licence was added. ARCH-23 also asks for the game's
  own licence in the SBOM.
- **CODE-14 (low):** note the voice exception in the NFR-011 traceability row (test-designer, with CODE-12).
- **ARCH-24 (low):** a short ADR on GPL-3.0 code with non-commercial voices in one exe, and `LICENSE` in the release. Whether
  others may redistribute the combined exe is an open legal question.
- **ARCH-25 (low):** the `test` job downloads export templates it does not need, and the script header is wrong about
  Renovate patch versions.
- **UX-25, UX-26 (low):** simpler licence text for parents; typo "panda" at `JUHEND.md:69`.

Carried over:
- **UX:** UX-10, UX-11, UX-20, UX-21 (medium); UX-22, UX-23 (low); UX-6, UX-7, UX-9, UX-13, UX-14, UX-15 (low to medium).
- **Architecture:** ARCH-4 (medium, see condition 2; record real job durations after the first release); ARCH-16 (medium, voice
  manifest); ARCH-15 (now low); ARCH-5 to 8, 11 to 13 and 17 to 22 (low). ARCH-14 is closed by 389EC9B3.
- **Security:** SEC-F-1 (high, accepted: write ADR-004 before version 2); SEC-F-2 and SEC-F-9 (medium); SEC-F-6, SEC-F-8,
  SEC-F-11 and SEC-F-12 (low). SEC-F-10 is closed.
- **Code:** CODE-1 and CODE-8 (medium); CODE-3 to 7 and CODE-9 to 12 (low).
- **CI time:** tighten the release timeout to meet the 60-minute target (C2A2D14E accepts 75 minutes for version 1).

VERDICT: PASS
