# Architecture review: iteration 14 (requirements version 6)
Reviewer: architecture-reviewer · Date: 2026-12-29 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- **Read:** REQUIREMENTS.md, the iteration 13 gate verdict and my own iteration 13 review, the dev report, the scan summary, ADR-001, ADR-003 and
  ADR-005, the baseline, `ci.yml`, `renovate.json`, RUNBOOK.md, and the full diff `9e4c867..ea47674` outside `.factory/` (six files). ADR-002 and
  ADR-004 are present and unchanged since `9e4c867`; I did not reread them.
- **Independence:** I saw the names `ui.md` and `code-screens` in this iteration's `reviews/` folder and opened neither.
- **Ran on commit `ea47674`:**

  | Step | Result |
  |---|---|
  | Lock | no file differs from `.lock` |
  | Parse check | `checked 70 scripts, 0 with errors` |
  | Unit tests | `118 tests, 0 failed checks`; Node unit tests 7 of 7 pass |
  | Game acceptance | `258 tests, 258 passed, 0 failed` |
  | Static acceptance, with the delivered exe, `bench.json` and pictures | 56 tests, 56 pass, 0 skipped |
  | `probe_way.gd` of iteration 13 (named by the last gate) | `0 of 233 standing places` (iteration 13: 69) |
  | Exe in `mustangimaa-valjund/` | SHA-256 `293259c9…7b12390c`; no file in `src`, `assets`, `i18n` or the project and export settings is newer |
  | `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet"; hash `bf2adabf…0eac2b`, as in the dev report |
  | `scan.mjs --verify` on the review scan | `VERIFIED: complete, pinned, canaries found, outputs intact` |

- **CI on GitHub:** run 52476280131, pull request 9, head `ea47674`. `test` passed in 4 min 14 s and `scan` in 1 min 35 s; `plan` and `release` were
  skipped, as they must be on a pull request. Its log shows 258 of 258, 118 unit tests and `1254 texts, 80 screens looked at, 0 faults`.
- **Not done:** I did not play the exe, run `check-export.sh` on it, repeat the speed measurement or check branch protection.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-42 | medium | SMB-DEP-4, NFR-001, SMB-MNT-3 | Carried over, `needs_validation`. RUNBOOK.md "One-time setup on GitHub" names only branch protection, not the Renovate app. The list of all issues is empty and all nine pull requests are the project's own iterations. `renovate.json` is not on `origin/main`, so nothing could run yet. Missing fact: whether the app is installed. | Without the app no engine or action update is ever proposed, and nothing reports that. | The owner checks that Renovate is installed for this repository. Add the step to RUNBOOK.md. After the merge, look for its first issue or pull request. No game change. |
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over. `gh release list` is empty: `plan` and `release` have never run on GitHub. | The last steps of the patch path are unproven. | On the first merge without a yes, check that `plan` says `hold`. After the first release, check all six files and open the released exe. Withdraw a release once as a drill. Record real job times in RUNBOOK.md. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over. Nothing checks that a voice file says its text. No text or voice changed in this iteration. | An edited text ships with old audio while CI stays green. | Commit a manifest `key -> SHA-256 of the spoken text` and compare it in `make_voice.py --check`. |
| ARCH-52 | low | SMB-MNT-5, FR-004 AC-3 | New to this review; older than this round. When `way()` finds nothing it returns an empty list (`walker.gd:66-67`), and `route()` adds that list without looking (`world.gd:185-187`). The character then goes straight from where it stands to the point after next, through whatever is there, and nothing is logged. CODE-51 showed itself in just this way. No place that still triggers it is known: the probe gives 0 of 233, the new unit test passes, and the dev report names 6000 random starts with 0. | If a later map (stage 2) has a closed corner or a new thick obstacle, the same fault comes back without a sign. | At the next change: when the list is empty, write one line to the game log and keep `pts[1]`, so that no point is dropped; let the unit test fail on an empty way. Not worth a new round. |
| ARCH-49 | low | SMB-MNT-5 | Carried over, improved. The eaves of barn, silo and windmill now stand in `Map.BUILDINGS`. Still tuned to each other in separate files: `near` 0.35 m (`follow_camera.gd:9-10`), `RADIUS` 0.5 (`walker.gd:10`), the correction for the stable (`buildings.gd:122`), the widened well and `STOPS` in `plants.gd`. | Whoever changes one of them alone can put the camera into a wall. The unit test on the camera's room catches this at the buildings, not at trees or horses. | As before: name the shared distance once and derive the others from it, at the next change to these files. |
| ARCH-51 | low | FR-032 AC-5, SMB-MNT-5 | Carried over, `needs_validation`; the dev report says the distance to conifers is unchanged. Missing fact: whether a child feels stopped by nothing. | A child can be stopped a step before the branches. | Ask the human to walk round a low conifer in the trial. If it disturbs, use a smaller or a round stop. |
| ARCH-47 | low | SMB-MNT-5 | Carried over; no ADR changed. The reasons for the own camera and loudness code stand only in `decisions.jsonl`. This round's choice (begin the way in a free cell nearby, not a finer grid) is likewise only in decision 2FA044DC. | A later maintainer may swap in engine parts and lose what the requirements ask for. | A short paragraph in ADR-005 at the next change: the engine parts considered, why they do not fit, why the character keeps 50 cm from walls, and how a trip finds its way. |
| ARCH-48 | low | SMB-MNT-5 | Carried over. `_walks`, `_cut`, `_on_foot`, `_arrived`, `_low`, `_face`, `_at` and `_trip` still live in `world.gd` and depend on the call order inside a frame. There are now two kinds of cut: `_cut` turns the view and moves the camera, `begins` only moves the camera (`world.gd:513-526`). The comment explains it well. | A new way to move the character (stage 2) must set the right flags in the right order. | As before: one small object for the view state when stage 2 adds a way to move. |
| ARCH-46 | low | SMB-MNT-3, NFR-010 | Carried over; ADR-003 is unchanged. It names neither the check of the exported game nor the imported text file as the source of the texts. | Someone who reads only the ADRs could drop the step. | Two sentences in ADR-003, together with ARCH-47. |
| ARCH-7 | low | SMB-MNT-5 | Carried over; `ui.gd` is unchanged at 1142 lines. | Any menu change lands in this one file. | Before stage 2, move the building blocks into their own file. |
| ARCH-36, ARCH-37 | low | NFR-001, NFR-015 | Carried over; `ci.yml` is unchanged. A `hold` leaves the run green, and the follow-up issue is the last step of `release`. | A held engine fix or a missing 7-day notice can go unnoticed. | Emit a `::warning::` when a Godot change is held; a small job of its own for the issue. |
| ARCH-27 | low | SMB-SUP-1, SMB-MNT-6 | Carried over: CI pins Node 24, RUNBOOK.md asks only for "Node.js LTS", and its end-of-life section names only Godot and Windows 10. | Local green runs do not fully predict CI. | Name one major version, use it in both, and add it to that section. |

**Carried over, all low, not rechecked:** ARCH-5, ARCH-6, ARCH-8, ARCH-11, ARCH-12, ARCH-13, ARCH-15, ARCH-17, ARCH-18, ARCH-19, ARCH-21, ARCH-22,
ARCH-23, ARCH-24, ARCH-30, ARCH-38, ARCH-41, ARCH-43, ARCH-45.

## Items from the previous gate
| Item | Status | Evidence |
|---|---|---|
| CODE-51 | fixed, as far as my checks reach | `probe_way.gd` prints 0. The new test starts at all four sides of every solid thing, goes to all four places and passes here and on GitHub |
| CODE-50 | fixed, as far as my checks reach | the new test walks down, right, left and up after grooming and passes; I followed the flags in `world.gd:496-526` for grooming, riding, opening a player and trips and found no case that cuts wrongly |
| ARCH-50 | closed | the height check is gone and the comment is right. `world.blocked()` is now called only by tests; harmless |
| ARCH-49 with CODE-52 | partly done | see ARCH-49 |
| Condition 1 (speed with the screen unlocked) | measured; "unlocked" rests on the dev report and decision FE078FE3 | `bench.json` passes the static test: 158 or more frames per second in all views on "madal" (limit 30), start screen after 6.6 s (limit 15) |
| Condition 5 (one open pull request) | met in substance | 7 and 8 are closed; only pull request 9 is open, a draft |
| Condition 2 (the human's yes) | not given | `approvals.json` has no records; `plan` says `hold`. Decision 34783584 says itself that it is not the yes to the release |
| ARCH-4 and ARCH-42 | open | they need the first merge, the first release and the owner |

Conditions that named pull request 8, `9e4c867`, game hash `a40f5fb1…0b24` and exe `9c171b15…1bedc02` now concern pull request 9, `ea47674`,
`bf2adabf…0eac2b` and `293259c9…7b12390c`.

## Architecture assessment
- **Simplest architecture:** yes. Still one portable exe with no server, database or container. This round adds no file and no dependency; the game code
  grew by 16 lines net.
- **Is the fix for the trips the simplest?** Yes. It keeps the engine's own path finder and only chooses a better first cell (at most 81 are looked
  at, once per trip). A finer grid would cost more and keep the same fault in smaller cells.
- **What could be removed:** nothing that is worth a new round.
- **Boundaries:** slightly better. The table of buildings holds its own eaves, and the camera no longer compares views to tell riding from walking.
- **Failure modes:** the one weak spot is the silent straight line when no way is found (ARCH-52).
- **Patch blast radius:** unchanged. One engine version, three SHA-pinned actions, three pinned scanners, two runner images, no base image.
- **Patch time:** the limits along the longest chain are 12 + 12 = 24 minutes (NFR-001 allows 25). `test` took 4 min 14 s with the new, longer trip test,
  about a third of its limit. A small Godot update of an approved game needs no manual step once it is 3 days old, provided Renovate runs (ARCH-42).
  Larger updates and game fixes wait for the user's yes, as signed off. The time of `release` is unmeasured (ARCH-4).
- **Dependency budget:** 0 npm packages (no npm manifest, so `npm ls` does not apply) and 1 runtime dependency (Godot); the ceiling is 15. All five
  ADRs are present; ADR-003 and ADR-005 need small additions.
- **State:** local files, format unchanged. SMB-RUN-6 (managed Postgres) does not apply to an offline desktop game.
- **Upgrade path and end of life:** documented for Godot and Windows 10; Node is the gap (ARCH-27).
- **Traceability:** the changes trace to FR-004 AC-2, AC-3, AC-4 and AC-8 and FR-032 AC-5 and AC-7. No requirement or locked test changed.

## Strengths worth keeping
- Both faults were fixed at their cause, in few lines, and each has a test that covers the whole class of places and directions, not only the reported spot.
- A test that used to skip named places now fails when nobody can stand there.

## Summary
A small round that fixes the two faults the human asked for and five small findings, with no new dependency and no change to the rules, the saves or the
release path. All tests pass in my run and on GitHub for this commit. There are no critical or high findings, so the verdict is pass. The one new
finding (ARCH-52) is low and can wait for the next change. Open before a release are the human's yes for this exact game and the first real run of the
release path; the owner should also check that the Renovate app is installed (ARCH-42).

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
