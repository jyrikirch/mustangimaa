# Traceability: Mustangimaa v2 requirements → acceptance tests

Requirements: `.factory/requirements/REQUIREMENTS.md` version 2 (requirements_sha256 3283364a…d4e7, sign-off decision 491DD648).
Tests: `projects/mustangimaa/tests/acceptance/` (locked by `tests/acceptance/.lock`). Contract for the developer:
`tests/acceptance/README.md`.

- **game/…** = GDScript, run headless: `godot --headless --path . -s res://tests/acceptance/game/runner.gd`
- **static/…** = node:test, no packages: `node --test tests/acceptance/static/`
- Paths below are relative to `tests/acceptance/`. Test names start with the requirement ID they cover.
- 192 tests: 158 GDScript (114 from version 1, 44 new), 34 static (27 from version 1, one of them rewritten; 7 new).
  Three static tests need a file from outside: `MUSTANGIMAA_EXE` (release job), `MUSTANGIMAA_BENCH` and
  `MUSTANGIMAA_LOOK` (display run). Without it they are skipped.

## How each kind of check is made

| Kind | Where | What it can tell |
|---|---|---|
| **Automatic** | headless, on every push in CI | the 3D suites run the real main scene and measure the skinned meshes, bones, materials, camera, collisions and controls frame by frame. Headless Godot draws no pixels |
| **Display run** | once before release, on the reference PC with a screen (steps in `tests/acceptance/README.md`) | frame rates (NFR-008), drawn copies of trees and grass, the picture set and the video exist and have the right size |
| **Human** | the user looks at the pictures and the video (NFR-015) | whether it looks natural: overall look, coat, mane and tail up close, seat, believable gaits and jump without sliding, the lying horse, light and colours |

## Functional requirements

| Requirement | Test file :: test name | Notes |
|---|---|---|
| FR-001 / AC-1 | `game/suites/test_fr001_fr002_profiles.gd::FR-001 / AC-1: with no profiles the game opens profile creation directly` | |
| FR-001 / AC-2 | `game/suites/test_fr001_fr002_profiles.gd::FR-001 / AC-2: start screen lists every profile with picture and name plus the New player button` | |
| FR-001 / AC-3 | `game/suites/test_fr001_fr002_profiles.gd::FR-001 / AC-3: choosing a profile resumes in the stall with Tuisk selected and the same bars` | |
| FR-001 / AC-4 | `game/suites/test_fr001_fr002_profiles.gd::FR-001 / AC-4: with 4 profiles there is no New player button and a spoken parent hint is shown` | Spoken = the hint has a voice file; when the UI plays it is MANUAL (UX review) |
| FR-002 / AC-1 | `game/suites/test_fr001_fr002_profiles.gd::FR-002 / AC-1: names of 1-20 letters, spaces or hyphens are accepted, others rejected kindly` | |
| FR-002 / AC-2 | `game/suites/test_fr001_fr002_profiles.gd::FR-002 / AC-2: a name that exists in another letter case is rejected with a message` | Message has a voice file |
| FR-002 / AC-3 | `game/suites/test_fr001_fr002_profiles.gd::FR-002 / AC-3: boy or girl and at least 8 faces; the chosen picture shows on the start screen` | Faces differing in skin and hair checked by data; look of faces MANUAL |
| FR-002 / AC-4 | `game/suites/test_fr001_fr002_profiles.gd::FR-002 / AC-4: five age groups, each with a picture` | |
| FR-002 / AC-5 | `game/suites/test_fr001_fr002_profiles.gd::FR-002 / AC-5: read-aloud defaults on for 3-6 and off for 7+` | |
| FR-002 / AC-6 | `game/suites/test_fr001_fr002_profiles.gd::FR-002 / AC-6: confirming creates the profile file and starts on the home farm` | |
| FR-003 / AC-1 | `game/suites/test_fr003_fr005_letters_farm_horses.gd::FR-003 / AC-1: with CAPITAL letters every game text is upper case, including Õ Ä Ö Ü Š Ž` | |
| FR-003 / AC-2 | `game/suites/test_fr003_fr005_letters_farm_horses.gd::FR-003 / AC-2: with small print letters texts keep normal case in the print font` | |
| FR-003 / AC-3 | `game/suites/test_fr003_fr005_letters_farm_horses.gd::FR-003 / AC-3: with joined-up letters the handwriting font has every character of every game text` | |
| FR-003 / AC-4 | `game/suites/test_fr003_fr005_letters_farm_horses.gd::FR-003 / AC-4: a parent's letter-case change applies at once and is saved in the profile` | |
| FR-004 / AC-1 | `game/suites/test_fr003_fr005_letters_farm_horses.gd::FR-004 / AC-1: arrow keys, WASD and the gamepad are mapped to movement`<br>`game/suites/test_fr031_rider.gd::FR-031 / AC-1: the walking character is a 1.3-1.5 m skinned human that walks, stands and looks where it goes`<br>`game/suites/test_fr034_fr035_quality_panel.gd::FR-035 / AC-2: the panel covers neither the character nor the ridden or groomed horse` | Holding the movement actions walks the character; the camera keeps it in the picture |
| FR-004 / AC-2 | `game/suites/test_fr003_fr005_letters_farm_horses.gd::FR-004 / AC-2: ages 3-6 reach any place from the Where shall we go menu without steering`<br>`game/suites/test_fr032_world.gd::FR-032 / AC-5: every Where shall we go path and both courses are clear` | |
| FR-004 / AC-3 | `game/suites/test_fr032_world.gd::FR-032 / AC-5: visible buildings, fences and tree trunks stop the character`<br>`game/suites/test_fr032_world.gd::FR-032 / AC-6: feet and hooves touch the ground within 5 cm everywhere` | Automatic since version 2 |
| FR-005 / AC-1 | `game/suites/test_fr003_fr005_letters_farm_horses.gd::FR-005 / AC-1: a new profile has a pony and a horse in their own stalls and is asked to name both` | |
| FR-005 / AC-2 | `game/suites/test_fr003_fr005_letters_farm_horses.gd::FR-005 / AC-2: horse names follow the profile-name rules and show on the stall sign` | |
| FR-005 / AC-3 | `game/suites/test_fr003_fr005_letters_farm_horses.gd::FR-005 / AC-3: at least 6 real coat colours with Estonian names and voice`<br>`game/suites/test_fr030_horse_model.gd::FR-030 / AC-5: six clearly different coats on the model, black mane and tail for bay and dun, the same tone on the button` | |
| FR-005 / AC-4 | `game/suites/test_fr003_fr005_letters_farm_horses.gd::FR-005 / AC-4: horse name and colour are the same after quitting and resuming` | |
| FR-006 / AC-1 | `game/suites/test_fr006_fr008_bars_care.gd::FR-006 / AC-1: five bars, each with its own picture so they are told apart without colour` | Placement in the screen corner MANUAL (UI review) |
| FR-006 / AC-2 | `game/suites/test_fr006_fr008_bars_care.gd::FR-006 / AC-2: from full bars no bar falls below 25 in 20 minutes without care` | |
| FR-006 / AC-3 | `game/suites/test_fr006_fr008_bars_care.gd::FR-006 / AC-3: riding drains energy and cleanliness faster than standing in the stall` | |
| FR-006 / AC-4 | `game/suites/test_fr006_fr008_bars_care.gd::FR-006 / AC-4: bars do not fall while the game is closed` | |
| FR-006 / AC-5 | `game/suites/test_fr006_fr008_bars_care.gd::FR-006 / AC-5: a bar under 25 makes the horse signal within 5 s and its picture blink at most once a second` | Turning the head: FR-030 / AC-7. Neigh/snort sound MANUAL |
| FR-006 / AC-6 | `game/suites/test_fr006_fr008_bars_care.gd::FR-006 / AC-6: mood falls when another bar is under 25 and does not fall when all are over 50` | |
| FR-007 / AC-1 | `game/suites/test_fr006_fr008_bars_care.gd::FR-007 / AC-1: brushing from 40 raises cleanliness by at least 20, never over 100, and the horse is content` | Contentment = event; the lowered head: FR-030 / AC-7 |
| FR-007 / AC-2 | `game/suites/test_fr006_fr008_bars_care.gd::FR-007 / AC-2: combing mane and tail raises cleanliness and mood` | |
| FR-007 / AC-3 | `game/suites/test_fr006_fr008_bars_care.gd::FR-007 / AC-3: cleaning all four hooves raises cleanliness` | |
| FR-007 / AC-4 | `game/suites/test_fr006_fr008_bars_care.gd::FR-007 / AC-4: filling the water bucket raises thirst bar by at least 40` | |
| FR-007 / AC-5 | `game/suites/test_fr006_fr008_bars_care.gd::FR-007 / AC-5: for ages 3-6 every stroke over the horse moves the care action forward` | |
| FR-008 / AC-1 | `game/suites/test_fr006_fr008_bars_care.gd::FR-008 / AC-1: hay or oats raise the food bar by at least 30` | |
| FR-008 / AC-2 | `game/suites/test_fr006_fr008_bars_care.gd::FR-008 / AC-2: each treat raises mood and the horse shows joy` | |
| FR-008 / AC-3 | `game/suites/test_fr006_fr008_bars_care.gd::FR-008 / AC-3: a fourth treat within 10 minutes gives a tummy ache, a kind message and no riding` | |
| FR-008 / AC-4 | `game/suites/test_fr006_fr008_bars_care.gd::FR-008 / AC-4: after 3 minutes the horse is well again and no bar is lowered for good` | |
| FR-009 / AC-1 | `game/suites/test_fr009_fr012_math.gd::FR-009 / AC-1: the gate shows (and with read-aloud speaks) a task from the profile's current stage` | |
| FR-009 / AC-2 | `game/suites/test_fr009_fr012_math.gd::FR-009 / AC-2: a right answer opens the gate with spoken praise and the horse may go on` | |
| FR-009 / AC-3 | `game/suites/test_fr009_fr012_math.gd::FR-009 / AC-3: the task has no time limit` | |
| FR-009 / AC-4 | `game/suites/test_fr009_fr012_math.gd::FR-009 / AC-4: ages 3-6 pick from three pictures; ages 7+ type the number or pick from four` | |
| FR-010 / AC-1 | `game/suites/test_fr009_fr012_math.gd::FR-010 / AC-1: 1000 tasks per stage stay inside the stage and have exactly one right choice` | All 29 stages, task kinds per README |
| FR-010 / AC-2 | `game/suites/test_fr009_fr012_math.gd::FR-010 / AC-2: two tasks in a row are never exactly the same` | |
| FR-010 / AC-3 | `game/suites/test_fr009_fr012_math.gd::FR-010 / AC-3: tasks for ages 3-6 show as many pictures as the numbers and can be solved without reading` | |
| FR-010 / AC-4 | `game/suites/test_fr009_fr012_math.gd::FR-010 / AC-4: a new profile's first task is from stage 1 of its age group` | |
| FR-011 / AC-1 | `game/suites/test_fr009_fr012_math.gd::FR-011 / AC-1: after 2 hours on a stage with at least half right, the next task is from the next stage` | |
| FR-011 / AC-2 | `game/suites/test_fr009_fr012_math.gd::FR-011 / AC-2: 9 of the last 10 right (10+ solved) moves up at once, whatever the time` | |
| FR-011 / AC-3 | `game/suites/test_fr009_fr012_math.gd::FR-011 / AC-3: under half right at 2 hours: no move up and a picture hint until half are right again` | |
| FR-011 / AC-4 | `game/suites/test_fr009_fr012_math.gd::FR-011 / AC-4: on the last stage the stage stays and tasks mix all stages of the group` | |
| FR-011 / AC-5 | `game/suites/test_fr009_fr012_math.gd::FR-011 / AC-5: the stage never goes down by itself` | Parent change of age group: FR-026 / AC-1 |
| FR-011 / AC-6 | `game/suites/test_fr009_fr012_math.gd::FR-011 / AC-6: stage, time on stage and the last 10 results are saved` | |
| FR-012 / AC-1 | `game/suites/test_fr009_fr012_math.gd::FR-012 / AC-1: a first wrong answer takes nothing away, is not called wrong, gives a kind hint and a retry` | No red marking: MANUAL (UI review) |
| FR-012 / AC-2 | `game/suites/test_fr009_fr012_math.gd::FR-012 / AC-2: after the third wrong answer the solution is shown step by step and the shown answer opens the gate` | |
| FR-013 / AC-1 | `game/suites/test_fr013_fr017_riding.gd::FR-013 / AC-1: the rider wears a helmet; the first time a voice explains why` | Helmet on the head: FR-031 / AC-3 |
| FR-013 / AC-2 | `game/suites/test_fr013_fr017_riding.gd::FR-013 / AC-2: ages 7+ speed up one gait, slow down, stop and turn with the arrows and the reins move` | Hands and reins in 3D: FR-031 / AC-4 |
| FR-013 / AC-3 | `game/suites/test_fr013_fr017_riding.gd::FR-013 / AC-3: ages 3-6 the horse goes along the course by itself and never leaves it` | |
| FR-013 / AC-4 | `game/suites/test_fr013_fr017_riding.gd::FR-013 / AC-4: a horse with tummy ache or energy under 10 does not let the rider on and the game says why` | |
| FR-013 / AC-5 | `game/suites/test_fr013_fr017_riding.gd::FR-013 / AC-5: the pony rides and jumps like the horse` | |
| FR-014 / AC-1 | `game/suites/test_fr013_fr017_riding.gd::FR-014 / AC-1: a jump inside the window is clean (windows 0.60/0.60/0.35/0.25/0.18 s)` | |
| FR-014 / AC-2 | `game/suites/test_fr013_fr017_riding.gd::FR-014 / AC-2: a jump before or after the window knocks the rail down, one fault, nobody falls` | |
| FR-014 / AC-3 | `game/suites/test_fr013_fr017_riding.gd::FR-014 / AC-3: no jump: the horse stops, one fault, the game says Vajuta hüpet and the horse tries again` | |
| FR-014 / AC-4 | `game/suites/test_fr013_fr017_riding.gd::FR-014 / AC-4: the obstacle glows in the window for ages 3-9 and never for 10+` | Glow in 3D: FR-033 / AC-5 |
| FR-014 (keys) | `game/suites/test_nfr_sec_runtime.gd::NFR-003: every menu works with keyboard only and with gamepad only (ui actions mapped)` | Also checks jump = Space / gamepad A |
| FR-015 (courses) | `game/suites/test_fr013_fr017_riding.gd::FR-015: two courses: Ponirada 4 low bars 30-40 cm, Niidurada 6 obstacles 50-60 cm with one turn` | |
| FR-015 / AC-1 | `game/suites/test_fr013_fr017_riding.gd::FR-015 / AC-1: crossing the finish shows time with one decimal, faults, stars and spoken praise` | |
| FR-015 / AC-2 | `game/suites/test_fr013_fr017_riding.gd::FR-015 / AC-2: time star at or under the target time for 7+, always for 3-6` | |
| FR-015 / AC-3 | `game/suites/test_fr013_fr017_riding.gd::FR-015 / AC-3: clean star only with no faults` | |
| FR-015 / AC-4 | `game/suites/test_fr013_fr017_riding.gd::FR-015 / AC-4: mood star when mood is at least 50 at the finish` | |
| FR-015 / AC-5 | `game/suites/test_fr013_fr017_riding.gd::FR-015 / AC-5: a better result (more stars, then faster) is saved as the horse's best on that course` | |
| FR-015 / AC-6 | `game/suites/test_fr013_fr017_riding.gd::FR-015 / AC-6: ending a ride from the Esc menu gives no result and no penalty` | |
| FR-016 / AC-1 | `game/suites/test_fr013_fr017_riding.gd::FR-016 / AC-1: three stars on Ponirada opens Niidurada with a spoken message` | |
| FR-016 / AC-2 | `game/suites/test_fr013_fr017_riding.gd::FR-016 / AC-2: Niidurada opens after 5 finished Ponirada rides even without three stars` | |
| FR-017 / AC-1 | `game/suites/test_fr013_fr017_riding.gd::FR-017 / AC-1: the first finished ride on a course gives its rosette` | |
| FR-017 / AC-2 | `game/suites/test_fr013_fr017_riding.gd::FR-017 / AC-2: 1, 2 or 3 stars give the bronze, silver or gold medal of the course once` | |
| FR-017 / AC-3 | `game/suites/test_fr013_fr017_riding.gd::FR-017 / AC-3: gold on both courses gives the cup` | |
| FR-017 / AC-4 | `game/suites/test_fr013_fr017_riding.gd::FR-017 / AC-4: awards are in the trophy cabinet with the course name, read aloud` | Cabinet 3D display MANUAL |
| FR-018 / AC-1 | `game/suites/test_fr018_fr020_voice_sound.gd::FR-018 / AC-1: care, right answers, clean jumps and finished rides get spoken praise, at least 5 different lines` | Happy animation MANUAL |
| FR-018 / AC-2 | `game/suites/test_fr018_fr020_voice_sound.gd::FR-018 / AC-2: mistakes are never called wrong and there is no game over`<br>`static/content.test.mjs::FR-018 / AC-2: no text calls a mistake wrong, and there is no losing or game over` | No red colour or harsh sound: MANUAL (UX/UI review) |
| FR-018 / AC-3 | `game/suites/test_fr018_fr020_voice_sound.gd::FR-018 / AC-3: first-time voice explanations for care, gate and riding, at most 15 s, skippable, only once` | Picture support MANUAL |
| FR-019 / AC-1 | `game/suites/test_fr018_fr020_voice_sound.gd::FR-019 / AC-1: with read-aloud on new texts are spoken automatically; with it off they are not` | |
| FR-019 / AC-2 | MANUAL | Reading a button's name on keyboard/gamepad focus or 0.5 s mouse hover is UI-control behaviour in the scenes, which the logic layer cannot observe headless; checked in the UX review with keyboard, gamepad and mouse on every menu |
| FR-019 / AC-3 | `game/suites/test_fr018_fr020_voice_sound.gd::FR-019 / AC-3: the speaker button reads a text aloud even with read-aloud off` | |
| FR-019 / AC-4 | `game/suites/test_fr018_fr020_voice_sound.gd::FR-019 / AC-4: every spoken part of generated tasks has an Estonian voice file`<br>`static/content.test.mjs::FR-019 / AC-4: every text and every number 0-1000 has an Estonian voice file; a missing one fails the build` | |
| FR-019 / AC-5 | `game/suites/test_fr018_fr020_voice_sound.gd::FR-019 / AC-5: a new text interrupts the one being read, voices never overlap` | |
| FR-020 / AC-1 | MANUAL | Hoof sound per surface and its tempo per gait are audio presentation in the 3D scenes; no headless observable without dictating the audio design; checked by listening in the UX review (grass, sand, wood × walk, trot, canter) |
| FR-020 / AC-2 | MANUAL | Smooth music and ambience cross-fade between places is audio presentation; checked by listening in the UX review |
| FR-020 / AC-3 | MANUAL | Neigh/snort sounds for content, nervous and signalling horse; the signal itself is automated in FR-006 / AC-5, the sound is checked by listening |
| FR-020 / AC-4 | `game/suites/test_fr018_fr020_voice_sound.gd::FR-020 / AC-4: music, sound and voice volume 0-100 apply at once and are saved` | |
| FR-021 / AC-1 | `game/suites/test_fr021_fr024_saves.gd::FR-021 / AC-1: care, a solved task, a finished ride, a horse name and a settings change are on disk within 2 s` | |
| FR-021 / AC-2 | `game/suites/test_fr021_fr024_saves.gd::FR-021 / AC-2: closing the window saves the profile first` | Window X and Alt+F4 must call the same quit path (MANUAL check in UX review) |
| FR-021 / AC-3 | `game/suites/test_fr021_fr024_saves.gd::FR-021 / AC-3: an interrupted save leaves a whole old or new profile; the old one is kept as backup` | PARTIAL: interrupted writes simulated with half files; killing the real process mid-save is MANUAL (release check: Task Manager kill during autosave) |
| FR-021 / AC-4 | `game/suites/test_fr021_fr024_saves.gd::FR-021 / AC-4: everything saved is the same after loading` | |
| FR-022 / AC-1 | `game/suites/test_fr021_fr024_saves.gd::FR-022 / AC-1: each profile is its own file in the save folder next to the exe` | |
| FR-022 / AC-2 | `game/suites/test_fr021_fr024_saves.gd::FR-022 / AC-2: when the exe folder is read-only saves go to Documents/Mustangimaa/save without errors` | Real read-only USB stick / Program Files: MANUAL release check |
| FR-022 / AC-3 | `game/suites/test_fr021_fr024_saves.gd::FR-022 / AC-3: parent settings show the full save folder path` | |
| FR-023 / AC-1 | `game/suites/test_fr021_fr024_saves.gd::FR-023 / AC-1: a copied game folder shows all profiles with the same progress` | Second physical PC: MANUAL release check |
| FR-023 / AC-2 | `game/suites/test_fr021_fr024_saves.gd::FR-023 / AC-2: a profile file from another PC appears next to the existing ones` | |
| FR-023 / AC-3 | `game/suites/test_fr021_fr024_saves.gd::FR-023 / AC-3: with more than 4 files the 4 last played show and no file is changed` | |
| FR-024 / AC-1 | `game/suites/test_fr021_fr024_saves.gd::FR-024 / AC-1: a corrupt profile file does not crash the game and the backup is used` | |
| FR-024 / AC-2 | `game/suites/test_fr021_fr024_saves.gd::FR-024 / AC-2: with the backup also broken the profile shows a message, the file becomes .rikutud and others work` | |
| FR-025 / AC-1 | `game/suites/test_fr025_fr029_parent.gd::FR-025 / AC-1: the gear opens a multiplication a × b with a, b in 6-9, typed in, never read aloud` | |
| FR-025 / AC-2 | `game/suites/test_fr025_fr029_parent.gd::FR-025 / AC-2: the right answer opens settings; a wrong one returns to where the player was and the next gate has a new task` | |
| FR-026 / AC-1 | `game/suites/test_fr025_fr029_parent.gd::FR-026 / AC-1: changing the age group saves it and restarts math at stage 1; horses, awards and courses stay` | |
| FR-026 / AC-2 | `game/suites/test_fr025_fr029_parent.gd::FR-026 / AC-2: letter case and read-aloud changes apply at once and are saved in the profile` | |
| FR-026 / AC-3 | `game/suites/test_fr025_fr029_parent.gd::FR-026 / AC-3: graphics quality and full screen apply without restart and are saved for the computer` | Applied to the 3D picture without a restart: FR-034 / AC-1 |
| FR-026 / AC-4 | `game/suites/test_fr025_fr029_parent.gd::FR-026 / AC-4: deleting a profile needs a second confirmation and removes its file and backup` | |
| FR-026 / AC-5 | `game/suites/test_fr025_fr029_parent.gd::FR-026 / AC-5: on first start the graphics quality is medium` | |
| FR-027 / AC-1 | `game/suites/test_fr025_fr029_parent.gd::FR-027 / AC-1: reminder options off, 15, 30, 45, 60 minutes; off by default` | |
| FR-027 / AC-2 | `game/suites/test_fr025_fr029_parent.gd::FR-027 / AC-2: after 30 minutes the horse says it wants to rest, the game saves, offers End game, going on needs the parent gate` | |
| FR-028 / AC-1 | `game/suites/test_fr025_fr029_parent.gd::FR-028 / AC-1: math progress shows age group, stage and its name, tasks solved, last-20 percent and play time per profile` | |
| FR-029 / AC-1 | `game/suites/test_fr025_fr029_parent.gd::FR-029 / AC-1: Esc or the gamepad menu pauses (bars and play time stop) with Continue, Switch player and Exit, each with a picture` | |
| FR-029 / AC-2 | `game/suites/test_fr025_fr029_parent.gd::FR-029 / AC-2: Switch player and Exit save the profile and open the start screen or close the game` | |

## 3D look (new in version 2)

| Requirement | Test file :: test name | Notes |
|---|---|---|
| FR-026 / AC-3 | `game/suites/test_fr034_fr035_quality_panel.gd::FR-026 / AC-3 and FR-034 / AC-1: quality changes at once; models, animations, ground, sky and horse and rider shadows stay the same` | Together with the version 1 test above |
| FR-030 / AC-1 | `game/suites/test_fr030_horse_model.gd::FR-030 / AC-1: pony and horse are skinned models with head, mane, tail and four hoofed legs in every place, no plain shapes` | |
| FR-030 / AC-2 | `game/suites/test_fr030_horse_model.gd::FR-030 / AC-2: walk, trot and canter each move all four legs in their own way, trot steps faster than walk`<br>`game/suites/test_fr030_horse_model.gd::FR-030 / AC-2: when the horse stops its legs stop and it breathes in the standing animation`<br>`game/suites/test_fr030_horse_model.gd::FR-030 / AC-2: a horse led by hand walks with all four legs and stands when it arrives` | Believable motion: human (video). The approved standing clip shifts one leg now and then, so three legs must stand still |
| FR-030 / AC-3 | `game/suites/test_fr030_horse_model.gd::FR-030 / AC-3: in trot the diagonal legs lift together and the other pair half a stride later` | |
| FR-030 / AC-4 | `game/suites/test_fr030_horse_model.gd::FR-030 / AC-4: gaits blend into each other within 0.1-0.5 s without a jerk` | |
| FR-030 / AC-5 | `game/suites/test_fr030_horse_model.gd::FR-030 / AC-5: six clearly different coats on the model, black mane and tail for bay and dun, the same tone on the button` | Material colours before light; colours on the screen: human (picture 4) |
| FR-030 / AC-6 | `game/suites/test_fr030_horse_model.gd::FR-030 / AC-6: the pony is 70-80 % of the horse's height and has the same gaits` | |
| FR-030 / AC-7 | `game/suites/test_fr030_horse_model.gd::FR-030 / AC-7: a feeding horse eats with its head on the ground`<br>`game/suites/test_fr030_horse_model.gd::FR-030 / AC-7: a groomed horse lowers its head calmly`<br>`game/suites/test_fr030_horse_model.gd::FR-030 / AC-7: a thirsty horse turns its head towards the water`<br>`game/suites/test_fr030_horse_model.gd::FR-030 / AC-7: a horse with tummy ache lies calmly on folded legs and gets up when well`<br>`static/graphics.test.mjs::FR-030 / AC-7: the game never names a falling, hitting or dying animation` | PARTIAL: the head turn is tested for water; for food, energy and cleanliness it is checked in the UX review. Calm impression: human (picture 7) |
| FR-031 / AC-1 | `game/suites/test_fr031_rider.gd::FR-031 / AC-1: the walking character is a 1.3-1.5 m skinned human that walks, stands and looks where it goes` | |
| FR-031 / AC-2 | `game/suites/test_fr031_rider.gd::FR-031 / AC-2: the rider sits in the saddle (gap up to 5 cm) with a leg on each side at every speed and in the jump` | Horse and pony. Natural seat: human (picture 8) |
| FR-031 / AC-3 | `game/suites/test_fr031_rider.gd::FR-031 / AC-3: the helmet is on the rider's head and moves with it at every speed and in the jump` | |
| FR-031 / AC-4 | `game/suites/test_fr031_rider.gd::FR-031 / AC-4: saddle and cloth move with the back, the reins reach from both hands to the horse's mouth`<br>`game/suites/test_fr031_rider.gd::FR-031 / AC-4 and FR-013 / AC-2: turning moves the hands and the reins` | |
| FR-031 / AC-5 | `game/suites/test_fr031_rider.gd::FR-031 / AC-5: skin and hair of the character and the rider are those of the chosen face` | Three of the eight faces, with all three skin tones or hair colours that differ most |
| FR-032 / AC-1 | `game/suites/test_fr032_world.gd::FR-032 / AC-1: stable, two stalls, water, fences, gates, trees, bushes, rocks and course marks are models, nothing is a plain shape` | The display run also compares listed and drawn copies |
| FR-032 / AC-2 | `game/suites/test_fr032_world.gd::FR-032 / AC-2: grass and sand are textured ground, with grass tufts and flowers on the grass` | That the sand lies on the arena is seen in pictures 9 and 10 (human) |
| FR-032 / AC-3 | `game/suites/test_fr032_world.gd::FR-032 / AC-3: birch, another broadleaf and conifer trees are near every place` | |
| FR-032 / AC-4 | `game/suites/test_fr032_world.gd::FR-032 / AC-4: a sky with a cloud picture, one sun, and shadows of horse, rider, character, buildings and obstacles` | Automatic: sky picture, sun and shadow settings; the drawn clouds and shadows: human (pictures 1, 9, 10). On every level: FR-034 / AC-1 |
| FR-032 / AC-5 | `game/suites/test_fr032_world.gd::FR-032 / AC-5: visible buildings, fences and tree trunks stop the character`<br>`game/suites/test_fr032_world.gd::FR-032 / AC-5: there are no invisible obstacles on open ground`<br>`game/suites/test_fr032_world.gd::FR-032 / AC-5: every Where shall we go path and both courses are clear` | |
| FR-032 / AC-6 | `game/suites/test_fr032_world.gd::FR-032 / AC-6: feet and hooves touch the ground within 5 cm everywhere` | |
| FR-032 / AC-7 | `game/suites/test_fr032_world.gd::FR-032 / AC-7: the camera is never inside a model or under the ground, on foot and on both courses` | |
| FR-033 / AC-1 | `game/suites/test_fr033_jump_view.gd::FR-033 / AC-1: every obstacle has wooden posts and a red-and-white rail at the height of the course (±2 cm)` | Height = upper edge of the top rail |
| FR-033 / AC-2 | `game/suites/test_fr033_jump_view.gd::FR-033 / AC-2: a clean jump lifts every hoof over the rail, wherever in the window it is pressed`<br>`game/suites/test_fr033_jump_view.gd::FR-033 / AC-2: the small players' slow horse also clears the high meadow obstacles` | Early, on time and late in the window |
| FR-033 / AC-3 | `game/suites/test_fr033_jump_view.gd::FR-033 / AC-3: a jump outside the window knocks the rail down within a second, nobody falls, the next ride has all rails up` | |
| FR-033 / AC-4 | `game/suites/test_fr033_jump_view.gd::FR-033 / AC-4: without a jump the horse stops visibly in front of the obstacle` | |
| FR-033 / AC-5 | `game/suites/test_fr033_jump_view.gd::FR-033 / AC-5: the obstacle glows in the window for ages 3-9 only` | |
| FR-034 / AC-1 | `game/suites/test_fr034_fr035_quality_panel.gd::FR-026 / AC-3 and FR-034 / AC-1: quality changes at once; models, animations, ground, sky and horse and rider shadows stay the same` | |
| FR-034 / AC-2, AC-3 | `game/suites/test_fr034_fr035_quality_panel.gd::FR-034 / AC-2 and AC-3: each level is sharper; shadows, smoothing and grass never drop; high is full size and smoothed, low has at most half the grass` | The size of the shadow picture is what the game reports (the engine cannot be asked). Compared by the human in picture 13 |
| FR-034 / AC-4 | `game/suites/test_fr034_fr035_quality_panel.gd::FR-034 / AC-4: menus and texts are drawn at full screen resolution on every level` | |
| FR-034 / AC-5 | `game/suites/test_fr034_fr035_quality_panel.gd::FR-034 / AC-5: the same ride gives the same time, faults and stars on every level` | |
| FR-035 / AC-1 | `game/suites/test_fr034_fr035_quality_panel.gd::FR-035 / AC-1: the farm panel takes at most a quarter of the width and shows all bars and buttons without scrolling, in every letter case` | |
| FR-035 / AC-2 | `game/suites/test_fr034_fr035_quality_panel.gd::FR-035 / AC-2: the panel covers neither the character nor the ridden or groomed horse` | |
| FR-035 / AC-3 | `game/suites/test_fr034_fr035_quality_panel.gd::FR-035 / AC-3: the button Alustame! is fully visible without scrolling when creating a player` | |
| FR-035 / AC-4 | `game/suites/test_fr034_fr035_quality_panel.gd::FR-035 / AC-4: text over the 3D view has an outline or background with contrast 4.5:1` | Already met by the present game |

## Non-functional requirements

| Requirement | Test file :: test name | Notes |
|---|---|---|
| NFR-001 | `static/supply-chain.test.mjs::NFR-001: every GitHub action is pinned to a full commit SHA`<br>`static/supply-chain.test.mjs::NFR-001 / NFR-005: CI uses one exact Godot version (x.y[.z]-stable) everywhere`<br>`static/supply-chain.test.mjs::NFR-001: Renovate updates Godot and actions automatically, waiting 3 days for new versions`<br>`static/supply-chain.test.mjs::NFR-001: CI runs on every push and pull request and publishes releases without manual steps`<br>`static/supply-chain.test.mjs::NFR-001: build, tests and release end within 25 minutes together (timeouts along every chain of jobs)` | 25 minutes by decision 5AA218FF. PARTIAL: the time spent waiting for a runner and the real duration are read from the first release run (MANUAL, release check) |
| NFR-002 | `static/supply-chain.test.mjs::NFR-002: no runtime addons or GDExtensions; at most 15 direct dependencies` | ADR justification of dev tools: architecture review |
| NFR-003 | `game/suites/test_nfr_sec_runtime.gd::NFR-003: every menu works with keyboard only and with gamepad only (ui actions mapped)`; also FR-006 / AC-5 (blink ≤ 1/s), FR-009 / AC-3 (no time limit), FR-029 / AC-1 (menu pictures), FR-019 tests | PARTIAL: contrast 4.5:1 / 3:1, visible focus, 48 × 48 px buttons and 24 px text at 1920 × 1080, mouse-only use are MANUAL (UX and UI review with a checklist; pixels and colours live in the scenes/theme) |
| NFR-004 | `static/security.test.mjs::NFR-004: no telemetry, update check or crash-report endpoints in code or settings`; also SEC-002 tests and `NFR-006: with a writable game folder nothing is written outside it` | |
| NFR-005 | `static/supply-chain.test.mjs::NFR-001 / NFR-005: CI uses one exact Godot version (x.y[.z]-stable) everywhere`<br>`static/supply-chain.test.mjs::NFR-005: GDScript only (no C#/.NET); RUNBOOK has the Godot end-of-life and Windows 10 plan` | "Latest stable at start" checked by the architecture review |
| NFR-006 | `game/suites/test_fr021_fr024_saves.gd::NFR-006: with a writable game folder nothing is written outside it`<br>`static/security.test.mjs::SEC-004 / NFR-006: Godot file logging is off or kept out of user:// (no logs in %APPDATA%)`<br>`static/supply-chain.test.mjs::NFR-006 / NFR-009: export preset is one Windows x86_64 exe with the data embedded; no other platforms` | PARTIAL: no installer, admin rights or registry entries, nothing in %APPDATA%/%LOCALAPPDATA% (incl. Godot shader cache), runs from a USB stick: MANUAL release check on a clean Windows PC |
| NFR-007 | `static/supply-chain.test.mjs::NFR-007: the exe is at most 800 MB (release job sets MUSTANGIMAA_EXE)`<br>`static/supply-chain.test.mjs::NFR-007: the release workflow runs the size check on the built exe` | First test is skipped locally; it runs in the release job |
| NFR-008 | `game/suites/test_nfr008_nfr015_tools.gd::NFR-008: one command runs the benchmark through all five views on every quality level and writes the numbers`<br>`game/suites/test_nfr008_nfr015_tools.gd::NFR-008 / NFR-006: the benchmark and the picture command change no saves or settings and write no player names`<br>`static/graphics.test.mjs::NFR-008: on the reference PC low quality rides at 30 frames per second or more and starts within 15 s (MUSTANGIMAA_BENCH)` | Automatic in CI: the benchmark runs through and writes everything. **Display run**: the numbers on the reference PC, checked by the third test. The reference PC is not the minimum PC (requirement A-12, "Sinu eest otsustatud") |
| NFR-009 | `static/supply-chain.test.mjs::NFR-006 / NFR-009: export preset is one Windows x86_64 exe with the data embedded; no other platforms` | Smoke test on Windows 11 and Windows 10 22H2: MANUAL release check |
| NFR-010 | `static/content.test.mjs::NFR-010: all texts are in one Estonian translation file registered in project.godot`<br>`static/content.test.mjs::NFR-010: scene texts are translation keys, not hard-coded Estonian` | |
| NFR-011 | `static/content.test.mjs::NFR-011: every asset file has a source, an allowed licence and an author in assets/ASSETS.csv`<br>`static/content.test.mjs::NFR-011: LITSENTSID.txt names every asset author and licence`<br>`static/graphics.test.mjs::NFR-011: every 3D model and ground texture is CC0 with the address of its page`<br>`static/graphics.test.mjs::NFR-011: the licence file of every model collection is kept beside its models`<br>`static/graphics.test.mjs::NFR-011: only used model files are in the game` | Only exception: voice files (decisions 389EC9B3, 776DBE82). MANUAL (security review): the CC0 of the nature and character collections is confirmed on their pages, and the files are those already downloaded. Shipping LITSENTSID.txt: in the NFR-012 release test |
| NFR-012 | `static/supply-chain.test.mjs::NFR-012 / SEC-007: the release is built in CI and ships the exe, SHA-256 checksum, CycloneDX SBOM and signed provenance`<br>`static/supply-chain.test.mjs::NFR-012: the Estonian guide explains the SmartScreen warning and how to check the checksum` | Actual release assets verified on the first release (MANUAL) |
| NFR-013 | `static/supply-chain.test.mjs::NFR-013: CI runs the acceptance tests headless on Windows and checks the test lock`; the GDScript suite itself runs headless | |
| NFR-014 | `game/suites/test_nfr_sec_runtime.gd::NFR-014: bad input never crashes the game, shows no technical error and keeps the saved progress`; also FR-021 / AC-3, FR-024 tests, SEC-004 | PARTIAL: an engine crash mid-game is MANUAL (release check) |
| NFR-015 | `game/suites/test_nfr008_nfr015_tools.gd::NFR-015: one command makes the fixed set of 13 pictures and a video of up to a minute`<br>`static/graphics.test.mjs::NFR-015: the picture set has 13 different 1920 × 1080 pictures and a video of up to a minute (MUSTANGIMAA_LOOK)` | Automatic: the plan (subjects, quality, fixed cameras, video parts). **Display run**: the files. **Human**: the user's yes, recorded as a decision with the hashes of the pictures; without it there is no release |

## Security and privacy

| Requirement | Test file :: test name | Notes |
|---|---|---|
| SEC-001 | `game/suites/test_fr001_fr002_profiles.gd::SEC-001: only name, picture, age group, progress and settings are stored; the name hint suggests a nickname` | |
| SEC-002 | `static/security.test.mjs::SEC-002: no Godot network classes, shell_open or web links in the game (CI check)`<br>`static/security.test.mjs::SEC-002: the texts shown to the child contain no web links` | Runs in CI via NFR-013 |
| SEC-003 | `game/suites/test_fr021_fr024_saves.gd::SEC-003: unknown fields are ignored; out-of-range values, oversize, non-UTF-8 and non-object files are rejected`<br>`game/suites/test_fr021_fr024_saves.gd::SEC-003: Godot resources, scenes, scripts and packs in the save folder are never loaded`<br>`static/security.test.mjs::SEC-003: save data is parsed as plain JSON; no deserialiser that can create objects or load packs` | |
| SEC-004 | `game/suites/test_nfr_sec_runtime.gd::SEC-004: logs stay in the game folder, never hold profile names, at most 1 MB each, oldest removed`<br>`static/security.test.mjs::SEC-004 / NFR-006: Godot file logging is off or kept out of user:// (no logs in %APPDATA%)` | "No crash reports sent": SEC-002 tests |
| SEC-005 | `game/suites/test_fr025_fr029_parent.gd::SEC-005: settings and profile deletion are only reachable through the parent gate`<br>`static/security.test.mjs::SEC-005: the guide documents the parent gate as a child lock, not a security mechanism` | |
| SEC-006 | `game/suites/test_fr021_fr024_saves.gd::SEC-006: deleting removes the backup too; .rikutud files are kept until a parent removes them`<br>`static/security.test.mjs::SEC-006: the settings text tells the parent that .rikutud files are kept until removed by hand` | |
| SEC-007 | `static/supply-chain.test.mjs::NFR-012 / SEC-007: the release is built in CI and ships the exe, SHA-256 checksum, CycloneDX SBOM and signed provenance`<br>`static/supply-chain.test.mjs::SEC-007: no prebuilt exe or pck is committed; release files come only from CI` | |
| SEC-008 | `static/graphics.test.mjs::SEC-008: a written threat model covers saves, downloaded models and textures, the build and the release` | Its quality is judged in the security review |

## Assumptions

A-06 (models, own trot and lying pose) and A-11 (motion not judged yet) are covered by FR-030 and NFR-015, A-07 (voices) by
FR-019 / AC-4, A-12 (speed) by NFR-008.

## MANUAL summary (for the UX/UI reviews and the release check)

- Whole requirement by hand: FR-019 AC-2; FR-020 AC-1, AC-2, AC-3.
- Display run on the reference PC: NFR-008 numbers, NFR-015 files, FR-032 AC-1 drawn copies.
- The user's decision on pictures and video: NFR-015.
- Partial manual parts (audio, a real second PC, the head turn towards things other than water, runner waiting time) are
  in the Notes columns above.

## First run of the version 2 tests, 2026-12-24, against the version 1 game

- GDScript: 158 tests, 114 passed (all of version 1), 44 failed (all new). No script or suite-loading errors.
  41 fail with `NOT IMPLEMENTED: the main scene has no core_config`, 3 with a missing `src/tools/` scene.
- To see past that first message, the 3D suites also ran on a scratch copy where only `core_config` was added: 40 of 41
  failed for their own reason (methods of the 3D view missing, the character has no skeleton, the panel is 608 pixels wide,
  "Alustame!" lies below the screen edge). FR-035 / AC-4 passed: the present praise text already has its outline.
- Static: 34 tests, 25 passed, 6 failed, 3 skipped (they need files from outside). The failures: 4 model checks (no models
  under `assets/`), SEC-008 (no threat model), NFR-001 (30 + 45 = 75 minutes of timeouts instead of 25).
- The limits can be met: on a throw-away rough scene made from the approved sample all new game tests passed except the
  two that need the picture command, which was not tried. Deliberate mistakes (walk used as trot, no blending, too low a jump, running
  through the rail, hovering) were each caught. The scene is not part of the project.

## First run of the version 1 tests (before implementation), 2026-12-20

- `node --test tests/acceptance/static/`: 27 tests, 1 passed (SEC-007 no committed exe), 25 failed, 1 skipped
  (NFR-007 size, release only). Every failure is a missing implementation artefact (no workflows, project.godot,
  export_presets.cfg, src/, i18n/texts.csv, assets/ASSETS.csv, JUHEND.md, Godot in renovate.json, Godot EOL plan in RUNBOOK.md); no syntax or configuration errors.
- GDScript suite: not executed in this environment. Godot is not installed and the factory guard forbids
  downloads; there is also no `project.godot` yet, so Godot cannot open the project. Expected result once the
  developer creates `project.godot` and before the facade exists: 112 tests fail with
  `NOT IMPLEMENTED: res://src/core/core.gd does not exist` (the runner checks for the facade before each test),
  and the 2 core-independent tests (FR-004 / AC-1, NFR-003 input) fail on missing input actions. The first CI run on a Windows
  runner with the pinned Godot version is the first real execution. A suite that does not load is reported as
  `FAIL [suite did not load]` and exits 1, so a GDScript syntax error cannot pass silently.
