# Approval gate: iteration 6 (requirements version 2, the new graphics)
**VERDICT: ESCALATE** · Date: 2026-12-24 · Decision ID: 81C693ED-EE11-41F0-B8B5-980FBAE64B94

It covers the uncommitted working tree on top of `a2bfc04`, scan tree `5cfc16fc6631`.

## Justification
The new graphics are sound: every suite passes, both scans agree, the lock and sign-off are intact, and no reviewer has a
critical or high finding. It is still not a PASS. **Three signed-off must criteria are not met on the screen**, and their
acceptance tests pass only because they ask the game logic, not the screen (SMB-MNT-2 and SMB-AI-8, both MUST). I also confirmed
three view bugs that break must criteria. Only the human can waive a signed-off criterion, and the human allowed one development
round for the graphics (9A8DF858), which is used. So the human decides whether there is another round. The three criterion gaps
are older than this iteration, and earlier gates, mine included, missed them.

The UI review was skipped (no web interface). I accept the stub under orchestrator decision
218A2CAF-6DDB-409E-BF7E-E7DE44EB1260.

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh --dir` printed `requirements_sha256=3283364a30c6ba8baa1b31d68edfbac2f5332212823f85641849eaa306d6d4e7`,
  `prototype_sha256=none`. Both equal SIGNOFF.json and human decision 491DD648. REQUIREMENTS.md is `SIGNED_OFF`, version 2.
  `review-edits/` is empty.
- **UI review stub: valid.** `web:false` in `state.json` and SIGNOFF.json, version 2 in both. 59EF1144 is orchestrator, stage
  `prototype`, 09:56:22Z, before `signed_at` 09:58:28Z. 218A2CAF is orchestrator, stage `review`, iteration 6. Findings reads
  `None (critical=0, high=0)`.
- **Order (local time).** Dev report 14:10:11; ui 14:12:54; ux 14:17:59; security 14:19:18; code 14:19:36; architecture 14:20:54.
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 26 of 26 `OK`.
- **Lint/typecheck.** `checked 53 scripts, 0 with errors`
- **Unit.** `==== Unit tests: 63 tests, 0 failed checks ====`
- **Acceptance (game and 3D).** `==== Acceptance summary: 158 tests, 158 passed, 0 failed ====`
- **Acceptance (static)**, with the developer's exe, benchmark and pictures: `tests 34 · pass 34 · fail 0 · skipped 0`. The exe,
  benchmark and pictures are newer than the last change in `src/`.
- **Voice check.** `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest, so the
  audit does not apply.
- **Review scan.** `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 at their pins, canaries
  detected; config `4be08d7bc10a`.
- **Compare.** `only in …/review: none` · `only in …/gate: none`
- **Triage.** `TRIAGED: every finding ID appears in the report`
- **SCAN-133d25ca (blocking), checked by me: false positive.** `.github/security-scan/scan.mjs:46` calls `spawnSync` with an
  argument array and no shell option.
- **`ci-scan-*` findings:** 0.
- **Cloudflare guides.** `shasum -a 256 -c SHA256SUMS`: all 9 files `OK`.
- **Traceability.** Every FR, NFR and SEC ID in REQUIREMENTS.md appears in TRACEABILITY.md, but three rows claim more than their
  tests check (item 7).
- **Benchmark file.** On "madal" the pony course ran at 213.9 frames per second and the start screen came after 8.47 s. The limits
  are 30 and 15 s. The screen was locked during the run, so it must be repeated (see "Before any merge").
- **Findings traced by me in the code and screenshots:** UX-28, UX-29, UX-31 = CODE-19, UX-6, UX-20, CODE-17, CODE-18, CODE-21.
- **New, found by me (GATE-1):** `_cabinet()` in `src/game/ui.gd` shows the awards with `toast_text()` and never calls `core.speak`,
  although the award voice files exist. FR-017 AC-4 asks for them read aloud.
- **Decisions log.** Every high-risk decision has a rationale or a human answer.
- **Not checked.** The changed `ci.yml` and `install-godot.sh` have not run on GitHub. I did not play the game in a window, watch the
  video or listen to sound.

## Process checklist
- [x] Requirements signed off
- [ ] Traceability complete: FR-004 AC-2, FR-005 AC-2 and FR-015 AC-1 are mapped to tests that do not check the criterion
- [x] Lock intact
- [x] Dev report (the previous verdict was PASS, so there was no rework list)
- [x] 5 reviews for this iteration: four substantive, one valid UI stub. The security review has the full findings table, OWASP
  A01-A10, SMB-AI-1 to 8 and the Cloudflare coverage.
- [x] Tests green locally
- [ ] No MUST failures: SMB-MNT-2 and SMB-AI-8 fail

## Open critical/high findings
None, confirmed or `needs_validation`, and none was open in iteration 5. SEC-F-1 (threat model) is resolved by ADR-004.

- **UX-28, UX-29, UX-31 = CODE-19:** medium stands, because the child can still finish each task and no security control is
  involved. They block because signed-off must criteria are unmet, not because of their severity.
- **SEC-F-2:** medium stands. It needs a compromise of the official Godot release that stays unnoticed for 3 days.
- **SMB-AI-8, where I disagree with the security review:** it passed this check, but the three tests in item 7 do not prove the
  behaviour their titles name.

## Remediation Checklist (for the next round, if the human allows it)
Items 1 to 7 are required for a PASS. Items 8 and 9 are cheap to do in the same round, and I recommend them.

| # | Target file(s) | Requirement / rule IDs | Source findings (reviewer: ID) | Severity | Assignee | Acceptance criteria for the fix |
|---|---|---|---|---|---|---|
| 1 | `src/game/ui.gd` (`_farm`, about 655-665) | FR-004 AC-2 | ux: UX-31; code: CODE-19 | medium, must criterion | developer | For ages 3-4 and 5-6, "Kuhu lähme?" shows a picture button for each of the four places except the current one. Pressing it takes the character there with no other steering. The panel still meets FR-035 AC-1. |
| 2 | `src/game/ui.gd` (`_farm`) | FR-005 AC-2 | ux: UX-28 | medium, must criterion | developer | The chosen horse's name stands beside the bars, in the profile's letter case, and changes at once after "Vaheta hobust". |
| 3 | `src/game/ui.gd` (`_result`) | FR-015 AC-1 | ux: UX-29 | medium, must criterion | developer | The result screen shows the number of faults with the time and stars. The number and its label can be read aloud (FR-019). |
| 4 | `src/game/world.gd` (`walk`, `_grooming`, `_show_player`) | FR-004 AC-1, FR-031 AC-1 | code: CODE-17 | medium | developer | After grooming, the first movement moves the drawn character at once, with no jump. A unit test covers it. |
| 5 | `src/game/horse.gd:192` | FR-030 AC-2, AC-7 | code: CODE-18 | medium | developer | A horse with tummy ache walks with moving legs while it is led and lies down where it stops. A unit test covers it. |
| 6 | `src/game/world.gd` (`_follow_trip`), `src/game/farm_map.gd` (`route`) | FR-032 AC-5 | code: CODE-21 | low | developer | A trip started from open ground, for example north of the stable, is never shown going through a building. A unit test covers it. |
| 7 | `tests/acceptance/game/suites/` (new checks), `TRACEABILITY.md` | SMB-MNT-2, SMB-AI-8; FR-004 AC-2, FR-005 AC-2, FR-015 AC-1, FR-017 AC-4 | gate (test gap behind UX-28, UX-29, UX-31, CODE-19) | MUST baseline | test-designer | Tests on the real user interface press the four place buttons and read the horse name beside the bars, the fault count on the result screen and the cabinet. They fail on today's code. The rows cite them, and the lock is renewed through the locked-test procedure. |
| 8 | `src/game/ui.gd` (`_cabinet`) | FR-017 AC-4 (should) | ux: UX-6; gate: GATE-1 | medium | developer | All nine awards are readable at 1920 × 1080 and are read aloud with the course name. |
| 9 | `src/game/ui.gd` (`_farm`, `_stall_actions`) | FR-004, FR-029 | ux: UX-20, UX-27 | medium | developer | When the horse is elsewhere, no stall button does nothing in silence: it is replaced or explains itself by voice. The pause button on the farm no longer looks like "play". |

Coverage: no critical or high finding, and no failing test. MUST failures SMB-MNT-2 and SMB-AI-8 → item 7. Unmet must criteria:
FR-004 AC-2 → 1, FR-005 AC-2 → 2, FR-015 AC-1 → 3, FR-004 AC-1 and FR-031 AC-1 → 4, FR-030 AC-2 → 5, FR-032 AC-5 → 6.

## Merge conditions
Not applicable: this verdict does not let the work merge.

**Before any merge, the next gate will require:**
- the commit contains the new files (178 untracked paths outside `.factory/` today), and `test` and `scan` are green on it;
- the pictures, video and benchmark are made again from the final code, with the screen unlocked for the benchmark;
- the human's yes to the pictures and video, recorded with their hashes (NFR-015);
- the manual release checks listed in `TRACEABILITY.md`, and a look at the exe itself on a screen, which nobody has seen yet.

## Escalation (ESCALATE): decision cards
### Card 1
**Decision needed: one more round of small fixes**

The new graphics work and every automatic check passes. But three things you signed off are missing on the screen: small children
cannot pick the training ground or the meadow from the picture menu, the chosen horse's name is not shown beside its bars, and the
result screen does not show the number of faults. There are also small bugs: a horse with tummy ache slides along lying down when
it is led, the character seems stuck for up to three seconds after brushing, and it can be shown walking through a building.

**Why it needs you:** you allowed one round for the graphics and it is used, and only you can drop something you signed off.

| Option | What happens next |
|---|---|
| **One more round (Recommended)** | The missing things and the bugs are fixed, and new automatic tests check them on the screen. Then everything is reviewed again, and you get new pictures and a video to approve before any release. |
| Accept the gaps for now | They become follow-up work and approval is repeated on that basis. Then come the GitHub checks, your look at the pictures and video, and your manual checks before any release. |
| Stop here | The work stays on this PC. Nothing is merged or published. |

**Recommendation:** one more round, because the fixes are small and children would meet most of these problems in ordinary play.
Look at the 13 pictures and the video before the round starts, so your remarks on the look can go into it. Please check the
picture of the lying horse: one hind leg sticks out to the side.
**If you don't answer:** the run waits; nothing is merged or published.
<sub>Details: UX-28, UX-29, UX-31 = CODE-19, CODE-17, CODE-18, CODE-21, UX-6, UX-20, UX-27, GATE-1; SMB-MNT-2, SMB-AI-8; decisions 9A8DF858,
62CEB22F, 81C693ED; pictures and video in `C:/Users/jyrik/Claude/mustangimaa-valjund/pildid/` (picture 7 is the lying horse)</sub>

### Card 2
**Decision needed: automatic game engine updates**

You asked that no version is released before you approve its look. You also asked that security fixes to the game engine are
released automatically, and such an update could change the look or speed without you seeing it.

**Why it needs you:** both rules are yours, and they contradict each other.

| Option | What happens next |
|---|---|
| **Small updates stay automatic (Recommended)** | Small engine fixes are released on their own after the automatic tests, and you are asked to check look and speed soon afterwards. Changes to the graphics and larger engine updates always wait for your yes. |
| Every update waits for you | No engine update is released until you have looked at the pictures. Security fixes may reach players later. |

**Recommendation:** keep small updates automatic, because small engine fixes rarely change the look and a late security fix helps nobody.
**If you don't answer:** the run waits before the merge; nothing is published.
<sub>Details: ARCH-29; NFR-001, NFR-008, NFR-015; `renovate.json`; `RUNBOOK.md`; ADR-004. The answer changes the wording of signed-off
requirements, so it goes through the requirements change and sign-off steps.</sub>

## Follow-ups accepted (medium/low)
None of these blocks the next round.

New in this iteration:
- **ARCH-29 (medium):** card 2.
- **UX-30 (medium):** the answer pictures for ages 3-6 have dots about 10 pixels wide. I saw this in the screenshot. Do it first.
- **SEC-F-13, ARCH-30 to ARCH-33, CODE-20, CODE-22 to CODE-24, UX-32 (low).** ARCH-32 and CODE-22 are the same grass list.
- **Process (low):** the developer reports changing files with shell commands early in the work, against its role. No test, hook or
  lock file was touched by its account, and the lock is intact.

Carried over:
- **UX:** UX-10, UX-21 (medium); UX-7, UX-9, UX-13, UX-14, UX-15, UX-22, UX-25 (low).
- **Architecture:** ARCH-4 (medium: the release job has never run), ARCH-16 (medium); ARCH-5 to 8, 11 to 13, 15, 17 to 19, 21 to 24, 27
  and 28 (low).
- **Security:** SEC-F-2, SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-11, SEC-F-12 (low).
- **Code:** CODE-1, CODE-8 (medium); CODE-3 to 7, CODE-9 to 12 and CODE-16 (low).

Closed: SEC-F-1, ARCH-20, ARCH-25, ARCH-26 = CODE-15, CODE-13, CODE-14, UX-11, UX-23, UX-24, UX-26.

VERDICT: ESCALATE
