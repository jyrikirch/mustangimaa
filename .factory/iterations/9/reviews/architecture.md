# Architecture review: iteration 9 (requirements version 5)
Reviewer: architecture-reviewer · Date: 2026-12-25 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- **Read:** the version notes and the FR-020, FR-026, FR-036, NFR and SEC items of REQUIREMENTS.md, the iteration 8 gate verdict, my iteration 8
  review, the dev report, the scan summary, ADR-001 to ADR-005, the baseline, `ci.yml`, `renovate.json`, `plan.mjs`, `followup.mjs`, `sbom.mjs`,
  `RUNBOOK.md`, `ASSETS.csv`, both audio tools, `place_sounds.gd`, all menu files (`ui*.gd`; of `ui_task_pictures.gd` only the changes), and
  the changes since `f72f954` in `src/core`, `src/tools` and `tack.gd`.
- **Not read:** the new locked tests, except `recordings.test.mjs`.
- **Independence:** I opened no other iteration 9 review.
- **Ran in the project folder** (commit `2081009`, Node 26.13.0; the PC was shared with other work):

  | Step | Result |
  |---|---|
  | Lock | all listed files match; only the git-ignored `.uid` files are extra on this PC |
  | Parse check | `checked 64 scripts, 0 with errors` |
  | Unit tests | `89 tests, 0 failed checks`; release rules 2 of 2 pass |
  | Game acceptance | `239 tests, 239 passed, 0 failed` |
  | Static acceptance | 56 tests, 53 pass, 0 fail, 3 skipped (no exe, benchmark or picture path given) |
  | `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet"; hash `f3b6ec30…bf28`, as in the dev report |
  | `npm ls --omit=dev --all` | `(empty)` |

- **CI on GitHub:** run 51759260366 on the same commit. `test` passed in 4 min 11 s, `scan` in 1 min 27 s; `plan` and `release` were skipped, as they
  must be on a pull request. The changed unit test step ran there, which the dev report could not yet say.
- **Guard:** two of my commands were refused (one sent test output to a file, one was taken for a write). I ran the tests and the inspection
  again without writing files.
- **Not done:** exe export, benchmark, pictures, remaking the sounds from the recordings, listening. The security review verifies the scan.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-39 | medium | NFR-015, NFR-001, SMB-DEP-4 | New to this review, older than this iteration. Pull request 2 (`iteration-5`) is open, not a draft, and GitHub says `MERGEABLE`, `CLEAN`. Its `ci.yml:92-94` has `release: needs: [test, scan]` with no `plan` job, and line 143 runs `gh release create`. Pull request 1 (`iteration-4`) has the same workflow, but its `test` failed, so it is `BLOCKED`. | One wrong click on "Merge" publishes the version whose graphics the user rejected, past every release rule. That release would have no `release.json`, so the real `plan` job would then fail until someone repairs it. Medium, because it takes a mistake by someone who may merge. | Close pull requests 1 and 2 (and 3, which this iteration replaces) before pull request 4 is merged. Check with `gh pr list` that only 4 is open. No code change. |
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over. `test` and `scan` are green on this commit. `plan` and `release` have never run on GitHub. | The last steps of the patch path are unproven. | On the first merge without a yes, check that `plan` says `hold`. After the first release, check all six files and open the released exe. Withdraw a release once as a drill. Record real job times in RUNBOOK.md. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over. `make_voice.py --check` finds only silent placeholders; nothing ties a voice file to its text. The texts did not change in this iteration. | An edited text ships with old audio while CI stays green. | Commit a manifest `key -> SHA-256 of the spoken text` and compare it in `--check`. |
| ARCH-40 | low | SMB-SUP-1, NFR-011 | New. RUNBOOK.md says to download the recordings "under the names the script uses", but explains only `bsb-<number>`. `cut_recordings.mjs:299-300` also needs `muusika-happiness.mp3` and `muusika-valss.mp3`, named nowhere else. The checksums are only in `mustangimaa-helid/SHA256SUMS.txt`, outside the repository, and the script does not check its input. | If a page changes or that folder is lost, the sounds cannot be made again, and nobody can show which recording was used. The finished files are in git, so the game itself is safe. | Put a table in the script: file name, page address, SHA-256. Check the hash before decoding. Name the two music files in RUNBOOK.md. |
| ARCH-41 | low | SMB-MNT-5, NFR-015 | New. The number of pictures is written by hand in `plan.mjs:72` and `:91`, `followup.mjs:31`, RUNBOOK.md and `pictures.gd`; this iteration had to change them all from 13 to 16. `src/tools/` is not in the game hash, but `missing()` demands the current number. | If a later change adds a picture without changing the game, the yes on record becomes incomplete, and small Godot updates wait although the user approved that game. | Keep the number in one place that the others read, and say in RUNBOOK.md that a new picture set needs a new yes. |
| ARCH-36 | low | NFR-001, SMB-MNT-3 | Carried over, wider. A `hold` leaves the run green and shows only on its summary page. With SEC-F-17 it also covers small Godot updates after a version withdrawn with any game (`plan.mjs`, `decide()`). | An engine security fix can wait unnoticed. | Emit a `::warning::` or open an issue when a Godot change is held. |
| ARCH-37 | low | NFR-015, SMB-SUP-1 | Carried over. The follow-up issue is the last step of `release`; a re-run fails on the existing release first. | One failed call, and the 7-day check depends on someone noticing. | A small job after `release` with only `issues: write` (needs the test-designer's agreement). |
| ARCH-38 | low | SMB-MNT-5, ADR-001 | Carried over. `ui_gate.gd:16` and `:97` work out the solution from `math_progress.gd`, while `core.gd:903-907` does it too and returns `solution_steps`, which no screen uses. | Two paths to the same solution can drift apart. | Let the facade return the solution as lines, and use that for text and voice. |
| ARCH-7 | low | SMB-MNT-5 | Carried over, grown. Focus was split into `ui_focus.gd` and the look into `ui_style.gd`, both good, yet `ui.gd` went from 1021 to 1089 lines. `ui_gate.gd` and `ui_settings.gd` reach into private parts of it 12 times (`_box`, `_form`, `_grow`, `_home`, `_two_columns`). `pictures.gd` sets `core._gate["task"]`, `ui._form` and calls `ui._rebuild`. | `ui.gd` is both the toolbox and most of the screens, so any menu change lands there. | Move the building blocks (`head` to `text_field`) into their own file with public names; the screens then use only those. Do it before stage 2. |
| ARCH-21 | low | SMB-MNT-5 | Carried over, unchanged: stable rectangles by hand in `farm_map.gd`, `plants.gd` and `landscape.gd`. | Moving a building means changes in several places. | One list of built areas in `farm_map.gd`. |
| ARCH-30 | low | SMB-MNT-5, NFR-008 | Carried over, smaller. "madal" is back at 191 to 221 fps (limit 30), so the lower numbers of iteration 8 were probably other programs. ADR-005 still has no measurement for the far-tree pictures. | Possibly avoidable machinery. | Measure once with real models only and record both numbers in ADR-005. |
| ARCH-23 | low | SMB-SUP-2 | Carried over: the game's own licence in the SBOM is free text (`sbom.mjs`, `metadata.component`). | Licence tools cannot read it. | Use the SPDX ID. |
| ARCH-24 | low | NFR-011 | Carried over: no ADR on GPL-3.0 code with non-commercial voices in one exe, and the release does not include `LICENSE`. | Recipients cannot tell what they may pass on. | A short licensing ADR; attach `LICENSE`. |
| ARCH-27 | low | SMB-SUP-1, SMB-MNT-6 | Carried over: CI uses Node 24, this PC 26.13.0; RUNBOOK.md says only "Node.js LTS" and has no end-of-life plan for Node. Node now also makes the sounds. | Local green runs do not fully predict CI. | Name one major version, use it in both, and add it to the end-of-life section. |

**Carried over, all low, not rechecked:** ARCH-5, ARCH-6, ARCH-8, ARCH-11, ARCH-12, ARCH-13, ARCH-15, ARCH-17, ARCH-18, ARCH-19, ARCH-22.

## Items from the previous gate
| Item | Status | Evidence |
|---|---|---|
| SEC-F-17 (a withdrawn engine version comes back with a new game), release-rule side | fixed as I read it | `decide()` holds when any withdrawn release has a Godot version above the one in the yes, up to the new one. The unit tests for it run in CI. ADR-003, ADR-004 and RUNBOOK.md say the same. The security review decides on closing it. |
| ARCH-38 | open | see the table |
| ARCH-4, conditions 6 and 9 | open | they need the first merge and the first release |

## Architecture assessment
- **Simplest architecture:** yes. One portable exe, no server, database or container. This iteration removed two Python generators. The new
  `cut_recordings.mjs` and `ogg_cut.mjs` (394 lines, own filters and Ogg cutting) are the heaviest new part, but they run only on the
  developer's PC, and ADR-002 gives the reason: no further tool to keep up to date. What could go: the far-tree pictures (ARCH-30) and the
  second solution path (ARCH-38).
- **Patch blast radius:** one engine version, three SHA-pinned actions, three pinned scanners, two runner images; no base image.
- **Patch time:** the limits along the longest chain are 12 + 12 = 24 minutes, and `test` takes about 4. A small Godot update of an approved
  game needs no manual step once it is 3 days old. Larger updates, game fixes and updates after a withdrawal wait for the user's yes, as
  signed off. The time of `release` is unmeasured (ARCH-4).
- **Dependency budget:** 0 npm packages, 1 runtime dependency (Godot), ceiling 15. Nothing was added at runtime. All five ADRs are present;
  ADR-002, ADR-003 and ADR-004 were amended for this iteration.
- **Boundaries:** good between rules and view: `src/core` loads nothing from `src/game`, and its changes are three small ones. Weaker inside
  the menus (ARCH-7).
- **Failure modes:** no record, a damaged record or list, an unreachable GitHub and a missing `release.json` all prevent a release. The way
  around these rules is an old branch that does not have them (ARCH-39).
- **State:** local files, format unchanged. SMB-RUN-6 (managed Postgres) does not apply to an offline desktop game.
- **Upgrade path and end of life:** documented for Godot and Windows 10; Node is the gap (ARCH-27).
- **Traceability:** the new look traces to FR-036, the recordings to FR-020 AC-5 to AC-7 and decision A0FA0B46, the settings focus to
  FR-026 AC-6, the release rule to SEC-F-17.

## Strengths worth keeping
- The whole look sits in one theme file, with the contrast values beside the colours.
- `place_sounds.gd` and the sound script share the gait times, and a unit test measures the finished files against them.
- Every sound has its own row with page, author, licence and changes, and the SBOM takes these rows over.
- The release rules stay a plain script over local files that anyone can ask on any PC.

## Summary
The new look and the real recordings came in without a runtime dependency and without touching the rules of the game. All tests pass in my run
and on GitHub for this commit. There are no critical or high findings, so the verdict is pass. One new point needs action before the merge: the
open pull request 2 would publish the rejected old version past the release rules if someone merged it (ARCH-39). Closing the old pull
requests settles it.

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
