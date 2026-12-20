# Mustangimaa acceptance tests (locked)

Written by the test designer from the signed-off requirements v1. **Locked:** the developer may not edit
anything under `tests/acceptance/` (see `.lock`). Make the tests pass by building the game; when a test looks
wrong, report it, do not change it.

## How to run

| Layer | What it checks | Command (from the project folder) |
|---|---|---|
| Game logic (GDScript, headless) | behaviour of the game through the logic facade below | `godot --headless --path . -s res://tests/acceptance/game/runner.gd` |
| Repository (node:test, no npm packages) | CI, release, assets, licences, texts, forbidden APIs | `node --test tests/acceptance/static/` |

Optional: `godot --headless --path . -s res://tests/acceptance/game/runner.gd -- --filter=FR-010` runs only
tests whose name contains the text. The runner exits 0 only when every test passed. It creates scratch folders
in `res://.acceptance-tmp/` (git-ignored, with a `.gdignore`) and removes them at the end.

Release-only check: `MUSTANGIMAA_EXE=<path to built exe> node --test tests/acceptance/static/` also checks the
exe size (NFR-007). CI's release job must set it.

## Fixed file locations (the tests read these)

| Path | Contents |
|---|---|
| `project.godot` | the Godot project (project root = this folder) |
| `src/core/core.gd` | the logic facade (below), loadable with `load()`; `Core.new(config)` |
| `i18n/texts.csv` | the one translation file (NFR-010): header `keys,et`, one row per text key, registered in `project.godot` under `internationalization/locale/translations` |
| `assets/voice/<key>.ogg` (or `.wav`/`.mp3`) | the Estonian voice file for every key in `texts.csv` (FR-019 AC-4) |
| `assets/ASSETS.csv` | asset register, header `path,source,license,author`; `path` is a file path relative to `assets/` or a folder ending in `/` that covers every file below it (NFR-011) |
| `LITSENTSID.txt` | all asset authors and licences, shipped next to the exe (NFR-011) |
| `JUHEND.md` | Estonian release/parent guide: SmartScreen warning, checksum check, the parent gate is a child lock (NFR-012, SEC-005) |
| `RUNBOOK.md` | includes the Godot end-of-life plan and the Windows 10 support end (NFR-005) |
| `export_presets.cfg` | Windows Desktop, x86_64, `embed_pck=true` (NFR-006, NFR-009) |
| `.github/workflows/*.yml` | CI and release (NFR-001, NFR-012, NFR-013, SEC-007) |

Input actions in `project.godot` (FR-004, FR-013, FR-014, FR-029): `move_up`, `move_down`, `move_left`,
`move_right` (arrow keys, W/A/S/D, gamepad left stick or D-pad), `jump` (Space, gamepad A), `pause` (Esc,
gamepad Start/menu). Keys may be given as `keycode` or `physical_keycode`.

Text keys the tests rely on: `num.0` … `num.1000` (numbers read aloud, FR-019 AC-4). Every key a facade method
returns (`*_key`, event `key`) must exist in `texts.csv` and have a voice file.

## The logic facade: `res://src/core/core.gd`

`var core = load("res://src/core/core.gd").new(config)`; `core` extends `RefCounted`. The 3D scenes and UI are
expected to drive the game through this same facade; the tests use only what is listed here.

### Config (constructor argument, Dictionary)
| Key | Meaning |
|---|---|
| `exe_dir` | absolute folder of the exe (the game uses `OS.get_executable_path().get_base_dir()` in production) |
| `documents_dir` | absolute Documents folder (production: `OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)`) |
| `clock` | `Callable` returning wall-clock Unix seconds (float); used only for "last played" ordering |
| `seed` | int, seeds all randomness |

All paths use forward slashes. The game writes only inside `exe_dir` (save folder `exe_dir/save`, machine
settings, logs), or, when `exe_dir/save` cannot be written, in `documents_dir/Mustangimaa/save` (FR-022, NFR-006).

### Time and events
- `start()` loads machine settings and profiles. `screen()` is then `"start"`, or `"profile_create"` if there is no profile.
- `screen() -> String`, one of `start, profile_create, farm, gate, ride, pause, parent_gate, settings, confirm_delete, reminder, quit`.
  `farm` covers all four places of the home farm, `ride` means mounted at the arena or meadow.
- `advance(seconds: float)` lets real time pass. **Game time** (mänguaeg: bar changes, time on a math stage, play
  time) passes only while a profile is open and the screen is `farm`, `gate` or `ride`. Autosave timers,
  read-aloud and travel run on real time. The tests call `advance` in steps of at most 1 s.
- `drain_events() -> Array` returns and clears the events since the last call. Each is a Dictionary with `type`:
  - `{type:"say", key}` a text is read aloud (or a voice message plays)
  - `{type:"praise", key}` spoken praise with the happy animation (FR-018)
  - `{type:"explain", topic, key}` first-time voice explanation; topics `care`, `gate`, `riding`, `helmet`
  - `{type:"horse_signal", horse_id, need}` need is `food`, `water`, `energy` or `clean` (FR-006 AC-5)
  - `{type:"horse_reaction", horse_id, kind}` kind `content` (care) or `happy` (treat)
  - `{type:"jump", clean: bool}`, `{type:"refusal", key}` (key = the "Vajuta hüpet!" text)
  - `{type:"course_unlocked", course, key}`, `{type:"reminder", key, text}`
- `text(key, params := {}) -> String` the Estonian text in the open profile's letter case.
- `format_case(s, letter_case) -> String` applies a letter case to any string.
- `font_path(letter_case) -> String` `res://` path of the font file used for that letter case.
- `speak(key)` speaker button: reads the text aloud even when read-aloud is off.
- `speaking() -> Array` keys of voice lines playing now (one channel).
- `skip_explanation()` stops the current explanation.
- `request_quit()` window closed (X, Alt+F4, "Välju"): saves, then `screen()` is `quit`.

### Start screen and profiles
- `start_screen() -> {profiles: [{id, name, avatar:{gender, face}, readable: bool, message_key}], new_player_button: bool, message_key}`
  (`message_key` is `""` when there is nothing to say).
- `select_profile(id) -> bool`, `begin_new_profile() -> bool`.
- `name_hint_key() -> String` (the "Võid kasutada hüüdnime" hint).
- `validate_profile_name(name) -> {ok, reason, message_key}`; reason `""`, `empty`, `too_long`, `invalid_chars`, `duplicate`.
- `avatar_options() -> {genders: ["boy","girl"], faces: [{id, skin, hair}]}`.
- `age_groups() -> [{id, icon}]` with ids `3-4`, `5-6`, `7-9`, `10-12`, `13+`; `icon` is a `res://` path.
- `letter_cases() -> ["upper","lower","cursive"]`; `default_read_aloud(age_group) -> bool`.
- `create_profile({name, gender, face, age_group, letter_case, read_aloud}) -> {ok, id, reason}`; opens the
  profile on the home farm (`screen()=="farm"`). Other keys in the argument are ignored and never stored.
- `profile() -> {id, name, avatar, age_group, letter_case, read_aloud}`.

Save files: one UTF-8 JSON file per profile, `<save>/<name>.json`, backup `<save>/<name>.json.bak`, written via a
temporary file and rename. File names must not collide between computers (use a random id). Any `*.json` in the
save folder is a profile candidate.

### Farm, horses, care
- `location() -> String`: `stall`, `paddock`, `arena`, `meadow`.
- `where_to_go_options() -> Array` the "Kuhu lähme?" places (age 3–6 only, else empty).
- `travel_to(place) -> bool` the player goes there alone (arrives within 60 s of `advance`).
- `lead_horse_to(place) -> bool` with the selected horse: to `stall`/`paddock` directly; to `arena`/`meadow`
  only from the paddock, through the gate task (`screen()=="gate"`); after the right answer `location()` is the destination.
- `horses() -> [{id, type:"pony"|"horse", name, coat, stall}]`; `horses_needing_name() -> Array` of ids.
- `suggested_horse_name(id) -> String`; `name_horse(id, name) -> {ok, reason, message_key}`.
- `coat_colors() -> [{id, name_key}]`; `set_coat(horse_id, coat_id) -> bool`.
- `select_horse(id) -> bool`; `selected_horse() -> String`.
- `bars(horse_id := "") -> {food, water, energy, clean, mood}` (0–100; `""` = selected horse).
- `bar_icons() -> {food, water, energy, clean, mood}` icon `res://` paths.
- `bar_indicator(bar) -> {blinking: bool, blink_hz: float}` for the selected horse.
- `horse_status(horse_id := "") -> {colic: bool, resting: bool}`.
- `debug_set_bar(horse_id, bar, value)` **test hook**: sets a bar; must not be reachable from the UI.
- `begin_care(action) -> bool` (`brush`, `comb`, `hooves`; in the stall), `care_stroke(over_horse: bool) -> float`
  progress 0–1; the activity completes at 1.0. `feed(item) -> bool` (`hay`, `oats`, `carrot`, `apple`,
  `bread_crust`, `sugar_cube`, `swede`), `fill_water() -> bool`.

### Math
- `stage_count(age_group) -> int`, `stage_name_key(age_group, stage) -> String`.
- `generate_task(age_group, stage) -> Dictionary` pure generator. Task fields:
  `age_group, stage, kind, op, operands: Array, answer, choices: Array, choice_pictures: Array, item_groups: Array,
  input_mode ("choice3" | "type_or_choice4"), hint: bool, speech: Array (text keys)`.
  `kind` per stage:

  | Group | Stage → kind (operands, answer) |
  |---|---|
  | 3-4 | 1 `count` (answer 1–3), 2 `count` (1–5), 3 `compare` (operands [a,b], 1–5, a≠b, answer = max), 4 `shape` (answer a shape id) |
  | 5-6 | 1 `arith` op `+` (sum ≤ 5), 2 `arith` op `+`/`-` (all values 0–5), 3 `arith` `+`/`-` (0–10), 4 `count` (1–20) |
  | 7-9 | 1 `arith` `+`/`-` (0–20), 2 `arith` `+`/`-` (0–100), 3 `arith` `*` (one factor 2, 5 or 10, other 0–10), 4 `arith` `*` (0–10 × 0–10), 5 `money` (answer in cents, int), 6 `clock` (answer `{h: 1–12, m: 0/15/30/45}`) |
  | 10-12 | 1 `arith` `*`/`/` (product or dividend ≤ 100, exact division), 2 `fraction` (operands [denominator 2/3/4, quantity], answer quantity/denominator), 3 `percent` (operands [percent 10/20/25/50, base]), 4 `units` (operands [value, from_unit, to_unit], units cm↔m, g↔kg, min↔h) |
  | 13+ | 1 `percent`, 2 `profit` (operands [sale, purchase, costs], answer = sale − purchase − costs), 3 `budget` (operands [money, price], answer = floor(money/price)), 4 `equation` (op `x+a=b` operands [a,b] or `a*x=b` operands [a,b], integer answer) |

  `arith` operands are `[a, b]`, answer = a op b, every operand and answer inside the stated range. Exactly one
  element of `choices` equals `answer`. For groups 3-4 and 5-6 `item_groups` holds the picture counts
  (`count`: `[answer]`; `compare`, `arith`: one entry per operand, equal to it).
- `current_task() -> Dictionary` the task on the gate (same fields).
- `answer_choice(index) -> result`, `answer_typed(text) -> result`;
  result `{correct, retry, hint_key, show_solution, solution_steps: Array, gate_open}`.
- `math_progress() -> {age_group, stage, stage_play_time, recent: Array[bool] (oldest first, max 10), solved}`.
- `math_overview() -> [{profile_id, name, age_group, stage, stage_name_key, solved, recent20_percent, total_play_time}]` (settings open).

### Riding
- `can_mount() -> {ok, reason, message_key}` whether the selected horse itself lets the rider on (colic, energy),
  wherever the player is; `mount() -> {ok, reason, message_key}` also needs the arena or meadow; `dismount()`.
- `rider_state() -> {mounted, helmet}`.
- `courses() -> [{id: "pony"|"meadow", name_key, location, obstacles, heights_cm: Array, turns}]`.
- `course_unlocked(id) -> bool`, `target_time(course_id, age_group) -> float` (-1 when none),
  `jump_window(age_group) -> float` (seconds, ±).
- `start_course(course_id) -> bool` (mounted, at the course location).
- `ride_input(action, pressed := true)` actions `up`, `down`, `left`, `right`, `jump`. `up`/`down`/`jump` act on
  press; `left`/`right` turn while held. Heading is in degrees and grows when turning right.
- `ride_state() -> {on_course, gait ("halt","walk","trot","canter"), heading, track_heading, on_track, progress (0–1),
  obstacles_cleared, faults, takeoff_in, obstacle_glow, reins, elapsed}`. `takeoff_in` = seconds until the ideal
  take-off point of the next obstacle at the current speed (negative after it, until the obstacle is passed).
  `reins` = the last rein action (`"faster"`, `"slower"`, `"left"`, `"right"`).
- `last_ride_result() -> {} | {course, time, time_text, faults, stars: {time, clean, mood}, star_count}`.
- `score_ride(course_id, age_group, time, faults, mood) -> {time, clean, mood}` (stars as bools).
- `best_result(horse_id, course_id) -> {} | {time, star_count, faults}`.
- `awards() -> [{type: "rosette"|"medal"|"trophy", course, tier, label_key, label}]` (tier `bronze`/`silver`/`gold`
  for medals; `label` is the displayed cabinet text, which names the course; `label_key` is its text key).
- `ride_state().obstacles_cleared` counts obstacles behind the horse (jumped, with or without a fault); a refusal
  does not count. The rider stays mounted after a course.
- After a course ends the rider stays mounted at the course and may start again.

### Pause, parent gate, settings
- `pause() -> bool`; `pause_menu() -> [{id, icon}]` ids `continue`, `switch_player`, `quit` (+ `end_ride` on a course); `pause_select(id)`.
- `open_parent_gate() -> {a, b}` (`screen()=="parent_gate"`; when the gate is already showing, e.g. after the
  reminder's "continue", it returns the task shown), `answer_parent_gate(text) -> bool`. Works from the start
  screen too (deleting profiles when there are 4).
- `settings() -> {age_group, letter_case, read_aloud, volume_music, volume_sfx, volume_voice, graphics_quality,
  fullscreen, reminder_minutes, save_dir}`; `set_setting(key, value) -> bool` only while `screen()=="settings"`;
  `close_settings()`.
- `reminder_options() -> [0, 15, 30, 45, 60]` (0 = off); `reminder_menu() -> [{id}]` ids `end_game`, `continue`;
  `reminder_select(id)`.
- `request_delete_profile(id) -> bool` (`screen()=="confirm_delete"`), `confirm_delete() -> bool`, `cancel_delete()`.
- `save_dir() -> String` absolute save folder.
- Audio buses `Music`, `SFX`, `Voice` exist in `AudioServer`; volume settings apply to them immediately.
- `write_log(message)` the game's logger: log files in `exe_dir`, each at most 1 MB, oldest removed, profile names never written.
