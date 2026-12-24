# UX review, iteration 5 (Mustangimaa), repeat after the second CI fix

Tree reviewed: commit ec3ca18 plus uncommitted changes to `.github/workflows/ci.yml` and `RUNBOOK.md`.
Type: desktop game (Godot 4.8), no web interface. `prototype_sha256` = none, so there is no prototype table.
`signoff-hash.sh mustangimaa` gives `requirements_sha256=6968e533...` and `prototype_sha256=none`, the same as `SIGNOFF.json`.

## Scope and method
- The two changes since the previous report do not touch anything a player or parent sees. `ci.yml` changes how CI runs the static tests. `RUNBOOK.md` changes the same command for developers.
- Game code is unchanged since iteration 4: `git diff --stat cd67629 -- src i18n assets project.godot export_presets.cfg` lists only `assets/ASSETS.csv` (one line, voice licence).
- Run now: `node --test tests/acceptance/static/*.test.mjs` on this PC (not Node 24) gives 27 tests, 26 pass, 0 fail, 1 skipped. This matches the count RUNBOOK.md names. `tests/acceptance/.lock` has no mismatches.
- Read, not re-run: the game, unit and acceptance results.
- No new windowed playtest and no screenshots, because no game code, text or picture changed. The iteration-4 evidence in `.factory/iterations/4/reviews/ux-screens/` still describes the game.

## Personas and key tasks
| Persona | Key tasks | State |
|---|---|---|
| Small child (3-6) | pick a profile, care for the horse, gate maths, ride and jump, all with voice | game unchanged; UX-10, UX-11 open |
| School child (7-12) | walk the farm, maths, steer and jump, courses and awards | game unchanged; UX-20, UX-21 open |
| Youth (13+) | precise riding, harder maths | game unchanged |
| Parent | download, verify, first start, settings, move to another PC | UX-24, UX-25, UX-26 open |

## Open findings
No critical or high finding. No finding is new in this repeat.

### Medium
- **UX-24** (NFR-011; parent downloads and sets up). `JUHEND.md:90` points to `LITSENTSID.txt`, but download steps 2-3 (lines 9-10) name only the exe and its `.sha256`. The release publishes the file as a separate asset (`ci.yml:142-145`), and nothing in `src/` writes or shows it. A parent who follows the guide can end up with a game folder, and copies of it, without the voices' attribution and licence. Fix: add `LITSENTSID.txt` and `JUHEND.md` to step 2 and say to keep them in the game folder, or publish one zip.
- **UX-20** (FR-004 AC-2, SMB-UX-2). Walking to the arena leaves the horse in the stall, yet the panel offers "Istu selga" and "Vii hobune talli". Mounting is refused with "Selga saab istuda treeningväljakul või niidul." while the child is in the arena (iteration-4 `02_mount_refused.png`, `gate.log`). Fix: show these actions only when they apply, or say that the horse is in the stable and offer to bring it. New text needs a voice line.
- **UX-21** (NFR-003, FR-019). Nothing on screen or in the voice tells the player about walk mode and menu mode (Tab or gamepad Y). Only `JUHEND.md` does. Fix: a spoken icon-and-text hint on the farm.
- **UX-10** (FR-002 AC-4). The age buttons are text only (`i18n` keys `age.*`; iteration-4 `walk.log`), so a child who cannot read cannot tell them apart. Fix: add a picture to each.
- **UX-11** (G-1, NFR-003). The new-player form and the stall panel are taller than the window at 1920x1080. "Alustame!", "Toit" and "Maiused" need scrolling (iteration-4 `01_farm_start_7_9.png`). Fix: two-column layout and a pinned start button.

### Low (UX-6 is medium to low)
- **UX-6** (medium, FR-017 AC-4): hints and the cabinet's award list vanish as timed toasts. Fix: a panel with a close button.
- **UX-7**: a wrong parent-gate answer returns with no message. Fix: a short neutral "Proovi uuesti".
- **UX-9**: settings is one long scrolling list with delete buttons next to the overview text. A second confirmation limits the risk.
- **UX-13** (SMB-UX-2): the name error shows twice, and the toast overlaps the speaker button. Fix: drop the toast when the inline message shows.
- **UX-14**: first focus is the speaker button, not the name field. Fix: focus the field.
- **UX-15** (NFR-003): the face buttons share one spoken name, so keyboard and read-aloud users cannot tell them apart. Fix: "Nägu 1" to "Nägu 8".
- **UX-22**: between zones the panel keeps the last place name and actions. Fix: a neutral "Õu" heading.
- **UX-23**: result-screen star labels wrap away from their stars. Fix: one row per star.
- **UX-25**: the licence section in `JUHEND.md:84-90` is written for the project, not the parent. Fix: two plain sentences (free of charge; the game and its voices must not be sold) and a pointer to `LITSENTSID.txt`.
- **UX-26**: typo at `JUHEND.md:69`, "panda" should be "panna".

UX-6 to UX-15 are carried from iterations 1-3 and were not re-run. UX-20 to UX-23 are from the iteration-4 playtest. The iteration-4 and iteration-5 approvals accepted these as follow-ups.

## Errors, accessibility, translation, security UX
No change in the game. The guide still asks the parent to check the checksum before choosing "Käivita siiski", which nudges toward safe behaviour.

## Developer experience note (not a finding)
`RUNBOOK.md` now gives a command that matches CI and states the expected test count. `tests/acceptance/README.md:12,18` still shows the folder form, which Node 24 rejects. That file is locked, and the developer report hands it to the test-designer.

## Not covered: manual release checks
Gamepad, real-mouse hover read-aloud (FR-019 AC-2), listening to voice and sounds (FR-020 AC-1 to AC-3), NFR-008 frame rate, Windows 10/11 smoke test, USB stick, second PC. The first real release run should also confirm that the release page offers the files the guide names.

The orchestrator recorded (decision 3BC2E1B1) that the automatic benchmark scene named in NFR-008 does not exist. It is not a UX flow and I did not assess it, but the manual frame-rate check cannot use it.

## Verdict
Pass. No critical or high UX finding.

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
