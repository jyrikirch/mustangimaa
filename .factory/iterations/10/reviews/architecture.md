# Architecture review: iteration 10 (requirements version 5)
Reviewer: architecture-reviewer · Date: 2026-12-25 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- **Read:** REQUIREMENTS.md, the iteration 9 gate verdict, my iteration 9 review, the dev report, the scan summary, ADR-001 to ADR-005, the
  baseline, `ci.yml`, `renovate.json`, `plan.mjs`, `sbom.mjs`, `install-godot.sh`, `RUNBOOK.md`, `JUHEND.md`, `project.godot`, and the changes
  since `2081009` outside `.factory/` (of the new unit tests only `source_hashes.test.mjs`).
- **Independence, two slips:** one of my commands printed `reviews/ui.md` of this iteration, the orchestrator's "skipped" stub without
  findings. The end of `decisions.jsonl`, printed by the same command, held the one-line verdict of the UX review (pass; UX-44). I opened
  no other review of this iteration, and no finding below comes from either.
- **Ran in the project folder** (commit `7e33bff`, Node 26.13.0, Godot 4.8-stable):

  | Step | Result |
  |---|---|
  | Lock | every file listed in `.lock` matches |
  | Parse check | `checked 65 scripts, 0 with errors` |
  | Unit tests | `98 tests, 0 failed checks`; release rules and source hashes 4 of 4 pass |
  | Game acceptance | `239 tests, 239 passed, 0 failed` |
  | Static acceptance | 56 tests, 53 pass, 0 fail, 3 skipped (I gave no exe, benchmark or picture path) |
  | `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet"; hash `b7044439…3d51`, as in the dev report |
  | Exe in `mustangimaa-valjund/` | SHA-256 `bfe36d26…eab3c8`, as in the dev report |

- **CI on GitHub:** run 51768752749 on this commit (pull request 5). `test` passed in 4 min 4 s, `scan` in 1 min 43 s; `plan` and `release`
  were skipped, as they must be on a pull request.
- **Guard:** one compound command was refused because it named the plugin folder; I repeated it as single reads.
- **Not done:** exe export, benchmark, pictures, remaking the sounds, listening. I did not read the branch protection settings or the list of
  GitHub apps. The security review verifies the scan.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-42 | medium | SMB-DEP-4, NFR-001, SMB-MNT-3 | New to this review, older than this iteration; `needs_validation`. The automatic patch path starts with "Renovate opens a pull request" (RUNBOOK.md:167), but the one-time setup (RUNBOOK.md, "Dependency updates") names only branch protection, not installing the Renovate app. GitHub shows no trace of the app: `gh pr list --state all --author app/renovate` and `gh issue list --state all` are empty. `renovate.json` is not on `origin/main` either (it holds only `LICENSE`), so nothing could run before the first merge. Missing fact: whether the app is installed for this repository. | Without the app no engine or action update is ever proposed, and nothing reports that. The configuration and its tests stay green. Medium, because the configuration is right and a bump by hand is documented. | The owner checks GitHub Settings, "GitHub Apps", and installs Renovate for this repository if it is missing. Add that step to the one-time setup in RUNBOOK.md. After the first merge, check that Renovate has opened its dashboard issue or a pull request. No game change. |
| ARCH-39 | medium | NFR-015, NFR-001, SMB-DEP-4 | Carried over, still open (condition 3 of the last gate). Pull requests 1 to 4 are open beside 5. Number 2 (`iteration-5`) is not a draft and is `MERGEABLE`, `CLEAN`; its workflow releases without the `plan` job. Number 1 is `BLOCKED`. Numbers 3 and 4 are drafts and have been replaced. | One wrong click on "Merge" publishes the version whose graphics the user rejected, past every release rule. | Close 1, 2, 3 and now also 4 without merging. `gh pr list --state open` must show only 5. |
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over. `plan` and `release` have never run on GitHub. | The last steps of the patch path are unproven. | On the first merge without a yes, check that `plan` says `hold`. After the first release, check all six files and open the released exe. Withdraw a release once as a drill. Record real job times in RUNBOOK.md. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over. `make_voice.py --check` finds only silent placeholders; nothing ties a voice file to its text. No text or voice file changed in this iteration. | An edited text ships with old audio while CI stays green. | Commit a manifest `key -> SHA-256 of the spoken text` and compare it in `--check`. `source_hashes.test.mjs` shows the pattern. |
| ARCH-43 | low | SMB-MNT-5, NFR-010 | New, from the UX-41 fix. `ui_gate.gd:9` lists three text-key prefixes (`ASKING`) whose sentence gets a question mark, and `sentences()` (`:140`) adds the other marks in code. The texts themselves are in `i18n/texts.csv`. | A new kind of question gets a full stop unless someone knows this list, and a second language would need its own rule in code. | At the next change of the texts, keep the mark with the text or let the task say whether it asks. Not worth a new round now. |
| ARCH-41 | low | SMB-MNT-5, NFR-015 | Carried over. The number 16 is written by hand in `plan.mjs:72` and `:91`, `followup.mjs:31`, RUNBOOK.md and, as the list itself, `pictures.gd`. | Adding a picture later makes the yes on record incomplete, and small Godot updates then wait. | Keep the number in one place, and say in RUNBOOK.md that a new picture set needs a new yes. |
| ARCH-36 | low | NFR-001, SMB-MNT-3 | Carried over. A `hold` leaves the run green and shows only on its summary page. | An engine security fix can wait unnoticed. | Emit a `::warning::` or open an issue when a Godot change is held. |
| ARCH-37 | low | NFR-015, SMB-SUP-1 | Carried over. The follow-up issue is the last step of `release`; a re-run fails on the existing release first. | One failed call, and the 7-day check depends on someone noticing. | A small job after `release` with only `issues: write` (needs the test-designer's agreement). |
| ARCH-38 | low | SMB-MNT-5, ADR-001 | Carried over. `ui_gate.gd:17` works out the solution from `math_progress.gd`, while `core.gd:903-907` does it too and returns `solution_steps`, which no screen uses. | Two paths to the same solution can drift apart. | Let the facade return the solution as lines, and use that for text and voice. |
| ARCH-7 | low | SMB-MNT-5 | Carried over, slightly grown: `ui.gd` went from 1089 to 1114 lines. `ui_gate.gd` and `ui_settings.gd` still use its private parts. The new `_level()` finds a tile's label by position (`get_child(0).get_child(1)`), so it depends on how `tile()` is built. | Any menu change lands in this one file. | Before stage 2, move the building blocks (`head` to `text_field`, with `tile` and `_level`) into their own file with public names. |
| ARCH-21 | low | SMB-MNT-5 | Carried over, unchanged: stable rectangles by hand in `farm_map.gd`, `plants.gd` and `landscape.gd`. | Moving a building means changes in several places. | One list of built areas in `farm_map.gd`. |
| ARCH-30 | low | SMB-MNT-5, NFR-008 | Carried over. The dev report gives 192 to 223 fps on "madal" for the courses and the jump (limit 30). ADR-005 still has no measurement for the far-tree pictures. | Possibly avoidable machinery. | Measure once with real models only and record both numbers in ADR-005. |
| ARCH-23 | low | SMB-SUP-2 | Carried over: the game's own licence in the SBOM is free text (`sbom.mjs`, `metadata.component`). | Licence tools cannot read it. | Use the SPDX ID. |
| ARCH-24 | low | NFR-011 | Carried over: no ADR on GPL-3.0 code with non-commercial voices in one exe, and the release does not include `LICENSE`. | Recipients cannot tell what they may pass on. | A short licensing ADR; attach `LICENSE`. |
| ARCH-27 | low | SMB-SUP-1, SMB-MNT-6 | Carried over: CI uses Node 24, this PC 26.13.0; RUNBOOK.md has no end-of-life plan for Node. | Local green runs do not fully predict CI. | Name one major version, use it in both, and add it to the end-of-life section. |

**Carried over, all low, not rechecked:** ARCH-5, ARCH-6, ARCH-8, ARCH-11, ARCH-12, ARCH-13, ARCH-15, ARCH-17, ARCH-18, ARCH-19, ARCH-22.

## Items from the previous gate
| Item | Status | Evidence |
|---|---|---|
| ARCH-40 / CODE-40 (names and hashes of the recordings) | fixed | RUNBOOK.md has the table of nine files, both music files included. `ASSETS.csv` holds each SHA-256, `cut_recordings.mjs` throws on another hash before VLC opens the file, and `source_hashes.test.mjs` passes here. I did not have the script refuse a file myself. |
| SEC-F-19 (threat model rows), architecture side | present | ADR-004 rows 7a to 7d and the trust boundaries. The security review decides on closing it. |
| ARCH-39, condition 3 | open | see the table; pull request 4 has joined the list |
| ARCH-4, conditions 8 and 11 | open | they need the first merge and the first release |

The conditions of the iteration 9 verdict name pull request 4, commit `2081009` and game hash `f3b6ec30…`. For this iteration they are pull
request 5, `7e33bff` and `b7044439…3d51`.

## Architecture assessment
- **Simplest architecture:** yes. One portable exe, no server, database or container. This round added no component. What could go: the
  far-tree pictures (ARCH-30) and the second solution path (ARCH-38).
- **Patch blast radius:** one engine version, three SHA-pinned actions, three pinned scanners, two runner images; no base image.
- **Patch time:** the limits along the longest chain are 12 + 12 = 24 minutes, and `test` takes about 4. A small Godot update of an approved
  game needs no manual step once it is 3 days old, provided Renovate runs (ARCH-42). Larger updates, game fixes and updates after a withdrawal
  wait for the user's yes, as signed off. The time of `release` is unmeasured (ARCH-4).
- **Dependency budget:** 0 npm packages (there is no npm manifest), 1 runtime dependency (Godot), ceiling 15. Nothing was added. All five
  ADRs are present and convincing.
- **Boundaries:** `src/core` loads nothing from `src/game`. Its one change, `player_to_delete()`, is a read-only function that gives the
  screen only the name and face it shows. The logic of the hoof loop is now a pure function (`place_in()`) with its own test.
- **Failure modes:** no record, a damaged record, an unreachable GitHub and a missing `release.json` all prevent a release. The picture
  command now ends with exit code 1 instead of delivering a wrong picture.
- **State:** local files, format unchanged. SMB-RUN-6 (managed Postgres) does not apply to an offline desktop game.
- **Upgrade path and end of life:** documented for Godot and Windows 10; Node is the gap (ARCH-27).
- **Traceability:** the changes trace to the findings of the iteration 9 reviews and to decisions 33CFB5E7 and E99FD84E.

## Strengths worth keeping
- Page, licence and SHA-256 of a recording stand in one row that the script, the test and the SBOM all read.
- The release rules stay a plain script over local files that anyone can ask on any PC.
- The fixes stayed small and brought no new dependency, and the rules of the game did not change.

## Summary
A small round that does what was asked. All tests pass in my run and on GitHub for this commit, and there are no critical or high findings, so
the verdict is pass. No finding calls for another change to the game before the human is asked. Two things need the owner or the orchestrator
on GitHub: close the old pull requests 1 to 4 (ARCH-39), and check that the Renovate app is installed, because without it the automatic
engine updates never start (ARCH-42).

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
