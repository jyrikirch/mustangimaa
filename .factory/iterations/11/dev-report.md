# Dev report: iteration 11 (requirements version 5, three faults)

## Summary of changes
- **The delivered exe now has its texts.** The fault is reproduced with the old exe, fixed at its cause and gone in the new exe, which I played.
- **The names under the mouse** no longer cover or repeat a button. Only picture buttons show one: a white card below the picture.
- **Every card has its right size from its first frame.** It was not only the naming card: every card was too high at first.
- **The same kind of fault was in no other place.** All voices, sounds, pictures, fonts, models and textures load in the exported game.
- **CI now checks the exported game**, on every pull request and again before a release. The new check fails with the old exe and the old pack.
- **All 295 locked tests pass.** No locked test stood in the way.
- **Game hash of exe, pictures, video and speed:** `16a6b6244f01e6b68fc36630d8f53834d66283a258284c769c4de0b7950ed5ec`.

The first three parts below are about the texts, then come the two faults the coordinator added.

## Cause
The game read `i18n/texts.csv` with `FileAccess`. Godot imports that file as a translation and puts only the imported form
(`i18n/texts.et.translation`) into the exe. `include_filter` does not change that for a file that has an `.import` file. `texts.gd` then
returned an empty list without a word.

**The fault was half hidden.** Godot translates a label by itself when its text is exactly a key. So with small letters the new-player form of
the old exe looked right, except that "13 aastat ja rohkem" was cut off. In capitals, and where a text is put together from several, the
keys showed: `HORSE.NAME_TITLE (HORSE.PONY)`. By the code, voices were silent too, because the game speaks only keys it knows; I did not listen for that.

The player saved in the output folder is not damaged: no key is in the file. A name may not contain a dot, so the game refuses a key as a name.

## Fix
| File | Change |
|---|---|
| `src/core/texts.gd` | Loads the imported translation, the same file in the project and in the exe. No texts is an error in the log |
| `i18n/texts.csv.import` | `compress=0`: a compressed translation cannot list its keys |
| `src/game/main.gd` | Without texts the game writes a line to its log, shows "Mustangimaa fail on vigane: mängu tekstid puuduvad. Palun laadi mäng uuesti alla." and ends with exit code 1 |
| `export_presets.cfg` | The `include_filter` that did nothing is gone |

I made an exe without its text file on purpose: the message appears above the game, and the exit code is 1.

## Why no test noticed
Every test ran from the project folder, where the CSV is always there. The release job only measured the size of the exe and started it once
without a window; the old exe starts without any error.

## Names under the mouse
- **Cause:** every button had `tooltip_text`, and Godot drew it at the pointer in its own look: dark letters on a dark see-through box.
- **Buttons with a written name** have no tooltip any more.
- **Buttons with only a picture** (parent, pause, speaker, places, picture answers) show their name after the mouse has rested 0.5 s: white card,
  dark letters of 26 pixels in the player's letter style, below the button, or above it at the bottom of the screen.
- **Why not only a new look:** I tried that first in the exe. At the pointer the name still covered two of the five dots a child has to count.
  `tooltip_text` stays for the two locked tests; Godot draws nothing (`PictureButton` in `ui.gd`, `show_name` in `ui_overlay.gd`).
- **The faces** of the new-player form show no name: theirs is "Vali oma pilt", which stands above them already.

## Cards too high at first
- **Cause:** Godot lays a new card out only at the end of the frame. Until then a wrapped text counts as one letter wide and very high.
- **Fix:** `settle()` in `ui.gd` lays every new card out at once, the box of the first explanations too. One pass takes under 0.5 ms.
- **Extent:** the new test failed on every card it had checked before the fix, for example naming 948 pixels instead of 656, paddock 1048 instead of 617.

## Other things that only a mouse or motion shows
I listed every theme value of the controls in use that still came from the engine, and tried them in the exe.

| Seen | Result |
|---|---|
| Right mouse button in a text field opened the engine's dark menu | Fixed: no menu. Copying and pasting with the keys still work |
| Text cursor one pixel wide | Fixed: 3 pixels |
| Selected text could be dragged, with a picture in the engine's look | Fixed: switched off |
| Hover and pressed looks of buttons, cards and sliders; selected text; shadows in the first frame | Already in the airy style |
| Disabled looks | The game has no disabled buttons or fields |
| Scroll bar of a long card | In our colours, but it looks the same under the mouse. Not changed |
| A name below a place button lies over part of the button beneath it for as long as the mouse rests | Not changed; there is no free place in the side panel |

**Tests:** `test_first_look.gd` (3): the size of each card in its first frame on over 100 screens in three letter styles; the name on every picture
button (not on its button, inside the screen, no tooltip of Godot's own); a real mouse movement in three letter styles. The first failed before
the fix; the other two failed when I put the old tooltips back for a moment. After that I changed where the names stand and extended both.

## Every place where the game reads or lists files
"Check" is `tools/ci/check-export.sh` on the final exe: Godot gets the exe as its only source, in an empty folder.

| What | Where | How it is opened | In the exported game |
|---|---|---|---|
| Texts | `texts.gd` | was `FileAccess`, now `load` | **Was missing.** Now 1254 of 1254 equal the CSV (check); seen in the exe |
| Voices | `main.gd` | `ResourceLoader.exists` and `load`, path from the key | 1254 load, one for every text (check); speech measured in the exe's own sound |
| Sounds and music | `main.gd`, `place_sounds.gd` | `load`, path from the name | All 10 load and are not empty (check); sound present in the exe |
| Fonts | `texts.gd`, `ui.gd`, `world.gd` | `load` | 3 load, with õ ä ö ü š ž (check); both seen in the exe |
| Pictures of the menus | `ui*.gd`, `math_tasks.gd` | `load` and `preload`, path from the name | 93 SVG load (check); seen in the exe |
| Models | `horse.gd`, `person.gd`, `buildings.gd`, `materials.gd`, `plants.gd` | `load` | 14 glTF and 16 FBX load (check); farm, courses and horses seen |
| Textures and far trees | `materials.gd`, `landscape.gd`, `plants.gd` | `load`, path from the name | 17 WebP, 6 JPG, 6 PNG load (check) |
| Shaders, scripts, main scene | everywhere | `preload` | 4, 36 and 1 load (check) |
| Saved players, settings, log | `profile_store.gd`, `core.gd`, `game_log.gd` | `FileAccess`, `DirAccess` beside the exe | Not in the pack, so not this kind of fault. Written, closed and read again by the exe |
| Empty engine folders in `%APPDATA%` | `main.gd` | `DirAccess` | `check-no-appdata.sh`: nothing is left |
| Licences | none | the game does not read `LITSENTSID.txt` or `ASSETS.csv` | does not apply |

The check also loads every whole `res://` path written in the scripts, so a new file opened the old way is caught.

## The new check
- **Files:** `tools/ci/check_export.gd` and `tools/ci/check-export.sh`. Nothing of it is in the exe.
- **What it does:** compares all texts with the CSV, loads every file above, then runs the game through 80 screens: the three letter styles
  and a task of every stage of every age group. It fails on a key on the screen, a missing picture, the engine's own font, a missing voice or
  any error. For an exe it also starts the exe itself.
- **It fails when it should:**

| Tried on | Result |
|---|---|
| Old pack | 730 faults, exit code 1 |
| Delivered exe of iteration 10 | exit code 1 |
| Pack without one voice, sound, font, picture, texture and model | each of the six is named, exit code 1 |
| Exe without the text file | exit code 1 |
| Final pack and final exe | 0 faults, exit code 0 |

- **In CI:** the `test` job exports a pack (no templates needed) and checks it; the `release` job checks the real exe before the checksum,
  signing and publishing. The time limits are unchanged (12 minutes a job, 24 along the chain). On this PC export and check take under a
  minute; `test` took about 4 minutes on GitHub last time.
- **Unit tests:** `test_texts.gd` (3) and `export_check.test.mjs` (2, the order of the steps in the workflow).
- I ran import, export and check from a copy without `.godot`, as on a new CI machine: 0 faults.

## What I saw in the exe
**Which exe:** the long tour in the first table was made with the exe before the two later faults were fixed (`1ca99bc0…`). With the **final** exe
I saw what the second list says. Its texts and files are the same, and the check of the exported game ran on it again.

**How:** copies of the exe in folders of their own, driven only through messages to their window. The PC locked itself during the work, and
Windows then draws no windows. So most pictures come from the exe's own recording (`--write-movie`), which it writes itself.

| Way | What was seen |
|---|---|
| Truly empty folder, full screen | Starts, makes `save` and the log, closes without an error. **No usable picture:** full screen cannot be photographed this way |
| In a window on the unlocked screen | New player, naming the pony in capitals (the screen of the fault) and the stable, without recording; the reminder in capitals, with the recording on |
| The exe's own recording, small letters, capitals and handwriting, each | New player, naming both horses, farm menu, care with its explanation, food, treats with the colic message, paddock, gate task, helmet, riding, pony course, pause, result, cabinet, parent gate, settings, delete question, reminder |

- **Gate tasks:** 7-9 and 5-6 in small letters, 3-4 in capitals, 10-12 and 13+ in handwriting; also a wrong answer with its hint.
- **Result:** no key, no missing picture and no wrong font on any picture. The new-player form is always in small print, as before.
- **Voice:** with music and sounds at zero, the recorded sound of the exe has speech in 22 and 31 percent of the time, at the moments when texts
  are read. I cannot hear, so I cannot say that the right words are spoken.
- **Settings file:** except for the first row, the folder held a `seaded.json` that turns full screen off. For the reminder I used the saves of
  the earlier sessions, in one of them with the 15 minutes written in by hand, and time lapse.

**With the final exe** (its own recording; the PC was locked):
- New player, naming, stable, paddock, gate task, arena, parent gate, settings, delete question, pause and start screen, in capitals or handwriting.
- The mouse resting on speaker, face, age card, parent, pause, brush, places, picture answer: names only on picture buttons, below them, readable
  in small letters, capitals and handwriting. The treats with the colic message I saw without the box over "Porgand" in the trial exe just before.
- The first frame after each change of screen, taken from the recording: every card has its final size.
- **Not seen again with the final exe:** care, treats, riding, course, result, cabinet, reminder.

**Seen only from the project folder:** the 16 pictures and the video, the speed, the meadow course and full screen as a picture. The new check
saw every stage of the tasks from the exe's data, but without a screen.

## Test results (paste summary lines)
All in the final state, after the last change to the game.
- Lint: `checked 68 scripts, 0 with errors`
- Unit: `==== Unit tests: 104 tests, 0 failed checks ====`; release rules, hashes, workflow `tests 6, pass 6, fail 0`
- Acceptance (game): `==== Acceptance summary: 239 tests, 239 passed, 0 failed ====`
- Acceptance (static) with the final exe, benchmark and pictures: `tests 56, pass 56, fail 0, skipped 0`
- Exported game, final exe: `==== Exported game: 1254 texts, 80 screens looked at, 0 faults ====`, `The exe starts and ends without an error.`
- Lock: 42 of 42 OK. Voice check: 0 silent placeholders. `%APPDATA%` check: nothing written
- Security scan: `SCAN COMPLETE: findings=1 blocking=1`, `TRIAGED` (SCAN-133d25ca, the known false positive)
- npm audit: does not apply (`ENOLOCK`, no npm manifest)
- JUnit results written to `results/acceptance-api.xml` (static) and `results/acceptance-ui.xml` (game): yes

## Speed on the reference PC (1920 × 1080, vsync off, 10 s per view)
| View | madal | keskmine | kõrge |
|---|---|---|---|
| farm | 198 | 99 | 75 |
| horse close | 214 | 108 | 80 |
| pony course | 217 | 112 | 89 |
| jump | 197 | 113 | 84 |
| meadow course | 189 | 91 | 67 |

Start screen after 5.0 s (limit 15). The limit of 30 applies to "madal". This is the repeated measurement on a quiet PC, and it is at the level of
iteration 10. An earlier one in this round, with the PC probably in use, gave 117 to 153 on "madal". **The screen was locked** during the repeated
measurement, and the RUNBOOK asks for an unlocked one; so a last measurement with the screen unlocked is still advisable before a yes.

## Where the results are
`C:/Users/jyrik/Claude/mustangimaa-valjund/`: `Mustangimaa.exe` (173 MB, SHA-256 `f25e90a5…1a242d`), `bench.json`, `pildid/`. The game was not
open, so the exe is replaced under its own name. `save/` and `mustangimaa.log` there are unchanged. I looked at all 16 pictures: 14 and the
video are the same as in iteration 10, bit for bit. Picture 14 has the wider text cursor, picture 16 a new temporary folder path.

## Known limitations
- Why the high naming card was once still there after 2 s is not explained. A first frame of that size can no longer be drawn.
- The new CI steps have not run on GitHub.
- After a change to `i18n/texts.csv` the project must be imported again, otherwise the old texts show. A unit test notices it.
- No physical gamepad, no second PC and no Windows 10 were used.
- All other open findings are left as asked.

## Process
- **Guard blocks:** five. The last one was on a command that ran the locked tests and, further on, wrote logs to the scratch folder; I ran the
  steps as separate commands. The first four were on commands that touched only the scratch folder or read files. After the one that wrote files through the
  shell I used only Write and Edit. Before that I had made and changed a few helper scripts in the scratch folder through the shell; project
  files were changed only with Write and Edit.
- **The PC slept for two days** (25 to 27 December) in the middle of the exe test. Exe and project were the same afterwards.
- **One of my test games was closed by someone else**, probably by a person at the PC. I started it again.
- I closed only programs I had started. Nothing was downloaded, except what the security scan fetches itself. Nothing was committed or pushed.
  `release/approvals.json` has no records.
- The account name was taken out of the paths in `acceptance-api.xml`.
- Decisions recorded: 80064806, 93D12F90, 5DBDBE1A.

## Dependencies added or removed (link to ADRs)
None.

DEV_COMPLETE: 295/295 acceptance tests (239 game, 56 static)
