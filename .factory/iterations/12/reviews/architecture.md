# Architecture review: iteration 12 (requirements version 6)
Reviewer: architecture-reviewer · Date: 2026-12-28 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- **Read:** REQUIREMENTS.md (all but a short stretch around FR-016), SIGNOFF.json, the iteration 11 gate verdict and my own iteration 11
  review, the dev report, the scan summary, ADR-001, ADR-003, ADR-005, the baseline, `ci.yml`, `renovate.json`, RUNBOOK.md from "Roll back"
  on, and the full diff `c91819f..820c906` of `src/`, `tools/` and the workflow. Of the changed tests I read only `test_view_turn.gd`.
  ADR-002 and ADR-004 are unchanged and were not read again.
- **Independence:** I saw that `ui.md` exists in this iteration's `reviews/` folder. I opened no other review.
- **Ran on commit `820c906`** (Node 26.13.0, Godot 4.8-stable):

  | Step | Result |
  |---|---|
  | Sign-off | REQUIREMENTS.md without its `Status:` line has SHA-256 `e437b3b0…9b9a5e`, as in SIGNOFF.json |
  | Lock | every file listed in `.lock` matches |
  | Parse check | `checked 70 scripts, 0 with errors` |
  | Unit tests | `113 tests, 0 failed checks`; Node unit tests 7 of 7 pass |
  | Game acceptance | `258 tests, 258 passed, 0 failed` |
  | Static acceptance, with the delivered exe and `bench.json` | 56 tests, 55 pass, 0 fail, 1 skipped (I gave no picture path) |
  | Exe in `mustangimaa-valjund/` | SHA-256 `29145af9…a51d81b`, as in the dev report |
  | `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet"; hash `19137ff6…1fade`, as in the dev report |

- **CI on GitHub:** run 52391068195, pull request 7, head `820c906`. `test` passed in 3 min 42 s and `scan` in 2 min 2 s; `plan` and `release`
  were skipped, as they must be on a pull request. Its log shows 258 of 258, 113 unit tests and `1254 texts, 80 screens looked at, 0 faults`.
- **Not done:** I did not play the exe, listen to it or run `check-export.sh` on it. I did not check branch protection. I did not measure the
  cost of the camera myself. The guard refused a few commands; I did those steps another way.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-42 | medium | SMB-DEP-4, NFR-001, SMB-MNT-3 | Carried over, `needs_validation`. RUNBOOK.md "One-time setup on GitHub" names only branch protection, not the Renovate app. There are no pull requests by `app/renovate` and no issues. `renovate.json` is not on `origin/main`, so nothing could run yet. Missing fact: whether the app is installed. | Without the app no engine or action update is ever proposed, and nothing reports that. | The owner checks that Renovate is installed for this repository. Add the step to RUNBOOK.md. After the merge, look for its first issue or pull request. No game change. |
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over. `gh release list` is empty: `plan` and `release` have never run on GitHub. | The last steps of the patch path are unproven. | On the first merge without a yes, check that `plan` says `hold`. After the first release, check all six files and open the released exe. Withdraw a release once as a drill. Record real job times in RUNBOOK.md. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over. Nothing checks that a voice file says its text. No text or voice changed in this iteration. | An edited text ships with old audio while CI stays green. | Commit a manifest `key -> SHA-256 of the spoken text` and compare it in `make_voice.py --check`. |
| ARCH-47 | low | SMB-MNT-5 | New. No ADR changed in this iteration. ADR-005 lists the camera only as a part of the world. The reasons for an own look-ahead camera and an own loudness curve stand only in `decisions.jsonl` (2DA4C9FA, D6C74647). Godot's ready-made parts for both, `SpringArm3D` and `AudioStreamPlayer3D`, are named in no ADR, decision or source file. | A later maintainer may swap in the engine parts and lose what the requirements ask for (two horses no louder than one, no camera jumps), or keep own code that is no longer needed. | A short paragraph in ADR-005 at the next change: what was chosen, the two engine parts, and why they do not fit. |
| ARCH-48 | low | SMB-MNT-5 | New. The rules for the walking view are spread over `world.gd`: `_walks`, `_cut`, `_arrived`, `_low`, `_face`, `_at` and `_trip` are set in `walk`, `_follow_trip` and `_show_player` and used in `_show_camera`, so they depend on the call order inside one frame. In `follow_camera.gd:58,63,77` the presence of the key `"lag"` decides between two camera behaviours, for riding and for walking. | A new way to move the character (stage 2) must set the right flags in the right order. Adding `lag` to a walking view would silently turn off the look-ahead. The locked tests would catch most of this. | When stage 2 adds a way to move, put the view state into one small object with `walk`, `arrive`, `cut` and `rest`, and give the views a named `mode`. Not worth a new round. |
| ARCH-46 | low | SMB-MNT-3, NFR-010 | Carried over; ADR-003 is unchanged. It names neither the check of the exported game nor the imported text file as the source of the texts. | Someone who reads only the ADRs could drop the step. | Two sentences in ADR-003, together with ARCH-47. |
| ARCH-45 | low | SMB-MNT-5 | Carried over. `check_export.gd` still drives the game through private parts. It now also fails with fewer than 60 screens, which is safer. | Renaming an internal part stops CI and the release, on the safe side. | Use a debug function of the facade and public names for the panels at the next change. |
| ARCH-7 | low | SMB-MNT-5 | Carried over; `ui.gd` is unchanged at 1142 lines. | Any menu change lands in this one file. | Before stage 2, move the building blocks into their own file. |
| ARCH-36, ARCH-37 | low | NFR-001, NFR-015 | Carried over; `ci.yml` is unchanged. A `hold` leaves the run green, and the follow-up issue is the last step of `release`. | A held engine fix or a missing 7-day notice can go unnoticed. | Emit a `::warning::` when a Godot change is held; a small job of its own for the issue. |
| ARCH-41, ARCH-43 | low | SMB-MNT-5 | Carried over; `plan.mjs` and `ui_gate.gd` are unchanged (the number 16 in several files; text-key prefixes in code). | Small traps for later changes. | As in iteration 11. |
| ARCH-27 | low | SMB-SUP-1, SMB-MNT-6 | Carried over: CI uses Node 24, this PC 26.13.0; the end-of-life section of RUNBOOK.md names only Godot and Windows 10. | Local green runs do not fully predict CI. | Name one major version, use it in both, and add it to that section. |

**Carried over, all low, not rechecked:** ARCH-5, ARCH-6, ARCH-8, ARCH-11, ARCH-12, ARCH-13, ARCH-15, ARCH-17, ARCH-18, ARCH-19, ARCH-21, ARCH-22,
ARCH-23, ARCH-24, ARCH-30, ARCH-38.

## Items from the previous gate
| Item | Status | Evidence |
|---|---|---|
| ARCH-39 (old pull requests) | closed | Pull requests 1 to 6 are `CLOSED`, none merged; only 7 is open, as a draft |
| ARCH-44 (copies of the exe left behind) | closed in code | `trap … EXIT` in `check-export.sh:12` and `check-no-appdata.sh:8`. I did not run the scripts. |
| Condition 1 (speed with the screen unlocked) | still open | The dev report says the screen was locked again. RUNBOOK.md asks for an unlocked one before the yes. |
| Condition 2 (the human's yes) | not given | Decision 15D43604 rejected iteration 11 for the two faults answered here |
| ARCH-4 and ARCH-42 | open | They need the first merge, the first release and the owner |

Conditions that named pull request 6, `83859e2` and game hash `16a6b624…` now concern pull request 7, `820c906` and `19137ff6…1fade`.

## Architecture assessment
- **Simplest architecture:** yes. Still one portable exe with no server, database or container. The change adds one file, `view_turn.gd` (57 lines,
  only numbers, no nodes), and extends the camera, the world and the place sounds. Nothing in `src/core` changed.
- **Own code or engine part:** own code is defensible here. By my reading, `AudioStreamPlayer3D` would play one source per horse, so two would
  add up, and `SpringArm3D` needs physics shapes, which this world does not have. This reasoning is mine; the project should record its own (ARCH-47).
- **What could be removed:** nothing that is worth a new round. The look-ahead is the most intricate part, and the developer measured jumps of up
  to 6 m without it.
- **Boundaries:** `main.gd` turns keys into a way in the world, `world.gd` moves the character, `view_turn.gd` turns, `follow_camera.gd` stays out
  of walls, `place_sounds.gd` gets one distance. The weak spot is the state in `world.gd` (ARCH-48).
- **Failure modes:** with no horse in a box or no open player the distance is infinite and the chewing is silent. In a stopped game only the view
  moves on, until it rests. The turn is calculated in steps of at most 1/120 s, so a slow PC turns the same way.
- **Speed:** the dev report says the benchmark does not walk. That is not right: its farm view walks in a circle (`bench.gd:112-115`), so the turning
  view and the look-ahead are in its numbers. That view gives 205, 111 and 78 frames per second on the three levels, against a limit of 30. The
  extra 0.3 to 0.6 ms a frame is the developer's figure.
- **Patch blast radius:** unchanged. One engine version, three SHA-pinned actions, three pinned scanners, two runner images, no base image.
- **Patch time:** the limits along the longest chain are 12 + 12 = 24 minutes (NFR-001 allows 25), and `test` took under 4. A small Godot update of
  an approved game needs no manual step once it is 3 days old, provided Renovate runs (ARCH-42). Larger updates and game fixes wait for the
  user's yes, as signed off. The time of `release` is unmeasured (ARCH-4).
- **Dependency budget:** 0 npm packages (no npm manifest, so `npm ls` does not apply) and 1 runtime dependency (Godot); the ceiling is 15. Nothing was
  added. All five ADRs are present; ADR-003 and ADR-005 need small additions.
- **State:** local files, format unchanged. SMB-RUN-6 (managed Postgres) does not apply to an offline desktop game.
- **Upgrade path and end of life:** documented for Godot and Windows 10; Node is the gap (ARCH-27).
- **Traceability:** the game changes trace to FR-004 AC-4 to AC-8, FR-020 AC-2 and AC-8 and FR-032 AC-7, and TRACEABILITY.md has rows for the new
  criteria. The script changes trace to ARCH-44, SEC-F-20 and CODE-44.

## Strengths worth keeping
- The turning rule is pure arithmetic in its own file and is tested at several frame rates without a scene.
- What the camera must avoid at a building now comes from the building's own mesh, not from a list of numbers kept by hand.
- The keys become a direction in the world in one place, so walking and collision did not have to change.

## Summary
The two faults the human named are answered with a small change inside the existing structure, with no new dependency and no change to the rules or
the saves. All tests pass in my run and on GitHub for this commit, and there are no critical or high findings, so the verdict is pass. No finding calls
for another change to the game before the human tries it. Before a yes, the speed must be measured once more with the screen unlocked. The owner should
check that the Renovate app is installed (ARCH-42).

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
