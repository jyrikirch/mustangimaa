# Approval gate: iteration 4
**VERDICT: PASS** · Date: 2026-12-21 · Decision ID: DDB29CF8-F589-4DA3-A2F8-16F80EE7772C

## Justification
Iteration 4 is the one extra round the human allowed after the iteration-3 ESCALATE (decision 9912FDD1, "One more
round, fix both"). It fixes both confirmed high findings from iteration 3. I checked each fix myself in the code and
the tests, and against the UX playtest logs:
- **UX-18 (jump opened the pause menu).** On the ride screen, "Paus" is now `FOCUS_NONE` (`ui.gd` `_ride()`).
  `_rebuild()` releases the focus, and the result screen focuses "Uuesti" only after 0.8 s.
  - `test_input_focus.gd` sends real key and joypad events through the viewport.
  - The UX playtest made 18 and 20 jump taps with 0 pauses, and Esc still pauses.
- **UX-17 (no walking character).** `world.gd` now has a visible character that moves at 5 m/s.
  - Rectangle colliders are registered by the same call that draws each building, fence, trough and tree.
  - It moves per axis in 0.05 s steps and is clamped to `BOUNDS`. The paddock and arena fences have gates.
  - `test_farm_walk.gd` drives `main._farm_walk()` and checks that the camera follows.
  - It walks into every collider from up to 4 sides and asserts at least 2 sides per collider. It also checks the
    world edge, entering a place, and that every "Kuhu lähme?" route clears every collider.
  - The UX playtest made 24 collision walks with screenshots.

The suites are green: lint 28/0, unit 46/0, game acceptance 114/114 and static 26/0 (1 release-only skip). The lock is
intact. The review scan is VERIFIED, my own scan is COMPLETE and identical to it, and the triage is complete. The UI
review was skipped because there is no web interface, and I accept the stub under orchestrator decision
712621C3-3AC9-425C-82C1-9EA335185B83.

No critical finding is open, and no high finding is open except SEC-F-1, which the human accepted for version 1
(B962569E). No reviewer recommended escalation, and no high `needs_validation` item exists. The new UX findings are
medium:
- **UX-20:** a misleading mount message when the child walks to the arena without the horse.
- **UX-21:** no on-screen hint for walk mode and menu mode.

I agree with medium for both. The menu is reachable with Tab, gamepad Y or the mouse, and nothing leads to a dead end.
NFR-003 ("all menus usable with keyboard only, mouse only or gamepad only, focus clearly visible") is still met, but
the mode is hard to discover. Both are tracked follow-ups.

This PASS does not let the work merge on its own: merge conditions 1, 5, 6 and 7 below need the human. The run mandate
does not cover those conditions.

## Verification performed (paste the commands and their summary output)
- **Change list.** I re-checked it.
  - `git diff --name-only dbaa9e1` plus `git status --porcelain` untracked files gives the same paths as the
    orchestrator's list.
  - Outside `.factory/`, the changes are `JUHEND.md`, `RUNBOOK.md`, `project.godot`, `src/core/core.gd`,
    `src/game/main.gd`, `src/game/ui.gd`, `src/game/world.gd`, `tests/unit/runner.gd`, and the new
    `tests/unit/scene_helpers.gd`, `test_farm_walk.gd` and `test_input_focus.gd`.
  - The orchestrator's list does not include `.factory/iterations/4/results/acceptance-game.log` or the UX `*.log`
    files, because `.gitignore` line 18 ignores `*.log`.
  - `git diff --name-only dbaa9e1 -- tests/acceptance .factory/requirements` is empty.
- **Sign-off.** `signoff-hash.sh mustangimaa` printed
  `requirements_sha256=6968e5338d9759340194cbb0291ba1d1ee38db4386323bbb8967049202cdd04a` and `prototype_sha256=none`.
  - Both equal SIGNOFF.json (`version 1`, `web:false`, `signed_at 2026-12-20T06:25:02Z`) and human decision 968CBDD7.
  - REQUIREMENTS.md says `Status: SIGNED_OFF · Version: 1`.
  - `review-edits/` is empty.
  - Orchestrator decision 24E51609 skipped the prototype at 06:19:55Z, which is before the sign-off.
- **UI review stub.** All of these hold, so I accept it:
  - `state.json` has `"web": false`. SIGNOFF.json has `web:false`, `prototype_sha256:"none"` and version 1, which
    matches the stub.
  - 24E51609 is actor `orchestrator`, stage `prototype`, at 2026-12-20T06:19:55Z, which is before `signed_at`.
  - 712621C3 is actor `orchestrator`, stage `review`, iteration 4.
  - The stub's heading says iteration 4.
  - The stub's mtime is 07:21:42 local, after `dev-report.md` at 07:17:51.
  - Its Findings section reads exactly `None (critical=0, high=0)`.
- **Reviews.** All five exist for iteration 4, and all are newer than the dev report (07:17:51 local):
  - ui 07:21:42
  - code 07:23:47
  - architecture 07:26:17
  - security 07:26:23
  - ux 07:34:10
- **Lock.** `sha256sum -c tests/acceptance/.lock` checked 17 lines, and 0 were not OK.
- **Godot.** `godot --version` printed `4.8.stable.official.6b1d9928d`.
- **Lint/typecheck.** `godot --headless --path . -s res://tools/ci/check_scripts.gd` printed
  `checked 28 scripts, 0 with errors`.
- **Unit.** `godot --headless --path . -s res://tests/unit/runner.gd` printed
  `==== Unit tests: 46 tests, 0 failed checks ====` (rc=0).
- **Acceptance (game).** `godot --headless --path . -s res://tests/acceptance/game/runner.gd` printed
  `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====` (rc=0).
- **Acceptance (static).** `node --test tests/acceptance/static/` printed `tests 27 · pass 26 · fail 0 · skipped 1`.
  The skipped test is NFR-007 (exe size), which runs in the release job only.
- **Voice guard.** `python tools/voice/make_voice.py --check` printed
  `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders` (rc=0).
- **npm audit: ran.** It is not carried over. `npm audit --omit=dev` printed `npm error code ENOLOCK … This command
  requires an existing lockfile.`
  - The project has no npm manifest, and the diff and status show 0 package or lock files.
  - So the audit does not apply. The scan agrees: `npm-audit not_applicable (no package-lock.json)`.
- **Review scan.** `scan.mjs --verify .factory/iterations/4/scans/review .` printed
  `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`. This machine is
  Windows x64, so the Intel Mac exception does not apply.
- **Own scan.** `scan.mjs . --out .factory/iterations/4/scans/gate` printed `SCAN COMPLETE: findings=1 blocking=1`.
  - semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 are all pinned, with canaries detected.
  - tree `fe5329ec6a97`, config `4be08d7bc10a`, 2776 files.
- **Compare.** `scan.mjs --compare …/scans/review …/scans/gate` printed `only in …/review: none` and
  `only in …/gate: none`.
- **Triage.** `scan.mjs --check-triage …/scans/gate …/reviews/security.md` printed
  `TRIAGED: every finding ID appears in the report`.
- **SCAN-133d25ca (blocking; I checked the false-positive call myself).**
  - The project's `.github/security-scan/scan.mjs` has sha256 `39952487f189…`, identical to the factory copy.
  - Line 46 is `spawnSync(cmd, args, {...})` with an argument array and no shell, and `cmd` is never project input.
  - I agree it is a false positive.
- **`ci-scan-*` findings.** None (`grep -c ci-scan findings.json` printed 0).
- **Cloudflare guides.** `shasum -a 256 -c SHA256SUMS` printed OK for all 9 files.
- **UX-18 (my own check).**
  - `git diff dbaa9e1 -- src/game/ui.gd` shows `.focus_mode = Control.FOCUS_NONE` on the ride's `pause.title`.
  - `_focus_first` skips `FOCUS_NONE` controls. `_rebuild` calls `gui_release_focus()`, and the result focus is delayed.
  - `ride.log` shows `3-4 ride taps=18 pauses=0` and `7-9 ride taps=20 pauses=0`, and `Esc on result: screen=pause`.
  - Fixed.
- **UX-17 (my own check).**
  - `main._farm_walk` polls `Input.get_vector(move_*)` on the farm.
  - The `move_*` actions carry arrow, WASD, joypad axis and d-pad events (`project.godot`).
  - `core.arrive_on_foot` changes only `location`. Mounting still needs `horse_location == location`, so the math gate
    is not bypassed.
  - The screenshots `03_at_paddock_fence_or_gate.png` and `02_mount_refused.png` show the character stopped at the
    fence and at the gate posts, with the camera behind it.
  - `test_farm_walk.gd` tests real behaviour: real World scene, collisions from all sides, bounds, routes sampled
    every 0.2 m.
  - Fixed. A physical gamepad was not run, so it stays a manual release check.
- **Previous gate.** Iteration 3 had no high `needs_validation` item. Iteration 4 has none.
  - ARCH-14 is `needs_validation`, but it is medium and a legal question.
  - It is handled as merge condition 5 and is not a verdict blocker.
- **Decisions log.** Every high or critical decision has a rationale or a human answer:
  - 1659097E and C84BEC07 were answered by human B962569E.
  - DE79D366, EC0F10AF and 51C53A68 have rationales. 51C53A68 was answered by human 9912FDD1.
  - The iteration-4 decisions are all low or medium.
  - The run mandate is 1345646B, which allows merging after a gate PASS with CI green. It does not cover gate
    conditions that name the human.
- **UX work copy.** `.factory/iterations/4/reviews/ux-screens/work` does not exist, and
  `git ls-files .factory | grep -c ux-screens/work` printed 0. The iteration-2 `work` folder is still on disk, but it
  is not tracked.

## Process checklist
- [x] Requirements signed off
- [x] Traceability complete. Every requirement maps to a test or to MANUAL with a reason. The FR-004 rows still say
  MANUAL/PARTIAL although `test_farm_walk.gd` now automates them (CODE-12, low follow-up).
- [x] Lock intact
- [x] Dev report. It addresses rework items 1 and 2 from iteration 3, with evidence that the tests were red before
  the fix.
- [x] 5 reviews for this iteration, substantive. The UI review is a valid stub (712621C3).
- [x] Tests green
- [x] No MUST failures. SMB-APP-4 (threat model) fails, but the human accepted it for version 1 (B962569E).
  FR-004 AC-1/AC-2/AC-3, FR-013 and FR-014 are now met. The gamepad part of AC-1 is covered by the input-map logic,
  and the physical device check is in merge condition 6.

Review quality:
- **Architecture:** substantive.
  - It read the full diff and re-ran lint, unit, acceptance and the lock.
  - It checked the dependency budget and the remote ancestry.
  - New findings: ARCH-20, ARCH-21 and ARCH-22 (low).
- **Security:**
  - Its findings table is complete, with every column filled and SEV levels only.
  - It traced the business logic of `arrive_on_foot`, mount and lead.
  - The OWASP A01-A10 matrix, SMB-AI-1..8 and the Cloudflare coverage are complete.
  - The scan is VERIFIED and TRIAGED, and the suppressions were judged.
- **Code:** short but evidenced. It re-ran every suite and judged the tests meaningful. New lows: CODE-10, CODE-11
  and CODE-12.
- **UX:** substantive.
  - It ran the game windowed with real key events and kept screenshots, scripts and logs.
  - It repeated the 18-tap ride and recorded the collision walks.
  - New findings: UX-20 and UX-21 (medium), UX-22 and UX-23 (low).
  - It names the gaps: gamepad, real mouse hover and audio.
- **UI:** a valid stub.

## Open critical/high findings
| Source ID | Reviewer | Status | Filed severity | Gate severity | Summary |
|---|---|---|---|---|---|
| SEC-F-1 | security | confirmed, **risk accepted by the human** (B962569E, version 1 only) | high | high, not blocking | There is no STRIDE-lite threat model (SMB-APP-4). |

No critical findings. UX-17 and UX-18 (high in iteration 3) are closed, and I verified both.

## Remediation Checklist (REWORK)
Not applicable: the verdict is PASS.

Coverage:
- SEC-F-1 and SMB-APP-4: human-accepted (B962569E), so not an item.
- UX-17 and UX-18: closed.
- Failing tests: none.

## Merge conditions
| # | Condition | How the orchestrator checks it | Needs the human? |
|---|---|---|---|
| 1 | The licence question about the GPL-3.0 `LICENSE` commit on GitHub `main` is answered before any merge. The PR base must also be related history: remote `main` `597a3e4` is not an ancestor of the branch (ARCH-4), and making it one brings that LICENSE file in. | A human decision in `decisions.jsonl`, newer than 91798583, that names the licence choice. Then `git fetch origin && git merge-base --is-ancestor origin/main <branch>` must succeed. | **needs the human**: decision 91798583 requires asking again before any merge |
| 2 | Iteration 4 is committed and pushed, and every CI job is green on the PR head | `git status --porcelain -- src tests project.godot JUHEND.md RUNBOOK.md` is empty, and `gh pr checks <pr>` all pass (`test`, `scan`) | no (if `gh` is unavailable, ask with a card) |
| 3 | `main` requires `test` and `scan` before merge | `gh api repos/{owner}/{repo}/branches/main/protection --jq .required_status_checks.contexts` contains `test` and `scan` | no (if `gh` is unavailable, ask with a card) |
| 4 | No silent voice placeholder ships, and no UX work copy is committed | `python tools/voice/make_voice.py --check` rc=0, and `git ls-files .factory \| grep -c ux-screens/work` prints 0 | no |
| 5 | The licence of the TartuNLP synthesised voice is confirmed against the service's terms and fits NFR-011, or the human accepts another licence (ARCH-14) | A human decision in `decisions.jsonl` that names the licence. `grep -c "TO BE CONFIRMED" assets/ASSETS.csv LITSENTSID.txt` prints 0 after that decision. | **needs the human**: a legal term |
| 6 | Manual release checks are done and recorded before the first merge to `main`:<ul><li>a physical gamepad: walking with the stick and d-pad, Y for the menu, A to jump without pausing</li><li>real-mouse hover read-aloud after 0.5 s (FR-019 AC-2)</li><li>NFR-008 frame rate on the reference PC</li><li>a kill during autosave</li><li>a read-only USB stick</li><li>a second PC</li><li>listening to a voice sample and to the hoof, music and ambience sound</li><li>a Windows 10/11 smoke test</li></ul> | A release-check record (a file or a decision) lists each check with its result | **needs the human**: hardware, a gamepad and listening |
| 7 | The release job's worst case fits NFR-001's 60 min (ARCH-4): set `release` `timeout-minutes: 30`, or the human accepts 75 min | `grep -n timeout-minutes .github/workflows/ci.yml` shows the `release` job at 30 or less, or a human decision accepts it | no, if the timeout is changed (this needs a developer change and a re-run of CI). Otherwise the human decides. |

## Escalation (ESCALATE): a decision card
Not applicable: the verdict is PASS. The orchestrator must still ask the human about merge conditions 1, 5 and 6
before any merge, because the run mandate 1345646B does not cover gate conditions that name the human.

## Follow-ups accepted (medium/low)
Tracked follow-up work, not blocking:

UX:
- **UX-20 (medium):** when the horse is not at the place, hide "Istu selga" and "Vii hobune talli", or give a reason
  that fits the situation. Any new text needs a voice line.
- **UX-21 (medium):** an icon-and-text hint with a voice line for walk mode and menu mode ("Tab / Y: menüü").
- **UX-22 (low):** the place heading and actions go stale in the yard. This is the same root cause as ARCH-22.
- **UX-23 (low):** the star labels wrap away from their stars.
- **UX-11 (medium):** the panel overflows at 1080p.
- **UX-10 (medium):** the age buttons have no pictures.
- UX-6, UX-7, UX-9, UX-13, UX-14, UX-15 (low to medium).

Architecture:
- **ARCH-20 (low):** an ADR for the `_solid()` collision convention, and a check that every tall mesh is in `solids()`.
- **ARCH-21 (low):** derive `ZONES` from the fence constants, and assert that every `SPOT` and `PLACE_POS` lies in its
  zone.
- **ARCH-22 (low):** the location after leaving a zone.
- **ARCH-4 (medium):** see merge conditions 1 and 7.
- **ARCH-14 (medium, needs_validation):** see merge condition 5.
- **ARCH-15 and ARCH-16 (medium):** ADR-002 is stale, and there is no voice manifest.
- ARCH-5, 6, 7, 8, 11, 12, 13, 17, 18 and 19 (low).

Security:
- **SEC-F-1 (high, accepted for version 1):** write ADR-004 (STRIDE-lite) before version 2.
- **SEC-F-2 (medium):** pin the Godot SHA-512 in the repo, and set `automerge: false` for Godot.
- **SEC-F-9 (medium):** pin SCAN-TRIAGE.md with a test, and add CODEOWNERS.
- **SEC-F-12 (low):** a voice manifest and a response-size cap in `make_voice.py`.
- SEC-F-6, SEC-F-8, SEC-F-10 and SEC-F-11 (low).

Code:
- **CODE-10 (low):** assert that no `SPOT` is `blocked()`.
- **CODE-11 (low):** split `ui.gd` and `core.gd`, and document where the focus rules live. This is the same as CODE-1
  (medium).
- **CODE-12 (low):** update the TRACEABILITY rows for FR-004 AC-1 and AC-3 to cite `test_farm_walk.gd`. This is work
  for the test-designer.
- **CODE-8 (medium):** a unit test for `make_voice.py`.
- CODE-3 to CODE-7 and CODE-9 (low).

VERDICT: PASS
