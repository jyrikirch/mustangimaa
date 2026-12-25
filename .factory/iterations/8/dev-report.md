# Dev report: iteration 8 (requirements version 4)

## Summary of changes
- **All 274 locked tests pass** (221 game, 53 static). 17 game and 8 static tests failed at the start.
- **Reins:** two causes. The bits were mirrored, so the reins crossed inside the head. One point of the bridle ring around the
  forehead ran through the head to the neck: that was the loose piece hanging in pictures 10 and 11.
- **Look:** pictures 1 to 7 are byte for byte those the human has seen. In 8 to 13 the only clear differences lie in the area of the reins and
  bridle and their shadows.
- **Release rules:** a withdrawn game is held back until a yes that knows of it. The benchmark and picture commands are outside the
  game hash, and what the hash leaves out is left out of the exe.

### Found while playing, covered by no locked test, and fixed
- **Typed answers:** after Enter the answer field took no more keys, so a new answer could not be typed at once.
- **The exe on a real screen:** the first screen once came up with a panel as high as the screen and half empty. It looks like a race
  between the first layout and the change to full screen. After the fix five of five starts were right. No automatic test covers it.
- **Mouse and hint:** the name of the answer under the mouse was spoken over the hint "Loeme koos!".
- **Pause while turning:** a key let go in the pause menu left the horse turning.

### Changes a player may notice
- The box of a first explanation says "E / X": the key and the gamepad button that skip it.
- A low bar no longer shows a message. The message was the bar's name, so a hungry horse said "Kõht täis". The horse is heard and
  turns its head, and the picture blinks.
- During a trip the stable buttons are hidden. The new-player form has "Tagasi" when there is already a player.
- The menus start on the first real choice, not on the parents' button.
- An equation shows "x" instead of "iks". A clock task shows how to write a time ("3:45") in the empty field.
- With read-aloud on, naming a horse and every grooming are now read.

## Rework items addressed
| Rework # | Finding ID | What changed | Evidence |
|---|---|---|---|
| 1 | CODE-25 | `ui_task_pictures.gd`, `ui_gate.gd`: a shape task shows "shape = shape"; at a full hour the number the short hand points to is marked | FR-011 / AC-3 on screen; `test_task_pictures.gd` (all 22 stages); all 22 looked at |
| 2 | CODE-27, UX-33 | Action `skip` (E, gamepad X) in `project.godot`, `ui.gd`, `ui_overlay.gd`; works on every screen and in the field, types nothing | FR-018 / AC-3 on screen (two tests); `test_menu_keys.gd` |
| 3 | GATE-2 | `tack.gd`: bits on their own side, ring stops at the first surface | FR-031 / AC-4, AC-7; `test_models.gd`; pictures 8, 10, 11; 24 video stills |
| 4 | CODE-26 | test-designer | not mine |
| 5 | ARCH-34, SEC-F-14 | `plan.mjs --withdrawn`, `ci.yml` job `plan`, RUNBOOK ("Roll back": the no is recorded first), ADR-003, ADR-004 | 5 static tests; both CI steps run locally with a stand-in for `gh`, also with a missing `release.json` (the job stops) |
| 6 | UX-34 | `ui.gd` `_open_panel`, `_close_panel`, `_focus_menu` | NFR-003 on screen |
| 7 | CODE-29, UX-35 | `core.gd` `result_speech`: seconds, then tenths | FR-015 / AC-1 on screen |

### Other criteria
| Criterion | Change |
|---|---|
| FR-012 AC-2 | `math_progress.gd` `solution_lines()`: one step on a line for every kind of task; small ones count aloud. A unit test recalculates every step |
| FR-009 AC-1 | `ui_gate.gd` `_line()`: "4000 grammi" |
| FR-013 AC-2 | `main.gd` `_push_stick()`: one push is one step |
| FR-019 AC-1, AC-2 | `core.gd`: naming, closed course, solution, "Kirjuta vastus numbritega"; answers have names of several parts |
| FR-020 AC-1 to AC-3, FR-029 AC-1 | New `place_sounds.gd` (fades, hooves by what the horse stands on, silent in a pause); neigh at every refusal |
| FR-003 AC-1 | `ui_settings.gd` |
| NFR-003 | `ui.gd` `_link_rows()`: the D-pad goes row by row in the side panel |
| NFR-001, NFR-015 | `plan.mjs`, `export_presets.cfg` |

### Follow-ups
- **Done:** UX-36, UX-20 (rest), CODE-28, CODE-31, CODE-30 (longest route 24 ms on 400 random routes; the review had 198 ms on its own).
- **Left:** UX-7, 9, 13, 14, 15, 21, 22, 25; CODE-1, 3 to 12 and the rest of CODE-24; the carried-over ARCH and SEC items.

## Test results (paste summary lines)
- Lint / typecheck: `checked 60 scripts, 0 with errors`
- Unit: `==== Unit tests: 86 tests, 0 failed checks ====` (10 new)
- Acceptance (game, 3D, screens): `==== Acceptance summary: 221 tests, 221 passed, 0 failed ====`
- Acceptance (static) with the final exe, benchmark and pictures: `tests 53, pass 53, fail 0, skipped 0`
- **Run time of the game suite:** four full runs took between 2 min 58 s and 4 min 9 s on this PC. The `test` job may take 12 minutes and
  also installs Godot, imports and runs the other tests. How long it takes on GitHub is not known.
- Lock: 35 of 35 OK. Voice check: 0 silent placeholders. `%APPDATA%` check on the exe: nothing written.
- Security scan: `SCAN COMPLETE: findings=1 blocking=1`, `TRIAGED` (the known false positive in the factory's own file).
- npm audit: does not apply (`ENOLOCK`, no npm manifest).
- JUnit results written to `results/acceptance-api.xml` (static) and `results/acceptance-ui.xml` (game): yes

## Measured on the reference PC (1920 × 1080, vsync off, 10 s per view)
**The Windows screen was unlocked before and after the run.** The PC was in use meanwhile (other programs were in front), so these are not
quiet-PC numbers. All limits are met.

| View | madal | keskmine | kõrge |
|---|---|---|---|
| farm | 92 | 48 | 35 |
| horse close | 112 | 52 | 52 |
| pony course | 125 | 58 | 46 |
| jump | 100 | 48 | 32 |
| meadow course | 108 | 48 | 41 |

Average frames per second. Start screen after 5.2 s. A run 15 minutes earlier, before the last small fix, gave 124 to 163 on "madal" and 66 to
75 on "keskmine". Iteration 7 had about twice today's numbers with the screen locked. I did not separate the effect of the other programs, the
unlocked screen and the code.

## Where the results are
`C:/Users/jyrik/Claude/mustangimaa-valjund/`, game hash `2f00730c…cda46b`: `pildid/` (13 pictures, `plan.json`, `video.avi`, 26 s),
`bench.json`, `Mustangimaa.exe` (166 MB, local test build).

## What I saw and did
- **Played through** with real mouse, key and gamepad events, with 56 screenshots: a child of 3-4 (mouse, capitals, read-aloud) and one
  of 10-12 (gamepad and keyboard). New player, stable care, gate with three wrong answers, both courses, results, awards, settings, back.
  Small fixes came after it (for both: the clock hint label, the walker, the music in a pause, the panel height; for the small child also the
  typed answers, the mouse and the first focus). The full test suites ran on the final code, but I did not play through again.
- **The exe on the screen (3840 × 2160):** only its first screen, from its own window. It closed properly each time.

## Dependencies added or removed (link to ADRs)
None.

## Known limitations
- **Missing voice line "koma".** 9,7 is read "üheksa sekundit seitse". A line for "koma" would need the online voice service.
- **Nothing was listened to.** Tests check which sounds play and how loud, not how they sound.
- **Motion was judged from stills.**
- **The CI job `plan` has never run on GitHub.**
- **Hint and solution together** are up to 36 pixels too high for the screen on 7 of 22 stages (longest tasks, capitals); the panel then scrolls.
- **The unit runner reports 0 failed checks even when a script does not load.** The lint step catches that in CI.

## Process
- **Guard blocks:** four times, each on the wording of a command. A first read command mixed the plugin folder with other commands. A
  test run had a file redirect beside the locked test path; I used the project's own `run-godot-acceptance.sh`. The decision recorder
  was called with an extra variable in front; I used its plain form. Copying the outputs stood in one command with the static tests; I ran
  the two separately. None of these commands would have changed a test or a hook.
- Project files were changed only with Write and Edit. No test, hook or lock file was touched. Nothing was committed or pushed.
- `release/approvals.json` has no records.

Decisions recorded: 54957BCE, 03C513BC, B438F116, 093109B4.

DEV_COMPLETE: 274/274 acceptance tests (221 game, 53 static)
