# Architecture review: iteration 11 (requirements version 5)
Reviewer: architecture-reviewer · Date: 2026-12-27 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- **Read:** the parts of REQUIREMENTS.md that bear on architecture (header, NFR-001, NFR-008, NFR-010, NFR-015), SIGNOFF.json, the iteration 10
  gate verdict, my iteration 10 review, the dev report, the scan summary, ADR-001 and ADR-003, the baseline headings for DEP, SUP, RUN and MNT,
  `ci.yml`, `renovate.json`, `plan.mjs`, `export_presets.cfg`, `project.godot`, RUNBOOK.md (from "Dependency updates" on, and its changes), and
  every change since `a2138cc` outside `.factory/`, except `test_first_look.gd`. ADR-002, ADR-004 and ADR-005 are unchanged since the last
  gate and were not read again.
- **Independence:** I listed the file names in this iteration's `reviews/` folder. I opened no other review.
- **Ran on commit `83859e2`** (Node 26.13.0, Godot 4.8-stable):

  | Step | Result |
  |---|---|
  | Lock | every file listed in `.lock` matches |
  | Parse check | `checked 68 scripts, 0 with errors` |
  | Unit tests | `104 tests, 0 failed checks`; Node unit tests 6 of 6 pass |
  | Game acceptance | `239 tests, 239 passed, 0 failed` |
  | Static acceptance | 56 tests, 53 pass, 0 fail, 3 skipped (I gave no exe, benchmark or picture path) |
  | Exported pack, made by me in the scratch folder | `1254 texts, 80 screens looked at, 0 faults`, exit code 0 |
  | Delivered exe, `check-export.sh` | `The exe starts and ends without an error.` (18 s). Only the end of the output was kept, so I did not see its fault count, but the script stops before that line if there is a fault. |
  | Exe in `mustangimaa-valjund/` | SHA-256 `f25e90a5…1a242d`, as in the dev report |
  | `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet"; hash `16a6b624…d5ec`, as in the dev report |

- **CI on GitHub:** run 52144256987 (pull request 6, head `83859e2`). `test` passed in 4 min 32 s, `scan` in 1 min 18 s, `plan` and `release`
  skipped, as they must be on a pull request. Its log shows the new step: `1254 texts, 80 screens looked at, 0 faults`.
- **Not done:** I did not look at the screen of the exe or listen to it. The guard refused the GitHub API, so branch protection is not checked.
  It also refused one command that wrote a file and one that named the plugin folder; I did those steps another way.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-39 | medium | NFR-015, NFR-001, SMB-DEP-4 | Carried over, still open (condition 3 of the last gate). `gh pr list --state open` shows 1 to 6. Number 2 (`iteration-5`) is not a draft and is `MERGEABLE`, `CLEAN`; its workflow releases without the `plan` job. Number 5 has now been replaced too, and it holds the version whose exe has no texts. | One wrong click on "Merge" at number 2 publishes the version whose graphics the user rejected, past every release rule. | Close 1 to 5 without merging. `gh pr list --state open` must show only 6. |
| ARCH-42 | medium | SMB-DEP-4, NFR-001, SMB-MNT-3 | Carried over, `needs_validation`. RUNBOOK.md, "One-time setup on GitHub", still names only branch protection and not the Renovate app. `gh pr list --state all --author app/renovate` and `gh issue list --state all` are empty. `renovate.json` is not on `origin/main`, so nothing could run yet. Missing fact: whether the app is installed. | Without the app no engine or action update is ever proposed, and nothing reports that. An update by hand is documented. | The owner checks that Renovate is installed for this repository. Add the step to RUNBOOK.md. After the merge, look for its first issue or pull request. No game change. |
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over. `plan` and `release` have never run on GitHub (`gh release list` is empty). The new check of the real exe in `release` has therefore run only on this PC; the pack check in `test` has run on GitHub. | The last steps of the patch path are unproven. | On the first merge without a yes, check that `plan` says `hold`. After the first release, check all six files and open the released exe. Withdraw a release once as a drill. Record real job times in RUNBOOK.md. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over. The new check proves that every text has a voice file that loads (`check_export.gd:107-109`), not that the file says that text. No text or voice changed in this iteration. | An edited text ships with old audio while CI stays green. | Commit a manifest `key -> SHA-256 of the spoken text` and compare it in `make_voice.py --check`. |
| ARCH-44 | low | SMB-MNT-3 | New. `check-export.sh:12` and `check-no-appdata.sh:7` make a temporary folder, copy the exe (173 MB) into it and never delete it; neither has a `trap`. This PC has 24 such copies in `/tmp` (`ls -d /tmp/tmp.*/game/Mustangimaa.exe`), about 4 GB; one is from my own run. | Every local check costs another 173 MB. GitHub runners are thrown away, so CI is not affected. | `trap 'rm -rf "$empty"' EXIT` (and `$probe`). The owner can delete the old copies. No game change, the hash stays. |
| ARCH-45 | low | SMB-MNT-5 | New. `check_export.gd` (347 lines) drives the game through private parts: `_core._cur` (`:299-300`), `_main._voice` (`:217`), `ui._open_panel` and `_close_panel` (`:221-255`). It also holds its own walk through the whole game. | Renaming an internal part stops CI and the release. It fails on the safe side, but an urgent patch would have to repair the check first. | At the next change, set age group and stage through a debug function of the facade, like `debug_set_bar`, and give the panels a public name. Not worth a new round. |
| ARCH-46 | low | SMB-MNT-3, NFR-010 | New. ADR-003 lists the steps of `test` and `release` but not the check of the exported game, and no ADR says that the texts are read from the imported translation, uncompressed. Both decisions stand only in `decisions.jsonl` (80064806, 93D12F90), in RUNBOOK.md and in code comments. | Someone who reads only the ADRs could drop the step or go back to the CSV. Unit tests would stop both. | Two sentences in ADR-003 at the next change. |
| ARCH-7 | low | SMB-MNT-5 | Carried over, slightly grown: `ui.gd` went from 1114 to 1142 lines. `tooltip_text` now only carries the name for the overlay and the locked tests, while `PictureButton` keeps Godot from drawing it (`ui.gd:446-450`, `ui_overlay.gd:97-99`). | Any menu change lands in this one file. | Before stage 2, move the building blocks into their own file with public names. |
| ARCH-43 | low | SMB-MNT-5, NFR-010 | Carried over; `ui_gate.gd` is unchanged: the list of text-key prefixes that get a question mark is in code. | A new kind of question gets a full stop unless someone knows the list. | Keep the mark with the text, or let the task say whether it asks. |
| ARCH-41 | low | SMB-MNT-5, NFR-015 | Carried over; `plan.mjs` is unchanged: the number 16 is written by hand in several files. | Adding a picture later makes the yes on record incomplete. | Keep the number in one place. |
| ARCH-36 | low | NFR-001, SMB-MNT-3 | Carried over; the `plan` job is unchanged. A `hold` leaves the run green and shows only on its summary page. | An engine security fix can wait unnoticed. | Emit a `::warning::` or open an issue when a Godot change is held. |
| ARCH-37 | low | NFR-015, SMB-SUP-1 | Carried over; the follow-up issue is still the last step of `release`. | One failed call, and the 7-day check depends on someone noticing. | A small job after `release` with only `issues: write` (needs the test-designer's agreement). |
| ARCH-27 | low | SMB-SUP-1, SMB-MNT-6 | Carried over: CI uses Node 24, this PC 26.13.0; the end-of-life section of RUNBOOK.md names only Godot and Windows 10. | Local green runs do not fully predict CI. | Name one major version, use it in both, and add it to that section. |

**Carried over, all low, not rechecked:** ARCH-5, ARCH-6, ARCH-8, ARCH-11, ARCH-12, ARCH-13, ARCH-15, ARCH-17, ARCH-18, ARCH-19, ARCH-21, ARCH-22,
ARCH-23, ARCH-24, ARCH-30, ARCH-38.

## Items from the previous gate
| Item | Status | Evidence |
|---|---|---|
| Condition 1 (the human's yes) | not given | Decision FA759DAF: the human did not accept the version, because text keys showed on the horse naming screen. This iteration answers that. |
| ARCH-39, condition 3 | open | see the table; pull request 5 has joined the list |
| ARCH-4, conditions 8 and 11 | open | they need the first merge and the first release |
| ARCH-42, condition 12 | open | needs the merge and the owner |

The conditions of the iteration 10 verdict name pull request 5, commit `7e33bff` and game hash `b7044439…`. For this iteration they are pull
request 6, `83859e2` and `16a6b624…d5ec`.

## Architecture assessment
- **The fault and its fix:** the cause was a difference between two environments: the project folder has the CSV, the exe does not. The fix
  removes the difference, because the game now reads the same imported file in both. That is simpler than a second copy of the texts or an
  export plugin, and it fits NFR-010 (Godot's own translation system).
- **The gap in the tests:** closed at the right place. The exported pack is checked on every pull request, and the real exe before it is signed
  and published. This also matters for small Godot updates, which are released without a yes first: a change in how Godot exports files would
  now stop them.
- **Simplest architecture:** yes. One portable exe, no server, database or container. The new check is a test tool and is not in the exe. What
  could go: `check-export.sh` and `check-no-appdata.sh` both copy the exe and run it for 300 frames, so one start could serve both.
- **Patch blast radius:** one engine version, three SHA-pinned actions, three pinned scanners, two runner images; no base image.
- **Patch time:** the limits along the longest chain are 12 + 12 = 24 minutes (NFR-001 allows 25), and `test` takes about 4.5. A small Godot
  update of an approved game needs no manual step once it is 3 days old, provided Renovate runs (ARCH-42). Larger updates and game fixes wait
  for the user's yes, as signed off. The time of `release` is unmeasured (ARCH-4).
- **Dependency budget:** 0 npm packages (there is no npm manifest, so `npm ls` does not apply), 1 runtime dependency (Godot), ceiling 15.
  Nothing was added. All five ADRs are present; ADR-003 needs a small addition (ARCH-46).
- **Boundaries:** `texts.gd` stays in `src/core` and loads nothing from `src/game`. The overlay draws the names of picture buttons, and `ui.gd`
  decides when.
- **Failure modes:** a missing text file used to be silent. Now it is an error in the log, a message to the player and exit code 1.
- **Release rules:** the game reads `texts.et.translation`, which the game hash leaves out. That is safe: the CSV and its `.import` settings are
  in the hash, the Godot version is compared separately, and CI makes the file from a clean checkout.
- **State:** local files, format unchanged. SMB-RUN-6 (managed Postgres) does not apply to an offline desktop game.
- **Upgrade path and end of life:** documented for Godot and Windows 10; Node is the gap (ARCH-27).
- **Traceability:** the changes trace to decisions FA759DAF, 88EC775A and 766349B2, and to NFR-010, FR-003 and FR-036.

## Strengths worth keeping
- The check runs in an empty folder and refuses to run on a project folder, so it cannot pass for the reason the old tests did.
- It takes the list of what must be there from the project itself, so a new voice or picture is covered without editing the check.
- A unit test keeps the order "export, check, sign, publish" in the workflow.

## Summary
The round repairs the fault the human saw at its cause and closes the gap that hid it. All tests pass in my run and on GitHub for this commit,
the exported pack and the delivered exe pass the new check, and there are no critical or high findings, so the verdict is pass. No finding
calls for another change to the game before the human is asked. The owner or the orchestrator should close the old pull requests 1 to 5
(ARCH-39) and check that the Renovate app is installed (ARCH-42).

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
