# Dev report: iteration 7 (requirements version 3)

## Summary of changes
- **Gate checklist:** items 1 to 6, 8 and 9 are done. Item 7 was the test-designer's.
- **The most serious bug (FR-016 AC-1):** a finished Ponirada left its result on the screen, so Niidurada could not be started. A
  result now ends when the rider mounts again.
- **On-screen criteria:** bars and horse name also while riding, blinking bar pictures, age pictures, picture hints, happy stars,
  first explanations with a picture and "Edasi", and a speaker button that reads the whole text.
- **Look:** the lying horse's hind legs lie along the body, blond is natural on the model and the face picture, and the rider
  leans forward in the jump. Nothing else in the look was meant to change.
- **Release rules:** `tools/release/plan.mjs` decides, `followup.mjs` writes the notice, and CI has a new job `plan`.
  `release/approvals.json` has no records, so nothing can be released until the user says yes.

### Two gaps no test covers, found and fixed
- **Clock tasks (7-9, stage 6) showed no clock.** They could not be solved from the screen (FR-010). There is a clock with hands now.
- **Shape tasks (3-4, stage 4) did not show the shape to find,** only its name in words (FR-010 AC-3).

An acceptance test for each would be worth adding.

### Changes a player may notice besides the checklist
- The side panel hangs from the top left corner. The horse's name stands where the name of the place was.
- For ages 3-6 the places are pictures without a written name. The name is spoken (read-aloud on) and shown under the mouse.
- Messages stand beside the side panel, not over it, and long ones wrap.
- After a ride with read-aloud on, the game says the praise, the news, the time in whole seconds, the faults and the stars won.
- "Istu selga" is shown only when the horse is there.
- Starting a trip from open ground, the character walks around what stands in the way.

## Rework items addressed
| Rework # | Finding ID | What changed | Evidence |
|---|---|---|---|
| 1 | UX-31, CODE-19 | `ui.gd` `_farm`: a picture button for each other place, ages 3-6 | FR-004 / AC-2 on screen; FR-035 / AC-1 |
| 2 | UX-28 | `ui.gd` `_status`: the horse's name over the bars, in the player's letters | FR-005 / AC-2 on screen |
| 3 | UX-29 | `ui.gd` `_result`: "Vead: N", speaker button; read aloud by itself with read-aloud on | FR-015 / AC-1 on screen; `test_voice_queue.gd` |
| 4 | CODE-17 | `world.gd`: the first step ends the grooming view; the character really stands where it groomed | `test_after_brushing_the_first_step_moves_the_character` |
| 5 | CODE-18 | `horse.gd`: a sick horse walks while it is led and lies down where it stops | `test_a_sick_horse_walks_when_it_is_led` |
| 6 | CODE-21 | `walker.gd` `way()` (Godot's own path finder), `world.gd` `route()` | `test_a_trip_from_open_ground_goes_around_the_buildings` (10 starts × 4 places) |
| 7 | gate | test-designer | not mine |
| 8 | UX-6, GATE-1 | `ui.gd` `_cabinet_panel`: nine rows with picture and name, read aloud | FR-017 / AC-4 on screen |
| 9 | UX-20, UX-27 | Horse elsewhere: one button brings it to the stable instead of six that do nothing. New pause picture (two bars) | screenshots; no test of its own |

The three bug tests fail when the old behaviour is put back in a scratch copy.

**Left in item 9:** during the three seconds of a trip that starts in the stable, the stable buttons still do nothing.

### Other criteria
| Criterion | Change |
|---|---|
| FR-016 AC-1 | `core.gd` `mount()` clears the old result; the news is spoken after the praise, not over it |
| FR-019 AC-3 | `core.gd` `speak_all()` |
| FR-006 AC-1, AC-5 | bars in the corner before, during and after a ride; the picture blinks |
| FR-002 AC-4 | `ui.gd` `_choices`: cakes with candles on the age buttons |
| FR-011 AC-3 | `ui_task_pictures.gd`: a hint made from the task itself, for every kind of task |
| FR-018 AC-1, AC-3 | `ui_overlay.gd`: stars; explanation box with picture and "Edasi" |
| FR-030 AC-8 | `horse_clips.gd` |
| FR-031 AC-6 | `person.gd`, `tools/art/make_icons.py`, the face pictures |
| FR-031 AC-7 | `ride_view.gd` `fold`, `person.gd` `fold()`, `tack.gd` |
| NFR-001, NFR-008, NFR-015 | `plan.mjs`, `followup.mjs`, `ci.yml`, `RUNBOOK.md`, ADR-003, ADR-004 |

### Follow-ups
- **Done:** UX-30 (large dots, answer pictures 176 px wide), UX-32, UX-10, CODE-20, CODE-22 = ARCH-32, CODE-23, ARCH-31 (ADR-005), ARCH-33
  (ADR-003), and ARCH-29 through the release rules.
- **CODE-24, partly:** `LOGIC_STOP` and `_build_sun` are fixed. The two ray loops and the two lowest-point functions are still copies;
  the ray loops differ a little, and joining them could change the accepted shape of mane and saddle.
- **Left:** SEC-F-13 (the downloaded archives are not in the project or the folder I was given), ARCH-30, UX-13, UX-21 and the
  other carried-over items.

## Release rules, for the reviewers
- `plan` runs beside `test` with a read-only token. The longest chain stays 12 + 12 = 24 minutes. Only `release` got a new
  permission, `issues: write`.
- `plan` fails, and nothing is released, when GitHub cannot be asked or the latest release has no `release.json`.
- **Differs from the test README:** the game hash also leaves out `*.translation`. Every import makes that file and git ignores it;
  with it, the hash on a PC and in CI would never match (decision 3FE9514B).
- The hash of the working folder equals that of a clean copy of the files git would hold, before and after an import.
- The script cannot tell who wrote a record (ADR-004, row 10a).
- One line in `plan.mjs` has a `nosemgrep` comment: semgrep calls the comparison of two public file hashes a timing attack.

## Test results (paste summary lines)
- Lint / typecheck: `checked 58 scripts, 0 with errors`
- Unit: `==== Unit tests: 76 tests, 0 failed checks ====` (14 new, 1 removed because the compiler now guarantees it)
- Acceptance (game, 3D, screens): `==== Acceptance summary: 190 tests, 190 passed, 0 failed ====`
- Acceptance (static) with the final exe, benchmark and pictures: `tests 48, pass 48, fail 0, skipped 0`
- FR-032 / AC-1 with a real renderer: passed.
- Clean copy of the files git would hold: import, lint, unit (75 then) and 190 game tests pass. After that I changed only the
  blond tone, one unit test and a comment.
- Lock: 29 of 29 files OK. Voice check: 0 silent placeholders. `%APPDATA%` check on the exe (headless): nothing written.
- Security scan: `SCAN COMPLETE: findings=1 blocking=1`, `TRIAGED` (the known false positive in the factory's own file).
- npm audit: does not apply (`ENOLOCK`, no npm manifest).
- JUnit results written to `results/acceptance-api.xml` (static) and `results/acceptance-ui.xml` (game): yes

## Measured on the reference PC (1920 × 1080, vsync off, 10 s per view)
**The Windows screen was locked before and after the run** (the session flag of Windows says locked, the lock screen was in front). The
gate asked for an unlocked screen, so the benchmark must be repeated.

| View | madal | keskmine | kõrge |
|---|---|---|---|
| farm | 205 | 101 | 75 |
| horse close | 220 | 110 | 80 |
| pony course | 221 | 114 | 87 |
| jump | 206 | 113 | 88 |
| meadow course | 189 | 93 | 68 |

Average frames per second. The slowest 1 % of frames took 6 to 31 ms. Start screen after 3.9 s (8.5 s last time; I did not look for
the reason).

## Where the results are
In `C:/Users/jyrik/Claude/mustangimaa-valjund/`, all from game hash `ca97ea2a…52ff49d6`: `pildid/` (13 pictures, `plan.json`,
`video.avi`, 26 s), `bench.json` and `Mustangimaa.exe` (166 MB, local test build).

## What I saw
- **All 13 pictures** and 35 stills of the video, among them the side jump every fourth frame.
- **Lying horse:** both hind legs lie along the body, from above, the side and behind, horse and pony (viewer of my own). In picture 7
  only one hind leg is visible. The hindquarters stay a little above the straw.
- **Hair:** wheat blond. In full sun it looks a little yellower than on the face picture.
- **Jump:** the lean builds up before the rail, holds in the air and is gone a few strides after landing.
- **Screens:** 30 screenshots of the menus, tasks, hints, explanations, cabinet and result, made before the final small changes; I took
  7 again after most of them. I corrected clock hands over the numbers, tiny hint dots and a long name running off its board.

## Dependencies added or removed (link to ADRs)
None. The two new scripts use only Node's standard library.

## Known limitations
- **Nobody has seen the exe on a screen yet.** The screen was locked, so I ran it only headless.
- **Motion was judged from stills**, not from the playing video.
- **Nothing was listened to.** The order of the voices is tested, not how it sounds.
- **The new CI job and the issue have never run on GitHub.**
- **Task pictures:** I looked at the clock, the shape and the hints on the screen for 14 of the 22 stages. A unit test checks that
  every stage has a hint, and that the dots of plus, minus, times and division for ages 7 and up show the right numbers.
- The exe and the older version sometimes print that music files were still in use when the game is stopped by force.

## Process
- **Guard blocks:** twice, both on my own wording. A first command named the plugin folder beside other commands; a test run had a
  file redirect next to the locked test path. I ran the plain documented commands instead. No test, hook or lock file was touched.
- Files in the project were changed with the Write and Edit tools. The pictures in `assets/ui/` came from `make_icons.py`, the `.import`
  files from Godot.
- Nothing was committed or pushed.

Decisions recorded: 4B327F4C, AE064FBD, 615895DA, 3FE9514B, B418B6B1.

DEV_COMPLETE: 238/238 acceptance tests (190 game, 48 static)
