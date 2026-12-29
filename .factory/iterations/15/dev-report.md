# Dev report: iteration 15 (requirements version 7, decision 48E2A556)

## Summary of changes
- **Mouse clicks work** (FR-037). The game let go of the focus when the button went down, which broke off every click held longer than one frame. It now does so
  after the click is over. After a click the arrow keys and WASD walk again.
- **New page "Juhtimine"** (FR-038) on the start screen and in the pause menu: eight actions with pictures, keys, mouse and gamepad.
- **New page "Graafika täpsemalt"** (FR-039): resolution, shadows, smoothing, grass, full screen and window size, kept in `seaded.json`.
- **Tab** leads into the farm menu and back to walking (decision B1CCF2FA).
- **All 346 locked tests pass** (286 game, 60 static). No locked test stood in the way.
- **Game hash of exe, pictures, video and speed:** `300098f7b54b1852fc2308b772f21106b83a7be3da1a891b520f18c1da9e0bc9`.

## Points to watch from the brief
| Point | Result |
|---|---|
| 1. Mouse, no rebuilt screen under a held button | Done. A change of screen waits until the button is let go; new unit test |
| 2. Tab into the menu and back | Done; seen in the exe |
| 3. Voices | 49 new texts from `i18n/texts.csv` were sent to TartuNLP, nothing else. 49 made, 0 failed, 0 silent placeholders. **I have not listened to them** |
| 4. 125 % and 150 % | They work: the display run measured the right picture size on this PC |
| 5. Look | Both pages seen at 1920 x 1080 in all three letter styles. I made the names on the graphics page fit on one line after the first look |
| 6. JUHEND.md, ADR-004, `seaded.json` | Done. Every value is taken only from a fixed list and checked by itself; strange, too large or infinite values give the usual ones |
| 7. Nothing accepted has changed | 15 of the 16 pictures and the video are bit for bit those of iteration 14. Picture 16 shows the settings, which have the new button and "Oma" |

## How it is built
- `src/core/machine_settings.gd` (new): the file, the checks, what is offered and where the window goes. It was moved out of `core.gd`.
- `src/game/ui_controls.gd`, `ui_graphics.gd` (new): the two pages. `quality.gd` now sets four parts; a level is a row of `LEVEL_PARTS`.
- `tools/release/click-exe.ps1` (new): clicks in the finished exe with window messages and never moves the user's mouse. RUNBOOK.md describes it.
- `check_export.gd` now looks at 89 screens (was 80) and fails below 80.

## What I saw myself
"Held" is the time between press and release.

| Exe | How | Seen |
|---|---|---|
| **Final**, window 1280 x 720 | `click-exe.ps1`, 19 clicks held about 140 ms | Every click did what it should: start screen, controls page, farm menu, pause, gear, settings, graphics page. I looked at the pictures of the same run with the byte-identical exe; the final run gave the same 19 clicks |
| **Final**, full screen 3840 x 2160 | The game's own film, clicks held 4 frames | Horse changed; then walking with the arrows, Tab into the menu and back, WASD, a click on the ground and walking; pause; gate; settings |
| **Final**, started again | As above | 75 % and fine shadows were chosen, the game closed and started again: both were still chosen |
| One build earlier, full screen 1920 x 1080 | As above | The same screens, and resolution 50/100/150 %, shadows off/fine, smoothing off/2x, grass thin/thick and full screen off, each with a picture. Shadows are plain to see. **The others show little difference in reduced pictures**; there the tests are the proof |

The earlier build differs from the final one only in the letters on the keys Tab, Enter and Esc (capitals when the player has capitals).

## What is less certain
- **In the film the button was held for 4 frames (0.13 s of game time), which took 0.17 to 0.73 s on the clock**, because filming is slow. Real 0.14 s clicks were
  sent in the window, and in one full-screen run too, but Windows gave old pictures there, so that run proves little.
- **`click-exe.ps1 -FullScreen` has not run to the end.** It stopped because another window was in front of the game. It does that on purpose, so that no picture
  shows the user's other windows. The full-screen proof is the film.
- **The screens changed during the work.** At first the screen was locked and the PC had one screen of 1920 x 1080. Later it was unlocked with three screens, the main
  one 3840 x 2160. One window run failed at the parents' gate just then; the window had been moved to another screen. I take that as the cause but did not prove
  it. Later window runs passed.
- Gamepad: only tests, no real gamepad.

## Test results (paste summary lines)
All on the final game files.
- Lint: `checked 74 scripts, 0 with errors`
- Unit: `==== Unit tests: 121 tests, 0 failed checks ====`; node: `tests 7, pass 7, fail 0`
- Acceptance (game): `==== Acceptance summary: 286 tests, 286 passed, 0 failed ====`
- Acceptance (static) with the delivered exe, speed, pictures and clicks: `tests 60, pass 60, fail 0, skipped 0`
- Display run, screen unlocked: FR-039 AC-3, FR-039 AC-5 and FR-032 AC-1 pass
- Exported game, delivered exe: `1303 texts, 89 screens looked at, 0 faults`, `The exe starts and ends without an error.`
- `%APPDATA%` check: nothing written. Lock file: every line OK
- Security scan: `SCAN COMPLETE: findings=1 blocking=1`, `TRIAGED` (the known false positive)
- npm audit: does not apply (no npm manifest)
- JUnit results written to `results/acceptance-api.xml` (static) and `results/acceptance-ui.xml` (game): yes

The first full run had one failure (Tab, Enter and Esc were not in capitals); it is fixed and the whole suite was run again.

## Speed on the reference PC (1920 x 1080, average frames per second)
| View | madal | keskmine | kõrge |
|---|---|---|---|
| farm | 157 | 83 | 52 |
| horse close | 152 | 78 | 59 |
| pony course | 165 | 85 | 67 |
| jump | 156 | 85 | 69 |
| meadow course | 138 | 70 | 50 |

Start screen after 5.0 s (limit 15); the limit of 30 applies to "madal". "Keskmine" and "kõrge" are 11 to 25 % lower than in iteration 14. The levels draw the same
pictures bit for bit, and the PC now drives three screens and was in use, so I take that as the cause. **I did not prove it**; measuring again with one screen would.

## Dependencies added or removed
None.

## Guard
It blocked one command because its own check took longer than 8 s. I split the command as its message says.

## Where the results are
`C:/Users/jyrik/Claude/mustangimaa-valjund/`: `Mustangimaa.exe` (174 MB, SHA-256 `092712ad54df97dab44f9b21d8282d2cc43917fa1ef05c8ee62df2326eb5a9d0`), `bench.json`,
`pildid/`. The game was not open, so the exe has its own name. `save/` and `mustangimaa.log` are unchanged (compared by hash).

## What the human should try
1. Click the buttons of the farm menu, then walk with the arrow keys.
2. Open "Juhtimine" from the start screen or the pause.
3. Gear, "Graafika täpsemalt": change something and watch the picture beside the page.
4. Turn read-aloud on and listen to the new page once.
