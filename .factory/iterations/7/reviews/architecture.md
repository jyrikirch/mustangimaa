# Architecture review: iteration 7 (requirements version 3)
Reviewer: architecture-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- **Read:** the version 3 changes in REQUIREMENTS.md and all NFR and SEC items, SIGNOFF.json, the iteration 6 gate verdict, my iteration 6
  review, the dev report, the scan summary, ADR-003 to ADR-005 (ADR-001 in part), the baseline, `ci.yml`, `renovate.json`,
  `plan.mjs`, `followup.mjs`, `approvals.json`, `install-godot.sh`, `export_presets.cfg`, `RUNBOOK.md`, `release.test.mjs`,
  the test README changes, and the diffs of `src/core`, `world`, `walker`, `main`, `plants`, `landscape`, `horse`, `horse_clips`,
  `ride_view` and `person`. New files `ui_gate`, `ui_overlay` and `ui_task_pictures` in full.
- **Not read:** the `ui.gd` and `tack.gd` diffs, `make_icons.py`, the bodies of the new game tests.
- **Independence:** I opened no other iteration 7 review. Listing the end of the decision log showed me one line with the UX reviewer's
  verdict and two finding titles; nothing here uses it.
- **Ran in a copy in the session's temp folder** (tracked and new files), on this PC, Node 26.13.0, Godot 4.8:

  | Step | Result | Time |
  |---|---|---|
  | First `--import` | completed | 100 s |
  | Parse check | `checked 58 scripts, 0 with errors` | - |
  | Unit tests | `76 tests, 0 failed checks` | 23 s |
  | Game acceptance | `190 tests, 190 passed, 0 failed` | 109 s |
  | Static acceptance | 48 tests, 45 pass, 0 fail, 3 skipped (they need the exe, benchmark or pictures) | 13 s |
  | `plan.mjs` on the project, the clean copy, and the copy after import | the same hash each time, `ca97ea2a…52ff49d6`, as in the dev report; answer `hold` | - |

- **Unavailable:** the factory guard blocks GitHub API calls for my role, so I checked no runs, releases, branch protection or whether
  Issues are switched on. It also blocked a script that would have tried ARCH-34 on a made-up project; that finding rests on the code
  and on locked tests that exercise the same branches.
- **Not done:** benchmark, pictures and exe export. I did not verify the scan; the security review does that.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-34 | medium | SMB-MNT-3, NFR-015 | New. A withdrawn release can publish itself again. `plan.mjs` `decide()` answers `release`/`approved` whenever the newest record is a valid yes to the present game and Godot version, unless the "Latest" release is identical. After the roll-back, "Latest" is the older version, so that check no longer stops it. `RUNBOOK.md`, "Roll back", withdraws first (step 1) and asks for a no only "if the user said no" (step 2), then reverts (step 3). A small engine update behaves the same way until its no is merged. | A version is taken back for a crash or a security flaw. Any push to `main` before the revert, for example an action update that Renovate merges by itself, publishes the same bad game under a new number as "Latest". | Make `plan` fail safe: fetch `release.json` of releases marked pre-release too, and answer `hold` when game hash and Godot version equal a withdrawn one, until a newer yes. At least change the runbook order now: stop releases first (merge the no or the revert), then mark the pre-release, for every reason and not only a no. Add a rule test (test-designer). |
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over. The `release` job has never run, and this iteration adds the `plan` job, `release.json`, a new permission and the issue step. The dev report says none of it has run on GitHub and nobody has seen the exe on a screen. | The patch path is unproven at its last steps. | Green `test` and `scan` on the final commit. On the first merge without a yes, check that `plan` says `hold`. After the first release, check all six files and open the released exe. Record real job times in RUNBOOK.md. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over. `make_voice.py --check` finds only placeholders; nothing ties a voice file to its text. | An edited text ships with old audio while CI stays green. | Commit a manifest of `key -> SHA-256 of the spoken text` and compare it in `--check`. |
| ARCH-35 | low | NFR-001 | New. `plan.mjs` `isGame()` counts `src/tools/` (benchmark, picture command) as the game, although `export_presets.cfg` leaves it out of the exe. The locked test README defines it that way ("Anything else … belongs to the game"). NFR-001 says a change to build or test tools only makes no release and needs no yes. | A one-line fix in `bench.gd` cancels the user's yes and holds the next small engine fix until new pictures are approved. | Test-designer: add `src/tools/` to the exceptions in the README and a test case. Developer: exclude it in `isGame()`. |
| ARCH-36 | low | NFR-001, SMB-MNT-3 | New. When `plan` says `hold`, the run stays green and only the summary page says why. NFR-001 rightly holds a small engine update while `main` contains an unapproved game change, but nobody is told. | A security fix of the engine can wait unnoticed for as long as unfinished game work lies on `main`. | Say in RUNBOOK.md that game changes reach `main` together with their yes. Emit a `::warning::` or an issue when a Godot change is held. |
| ARCH-37 | low | NFR-015, SMB-SUP-1 | New. The issue is the last step of `release`, after `gh release create`. A re-run of the failed job uses the same version number, so publishing fails on the existing release and the issue step is never reached; the next push says `none`. RUNBOOK.md describes making the issue by hand. | One failed call and the 7-day check depends on someone noticing a red run. | Move the issue to a small job after `release` with only `issues: write`. It can then be re-run alone, and the signing job loses that permission. The locked test expects both in one job, so the test-designer must agree. |
| ARCH-30 | low | SMB-MNT-5, NFR-008 | Carried over. ADR-005 still calls the far-tree pictures the reason the wood is affordable, without a measurement. "madal" reaches 189 to 221 fps against a target of 30. | Possibly avoidable machinery; far and near trees can drift apart unnoticed. | Measure with real models only and record the numbers, then remove the pictures or guard them with a hash. |
| ARCH-7 | low | SMB-MNT-5 | Carried over. `ui.gd` is still 929 lines although three parts were split off; `core.gd` grew to 1299. The new `ui_gate.gd` reads and writes the private `ui._form` (lines 47-48, 100, 105). | Change hotspots; the split parts are not independent. | Before stage 2, split navigation and voice out of `core.gd`, and give the gate its own state. |
| ARCH-21 | low | SMB-MNT-5 | Carried over, slightly larger. Built areas are still repeated in `plants.gd` and `landscape.gd`, and there are now two ways to find a route: fixed points in `farm_map.gd` and the path finder in `walker.gd`. | Moving a building means changes in several places. | One list of built areas in `farm_map.gd`. When routes are next changed, try the path finder for the whole walk. |
| ARCH-23 | low | SMB-SUP-2 | Carried over: the game's own licence in the SBOM is free text. | Licence tools cannot read it. | Use the SPDX ID. |
| ARCH-24 | low | NFR-011 | Carried over: no ADR on GPL-3.0 code with non-commercial voices in one exe, and the release does not include `LICENSE`. | Recipients cannot tell what they may pass on. | A short licensing ADR; attach `LICENSE`. |
| ARCH-27 | low | SMB-SUP-1, SMB-MNT-6 | Carried over: CI uses Node 24, this PC 26.13.0; RUNBOOK.md says only "Node.js LTS". | Local green runs do not fully predict CI. | Name one major version and use it in both. |

**Carried over, all low, not rechecked in detail:** ARCH-5, ARCH-6, ARCH-8, ARCH-11, ARCH-12, ARCH-13, ARCH-15, ARCH-17, ARCH-18, ARCH-19, ARCH-22.

## Items from the previous gate
The checklist gave my role no task. Its follow-ups contain my findings:

| Item | Status | Evidence |
|---|---|---|
| ARCH-29 (automatic engine updates against the user's yes) | closed | Human decision FAAFEA1A, requirements version 3, `plan.mjs`, RUNBOOK.md, ADR-003 and ADR-004 agree |
| ARCH-31 (reason for the own poser) | closed | ADR-005 states the corrected reason |
| ARCH-32 (grass list at start) | closed | `plants.gd` `grass()` builds the list only on request |
| ARCH-33 (time limits in ADR-003) | closed | ADR-003 names 12 + 12 minutes and decision 5AA218FF |
| ARCH-28 (folder form of the static tests) | closed | the README and TRACEABILITY.md name the files |
| ARCH-30 | open | see the table |

**For the merge:** `release/`, `plan.mjs`, `followup.mjs`, three `src/game/ui_*.gd` files, new tests and new pictures are still untracked. The gate
must check that the commit contains them.

## Architecture assessment
- **Simplest architecture:** yes. One portable exe, no server, database or container. The release rules are two short scripts (`plan.mjs`, 133 lines, and `followup.mjs`) on Node's standard library,
  without a new service or package, and every rule traces to NFR-001, NFR-008 or NFR-015. What could go: the far-tree pictures (ARCH-30).
- **Patch blast radius:** one engine version, three SHA-pinned actions, three pinned scanners, two runner images; no base image.
- **Patch time:** the limits along the longest chain are 12 + 12 = 24 minutes; `plan` (3 minutes) runs beside `test`. A small Godot update of an
  approved game needs no manual step once it is 3 days old. Larger updates and game fixes wait for the user's yes, as signed off.
  Real release time is unmeasured (ARCH-4).
- **Dependency budget:** 0 npm packages (no manifest), 1 runtime dependency (Godot), ceiling 15. Nothing was added. All five ADRs are present.
- **Boundaries:** good. The rules read only local files, and CI fetches the facts. `src/core` still does not depend on the 3D view. The jump event
  now carries its obstacle number, so the view no longer guesses it.
- **Failure modes:** no record, a damaged record, an unreachable GitHub or a missing `release.json` all prevent a release. The gap is the
  roll-back (ARCH-34).
- **State:** local files, format unchanged. SMB-RUN-6 (managed Postgres) does not apply to an offline desktop game.
- **Upgrade path and end of life:** documented for Godot and Windows 10; Node is the gap (ARCH-27).

## Strengths worth keeping
- The yes is tied to the exact game by hash, with pictures, video and measured speed, and the hash is the same before and after an import.
- An unknown new folder counts as part of the game, so a mistake holds a release back instead of letting one out.
- The rules are tested on made-up projects without GitHub.
- ADR-004 says openly that the script cannot tell who wrote a record.

## Summary
The contradiction from iteration 6 is settled by a small, testable rule, and all suites pass from a clean copy. There are no critical or high
findings, so the verdict is pass. The main new point is ARCH-34: after a roll-back, the withdrawn version can be published again by the
next push. It should be fixed, or at least the runbook order changed, before the first release. ARCH-4 and ARCH-16 stay medium.

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
