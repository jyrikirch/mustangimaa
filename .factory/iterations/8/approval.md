# Approval gate: iteration 8 (requirements version 4)
**VERDICT: PASS** · Date: 2026-12-25 · Decision ID: 2DB9BC91-48D5-4F16-8520-92AD5A38EC8F

It covers commit `f72f95459989ce9eabaf19011a769367d09523c7` (branch `iteration-8`, draft pull request 3), scan tree `ef6a22f2e0a3`,
game hash `2f00730cb65ce4b5b316b4f5f5eab3e0c0deede35e79dafa57852b0e87cda46b`.

## Justification
The three must criteria that stopped iteration 7 are now met, and new locked tests check them: picture hints at all 22 stages, skipping
explanations by mouse, key and gamepad, and whole reins from hand to mouth. Every suite passes in my own run, GitHub CI is green on this
commit, both scans agree and are triaged, and no reviewer has a critical or high finding. The medium and low findings are listed as follow-ups.

**PASS does not release the game.** The merge and the release wait for the human's yes to the final pictures, video and speed, and for the
manual checks (conditions 1 and 2).

The UI review was skipped (no web interface). I accept the stub under orchestrator decision A78B536F-A510-426F-A111-F398F89CECAE.

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh --dir` printed `requirements_sha256=ced5d41d7bf1e6c37bb5f2c0124ab79dc72d9b136ddfd8db28e332de720ff235`,
  `prototype_sha256=none`. Both equal SIGNOFF.json and human decision B284E468. REQUIREMENTS.md is `SIGNED_OFF`, version 4; only the
  nervous-horse sentence (FR-020 AC-3) changed. `review-edits/` is empty.
- **UI review stub: valid.** `web:false` in `state.json` and SIGNOFF.json, version 4 in both. 7FC24F00 is orchestrator, stage `prototype`,
  04:32:14Z, before `signed_at` 04:33:21Z. A78B536F is orchestrator, stage `review`, iteration 8. Findings reads `None (critical=0, high=0)`.
- **Order (local time).** Dev report 07:53:39; ui 08:03:23; ux 08:13:14; code 08:13:57; architecture 08:13:59; security 08:15:34.
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 35 of 35 `OK`. The human approved the changed locked tests (A6577A6F).
- **Lint/typecheck.** `checked 60 scripts, 0 with errors`
- **Unit.** `==== Unit tests: 86 tests, 0 failed checks ====`
- **Acceptance (game, 3D, screens), one run.** `==== Acceptance summary: 221 tests, 221 passed, 0 failed ====`
- **Acceptance (static)**, with the developer's exe, benchmark and pictures: `tests 53 · pass 53 · fail 0 · skipped 0`
- **Voice check.** `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest, so the audit
  does not apply.
- **GitHub CI, run 51735668908 on `f72f954`:** `test` pass (3m7s), `scan` pass (1m21s), `plan` and `release` skipped on a pull request. Its log
  has `221 tests, 221 passed`, `86 tests, 0 failed checks`, static `pass 50, skipped 3` (they need outside files), `SCAN COMPLETE: findings=0`.
- **Review scan.** `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 at their pins, canaries
  detected; config `4be08d7bc10a`.
- **Compare.** `only in …/review: none` · `only in …/gate: none`
- **Triage.** `TRIAGED: every finding ID appears in the report`
- **SCAN-133d25ca (blocking), checked by me: false positive.** `run()` in `.github/security-scan/scan.mjs` calls `spawnSync` with an argument
  array and no shell. That file and `scanners.json` have the same SHA-256 as the factory's copies.
- **`ci-scan-*` findings:** 0.
- **Cloudflare guides.** I computed the hashes with `sha256sum` and compared them with `SHA256SUMS`: all 9 listed files match.
- **Release rules.** `plan.mjs --root .` answers `hold`, "the user has not said yes to anything yet". `approvals.json` has no records.
- **Traceability.** Every FR, NFR and SEC ID in REQUIREMENTS.md has a row.
- **Benchmark file.** On "madal": pony course 125.0, jump 100.2, meadow course 107.6 frames per second (limit 30). Start screen after 5.19 s
  (limit 15). "keskmine" is at least 47.5 in every view. Other programs were running, so a quiet PC should not do worse.
- **Decisions log.** Every decision marked high or critical has a rationale.
- **The tree.** Outside `.factory/`, `git status` lists nothing. The branch contains all of `origin/main`.

### The three gaps of iteration 7
| Gap | What I checked | Result |
|---|---|---|
| Picture hints (FR-011 AC-3) | Code of `hint()`, the UX reviewer's screenshots of a shape task and of a clock at 10:00, the test over all 22 stages | Met |
| Skipping without a mouse (FR-018 AC-3, NFR-003) | The `skip` action (E, gamepad X), the screenshot of the riding explanation, the screen test with mouse, key and gamepad | Met |
| Whole reins (FR-031 AC-4, AC-7) | Pictures 8, 10 and 11; the 3D test for horse and pony in walk, trot, canter, clean jump and knocked-down rail | Met. The loose piece is gone. In the jump the dark rein crosses the black mane and is hard to see there. |

**Not checked:** I did not play the game, watch the video, run the exe or listen to sound. The guard refused enlarged picture crops and the
GitHub API, so I did not check branch protection. `plan`, `release` and the follow-up issue have never run on GitHub.

## Process checklist
- [x] Requirements signed off · [x] Traceability complete · [x] Lock intact
- [x] Dev report: it answers checklist items 1 to 3 and 5 to 7 (item 4 was the test-designer's, and it is done)
- [x] 5 reviews for this iteration: four substantive, one valid UI stub. The security review has the full findings table, OWASP A01-A10,
  SMB-AI-1 to 8 and the Cloudflare coverage.
- [x] Tests green · [x] No MUST failures

## Open critical/high findings
None, confirmed or `needs_validation`, and none was open in iteration 7.

Severities I re-checked:
- **SEC-F-17: medium stands.** I followed `decide()` in `plan.mjs` and agree with the path. It needs a withdrawn engine update, a new approved
  game and another merge of the same engine version. The first release always needs its own yes.
- **SEC-F-2, SEC-F-9: medium stands.** The first needs a compromised official Godot release that stays unnoticed for 3 days, the second
  write access or an inattentive merge.
- **UX-37: medium stands.** The screenshot shows the focus on "3-4 aastat" while 7-9 is selected. It takes an adult past the parent gate and
  one more Enter, but the child's maths stage is then lost.
- **UX-36 against SMB-UX-2 (MUST): not a failure.** The message for "345" is imprecise, but the field shows the right form ("3:45") at the
  same time.

## Remediation Checklist (REWORK)
Not applicable.

Coverage: no critical or high finding, no MUST failure, no failing test.

## Merge conditions
Conditions 1 to 5 come before the merge, 6 to 8 before the release, 9 right after it.

| # | Condition | How the orchestrator checks it | Needs the human? |
|---|---|---|---|
| 1 | The human accepts the final 13 pictures, the video and the speed (NFR-015, mandate F6528A2D). The earlier "everything suits" (5F2749C3) was about iteration 7 and does not count. | A new decision with actor `human` that names game hash `2f00730c…cda46b`. Tell the human that other programs ran during the speed measurement. | needs the human |
| 2 | The manual checks are done: listen to the sounds and voices; play with a real gamepad; open the exe on a screen and play a little; copy the folder to a USB stick or second PC; start it on Windows 11 and Windows 10. | A decision with actor `human` that lists each check with its result, or says which ones the human leaves out. | needs the human |
| 3 | The game is still the one reviewed. | `git diff --name-only f72f954 <merge head>` lists only `.factory/` paths, and `plan.mjs --root .` prints the same game hash. | no |
| 4 | This iteration's `.factory/` files are committed, and CI is green on that commit. | `git status --porcelain -uall` is empty; `gh pr checks 3` shows `test` and `scan` as pass; `gh pr view 3 --json isDraft,headRefOid` shows `false` and that commit. | no |
| 5 | `main` still requires both checks. | `gh api repos/jyrikirch/mustangimaa/branches/main/protection` lists `test` and `scan` as required. | no |
| 6 | Pull request 3 is merged with `release/approvals.json` still empty, and `plan` answers `hold` on GitHub (ARCH-4). | `gh run view <run on main> --log` shows "Release rules: **hold**"; the `release` job is skipped; `gh release list` is empty. | no |
| 7 | The yes comes in a second pull request that changes nothing else, with `test` and `scan` green. | `git diff --name-only` against `main` lists only `release/approvals.json` and `.factory/` paths. | no |
| 8 | The record is true: the decision ID is that of condition 1, and the hashes and speeds are those of the files the human saw. | Compare it with `decisions.jsonl`, with `sha256sum *.png video.avi` in `mustangimaa-valjund/pildid/`, and with `bench.json`; `plan.mjs --root .` answers `release`, `approved`. | no |
| 9 | The first release is whole. | `gh release view` lists the exe, `.sha256`, SBOM, `LITSENTSID.txt`, `JUHEND.md` and `release.json`; the checksum matches; `gh attestation verify` passes on the downloaded exe. | no |

If the human says no in condition 1 or finds a fault in condition 2, do not merge. Start the next round, which AB4194BC allows up to iteration 10
for small fixes. Any change to the game needs new pictures, a new measurement and a new yes.

## Escalation (ESCALATE)
Not applicable.

## Follow-ups accepted (medium/low)
**First in line:**
- **SEC-F-17 (medium):** fix it before any engine update is ever withdrawn. Until then, block a withdrawn engine version in `renovate.json`.
- **UX-37 (medium):** put the first focus in the settings on the selected age group or on "Sulge".
- **SEC-F-18 (low, `needs_validation`):** compare the rule and file counts on the summary page of CI run 51735668908 with 695 rules and
  1628 files. My Windows scan found 1 finding, CI found 0.

**New in this iteration, low:**
- Architecture: ARCH-38.
- Code: CODE-32 to CODE-36.
- UX: UX-38, and what is left of UX-35 (the time is read as "üheksa sekundit seitse") and UX-36.

**Carried over:**
- **UX:** UX-21 (medium); UX-7, UX-9, UX-13, UX-14, UX-15, UX-22, UX-25 (low).
- **Architecture:** ARCH-4 (conditions 6 and 9 settle most of it) and ARCH-16 (medium); ARCH-5 to 8, 11 to 13, 15, 17 to 19, 21 to 24, 27, 30,
  36 and 37 (low).
- **Security:** SEC-F-2, SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-11 (`needs_validation`), SEC-F-12, SEC-F-13, SEC-F-15 (low).
- **Code:** CODE-1, CODE-8 (medium); CODE-3 to 7, CODE-9 to 12, and the rest of CODE-24 (low).

**Closed:** GATE-2, CODE-25 to CODE-31, UX-20, UX-33, UX-34, ARCH-34, ARCH-35, SEC-F-14, SEC-F-16. The unexplained test failure of iteration 7
came from two runs sharing one scratch folder (17466CD5); each run now has its own.

VERDICT: PASS
