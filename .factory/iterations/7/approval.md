# Approval gate: iteration 7 (requirements version 3)
**VERDICT: ESCALATE** · Date: 2026-12-24 · Decision ID: E340CDD8-AE52-4765-94BF-4D032664DD36

It covers the uncommitted working tree on top of `b1e2441`, scan tree `1050fdfcd9bd`, game hash `ca97ea2a…52ff49d6`.

## Justification
The round did what it was asked to do: all items of the last checklist are done, every suite passes, both scans agree, and no reviewer has
a critical or high finding. It is still not a PASS, because **three signed-off must criteria are only partly met on the screen**:

1. **FR-011 AC-3:** shape tasks and full-hour clock tasks get the word "Vihje" and no picture.
2. **FR-018 AC-3 with NFR-003:** the care, helmet and riding explanations can be skipped only with a mouse.
3. **FR-031 AC-4 and AC-7:** in the jump the rein is visibly broken (pictures 10 and 11). I found this; no reviewer reported it.

No test catches any of them, so SMB-MNT-2 and SMB-AI-8 (both MUST) fail for these criteria. This is past iteration 3, and the round the
human allowed (CBB4F79E) is used. Only the human can waive a signed-off criterion or allow another round.

The UI review was skipped (no web interface). I accept the stub under orchestrator decision B78E515F-D167-472A-9194-AEABC8EF6E05.

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh --dir` printed `requirements_sha256=e5b44f64588933fd27a7f77fa52827b07bd512bdf7eac66d58c85745249b963e`,
  `prototype_sha256=none`. Both equal SIGNOFF.json and human decision 88AE461A. REQUIREMENTS.md is `SIGNED_OFF`, version 3.
  `review-edits/` is empty. This settles the question the security review left open.
- **UI review stub: valid.** `web:false` in `state.json` and SIGNOFF.json, version 3 in both. D474D8A5 is orchestrator, stage
  `prototype`, 13:03:09Z, before `signed_at` 13:04:18Z. B78E515F is orchestrator, stage `review`, iteration 7. Findings reads
  `None (critical=0, high=0)`.
- **Order (local time).** Dev report 16:25:37; ui 16:28:12; ux 16:33:37; architecture 16:36:17; security 16:42:04; code 16:51:55.
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 29 of 29 `OK`.
- **Lint/typecheck.** `checked 58 scripts, 0 with errors`
- **Unit.** `==== Unit tests: 76 tests, 0 failed checks ====`
- **Acceptance (game, 3D, screens), run twice:** both times `==== Acceptance summary: 190 tests, 190 passed, 0 failed ====`. The security
  reviewer had one failure in four runs and could not name the test. I did not see it again; the cause is unknown.
- **Acceptance (static)**, with the developer's exe, benchmark and pictures: `tests 48 · pass 48 · fail 0 · skipped 0`
- **Voice check.** `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest, so the
  audit does not apply.
- **Review scan.** `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 at their pins, canaries
  detected; config `4be08d7bc10a`.
- **Compare.** `only in …/review: none` · `only in …/gate: none`
- **Triage.** `TRIAGED: every finding ID appears in the report`
- **SCAN-133d25ca (blocking), checked by me: false positive.** `run()` in `.github/security-scan/scan.mjs` calls `spawnSync` with an
  argument array and no shell.
- **`ci-scan-*` findings:** 0.
- **Cloudflare guides.** The guard allows only reading there, so I computed the hashes with `sha256sum` and compared them with
  `SHA256SUMS`: all 9 listed files match.
- **Release rules.** `plan.mjs --root .` answers `hold`, "the user has not said yes to anything yet". `approvals.json` has no records.
- **Traceability.** Every FR, NFR and SEC ID in REQUIREMENTS.md appears in TRACEABILITY.md.
- **Benchmark file.** On "madal" the pony course ran at 220.9, the jump at 205.7 and the meadow course at 188.8 frames per second; the
  start screen came after 3.87 s. The limits are 30 and 15 s. The screen was locked again, so the run must be repeated.
- **Decisions log.** Every decision marked high or critical has a rationale.
- **Not checked.** The new `plan` job, the release job and the issue step have never run on GitHub. I did not play the game in a window,
  watch the video, run the exe or listen to sound.

### How I traced the three gaps
- **Hint (CODE-25).** `hint()` in `src/game/ui_task_pictures.gd` returns an empty list for `shape`, and `clock` has no branch.
  `clock()` colours only the way of the minute hand, and only when `m > 0`. `ui_gate.gd` writes "Vihje" anyway. The unit test demands the
  empty hint for both kinds, and the screen test looks at one player on stage 1 of ages 7-9.
- **Skipping (CODE-27 = UX-33).** `ui_overlay.gd:128` gives the button `FOCUS_NONE` on every screen but the gate, and no key or pad button
  in `main.gd` calls `skip_explanation()`. The UX reviewer pressed Tab, Enter, Esc and pad buttons 0 to 3 without effect. The screen test
  only clicks with the mouse.
- **Rein (GATE-2, new).** In pictures 10 and 11 the rein goes from the hands into the mane, and a loose piece hangs from the bridle
  below the neck and ends in the air. In picture 8 (walk) it is whole. AC-4 wants reins from both hands to the mouth, and AC-7 repeats that
  for the lean. `t_ac4_tack` measures only that some rein is near each hand and near the mouth, not that it is whole in between. I have not
  proved the cause; the middle pieces probably run inside the stretched neck (`_lead_hands()` in `src/game/tack.gd`).

## Process checklist
- [x] Requirements signed off
- [ ] Traceability complete: the rows of FR-011 AC-3, FR-018 AC-3 and FR-031 AC-4 cite tests that check only part of the criterion
- [x] Lock intact
- [x] Dev report: it answers checklist items 1 to 6, 8 and 9 (item 7 was the test-designer's)
- [x] 5 reviews for this iteration: four substantive, one valid UI stub. The security review has the full findings table, OWASP
  A01-A10, SMB-AI-1 to 8 and the Cloudflare coverage.
- [x] Tests green locally
- [ ] No MUST failures: SMB-MNT-2 and SMB-AI-8 fail for the three criteria above

## Open critical/high findings
None, confirmed or `needs_validation`, and none was open in iteration 6.

- **CODE-25, CODE-27 = UX-33, GATE-2:** medium. The child can still finish every task, and no security control is involved. They block
  because signed-off must criteria are unmet, not because of their severity.
- **SEC-F-14 = ARCH-34:** medium stands. It needs a withdrawn release and another merge before a no is recorded, and nothing is
  released yet.
- **SEC-F-2 and SEC-F-9:** medium stands. The first needs a compromised official Godot release that stays unnoticed for 3 days, the second
  write access or an inattentive merge.
- **SMB-AI-8, where I disagree with the security review:** it passed this check, but the tests of the three criteria prove only part of them.

## Remediation Checklist (for the next round, if the human allows it)
Items 1 to 4 are required for a PASS. Item 5 must be done before the first release. Items 6 and 7 are cheap, and I recommend them in the
same round.

| # | Target file(s) | Requirement / rule IDs | Source findings (reviewer: ID) | Severity | Assignee | Acceptance criteria for the fix |
|---|---|---|---|---|---|---|
| 1 | `src/game/ui_task_pictures.gd`, `src/game/ui_gate.gd`, `tests/unit/test_task_pictures.gd` | FR-011 AC-3 | code: CODE-25 | medium, must criterion | developer | Every task of every stage gets a visible picture hint, shape and full-hour clock tasks included. "Vihje" never stands without a picture. The unit test demands a visible difference between a task with and without the hint for all 22 stages. |
| 2 | `src/game/ui_overlay.gd`, `src/game/main.gd` | FR-018 AC-3, NFR-003 | code: CODE-27; ux: UX-33 | medium, must criterion | developer | The care, helmet, riding and gate explanations can each be skipped with the keyboard alone and with the gamepad alone. The button shows which key. Space and gamepad A still jump and brush. |
| 3 | `src/game/tack.gd` (`_lead_hands`) | FR-031 AC-4, AC-7 | gate: GATE-2 | medium, must criterion | developer | In walk, trot, canter, clean jump and knocked-down rail, horse and pony, both reins are seen as one unbroken line from hand to mouth, outside the neck. New pictures 8, 10 and 11 show it. |
| 4 | `tests/acceptance/game/suites/`, `TRACEABILITY.md` | SMB-MNT-2, SMB-AI-8; FR-010 AC-3, FR-010 stage 7-9/6, FR-011 AC-3, FR-018 AC-3, FR-031 AC-4 | code: CODE-26; gate: test gap behind CODE-25, CODE-27, UX-33 and GATE-2 | MUST baseline | test-designer | Screen tests cover the hint on every stage, the shape to find, two different clock times, and skipping by mouse, key and pad. A 3D test checks that the rein is unbroken and outside the neck through the jump. Those for unmet criteria fail on today's code. For each other must criterion that names several ages, stages, speeds or input devices, the row says which ones the test covers. The lock is renewed through the locked-test procedure. |
| 5 | `RUNBOOK.md` ("Roll back"), `.github/workflows/ci.yml` (`plan`), `tools/release/plan.mjs` | NFR-015, SMB-MNT-3, SMB-OWASP-5 | architecture: ARCH-34; security: SEC-F-14 | medium | developer (rule test: test-designer) | At least: the runbook has the no recorded and merged before any release is withdrawn, whatever the reason. Better: `plan` answers `hold` for a game and Godot version that was withdrawn, until a newer yes. |
| 6 | `src/game/ui.gd` (`_rebuild`, `_focus_first`) | NFR-003 | ux: UX-34 | medium | developer | After a panel opens, the focus is on its first item; after it closes, on the button that opened it. It never falls back to the parent gear. |
| 7 | `src/core/core.gd` (`result_speech`) | FR-015 AC-1, FR-019 | code: CODE-29; ux: UX-35 | low | developer | The time read aloud is the time on the screen. |

Coverage: no critical or high finding, and no failing test. MUST failures SMB-MNT-2 and SMB-AI-8 → item 4. Unmet must criteria:
FR-011 AC-3 → 1, FR-018 AC-3 → 2, FR-031 AC-4 and AC-7 → 3.

## Merge conditions
Not applicable: this verdict does not let the work merge.

**Before any merge, the next gate will require:**
- the commit contains the new files (17 untracked paths outside `.factory/` today; `git status --porcelain -uall` must list none), and
  `test` and `scan` are green on it (`gh pr checks`).

**Before the first release:**
- the pictures, video and benchmark are made again from the final code, with the screen unlocked for the benchmark;
- the human's yes to the pictures, video and speed, recorded in `release/approvals.json` with their hashes (NFR-015);
- the manual release checks listed in `TRACEABILITY.md`, and a look at the exe itself on a screen, which nobody has seen yet;
- `plan` has answered `hold` on GitHub for a merge without a yes (ARCH-4).

## Escalation (ESCALATE): decision card
**Decision needed: one more round of small fixes**

The three look fixes you asked for and the missing things from last time are done, and all automatic tests pass. But three things you signed
off are still not complete: some tasks show the word "Vihje" without a picture, most first-time explanations can be skipped only with a mouse
and not with the keyboard or gamepad, and in the jump the horse's rein looks broken, with a loose piece hanging in the air.

**Why it needs you:** the extra round you allowed is used, and only you can allow another one or drop something you signed off.

| Option | What happens next |
|---|---|
| **One more round (Recommended)** | The three things are fixed, and new automatic tests check them. Then everything is reviewed again, and you get new pictures and a video to approve before any release. |
| Accept the gaps for now | They become follow-up work, and approval is repeated on that basis. Then come the GitHub checks, your yes to the pictures, video and speed, and your manual checks before any release. |
| Stop here | The work stays on this PC. Nothing is merged or published. |

**Recommendation:** one more round, because the fixes are small, and the broken rein shows in every jump picture you would be asked to approve.
Look at the 13 pictures and the video before the round starts, so your remarks can go into it. Check the lying horse too: its hindquarters stay
a little above the straw.
**If you don't answer:** the run waits; nothing is merged or published.
<sub>Details: CODE-25, CODE-27 = UX-33, GATE-2, CODE-26; FR-011 AC-3, FR-018 AC-3, FR-031 AC-4 and AC-7; SMB-MNT-2, SMB-AI-8; decisions
CBB4F79E, 70E6C204, 88AE461A, 7BD67072, E340CDD8; pictures and video in `C:/Users/jyrik/Claude/mustangimaa-valjund/pildid/` (picture 7 is the
lying horse, 10 and 11 the jumps)</sub>

## Follow-ups accepted (medium/low)
None of these blocks the next round.

New in this iteration:
- **Architecture (low):** ARCH-35, ARCH-36, ARCH-37.
- **Security (low):** SEC-F-15, SEC-F-16.
- **Code (low):** CODE-28, CODE-30, CODE-31.
- **UX (low):** UX-36; and UX-20's remainder, the stable buttons that do nothing during a three-second trip.
- **Test stability:** one unexplained failure in the security reviewer's runs. Whoever sees it next keeps the full output.

Carried over:
- **UX:** UX-21 (medium); UX-7, UX-9, UX-13, UX-14, UX-15, UX-22, UX-25 (low).
- **Architecture:** ARCH-4, ARCH-16 (medium); ARCH-5 to 8, 11 to 13, 15, 17 to 19, 21 to 24, 27 and 30 (low).
- **Security:** SEC-F-2, SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-11 (`needs_validation`), SEC-F-12, SEC-F-13 (low).
- **Code:** CODE-1, CODE-8 (medium); CODE-3 to 7, CODE-9 to 12, and the rest of CODE-24 (low).

Closed: UX-6, UX-10, UX-20 (but for the remainder above), UX-27 to UX-32, GATE-1, CODE-16 to CODE-23, ARCH-28, ARCH-29, ARCH-31 to ARCH-33.

VERDICT: ESCALATE
