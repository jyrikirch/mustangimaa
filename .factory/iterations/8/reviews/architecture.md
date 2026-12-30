# Architecture review: iteration 8 (requirements version 4)
Reviewer: architecture-reviewer · Date: 2026-12-25 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- **Read:** the version notes and all NFR and SEC items of REQUIREMENTS.md, SIGNOFF.json, the iteration 7 gate verdict, my iteration 7
  review, the dev report, the scan summary, ADR-001, 003 and 005, the iteration 8 change to ADR-004, the baseline, `ci.yml`, `plan.mjs`,
  `followup.mjs`, `approvals.json`, `renovate.json`, `sbom.mjs`, `install-godot.sh`, `RUNBOOK.md`, and the iteration 8 diffs of
  `src/core`, `project.godot`, `export_presets.cfg` and `src/game` (except `ui_task_pictures.gd`).
- **Not read:** the full bodies of the new tests; of `release.test.mjs` only the lines about withdrawn releases and the exclude filter.
- **Independence:** I opened no other iteration 8 review.
- **Ran in the project folder** (commit `f72f954`, Node 26.13.0; the PC was shared with other work, so times are not comparable):

  | Step | Result |
  |---|---|
  | Lock | all files OK |
  | Parse check | `checked 60 scripts, 0 with errors` |
  | Unit tests | `86 tests, 0 failed checks` |
  | Game acceptance | `221 tests, 221 passed, 0 failed` |
  | Static acceptance | 53 tests, 50 pass, 0 fail, 3 skipped (no exe, benchmark or picture path given) |
  | `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet"; hash `2f00730c…cda46b`, as in the dev report |
  | `npm ls --omit=dev --all` | `(empty)` |

- **CI on GitHub:** `gh pr checks` and `gh run view` for run 51735668908 on the same commit: `test` passed in 3 min 7 s (game acceptance 1 min 53 s),
  `scan` in 1 min 21 s; `plan` and `release` were skipped, as they must be on a pull request.
- **Unavailable:** the factory guard blocked a clean copy in the temp folder, so there was no clean-checkout run by me (the CI run is one).
  It also blocks GitHub API calls for my role, so I did not check releases, issues or branch protection.
- **Not done:** exe export, benchmark, pictures. The security review verifies the scan.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over, smaller. `test` and `scan` are green on the final commit. `plan` and `release` have never run, and `plan` gained a loop that downloads `release.json` of every pre-release (`ci.yml`, "Fetch the facts…"). The developer ran both `plan` steps only with a stand-in for `gh`. | The last steps of the patch path are unproven. | On the first merge without a yes, check that `plan` says `hold`. After the first release, check all six files and open the released exe. Withdraw a release once as a drill and check that `plan` names it. Record real job times in RUNBOOK.md. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over. `make_voice.py --check` finds only silent placeholders; nothing ties a voice file to its text. | An edited text ships with old audio while CI stays green. | Commit a manifest `key -> SHA-256 of the spoken text` and compare it in `--check`. |
| ARCH-36 | low | NFR-001, SMB-MNT-3 | Carried over, slightly wider. A `hold` leaves the run green and shows only on its summary page. It now also applies to every small Godot update after a withdrawal. | An engine security fix can wait unnoticed. | Emit a `::warning::` or open an issue when a Godot change is held. Say in RUNBOOK.md that game changes reach `main` together with their yes. |
| ARCH-37 | low | NFR-015, SMB-SUP-1 | Carried over. The issue is the last step of `release`, after `gh release create`; a re-run fails on the existing release first. RUNBOOK.md describes the manual way. | One failed call, and the 7-day check depends on someone noticing. | A small job after `release` with only `issues: write` (needs the test-designer's agreement). |
| ARCH-38 | low | SMB-MNT-5, ADR-001 | New. `ui_gate.gd:4-5` loads `math_tasks.gd` and `math_progress.gd` and works out the solution itself (lines 17, 62), while `core.gd:902-906` works it out too and returns `solution_steps`, which the screen no longer uses. ADR-001 says scenes and UI "only call the facade". | Two paths to the same solution; the shown and the first spoken one can drift apart. | Let the facade return the solution as lines, and use that for both text and voice. |
| ARCH-7 | low | SMB-MNT-5 | Carried over, grown. `ui.gd` 929 -> 1021 lines, `core.gd` 1299 -> 1330. `ui_gate.gd` still uses the private `ui._form` (lines 14, 138). `place_sounds.gd` was split off well. | Change hotspots. | Before stage 2, split focus handling out of `ui.gd` and voice out of `core.gd`; give the gate its own state. |
| ARCH-21 | low | SMB-MNT-5 | Carried over, slightly larger. The new `WOODEN` area in `farm_map.gd:23` is one more hand-written stable rectangle beside those in `plants.gd:62, 245-246` and `landscape.gd:139`. | Moving a building means changes in several places. | One list of built areas in `farm_map.gd`, with the others derived from it. |
| ARCH-30 | low | SMB-MNT-5, NFR-008 | Carried over. ADR-005 calls the far-tree pictures the main reason the wood is affordable, without a measurement. The dev report now has 100 to 125 fps on "madal" on the courses and in the jump (iteration 7: 189 to 221), cause not separated; the limit is 30. | Possibly avoidable machinery; the cause of the lower numbers is unknown. | Measure on a quiet PC before the yes, once also with real models only, and record both. |
| ARCH-23 | low | SMB-SUP-2 | Carried over: the game's own licence in the SBOM is free text (`sbom.mjs`, `metadata.component`). | Licence tools cannot read it. | Use the SPDX ID. |
| ARCH-24 | low | NFR-011 | Carried over: no ADR on GPL-3.0 code with non-commercial voices in one exe, and the release does not include `LICENSE`. | Recipients cannot tell what they may pass on. | A short licensing ADR; attach `LICENSE`. |
| ARCH-27 | low | SMB-SUP-1, SMB-MNT-6 | Carried over: CI uses Node 24, this PC 26.13.0; RUNBOOK.md says only "Node.js LTS" and has no end-of-life plan for Node. | Local green runs do not fully predict CI. | Name one major version, use it in both, and add it to the end-of-life section. |

**Carried over, all low, not rechecked:** ARCH-5, ARCH-6, ARCH-8, ARCH-11, ARCH-12, ARCH-13, ARCH-15, ARCH-17, ARCH-18, ARCH-19, ARCH-22.

## Items from the previous gate
The checklist gave my role no task. Items that came from my findings:

| Item | Status | Evidence |
|---|---|---|
| ARCH-34 = SEC-F-14 (a withdrawn release publishes itself again), checklist item 5 | closed | Both the "at least" and the "better" fix are in. `plan.mjs` `decide()` and `knowsOf()` hold a game whose hash equals a withdrawn one until a yes that names it or is to a higher Godot version. `ci.yml` passes all pre-releases and fails when one has no `release.json`. RUNBOOK.md "Roll back" records the no first. The locked tests for it pass in my run. |
| ARCH-35 (benchmark tools counted as the game) | closed | `isGame()` leaves out `src/tools/`; a static test compares what the hash leaves out with `exclude_filter` |
| ARCH-36, ARCH-37 | open | see the table |
| New files must be in the commit | done | `git status` lists nothing outside `.factory/` |

## Architecture assessment
- **Simplest architecture:** yes. One portable exe, no server, database or container. The release rules are still two scripts on Node's
  standard library (`plan.mjs` is now 159 lines). The withdrawal rule adds one input and one record field, and it traces to NFR-015. What
  could go: the far-tree pictures (ARCH-30) and the second solution path (ARCH-38).
- **Patch blast radius:** one engine version, three SHA-pinned actions, three pinned scanners, two runner images; no base image.
- **Patch time:** the limits along the longest chain are 12 + 12 = 24 minutes, and `test` really takes about 3. A small Godot update of an
  approved game needs no manual step once it is 3 days old. Larger updates, game fixes and updates after a withdrawal wait for the user's
  yes, as signed off. The time of `release` is unmeasured (ARCH-4).
- **Dependency budget:** 0 npm packages, 1 runtime dependency (Godot), ceiling 15. Nothing was added. All five ADRs are present; ADR-003 and
  ADR-004 were amended for the withdrawal rule.
- **Boundaries:** good. `src/core` does not load anything from `src/game`. The one step back is ARCH-38.
- **Failure modes:** no record, a damaged record or list, an unreachable GitHub and a missing `release.json` all prevent a release.
- **State:** local files, format unchanged. SMB-RUN-6 (managed Postgres) does not apply to an offline desktop game.
- **Upgrade path and end of life:** documented for Godot and Windows 10; Node is the gap (ARCH-27).

## Strengths worth keeping
- The withdrawal rule uses no clock and does not depend on anyone remembering to record a no.
- One test ties the game hash to the export filter, so nothing outside the yes can slip into the exe unnoticed.
- The yes is tied to the exact game by hash, with pictures, video and measured speed.
- Place sounds moved into their own small file, which gets plain values instead of the whole game core.

## Summary
The main finding of the last round, ARCH-34, is properly closed, and `test` and `scan` are green on GitHub for this very commit in about
3 minutes. There are no critical or high findings, so the verdict is pass. Two medium points stay: `plan` and `release` have never run on
GitHub (ARCH-4), and nothing ties a voice file to its text (ARCH-16). The one new finding, ARCH-38, is low.

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
