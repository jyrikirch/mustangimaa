# Approval gate: iteration 5 (repeated after the second CI fix)
**VERDICT: PASS** · Date: 2026-12-24 · Decision ID: F8420C2F-0C82-4594-B359-D2B1CD10474A

This replaces the PASS FDA813C5, which covered commit `ec3ca18`. It covers `ec3ca18` plus the uncommitted changes to
`.github/workflows/ci.yml` and `RUNBOOK.md`.

## Justification
The only changes outside `.factory/` are the static-test command in both CI jobs and the matching line in `RUNBOOK.md`. The
human allowed further small CI fixes in this round (550D8D90). The fix addresses the failure I read in the CI log, and
it fails when no test file matches. All local suites are green, the review scan is VERIFIED, and my own scan is COMPLETE,
identical and triaged. No critical finding is open. The only high finding is SEC-F-1, which the human accepted for version 1
(B962569E). The missing NFR-008 benchmark scene is a real gap in a signed-off requirement. I agree it is medium, and the human
accepted it for version 1 with a manual measurement (093CC2C5). The UI review was skipped (no web interface); I accept the
stub under orchestrator decision 1A1E9FD0-05AC-445F-8929-39CC3D7A8138.

**What this PASS does not prove:** the new command has not run on Node 24, because this PC has Node 26.13.0. The voice check
and the whole `release` job have never run on GitHub. CI can only run after the commit, so green CI is merge condition 2.

## Verification performed (paste the commands and their summary output)
- **Change list.** `git status --porcelain` and `git diff --name-only ec3ca18` both gave the orchestrator's 17 paths (checked
  before my own scan wrote files). I read both non-`.factory` diffs in full: no trigger, permission, action pin or job
  dependency changed.
- **Sign-off.** `signoff-hash.sh mustangimaa` printed
  `requirements_sha256=6968e5338d9759340194cbb0291ba1d1ee38db4386323bbb8967049202cdd04a` and `prototype_sha256=none`.
  Both equal SIGNOFF.json and human decision 968CBDD7. REQUIREMENTS.md is `SIGNED_OFF`, version 1. `review-edits/` is empty.
- **UI review stub: valid.** `state.json` has `web:false`. SIGNOFF.json has `web:false`, `prototype_sha256:"none"` and version
  1, as in the stub. 24E51609 is orchestrator, stage `prototype`, 06:19:55Z, before `signed_at` 06:25:02Z. 1A1E9FD0 is
  orchestrator, stage `review`, iteration 5. The heading names iteration 5, and Findings reads `None (critical=0, high=0)`.
- **Order (local time).** Dev report 10:04:09; ui 10:06:18; ux 10:07:40; code 10:09:32; architecture 10:10:20; security 10:11:17.
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 17 of 17 `OK`.
- **Lint/typecheck.** `checked 28 scripts, 0 with errors`
- **Unit.** `==== Unit tests: 46 tests, 0 failed checks ====`
- **Acceptance (game).** `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====` (rc=0)
- **Acceptance (static), new CI command, Node 26.13.0.** `tests 27 · pass 26 · fail 0 · skipped 1` (NFR-007, exe size, runs in
  the release job).
- **Empty pattern**, run with `bash --noprofile --norc -eo pipefail`: `no match: tests/acceptance/static/*.nomatch.mjs`, rc=1.
- **Voice guard.** `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders` (rc=0)
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest, so
  the audit does not apply; the scan agrees (`npm-audit not_applicable`).
- **Review scan.** `scan.mjs --verify …/scans/review`:
  `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `scan.mjs … --out …/scans/gate`: `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1 and
  trivy 0.77.0 ran at their pins, canaries detected; tree `4e87b8bbecba`, config `4be08d7bc10a`.
- **Compare.** `only in …/review: none` · `only in …/gate: none`
- **Triage.** `TRIAGED: every finding ID appears in the report`
- **SCAN-133d25ca (blocking), checked by me: false positive.** `.github/security-scan/scan.mjs:46` calls `spawnSync` with an
  argument array and no shell option. The file's sha256 `39952487f189…` equals the factory copy's.
- **`ci-scan-*` findings:** 0.
- **Cloudflare guides.** `shasum -a 256 -c SHA256SUMS`: all 9 files `OK`.
- **CI on pull request 2** (`gh run view 51540135065`, head `ec3ca18`): `scan` success. In `test`, the lock, Godot install,
  import, lint, unit and game acceptance steps succeeded. The static step failed: `Cannot find module
  'D:\a\mustangimaa\mustangimaa\tests\acceptance\static'`, `Node.js v24.24.0`. The voice check and `release` were skipped.
- **Traceability.** All 50 FR/NFR/SEC IDs in REQUIREMENTS.md appear in TRACEABILITY.md. NFR-008 is `MANUAL` with a reason, but the
  row cites a benchmark scene that does not exist.
- **NFR-008 gap.** My search for benchmark, frame-time and FPS code in `src`, `tools`, `tests`, `project.godot` and `RUNBOOK.md`
  found nothing.
- **Decisions log.** Every high-risk decision has a rationale or a human answer.
- **Not checked.** The guard blocks `gh api` for this role. Branch protection rests on the orchestrator's check today and
  7E203B08 (condition 3).

## Process checklist
- [x] Requirements signed off
- [x] Traceability complete (the NFR-008 and NFR-011 rows need the corrections listed under follow-ups)
- [x] Lock intact
- [x] Dev report, covering both original items and the second CI fix (the previous verdict was PASS, so it had no rework list)
- [x] 5 reviews for this iteration. Four are substantive; the UI review is a valid stub. The security review has the full
  findings table, OWASP A01-A10, SMB-AI-1 to 8 and the Cloudflare coverage. The UX review ran no new playtest, which is
  acceptable because no game code changed.
- [x] Tests green locally (`test` on GitHub is still red on `ec3ca18`: condition 2)
- [x] No unaccepted MUST failures. SMB-APP-4 fails and is accepted for version 1 (B962569E).

## Open critical/high findings
| Source ID | Reviewer | Status | Severity | Summary |
|---|---|---|---|---|
| SEC-F-1 | security | confirmed, risk accepted by the human for version 1 (B962569E) | high, not blocking | No written threat model (SMB-APP-4). |

No critical finding, and no high `needs_validation` finding now or in iteration 4. Two mediums came closest to the high
definition, and I keep both at medium:
- **SEC-F-2:** needs a compromise of the official Godot release that stays unnoticed for 3 days, an unlikely precondition.
- **ARCH-26 = CODE-15 (NFR-008):** involves no security control or data, and the targets can still be measured by hand.

## Remediation Checklist (REWORK)
Not applicable: the verdict is PASS.

Coverage: SEC-F-1 and SMB-APP-4 are human-accepted. No test fails locally. The CI `test` failure on `ec3ca18` is addressed in
this change and settled by merge condition 2.

## Merge conditions
| # | Condition | How the orchestrator checks it | Needs the human? |
|---|---|---|---|
| 1 | The committed files are the ones this gate checked | `git status --porcelain -- . ':!.factory'` is empty. `git diff --name-only e6a3832 HEAD -- . ':!.factory'` lists exactly the ten files below, and `git rev-parse HEAD:<file>` starts with the given blob ID for each. | no |
| 2 | CI is green on that commit | The `headRefOid` of pull request 2 equals the pushed commit, and `gh pr checks 2` shows `test` and `scan` passing. In the `test` log, the static step's summary shows 27 tests and 0 failures. | no |
| 3 | `main` requires `test` and `scan` | `gh api repos/jyrikirch/mustangimaa/branches/main/protection --jq .required_status_checks.contexts` lists both | no |
| 4 | The manual release checks are done:<ul><li>NFR-008 on the minimum PC (4 cores, 8 GB, Iris Xe): at least 30 frames per second while riding, on low quality at 1920x1080, and at most 15 s from an SSD to the start screen; record both numbers and the PC</li><li>physical gamepad: walking, Y for the menu, A to jump without pausing</li><li>real-mouse hover read-aloud after 0.5 s</li><li>a kill during autosave</li><li>a read-only USB stick</li><li>a second PC</li><li>listening to voice samples, hooves, music and ambience</li><li>a Windows 10/11 smoke test, with nothing left in `%APPDATA%` after a windowed session</li></ul> | A human decision newer than 093CC2C5 says the checks are done and gives the result of each, with the NFR-008 numbers. A number that misses its target is not covered by 093CC2C5 and goes back to the human. | **needs the human**: hardware and listening; 348824AB and 093CC2C5 say so |

Blob IDs for condition 1: `.github/workflows/ci.yml` 8df55837 · `JUHEND.md` 9e031533 · `LITSENTSID.txt` c86eb65d ·
`RUNBOOK.md` 7151a349 · `assets/ASSETS.csv` ca0c588e · `tests/acceptance/.lock` 2e53e870 ·
`tests/acceptance/static/content.test.mjs` fd3a4f7c · `tools/ci/install-godot.sh` 0cd4e110 · `tools/release/sbom.mjs` 9bdb35c1 ·
`tools/voice/make_voice.py` f580825e

**If CI fails again:** 550D8D90 allows further small CI fixes in this round, but this PASS does not cover the changed files, so
the reviews and this gate must run again.

**After the merge (not a condition):** the first `release` run is unproven. Check that it publishes all five files: the exe, its
`.sha256`, the SBOM, `LITSENTSID.txt` and `JUHEND.md`. A failure there leaves `main` without a release.

## Escalation (ESCALATE): a decision card
Not applicable: the verdict is PASS.

## Follow-ups accepted (medium/low)
New in this repeat:
- **ARCH-26 = CODE-15 (medium):** build the NFR-008 benchmark scene after version 1 (093CC2C5), and correct the NFR-008
  traceability row now, so it does not cite a scene that does not exist (test-designer).
- **ARCH-27 (low):** use one Node major on the PC and in CI, and name it in `RUNBOOK.md`. The difference hid this CI failure.
- **ARCH-28 = CODE-16 (low):** `tests/acceptance/README.md` (locked) and `TRACEABILITY.md` still show the folder command that fails
  on Node 24 (test-designer, through the locked-test procedure).

From earlier in iteration 5:
- **UX-24 (medium):** the guide's download steps leave out `LITSENTSID.txt`, so the game folder can lack the licence and
  attribution that NFR-011 expects there. Do this first; it matters more with the non-commercial voice licence.
- **CODE-13 = ARCH-23 (low):** `sbom.mjs:36` lost `CC-BY-4.0`. ARCH-23 also asks for the game's own licence in the SBOM.
- **CODE-14 (low):** note the voice exception in the NFR-011 traceability row (with CODE-12).
- **ARCH-24 (low):** a short ADR on GPL-3.0 code with non-commercial voices in one exe, and `LICENSE` in the release. Whether
  others may redistribute the combined exe is an open legal question.
- **ARCH-25 (low):** the `test` job downloads export templates it does not need, and the script header is wrong about Renovate
  patch versions.
- **UX-25, UX-26 (low):** simpler licence text for parents; typo "panda" at `JUHEND.md:69`.

Carried over:
- **UX:** UX-10, UX-11, UX-20, UX-21 (medium); UX-22, UX-23 (low); UX-6, UX-7, UX-9, UX-13, UX-14, UX-15 (low to medium).
- **Architecture:** ARCH-4 (medium, see condition 2; record real job durations after the first release); ARCH-16 (medium, voice
  manifest); ARCH-5 to 8, 11 to 13, 15 and 17 to 22 (low).
- **Security:** SEC-F-1 (high, accepted: write ADR-004 before version 2); SEC-F-2 and SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-11
  and SEC-F-12 (low).
- **Code:** CODE-1 and CODE-8 (medium); CODE-3 to 7 and CODE-9 to 12 (low).
- **CI time:** tighten the release timeout to meet the 60-minute target (C2A2D14E accepts 75 minutes for version 1).

VERDICT: PASS
