# Architecture review: iteration 15 (requirements version 7)
Reviewer: architecture-reviewer · Date: 2026-12-29 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- **Read:** the version 7 changes in REQUIREMENTS.md, the iteration 14 gate verdict and my own iteration 14 review, the dev report, the scan summary,
  ADR-003, ADR-005 and the change to ADR-004, the baseline, `ci.yml`, `renovate.json`, RUNBOOK.md, and the diff `ea47674..a9b7c95` of `src/`, `tools/`,
  RUNBOOK.md and JUHEND.md. I did not reread ADR-001 and ADR-002 (unchanged), and read of the changed locked tests only `mouse.test.mjs`.
- **Independence:** I saw the file name `ui.md` in this iteration's `reviews/` folder and did not open it.
- **Ran on commit `a9b7c95`:**

  | Step | Result |
  |---|---|
  | Lock | 51 of 51 files match `.lock` |
  | Parse check | `checked 74 scripts, 0 with errors` |
  | Unit tests | `121 tests, 0 failed checks`; Node unit tests 7 of 7 pass |
  | Game acceptance | `286 tests, 286 passed, 0 failed` |
  | Static acceptance, with the delivered exe, `bench.json` and pictures | 60 tests, 59 pass, 0 fail, 1 skipped (the clicks in the exe, see ARCH-54) |
  | Exe in `mustangimaa-valjund/` | SHA-256 `092712ad…eb5a9d0`, as in the dev report; no file in `src`, `assets`, `i18n` or the project and export settings is newer |
  | `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet"; hash `300098f7…9e0bc9`, as in the dev report |
  | `scan.mjs --verify` on the review scan | `VERIFIED: complete, pinned, canaries found, outputs intact` |

- **CI on GitHub:** run 52551255211, pull request 10 (a draft, head `a9b7c95`): `test` passed in 4 min 11 s, `scan` in 2 min 1 s; `plan` and `release`
  were skipped, as they must be on a pull request. I could not read its log: the factory guard refused the command.
- **Not done:** branch protection (the guard does not let me call the GitHub API), the signed hash of the requirements, playing the exe, running
  `click-exe.ps1` or the speed measurement. The last two open windows on the user's screen.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-53 | medium | NFR-008, FR-039, SMB-MNT-5 | New, `needs_validation`. Every level is a share of the screen (`catalog.gd` `LEVEL_PARTS`, `quality.gd:17`), but speed is only measured at 1920 x 1080 (`src/tools/stage.gd:7`). The dev report says the reference PC's main screen is now 3840 x 2160. There the default "keskmine" draws 3264 x 1836, about 6.0 million pixels. That is 2.9 times what "kõrge" drew in the measurement (2.07 million, 50 to 69 frames per second). Missing fact: the speed at 3840 x 2160. | The first start on that screen may stutter, and the user's trial may judge the game by it. No requirement is broken: NFR-008 names "madal" at 1920 x 1080, and the parent can choose a lower level. | No game change needed before the trial. Tell the user which screen the numbers are for, and that "madal" or a lower resolution is the remedy. Ask how "keskmine" runs on the large screen. If it is poor, offer a pixel limit for the levels; that changes FR-039 AC-1 and needs a sign-off. |
| ARCH-54 | low | FR-037 AC-1, NFR-001, SMB-MNT-3 | New. FR-037 AC-1 wants the finished exe clicked before the user gets it. (a) A small Godot update goes out by itself, and neither the follow-up issue (`followup.mjs`, "Mida teha") nor RUNBOOK.md "After a small engine update" names the clicks. RUNBOOK.md says itself that CI cannot do them. (b) The proof for this exe lies only in a temporary folder: `clicks.json` there has 19 clicks of 138 to 142 ms and the hash of the delivered exe. (c) `-FullScreen`, which RUNBOOK.md step 7 asks for, has never run to the end (dev report). | An engine update that breaks real mouse input would first be noticed by the child. The headless tests with held clicks cover most of this. The proof can vanish with the temporary folder. | Add the click check to the follow-up text and that RUNBOOK.md section. Keep `clicks.json` with the iteration. Run `-FullScreen` once with the game in front, or say in RUNBOOK.md that the film replaces it. None of this changes the game hash. |
| ARCH-55 | low | SMB-MNT-5 | New. `click-exe.ps1` (219 lines, a third of them Windows calls) has about 20 button places as fixed pixels, recognises the settings by one colour and answers the parents' gate with "56" up to 80 times. | Each change to a menu breaks the tool, and a click on a wrong place can still pass, because the static test only sees that two pictures differ. | Keep it: the fault of iteration 14 escaped every test inside the game. When a menu changes next, cut it to the four places the requirement names (farm menu, gear, pause, settings). |
| ARCH-56 | low | SMB-MNT-5, FR-038 AC-3 | New. The keys on the controls page are typed in (`ui_controls.gd` `ROWS`), while the skip hint reads them from the input map (`ui_overlay.gd`). The list of rows stands twice: `ROWS` and `Catalog.CONTROLS`, which gives the spoken text. | A changed key or a new row must be edited in several places. The locked test presses every key shown, so a wrong key is caught. | At the next change, build the page from `Catalog.CONTROLS`. Typed keys are acceptable while that test stands. |
| ARCH-57 | low | NFR-008, NFR-015 | New, `needs_validation`. "Keskmine" and "kõrge" are 11 to 25 % slower than in iteration 14 (dev report). The developer blames three screens and a PC in use, and says this is not proven. I found nothing in the diff that draws more at the levels. RUNBOOK.md asks for a measurement with nothing else running. | The user would say yes to numbers that may not describe the game. "Madal" is far above its limit (138 or more against 30). | Measure again with one screen and nothing else open before the user's yes is recorded. |
| ARCH-42 | medium | SMB-DEP-4, NFR-001, SMB-MNT-3 | Carried over, `needs_validation`. RUNBOOK.md was edited in this round, but "One-time setup on GitHub" still names only branch protection, not the Renovate app. Missing fact: whether the app is installed. | Without the app no engine or action update is ever proposed, and nothing reports that. | The owner checks that Renovate is installed for this repository. Add the step to RUNBOOK.md. After the merge, look for its first issue or pull request. |
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over. `gh release list` is empty: `plan` and `release` have never run on GitHub. | The last steps of the patch path are unproven. | As before: check `hold` on the first merge, all six files and the exe of the first release, and withdraw a release once as a drill. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over, and larger: 49 new voice files, which the developer has not listened to. Nothing checks that a voice file says its text. | A wrong or outdated voice ships while CI stays green, and small children rely on it. | Commit a manifest `key -> SHA-256 of the spoken text` and compare it in `make_voice.py --check`. The user listens to both new pages in the trial. |
| ARCH-52 | low | SMB-MNT-5, FR-004 AC-3 | Carried over; `world.gd` changed only in `set_quality`/`set_picture`. When no way is found, the trip goes straight on and nothing is logged. | A later map can bring the fault back without a sign. | Log it, keep the skipped point, and let the unit test fail on an empty way. |
| ARCH-7 | low | SMB-MNT-5 | Carried over, slightly worse: `ui.gd` has 1213 lines (1142 before) and `core.gd` 1357 (1339 before), although the settings moved out of it. The two new pages rightly have files of their own. | Any menu change still lands in one large file. | Before stage 2, move the building blocks (`chips`, `on_off`, `key_cap`, `back_button`) into their own file. |
| ARCH-47, ARCH-46 | low | SMB-MNT-5, SMB-MNT-3 | Carried over; ADR-003 and ADR-005 are unchanged. The reasons for this round's design (act when the button is let go; levels as rows of four parts) stand only in decision 464C9834. | Someone who reads only the ADRs misses them. | One short paragraph in each ADR at the next change. |
| ARCH-27 | low | SMB-SUP-1, SMB-MNT-6 | Carried over: CI pins Node 24, RUNBOOK.md asks only for "Node.js LTS", and its end-of-life section names only Godot and Windows 10. | Local green runs do not fully predict CI. | Name one major version, use it in both, and add it to that section. |

**Carried over, all low, not rechecked or unchanged:** ARCH-5, ARCH-6, ARCH-8, ARCH-11, ARCH-12, ARCH-13, ARCH-15, ARCH-17, ARCH-18, ARCH-19, ARCH-21,
ARCH-22, ARCH-23, ARCH-24, ARCH-30, ARCH-36, ARCH-37, ARCH-38, ARCH-41, ARCH-43, ARCH-45, ARCH-48, ARCH-49, ARCH-51.

## Items from the previous gate
| Item | Status | Evidence |
|---|---|---|
| ARCH-52 with CODE-55, "at the next change to the game" | not done | see ARCH-52; still low |
| SEC-F-21 (note in ADR-004) | done | ADR-004 now says it was reviewed for versions 6 and 7 |
| ARCH-4, ARCH-42 | open | they need the first merge, the first release and the owner |
| The human's yes | not given | `plan` says `hold` |

The merge conditions of iteration 14 name pull request 9, `ea47674`, game hash `bf2adabf…0eac2b` and exe `293259c9…7b12390c`. They now concern pull
request 10, `a9b7c95`, `300098f7…9e0bc9` and `092712ad…eb5a9d0`.

## Architecture assessment
- **Simplest architecture:** yes. Still one portable exe with no server, database or container. The round adds three source files and no dependency.
- **Computer settings (`machine_settings.gd`, 215 lines):** a good cut. It holds the file, the checks, what is offered and where the window goes, and
  the screen is passed in, so tests need no real display. One list of allowed values serves the page, the file check and the levels.
- **Mouse fix:** at its cause. The focus is let go after the click, and a changed screen waits until the button is up. The waiting ends also when the
  window loses the focus, so a lost release cannot freeze the screen.
- **What could be removed:** most of `click-exe.ps1` (ARCH-55) and the second list of rows (ARCH-56). Neither is worth a new round.
- **Failure modes:** a missing, damaged or foreign `seaded.json` gives usual values one by one, and a size that does not fit this screen is kept but not
  used. The file is not written atomically; a cut-off write only costs the computer settings, not a player.
- **Patch blast radius:** unchanged. One engine version, three SHA-pinned actions, three pinned scanners, two runner images, no base image.
- **Patch time:** the limits along the longest chain are 12 + 12 = 24 minutes (NFR-001 allows 25); `test` used about a third of its limit. A small Godot
  update of an approved game needs no manual step before release once it is 3 days old, provided Renovate runs (ARCH-42). Larger updates and game fixes
  wait for the user's yes, as signed off. The time of `release` is unmeasured (ARCH-4).
- **Dependency budget:** 0 npm packages (no npm manifest, so `npm ls` does not apply) and 1 runtime dependency (Godot); the ceiling is 15. All five
  ADRs are present; ADR-003 and ADR-005 need small additions.
- **State:** local files; the format of the players' files is unchanged. SMB-RUN-6 (managed Postgres) does not apply to an offline desktop game.
- **Upgrade path and end of life:** documented for Godot and Windows 10; Node is the gap (ARCH-27).
- **Traceability:** the changes trace to FR-037, FR-038 and FR-039 and to decisions B1CCF2FA, 09F2B4BB and 464C9834. Every criterion of the three has a row in
  TRACEABILITY.md.

## Strengths worth keeping
- The settings only accept what is offered on this screen, through one function (`choose`), for the page and for every other caller.
- The levels and the parent's own choices use the same four parts and the same code, so they cannot drift apart.
- The shared test helper now clicks at human speed, so the whole suite covers the fault that had escaped it.

## Summary
The round fixes the mouse and adds the two pages the user asked for, without a new dependency and without touching the release path or the players' files. All tests
pass in my run, except one skipped because it needs the click recordings, and CI is green for this commit. There are no critical or high findings,
so the verdict is pass. Nothing has to be fixed before the user tries the exe. For the trial, two things matter: the speed on the 3840 x 2160 screen is unmeasured (ARCH-53), and
nobody has listened to the 49 new voices (ARCH-16). Before the user's yes is recorded, the speed should be measured again on a quiet PC (ARCH-57).

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
