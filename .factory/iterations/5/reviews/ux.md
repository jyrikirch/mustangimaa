# UX review, iteration 5 (Mustangimaa)

Type: desktop game (Godot 4.8), no web interface, `prototype_sha256` = none. There is no prototype, so there is no prototype table.

## Scope and method
The game did not change since the iteration-4 review. `git diff cd67629 -- src i18n assets project.godot export_presets.cfg` shows one line, in `assets/ASSETS.csv` (voice licence). Iteration 5 changes the CI install script, the licence records and `JUHEND.md`.

- I read the diffs of `JUHEND.md`, `LITSENTSID.txt`, `RUNBOOK.md` and `install-godot.sh`, and the release step in `ci.yml`.
- `python tools/voice/make_voice.py --check`: `1254 texts ... 0 still silent placeholders`. So the new `JUHEND.md` line (computer voice, no longer silent placeholders) is true as far as files go. I did not listen to them.
- `sha256sum -c tests/acceptance/.lock`: 0 lines not OK. `results/acceptance-ui.xml`: 114 tests, 0 failures (read, not re-run).
- I did not run a new windowed playtest and made no screenshots, because no game code, text or picture changed. The iteration-4 playtest evidence (`.factory/iterations/4/reviews/ux-screens/`) still describes this build.

## Personas and key tasks
| Persona | Key tasks | This iteration |
|---|---|---|
| Small child (3-6) | pick profile, care for the horse, gate maths, ride and jump, all with voice | unchanged |
| School child (7-12) | walk the farm, maths, steer and jump, courses and awards | unchanged |
| Youth (13+) | precise riding, harder maths | unchanged |
| Parent | download, verify, first start, settings, move to another PC | `JUHEND.md` changed |

## New findings

### UX-24 (medium) NFR-011, task: parent downloads and sets up the game
`JUHEND.md` now sends the parent to `LITSENTSID.txt` ("Kõigi varude autorid ja litsentsid on failis `LITSENTSID.txt`"). Its "Allalaadimine" steps (lines 6-10) name only `Mustangimaa.exe` and `Mustangimaa.exe.sha256`. The release publishes `LITSENTSID.txt` as a separate asset (`ci.yml:136-139`). Nothing in `src/` writes or shows it (`grep -rn LITSENTSID src`: no match).

A parent who follows the guide therefore does not have the file it points to. The game folder, and any copy of it on another PC, carries the CC BY-NC-SA voices without their attribution and licence. NFR-011 says the game folder has `LITSENTSID.txt`. This gap is older than this iteration; the non-commercial share-alike licence makes it matter more.

Fix: add `LITSENTSID.txt` (and `JUHEND.md`) to download step 2 and say to keep it in the game folder. Better, have the game write `LITSENTSID.txt` next to the exe, or publish one zip.

### UX-25 (low) content: the licence section is written for the project, not the parent
`JUHEND.md` "Litsentsid" says "See on TartuNLP kõnemudeli litsents; ... projekti omanik on sellega arvestanud" and mentions GPL-3.0 and source files. A parent with low digital literacy cannot act on any of this, and may read it as "is this game allowed?".

Fix: keep two plain sentences, for example "Mäng on tasuta. Mängu ega selle hääli ei tohi müüa. Täpsemalt: `LITSENTSID.txt`." The legal detail is already in `LITSENTSID.txt`.

### UX-26 (low) content: typo in the parent guide
`JUHEND.md:69`: "Ühe mängija faili võib panda ka teise arvuti `save` kausta." Should be "panna". Older than this iteration.

## Carried over from iteration 4 (not re-tested; game code unchanged)
- UX-20 (medium): misleading mount message and wrong buttons when the child walks to a place without the horse.
- UX-21 (medium): no visible or spoken cue for walk mode and menu mode. It is documented only in `JUHEND.md`.
- UX-11 (medium): the farm panel is cut off at 1920x1080.
- UX-10 (medium): age buttons have no pictures (FR-002 AC-4).
- UX-22, UX-23 (low); UX-6, UX-7, UX-9, UX-13, UX-14, UX-15 (low to medium).

The iteration-4 approval accepted these as follow-ups.

## Errors, accessibility, security UX
No change in the game. The install guide still explains the checksum check before "Käivita siiski", which nudges toward safe behaviour.

## Not covered, stay as manual release checks (merge condition 6)
Gamepad, real-mouse hover read-aloud (FR-019 AC-2), listening to voice and sounds (FR-020 AC-1 to AC-3), NFR-008 frame rate, Windows 10/11 smoke, USB stick, second PC. The first real release run should also confirm that the release page offers the files the guide names.

## Verdict
No critical or high UX finding. The new findings are one medium and two low.

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
