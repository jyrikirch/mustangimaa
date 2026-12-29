# Architecture review: iteration 13 (requirements version 6)
Reviewer: architecture-reviewer · Date: 2026-12-29 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- **Read:** the parts of REQUIREMENTS.md that touch this change (FR-004, FR-032, all NFRs), the iteration 12 gate verdict and my own iteration 12
  review, the dev report, the scan summary, all five ADRs, the baseline, `ci.yml`, `renovate.json`, RUNBOOK.md, and the full diff
  `820c906..9e4c867` of `src/` and `tests/`. Nothing else in the project changed outside `.factory/`.
- **Independence:** I saw the names `ui.md`, `code-screens` and `ux-screens` in this iteration's `reviews/` folder and opened none of them.
- **Ran on commit `9e4c867`** (Node 26.13.0, Godot 4.8-stable):

  | Step | Result |
  |---|---|
  | Lock | every file listed in `.lock` matches |
  | Parse check | `checked 70 scripts, 0 with errors` |
  | Unit tests | `116 tests, 0 failed checks`; Node unit tests 7 of 7 pass |
  | Game acceptance | `258 tests, 258 passed, 0 failed` (8 min 46 s, with other work running on the PC) |
  | Static acceptance, with the delivered exe, `bench.json` and pictures | 56 tests, 56 pass, 0 skipped |
  | Exe in `mustangimaa-valjund/` | SHA-256 `9c171b15…1bedc02`, as in the dev report; no game file is newer than it |
  | `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet"; hash `a40f5fb1…0b24`, as in the dev report |
  | `scan.mjs --verify` on the review scan | `VERIFIED: complete, pinned, canaries found, outputs intact` |

- **CI on GitHub:** run 52410849819, pull request 8, head `9e4c867`. `test` passed in 5 min 54 s and `scan` in 2 min 28 s; `plan` and `release` were
  skipped, as they must be on a pull request. Its log shows 258 of 258, 116 unit tests and `1254 texts, 80 screens looked at, 0 faults`.
- **Not done:** I did not play the exe or run `check-export.sh` on it, did not repeat the developer's camera measurements and did not check branch
  protection. I wanted to measure the new conifer stops with a small script, but the guard does not let me write one outside this folder, so
  ARCH-51 is calculated from the constants.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-42 | medium | SMB-DEP-4, NFR-001, SMB-MNT-3 | Carried over, `needs_validation`. RUNBOOK.md "One-time setup on GitHub" names only branch protection, not the Renovate app. No pull request or issue by Renovate exists. `renovate.json` is not on `origin/main`, so nothing could run yet. Missing fact: whether the app is installed. | Without the app no engine or action update is ever proposed, and nothing reports that. | The owner checks that Renovate is installed for this repository. Add the step to RUNBOOK.md. After the merge, look for its first issue or pull request. No game change. |
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over. `gh release list` is empty: `plan` and `release` have never run on GitHub. | The last steps of the patch path are unproven. | On the first merge without a yes, check that `plan` says `hold`. After the first release, check all six files and open the released exe. Withdraw a release once as a drill. Record real job times in RUNBOOK.md. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over. Nothing checks that a voice file says its text. No text or voice changed in this iteration. | An edited text ships with old audio while CI stays green. | Commit a manifest `key -> SHA-256 of the spoken text` and compare it in `make_voice.py --check`. |
| ARCH-49 | low | SMB-MNT-5 | New. The room the camera needs behind the character is spread over four files as numbers tuned to each other: `near` 0.35 m and 1.62 m (`follow_camera.gd:9-10`), `RADIUS` 0.5 and `HORSE_ROOM` (`walker.gd:10,14`), overrides of the `eaves` argument by model name and a widened well (`buildings.gd:77-80,193`), `solids[-1].grow_individual(…)` for the stable (`buildings.gd:137`), `STOPS` (`plants.gd:16`). At its nearest place the camera is not checked any more. | The collision size of the character now also serves the camera. Whoever changes a building, `RADIUS` or `near` alone can put the camera into a wall. `test_the_camera_fits_between_a_wall_and_the_character` catches this for the stable, barn, silo, windmill and well, not for trees or horses. | At the next change, name the shared distance once (for example `CAMERA_ROOM`) and derive `RADIUS` and `near` from it; put `eaves` per model into the table that places the buildings instead of overriding the argument. Not worth a new round. |
| ARCH-50 | low | SMB-MNT-5 | New to this review; the line dates from iteration 6. `world.gd:533` checks fences and other solids only when `p.y < 1.6`. The ground inside the farm fence is flat at height 0 (`landscape.gd:39-42`), and every view now starts at 1.62 m or higher (`follow_camera.gd:9-11`), so the line can never be true. Its comment still says that fences are checked. | Dead code with a promise it does not keep. If someone lowers `near` by 3 cm, the check wakes up, finds the camera inside the character's own margin at a wall, and the camera behaves differently there. | Remove the line and correct the comment, or measure the height from the ground and state why it is there. Together with ARCH-49. |
| ARCH-51 | low | FR-032 AC-5, SMB-MNT-5 | New. `PineTree_5` now stops the character with a square of half side 0.95 × scale. Conifers are scaled 1.5 to 2.3 (`plants.gd:97`), so with `RADIUS` it stops 1.9 to 2.7 m from the trunk, and at the corners of the square up to 3.8 m. The dev report says the branches begin at 1.4 m, which is about the height of the character. Calculated, not measured. | Near the corners a child can be stopped a step before the branches are reached. The locked test for invisible obstacles passes, but it allows 1.2 m around everything solid. | Ask the human to walk round one such tree in the trial (condition 3 of the last gate). If it disturbs, use a smaller square or a round stop. |
| ARCH-47 | low | SMB-MNT-5 | Carried over and grown. No ADR changed. The reasons for the own camera and loudness code, now also for the view over the shoulder and the wider distance to walls, stand only in `decisions.jsonl` (2DA4C9FA, C68B9399). `SpringArm3D` and `AudioStreamPlayer3D` are named in no ADR or source file. | A later maintainer may swap in the engine parts and lose what the requirements ask for, or keep own code that is no longer needed. | A short paragraph in ADR-005 at the next change: what was chosen, the two engine parts and why they do not fit, and why the character keeps 50 cm from walls. |
| ARCH-48 | low | SMB-MNT-5 | Carried over, improved. The hidden `lag` switch is gone and riding and walking have a function each. `_walks`, `_cut`, `_on_foot`, `_arrived`, `_low`, `_face`, `_at` and `_trip` still live in `world.gd` and depend on the call order inside a frame; `_on_foot` is new. | A new way to move the character (stage 2) must set the right flags in the right order. The locked tests would catch most of this. | As before: one small object for the view state when stage 2 adds a way to move. |
| ARCH-46 | low | SMB-MNT-3, NFR-010 | Carried over; ADR-003 is unchanged. It names neither the check of the exported game nor the imported text file as the source of the texts. | Someone who reads only the ADRs could drop the step. | Two sentences in ADR-003, together with ARCH-47. |
| ARCH-7 | low | SMB-MNT-5 | Carried over; `ui.gd` is unchanged at 1142 lines. | Any menu change lands in this one file. | Before stage 2, move the building blocks into their own file. |
| ARCH-36, ARCH-37 | low | NFR-001, NFR-015 | Carried over; `ci.yml` is unchanged. A `hold` leaves the run green, and the follow-up issue is the last step of `release`. | A held engine fix or a missing 7-day notice can go unnoticed. | Emit a `::warning::` when a Godot change is held; a small job of its own for the issue. |
| ARCH-27 | low | SMB-SUP-1, SMB-MNT-6 | Carried over: CI uses Node 24, this PC 26.13.0; the end-of-life section of RUNBOOK.md names only Godot and Windows 10. | Local green runs do not fully predict CI. | Name one major version, use it in both, and add it to that section. |

**Carried over, all low, not rechecked:** ARCH-5, ARCH-6, ARCH-8, ARCH-11, ARCH-12, ARCH-13, ARCH-15, ARCH-17, ARCH-18, ARCH-19, ARCH-21, ARCH-22,
ARCH-23, ARCH-24, ARCH-30, ARCH-38, ARCH-41, ARCH-43, ARCH-45. The files of ARCH-41, ARCH-43 and ARCH-45 are unchanged.

## Items from the previous gate
| Item | Status | Evidence |
|---|---|---|
| UX-47 and CODE-47 (taken along by decision 7127EDD3) | built; the UX and code reviewers judge them | `follow_camera.gd`, `world.gd:496-522` and three new unit tests, which pass |
| ARCH-48 / CODE-48 (`lag`) | the `lag` part is closed, the rest stays | see ARCH-48 |
| Condition 1 (speed with the screen unlocked) | still open | the dev report says the screen was locked again |
| Condition 2 (the human's yes) | not given | `approvals.json` has no records |
| Condition 4 (only one open pull request) | not met now | pull requests 7 and 8 are both open drafts; 8 contains 7. Close 7 |
| ARCH-4 and ARCH-42 | open | they need the first merge, the first release and the owner |

Conditions that named pull request 7, `820c906`, game hash `19137ff6…1fade` and exe `29145af9…` now concern pull request 8, `9e4c867`,
`a40f5fb1…0b24` and `9c171b15…1bedc02`.

## Architecture assessment
- **Simplest architecture:** yes. Still one portable exe with no server, database or container. This round adds no file and no dependency; the
  camera file grew by about 18 lines. `src/core` is unchanged.
- **Is the way chosen for the camera the simplest?** Of the options in decision C68B9399, yes: one rule for walls, trees, fences and horses, with no
  new shaders. Its price is that the walls had to make room for the camera (ARCH-49).
- **What could be removed:** the check in `world.gd:533` (ARCH-50). Nothing else that is worth a new round.
- **Boundaries:** better than in iteration 12 inside the camera (`stand`, `ride` and `walk` are separate), looser between camera, walker and buildings.
- **Failure modes:** when no place behind the character is free, the camera goes to the nearest place without a check. The room kept there is what
  makes that safe, and a unit test measures it at the buildings.
- **Speed:** the benchmark's farm view walks in a circle, so the new camera is in its numbers: 188, 103 and 75 frames per second on the three levels.
  On "madal" the two courses and the jump reach 188 to 209, against a limit of 30. The screen was locked (condition 1).
- **Patch blast radius:** unchanged. One engine version, three SHA-pinned actions, three pinned scanners, two runner images, no base image.
- **Patch time:** the limits along the longest chain are 12 + 12 = 24 minutes (NFR-001 allows 25). `test` took just under 6 minutes this time, against
  under 4 in iteration 12, still half its limit. A small Godot update of an approved game needs no manual step once it is 3 days old, provided
  Renovate runs (ARCH-42). Larger updates and game fixes wait for the user's yes, as signed off. The time of `release` is unmeasured (ARCH-4).
- **Dependency budget:** 0 npm packages (no npm manifest, so `npm ls` does not apply) and 1 runtime dependency (Godot); the ceiling is 15. All five
  ADRs are present; ADR-003 and ADR-005 need small additions.
- **State:** local files, format unchanged. SMB-RUN-6 (managed Postgres) does not apply to an offline desktop game.
- **Upgrade path and end of life:** documented for Godot and Windows 10; Node is the gap (ARCH-27).
- **Traceability:** the changes trace to FR-004 AC-1, AC-3 and AC-8 and FR-032 AC-5 and AC-7. No requirement or locked test changed.

## Strengths worth keeping
- Riding and walking no longer share one function with a hidden switch.
- The nearest and farthest place of the camera are two points in one table, and the whole path between them follows from them.
- The new unit tests try the camera at many places along the real models, not only at the places where the fault was seen.

## Summary
A small and contained change to the camera, with no new dependency and no change to the rules, the saves or the release path. All tests pass in my run and
on GitHub for this commit. There are no critical or high findings, so the verdict is pass. The three new findings are low, and none calls for another
round before the human tries the game. Before that, close pull request 7 and measure the speed once more with the screen unlocked. The owner
should check that the Renovate app is installed (ARCH-42).

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
