# Mustangimaa acceptance tests (locked)

Written by the test designer from the signed-off requirements (version 7, decision 48E2A556). **Locked:** the developer may not edit
anything under `tests/acceptance/` (see `.lock`). Make the tests pass by building the game; when a test looks
wrong, report it, do not change it.

## How to run

| Layer | What it checks | Command (from the project folder) |
|---|---|---|
| Game logic (GDScript, headless) | behaviour of the game through the logic facade below | `godot --headless --path . -s res://tests/acceptance/game/runner.gd` |
| 3D view (GDScript, headless, same command) | the real main scene, stepped frame by frame, see "The 3D view" | the same; only these: `-- --filter=FR-03` |
| Screens (GDScript, headless, same command) | what the player can read, press and hear, see "The screens" | the same; only these: `-- "--filter=on screen"` |
| Repository (node:test, no npm packages) | CI, release, assets, licences, texts, forbidden APIs | `node --test tests/acceptance/static/*.test.mjs` |

Optional: `godot --headless --path . -s res://tests/acceptance/game/runner.gd -- --filter=FR-010` runs only
tests whose name contains the text. The runner exits 0 only when every test passed. Every run has a scratch folder of its own,
`res://.acceptance-tmp/run-<time>-<process>/` (git-ignored, with a `.gdignore`), and removes it at the end, so several runs and other suites may go
on in the same project folder at once. Only do not play the game from the project folder meanwhile: one test compares its saves.
Keep the whole output of a failed run.

Release-only check: `MUSTANGIMAA_EXE=<path to built exe> node --test tests/acceptance/static/*.test.mjs` also checks the
exe size (NFR-007). CI's release job must set it. `MUSTANGIMAA_CLICKS=<folder>` checks the clicks in the finished exe, see "The mouse". Always name the files: Node 24 does not accept the folder.

## Fixed file locations (the tests read these)

| Path | Contents |
|---|---|
| `project.godot` | the Godot project (project root = this folder) |
| `src/core/core.gd` | the logic facade (below), loadable with `load()`; `Core.new(config)` |
| `i18n/texts.csv` | the one translation file (NFR-010): header `keys,et`, one row per text key, registered in `project.godot` under `internationalization/locale/translations` |
| `assets/voice/<key>.ogg` (or `.wav`/`.mp3`) | the Estonian voice file for every key in `texts.csv` (FR-019 AC-4) |
| `assets/ASSETS.csv` | asset register, header `path,source,license,author`; `path` is a file path relative to `assets/` or a folder ending in `/` that covers every file below it (NFR-011). Every sound in `audio/` has a row of its own (FR-020 AC-5), see "Recordings" |
| `LITSENTSID.txt` | all asset authors and licences, shipped next to the exe (NFR-011) |
| `assets/` (models, textures) | only used files; each model collection in its own folder with its `License.txt`; register entries with the page address (quaternius.com, ambientcg.com) and CC0 (NFR-011). Scripts name files whole or with `%d` for a number (`Rock_%d`) |
| `.factory/adr/*.md` | one with a heading containing "Ohumudel": the threat model (SEC-008) |
| `src/tools/bench.tscn`, `src/tools/pictures.tscn` | the benchmark and picture commands (NFR-008, NFR-015) |
| `tools/release/plan.mjs`, `tools/release/followup.mjs`, `release/approvals.json` | the release rules, see "Release rules" (NFR-001, NFR-008, NFR-015) |
| `assets/ui/` | pictures of the screens; the screen tests look for these files: `faces/<gender>_<face>.svg`, `items/<item>.svg`, `star.svg`, `star_empty.svg`, `awards/rosette.svg`, `awards/medal_<tier>.svg`, `awards/trophy.svg`, and whatever path the facade returns |
| `JUHEND.md` | Estonian release/parent guide: SmartScreen warning, checksum check, the parent gate is a child lock (NFR-012, SEC-005) |
| `RUNBOOK.md` | includes the Godot end-of-life plan and the Windows 10 support end (NFR-005) |
| `export_presets.cfg` | Windows Desktop, x86_64, `embed_pck=true` (NFR-006, NFR-009) |
| `.github/workflows/*.yml` | CI and release; the `timeout-minutes` along the longest chain of jobs add up to at most 25 (NFR-001, NFR-012, NFR-013, SEC-007) |

Input actions in `project.godot` (FR-004, FR-013, FR-014, FR-029): `move_up`, `move_down`, `move_left`,
`move_right` (arrow keys, W/A/S/D, gamepad left stick or D-pad), `jump` (Space, gamepad A), `pause` (Esc,
gamepad Start/menu), `skip` (a key and a gamepad button that no other action of the game or the menus has; E as in "Edasi" and gamepad X are
free). Keys may be given as `keycode` or `physical_keycode`. A stick sends many events on its way: one push is one step of speed.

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
| `display` | `Callable` returning the screen now: `{screen: Vector2i, usable: Rect2i, frame: {left, top, right, bottom}, window: Vector2i}` = size of the screen, its work area in screen coordinates, what Windows adds around the contents of a window, present size of the contents. Ask it each time, it can change. Without it the game asks `DisplayServer`; without it and headless (benchmark, export check, `closing.gd`) it takes a screen and work area of 1920 × 1080 with no frame |

All paths use forward slashes. The game writes only inside `exe_dir` (save folder `exe_dir/save`, machine
settings, logs), or, when `exe_dir/save` cannot be written, in `documents_dir/Mustangimaa/save` (FR-022, NFR-006).

### Time and events
- `start()` loads machine settings and profiles. `screen()` is then `"start"`, or `"profile_create"` if there is no profile.
- `screen() -> String`, one of `start, profile_create, farm, gate, ride, pause, controls, parent_gate, settings, graphics, confirm_delete, reminder, quit`.
  `farm` covers all four places of the home farm, `ride` means mounted at the arena or meadow.
- `advance(seconds: float)` lets real time pass. **Game time** (mänguaeg: bar changes, time on a math stage, play
  time) passes only while a profile is open and the screen is `farm`, `gate` or `ride`. Autosave timers,
  read-aloud and travel run on real time. The tests call `advance` in steps of at most 1 s, or 10 minutes while they wait for hours.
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
- `pause() -> bool`; `pause_menu() -> [{id, icon}]` ids `continue`, `controls`, `switch_player`, `quit` (+ `end_ride` on a course); `pause_select(id)`.
- `open_controls() -> bool` from `start` and `pause` (also `pause_select("controls")`): `screen()` is `controls` and everything stands still. `close_controls()` goes back to where it was opened.
- `open_parent_gate() -> {a, b}` (`screen()=="parent_gate"`; when the gate is already showing, e.g. after the
  reminder's "continue", it returns the task shown), `answer_parent_gate(text) -> bool`. Works from the start
  screen too (deleting profiles when there are 4).
- `settings() -> {age_group, letter_case, read_aloud, volume_music, volume_sfx, volume_voice, graphics_quality,
  fullscreen, reminder_minutes, save_dir}`; `set_setting(key, value) -> bool` only while `screen()=="settings"`;
  `close_settings()`.
- Graphics (FR-039): `settings()` also has `resolution` (percent, int), `shadows` (`off`, `low`, `medium`, `high`), `smoothing` (0, 2, 4), `grass` (`low`, `medium`,
  `high`) and `window_size` (`"1280x720"`): **what holds now**, so at `graphics_quality: "low"` they are the values of that level. `graphics_quality` is `low`, `medium`, `high` or `custom` ("oma").
  - `open_graphics() -> bool` only from `settings` (`screen()` is `graphics`), `close_graphics()` back to them. `set_setting()` works on both screens and takes only what is offered now; `window_size` is
    refused while full screen is on.
  - Setting one of the four parts takes the other three from what holds at that moment, makes these the own choices, and the level `custom`. A level leaves the own choices alone.
  - `graphics_options() -> {resolution: [{value, size: Vector2i}], shadows, smoothing, grass, window_size: [...]}` what is offered now, in the order of the requirements. The size of the picture goes by
    `display.screen` with full screen on and by `display.window` without.
  - `window_rect() -> Rect2i` where the contents of the window belong on the screen, so that with `frame` around it all lies in `usable`; empty with full screen on.
  - `seaded.json` holds all of it on its top level under the names of `settings()`. There `resolution`, `shadows`, `smoothing` and `grass` are the last own choices, whatever level holds. Each value that is
    missing or not allowed is replaced by itself (parts: those of `medium`); the others stay. A saved window or resolution that does not suit this screen is not thrown away, only the largest that suits is used.
- `reminder_options() -> [0, 15, 30, 45, 60]` (0 = off); `reminder_menu() -> [{id}]` ids `end_game`, `continue`;
  `reminder_select(id)`.
- `request_delete_profile(id) -> bool` (`screen()=="confirm_delete"`), `confirm_delete() -> bool`, `cancel_delete()`.
- `save_dir() -> String` absolute save folder.
- Audio buses `Music`, `SFX`, `Voice` exist in `AudioServer`; volume settings apply to them immediately.
- `write_log(message)` the game's logger: log files in `exe_dir`, each at most 1 MB, oldest removed, profile names never written.

## The 3D view (FR-030 to FR-035)

The 3D suites (`game/suites/test_fr030…` to `test_fr035…`) start the **real main scene** headless and step it frame by
frame. They measure the skinned meshes, bones, materials, camera and controls of the running game. They never ask the
game what it thinks it shows, and they do not know node names or paths. All of this runs headless: Godot skins nothing
there, so `game/body.gd` skins the vertices itself from the bone poses.

### Main scene `res://src/game/main.tscn`
- `core_config: Dictionary` variable, empty by default. What is set before the scene enters the tree is merged over
  the production config of `Core.new()`; the tests give a scratch `exe_dir`, `documents_dir`, `clock` and `seed`.
- `core`, `world`, `ui` variables: the logic facade, the 3D world and the UI, ready after `_ready()`.
- `_process(delta)` moves **everything** by `delta`: the facade, the world with all animations, and the UI. No wall
  clock and no own `_process` for movement (use `AnimationPlayer`/`AnimationTree` with manual processing and
  `advance(delta)`). The tests switch the automatic processing off and call `_process(delta)` themselves; then they let
  one engine frame pass and look. `delta` may be 0.
- The graphics quality is applied in headless mode too (only full screen depends on a display).
- Building the world must finish within 5 frames after `_ready()` as far as the methods below are concerned.

### World (`main.world`)
Angles, sizes and positions are in metres in the world, y up. "Shown" means visible in the tree.

| Method | Returns |
|---|---|
| `show_state(core, delta)` | shows the facade's state, `delta` seconds later (called by `main._process`) |
| `walk(core, dir: Vector2, delta)` | walks the character (x = east, y = south) and stops it at obstacles. **These are directions of the world, whatever way the view looks**; turning keys into them happens before this call |
| `debug_place_player(p: Vector2)` | **test hook**: puts the walking character at world x, z; does nothing when that spot is inside something solid; not reachable from the UI. It leaves the direction of the view and of the character as it is |
| `player()`, `rider()` | the walking character; the person on the selected horse (shown only while mounted) |
| `horse_node(horse_id)` | the horse's node; its position is where the horse stands |
| `helmet()` | the rider's helmet, whatever nodes it is made of |
| `saddle()`, `saddle_cloth()` | one `MeshInstance3D` each, on the selected horse |
| `reins() -> Array` | `MeshInstance3D`s that together reach from both hands to both sides of the mouth; see "Reins" below |
| `obstacles(course_id) -> Array` | per obstacle, in course order: `{posts: [Node3D, …], rails: [Node3D, …]}`; `rails[0]` is the top rail, and it is what falls |
| `camera()` | the active `Camera3D` |
| `ground_height(p: Vector2) -> float` | height of the walkable ground at world x, z; must agree with the drawn ground |
| `shadow_size() -> int` | size of the sun's shadow picture now in use (the engine offers no way to read it) |
| `scenery(kind) -> Array` | everything of a kind: `{node: Node3D, transform: Transform3D}` |

`scenery` kinds: `building`, `stall_box` (the two places where the horses stand), `water` (drinking place), `fence` (one
entry per piece), `gate` (the gates of paddock and arena), `tree_birch`, `tree_broadleaf`, `tree_conifer`, `bush`,
`rock`, `start`, `finish` (marks of both courses), `ground`, `grass` (tufts), `flower`. For a copy in a
`MultiMeshInstance3D`, `node` is that instance and `transform` is where that copy of the mesh is really drawn
(`node.global_transform * multimesh.get_instance_transform(i)`); there is one entry per drawn copy (respect
`visible_instance_count`). For other nodes `transform` is their `global_transform`. A tree's transform origin is at the
foot of its trunk.

### Models
- The horse is the approved horse model and the people are the approved character model (A-06), with their **own bone
  names** and orientation: they look along +z of their skeleton. Meshes stay skinned `MeshInstance3D`s below the node.
- Coat, mane, skin and hair colours are read from `BaseMaterial3D` materials (albedo colour × mean of the albedo texture).
  The coat button's icon has the same tone in its middle pixel. Face colours are those of the picture in `assets/ui/faces/`.
  In those pictures the big circle is the skin and every other fill, apart from the dark lines and eyes, is hair, written as
  `fill="#rrggbb"`. Blond (FR-031 AC-6) is measured on both girl's and boy's picture and on the model.
- Lying down (FR-030 AC-8), seen from straight above: the side line is the outline around the vertices of `Back` and
  `Torso`…`Torso3`; everything that follows the hind leg bones (`BackLeg` to `FFB`) stays within 15 cm of it, no ground (over
  2 cm) shows between the middle of the back and the leg, and hip to hoof is at most 75 % of its standing length. The tail does
  not count.
- Leaning in the jump (FR-031 AC-7): the line from the bone `Hips` to the bone `Neck` against the vertical, towards the horse's
  head. 20-45° when the middle between the horse's bones `Back` and `Torso3` is over the rail; never under 0° while all hooves are
  over 5 cm up; at most 5° of change in 1/60 s; within 3° of the usual seat from 1 s after landing on. Seat, helmet and reins
  keep their limits all the way.
- **Reins** (FR-031 AC-4, AC-7), in walk, trot, canter, clean jump and knocked-down rail, horse and pony: each rein is one piece from
  the hand to its **own** side of the mouth (gaps up to 2 cm), and somebody who looks straight from that side sees it all the way from 5 cm
  before the hand to 10 cm behind the nose. At most 4 cm in a row may be covered by the head, neck, mane or shoulder.
- A horse that is hungry, thirsty, tired or dirty turns its head by at least 15° (FR-006 AC-5, FR-030 AC-7).
- A **plain shape** ("lihtkuju") is an engine primitive (`BoxMesh`, `CylinderMesh`, …) or a home-made box whose material
  has no texture. Primitives with a wood or other texture are allowed for scenery, never for horses and people. The
  helmet is the only exception.
- Obstacle glow is emission on the rails' materials (luminance × energy at least 0.4 in the window, 0 outside).
- The height of an obstacle is the **upper edge** of its top rail above the ground (as in show jumping).
- A trot stride takes 0.3–1.0 s, so that whole strides fit before the first obstacle.
- Hooves and feet: ground contact is measured at the lowest vertex, at most 5 cm above or below the ground. The jump clip
  itself dips deeper at take-off and landing, so lift the model there.
- Tip: `BoneAttachment3D` follows its bone one frame late. Compute the seat and reins from the bone poses.

### The view on foot (FR-004 AC-4 to AC-8, `suites/test_fr004_view.gd`; FR-032 AC-7, `test_fr032_turning_view.gd`)
The tests send key, D-pad and stick events and measure the horizontal direction in which `camera()` looks, frame by frame, and where `player()` goes.
Nothing else about the view is asked for: no new method, no names. "The view" below is that direction.
- **Turning**, in every frame while walking, after letting go, in a stopped game and on a trip: at most 120° a second, and the speed changes by at most 10° a
  second in 1/60 s (in a longer frame by as much more). Also at 30 frames a second and with one frame of 0.2 s in between. `delta` of `main._process()` is
  the real time also while the game is stopped, so a turn can come to rest there.
- **In time**: 1.5 s after the key goes down the view is within 10° of the way for turns up to 90°, after 2.5 s for all others. It never goes over 2° past the
  way or back. All turns by 180° go over the same side, from any direction, also when rounding makes them 179.99°.
- **Keys** go by the view of the last frame shown before the press (±10°), also in the middle of a turn. The way is taken anew only when other keys are held or the
  stick points over 20° away from where it was **when the way was taken**; how far it is pushed does not matter. Until then the way in the world stays (±2°).
- **At rest** 0.5 s after the keys are let go or the game stops (`pause`, `parent_gate`, `settings`, `gate`), and not turned until the next step.
- **Trips** (`travel_to`, `lead_horse_to`): the same limits. Only in the one frame in which the character is suddenly elsewhere may the view be cut, and there it must be behind it.
  2 s after arriving the view looks to the north (±3°) and the character too; a pause or the gate's question on the way only delays that.
- **Cut at once**, in the first frame, to behind the standing character: opening a player, `dismount()`, and the end of the look at the groomed horse.
- The camera is in no building, tree, bush, rock, fence, horse or in the character itself, also when it swings round close to them.

### UI (`main.ui`)
- `menu_panel() -> Control` the panel of the current screen. The brushing button has the text or tooltip of
  `care.brush`. Bars are `ProgressBar`s (or other `Range`s).

### Sounds (FR-020, `suites/test_fr020_sounds.gd`)
The tests look at all `AudioStreamPlayer`s below the main scene: file, `volume_db`, `pitch_scale`, `playing`. File names begin with `music`, `amb`
(ambience) or `hoof`.
- Hooves: one sound for each of grass, sand and the stable floor (wood), with a higher `pitch_scale` in a faster gait; with a rider and when the
  horse is led by hand; silent when the horse stands or the game is stopped (pause and the like).
- Music and ambience fade: their loudness (linear, all players of a file together) changes by at most a fifth of the full level in 1/60 s, also at
  the start and the end of a file. The fade follows `_process(delta)` and is over within 8 s.
- **Bird song** is `amb_birds*`: the same loudness everywhere outside, at the stable and in the saddle, and never begun anew when the place changes.
- **Chewing** is `amb_stall*` (AC-8, `suites/test_fr020_distance.gd`). Its loudness goes by the distance on the ground from `player()`, or the ridden horse, to the
  nearest `horse_node()` that stands in its box: 60-85 % at 5 m, 25-50 % at 10 m, silent (at most 0.5 %) from 20 m on, quieter with every metre. Nobody can stand
  nearer than 2.2 m to a horse in its box; there at least 90 % is asked for. A sudden change from full to silent or back takes 0.5-2 s and no frame changes it by over 10 %
  of full. No open player, no chewing.
- **Loudness** is what the tests can add up: `volume_db` of all players of a file times the volume of every bus on the way to Master. So set these, and use no
  `AudioStreamPlayer2D` / `3D` and no bus effects for loudness. 100 % is the level of the bus `SFX`, which the parent sets.
- The horse's voice and the hooves are as loud at any distance (AC-9).
- The horse is heard within 0.2 s after grooming and a treat and within 5 s when a bar falls under 25. Horse and pony neigh or snort within 1 s
  **each time** they refuse in front of an obstacle (`suites/test_fr020_horse_voice.gd`), beside the voice line "Vajuta hüpet!".

### Recordings (FR-020 AC-5 to AC-7, `static/recordings.test.mjs`, `suites/test_fr020_recordings.gd`)
- Files in `assets/audio/`: `hoof_*` (at least 3), `amb_*` (at least 2), `music*`, and the horse's sounds (at least 2). `vaikus.ogg` is the silent helper file
  and is not meant. None may be a file of iterations 1 to 8 or be made by a script.
- The row of a sound in `ASSETS.csv` has exactly its path (`audio/amb_birds.ogg`), a real author, and in `source` the https address of the recording's own
  page and `changes: <what was changed>`. No row covers the whole folder `audio/`.
- `game/sound.gd` decodes the finished `.ogg` with the game's own decoder and measures it: `amb_*` at least 30 s, `music*` at least 60 s. In no third of an
  octave above 2 kHz (beginning at any frequency from 2 kHz up) may there be over 35 % of the energy of the file. At the join of a loop the step from the
  last sample to the first is at most the largest step between neighbours in the first and last second, left and right each, and the 100 ms around it (50 before,
  50 after) are at most 20 dB quieter than the file. `loop_offset` is 0.
- Encoders may cut or fill up the end of a file, so what counts is the finished file, not the one it was made from.

## The look (FR-036, `suites/test_fr036_airy_ui.gd`, `test_fr036_task_pictures.gd`)

The approved sample is `.factory/requirements/naidis/liides.png`, with the values in `liides.html`, class `a`. "The colour of the sample" is a difference of up to
ΔE CIE76 5. The tests go through all screens with every letter case and read what the controls are drawn with: the style boxes (`StyleBoxFlat`), colours and
fonts that `get_theme_*` returns, and the pixels of the pictures.

- **Panels** (`PanelContainer`, `Panel`; a box inside a panel is no panel of its own): white, at least 90 % opaque, corners 28-40, `shadow_size` at least 16 with
  strength (alpha) up to 0.35. A dark frame is a border with contrast 3:1 or more to white. The box of a first explanation is a panel too.
- **Buttons** are `Button`s with a `StyleBoxFlat` for `normal`, `hover`, `pressed`, `hover_pressed` and `focus`; corners at least 20, no dark frame. The background is one of:

  | Kind | Background | Where it is asked for |
  |---|---|---|
  | grey | `#EEF3F7` | gear, pause, speaker, `common.back`; choices without a picture that are not taken |
  | pastel | HSL lightness 85 % or more and some colour (CIE Lab chroma at least 5), text `#22313F` | the six buttons of AC-3 |
  | card | white with a soft shadow (`shadow_size` at least 4, strength up to 0.35) | the faces and the answers of the gate |
  | main | `#0B7A6F`, white text | `create.start`, `pause.continue`; at most one button on a screen, a choice taken not counted |

  Choices with another picture (ages, coat colours) may be grey or cards. All other buttons may have any of the four.
- **Actions** (AC-3): `care.brush`, `care.comb`, `care.hooves`, `care.water`, `stall.feed`, `stall.treats` each keep one pastel tone, for every horse, age and letter case.
- **Choices** (AC-4) are buttons with `toggle_mode`; the one taken has `button_pressed`. The choices of one question have the same parent. The naming screen shows the
  horse's present coat colour as taken. A choice taken has a frame of at least 4 pixels in the main colour, or the main colour as background with white text.
  Against the others in grey: a frame at least 3 pixels thicker or backgrounds with contrast 3:1, also under the mouse. The focus ring stands apart from the mark:
  at least 2 pixels between them (`expand_margin` minus the width of the ring), or contrast 3:1 between their colours with 4 pixels of the mark left.
- **Pictures** (AC-5): every file under `assets/ui/` except `app_icon.svg`, and what the game draws itself (clock, strips of a hint, coat samples). No filled shape has a
  `stroke` with HSV value under 30 %, and at most two fifths of the outer edge are a thin nearly black line. Eyes and thick black things (black hair) are no outline. On the
  button or card where it is shown, at least two thirds of a picture's outer edge have contrast 3:1, by the colour of the shape or an edge right inside it. This also
  holds for a picture on a choice that is taken and on the main button. A dark edge around a pale coloured shape has the hue of the shape (within 50°). The answer 0 must be seen too.
- **Bars** (AC-6) are `ProgressBar`s; `fill`: food `#F2B632`, water `#3BA7F0`, energy `#FF9F1C`, clean `#C77B3B`, mood `#F2557A`; `background` is pale and differs from white by
  ΔE 5 or more. Contrast 3:1 between fill and background, or a border of the fill of at least 2 pixels in a darker tone that has it.
- **Font** (AC-7): `font_path("lower")` and `("upper")` give a font file or a `FontVariation` of Nunito, weight 700 or more, measured by the stem of the letter I. Characters
  from a fallback font do not count. The handwriting font stays byte for byte the same.
- **States** (AC-8): contrast 4.5:1 for the text of each state on the background of that state; the text of a `Label` inside a button on all of them.

## The screens (`game/ui_suite.gd`, `suites/test_ui_screens.gd`, `test_ui_tasks.gd`, `test_ui_everywhere.gd`)

These tests read the real user interface below `main.ui` and press it with mouse, key and gamepad events sent to the window.
They know no node names. What they rely on:

- **A text counts as shown** when a `Label`, `RichTextLabel`, `Button` or `LineEdit` with it is visible, at least 30 % opaque and
  fully inside the screen and every scroll or clipping area. Line breaks do not matter.
- **Every click lasts 0.13 s** (`ui_suite.gd`, `HOLD`) while the game goes on, see "The mouse".
- **A button's name** is its text, the text of a `Label` inside it, or its tooltip, and equals `core.text(<key>)`. Its picture is its
  `icon` or a `TextureRect` inside it, loaded straight from the file, so that `texture.resource_path` is the path.
- Buttons are found by these keys: `start.new_player`, `create.*`, `age.*`, `case.*`, `common.done`, `common.back`, `common.close`,
  `common.next`, `common.speaker`, `care.*`, `stall.*`, `food.*`, `place.*`, `act.*`, `pause.*`, `parent.title`, `gq.*`, `settings.*`,
  `confirm.*`, `start.controls`, and those of "The controls page" and "The graphics page".
- **Ages (FR-002 AC-4):** each age button has the picture of `age_groups()[i].icon`.
- **Kuhu lähme (FR-004 AC-2), ages 3-6:** on the farm a button `place.<id>` with a picture for each place except the present one. It
  takes the character there alone (`travel_to`). All of FR-035 AC-1 still holds.
- **Name and bars (FR-005 AC-2, FR-006):** the bars are five `Range`s (0-100), each on one line with its picture from `bar_icons()`,
  all inside one quarter of the screen (a corner). They are shown on the farm **and all the time while mounted**: before the
  start, on the course and with the result. The horse's name, in the player's letter case and at least 24 pixels high, is at most
  60 pixels above or below a bar, or beside one, and changes at once after `stall.switch_horse`. Under 25 the **picture** of the bar
  blinks (its opacity changes by at least 30 %), at most once a second.
- **Tasks (FR-009, FR-010):** all 22 stages. Every number of the task can be read as a whole ("4000 grammi", not "4 1000"); money in euros
  and cents. Ages 3-6: the things to count, or once the shape to find (64 pixels or more), beside three answers in pictures. The clock is a square
  picture of at least 120 pixels drawn for the task, with labels 1-12 at their places. A clock answer is written and typed as `3:15`.
- **Hint in pictures (FR-011 AC-3):** when `current_task().hint` is true, every task of all 22 stages shows at once at least one picture of
  40 × 40 pixels or more (no button, not the things to count) **more** than the same kind of task without a hint. For the clock a differently drawn
  face is enough, for every quarter **and the full hour**.
- **Solution (FR-012 AC-2):** after the third wrong answer new text shows the way, not only the result: all numbers of the task and the answer; for
  units also the factor (100, 1000 or 60), for a fraction the divisor, for the clock the time as on its button (`3:15`). Ages 3-6 also
  hear it: counting tasks are counted from 1 (`num.1`, `num.2`, …), for "Kus on rohkem?" both groups. `solution_steps` are text keys.
- **Result (FR-015 AC-1):** `ride.faults` with the number in the same text, on the same line, or right under it, also when it is 0;
  the time as `time_text`; stars as `star.svg` / `star_empty.svg` inside `menu_panel()`. With read-aloud on, `ride.faults` and
  `num.<faults>` are both heard within 25 s by themselves; the name of a button that gets the focus must not cut them off.
- **A new place, a new menu (FR-016):** a result belongs to its course. Mounted at the other course the player sees
  `act.start.<course>`, not the old result.
- **Cabinet (FR-017 AC-4):** `stall.cabinet` shows every award at once, without scrolling: its label (24 pixels or more) and its
  picture from `assets/ui/awards/`. With read-aloud on all labels are heard one after the other. `common.back` returns to the stall.
- **Praise (FR-018 AC-1):** after a right answer, a clean jump and a finished ride something below `main.ui` moves, turns, grows or
  fades in at least 12 of the next 36 frames at 30 a second. It stops afterwards.
- **First explanations (FR-018 AC-3):** while `explain.care`, `explain.gate`, `explain.helmet` or `explain.riding` is spoken, a box is shown with a
  picture of at least 64 × 64 pixels and the button `common.next`. Pressing it stops the voice and removes the box. Picture and
  button share a container of their own, smaller than `menu_panel()`. The button takes no focus while riding (Space jumps).
  The action `skip` does the same on every screen, also while the answer field has the focus (nothing is typed then), and does nothing else. A
  text of its own in the box (not on the button) names both, for example "E / X": the key as Godot names it, the gamepad button as A, B,
  X, Y, LB or RB. Space and gamepad A go on brushing and jumping.
- **Letters (FR-003):** every text on every screen of a player, also the player's name, "h" and "min" in the settings. Only the save
  folder's path and text fields are left out.
- **Read by itself (FR-019 AC-1):** with read-aloud on, every message over the 3D view, `horse.name_title` for each horse, `course.locked` and
  the hint after a typed text that is no number are read. A message that nobody needs to hear need not be shown.
- **Names (FR-019 AC-2):** also answers without a voice line of their own: a time ("veerand" + number) and numbers over 1000 in parts.
- **The time (FR-015 AC-1):** between `ride.time` and `ride.faults` the numbers read are the seconds and then the tenths (`num.45`, `num.9` for
  "45,9"); tenths of 0 may be left out. The same by itself and with the speaker button.
- **Without a mouse (NFR-003):** every button that is shown can be reached with the D-pad alone and with the keyboard alone (arrows and Tab; **on the farm the arrows alone**, because
  Tab goes back to walking there, FR-038 AC-2), except on the course and while brushing. The style `focus` is a ring of at least 3 pixels with contrast 3:1.
- **Focus of a panel (NFR-003):** after `stall.feed`, `stall.treats` or `stall.cabinet` is pressed with the keyboard or gamepad, the focus is on the first food,
  or on `common.speaker` or `common.back` of the cabinet; after `common.back`, on the button that opened it.
- **Focus of the settings (FR-026 AC-6, `suites/test_fr026_settings_focus.gd`):** when the gate was solved with Enter or gamepad A, the settings open with the focus on a choice
  that is taken already, or on `common.close`, also from the start screen without a player. The same press once more, or twice in one frame, changes no setting and no math progress.
- **Sizes (NFR-003):** buttons 48 × 48 pixels, letters 24 pixels, contrast 4.5:1 on every screen, a see-through panel counted with the worst background. A choice that
  is taken is measured with the text colour and background of its own state.
- **Speaker button (FR-019 AC-3):** `common.speaker` reads **all** its texts, one after the other, with read-aloud on or off.
- The mouse is measured in real time (0.5 s); everything else follows `_process(delta)`.

## The mouse (FR-037, `suites/test_fr037_mouse.gd`, `static/mouse.test.mjs`)

A person holds the button for a tenth of a second or longer, so press and release come in different frames. Until iteration 14 every test sent both in one frame, and nobody noticed
that the farm let go of the focus on the press, which breaks off a click that is still held.
- Every `BaseButton` acts through its signal `pressed`, once per click of 0.05 to 1 s, also with 10 pixels of movement on it. Let go outside, nothing happens. A tap within one frame still works.
- The tests take the game's handlers off `pressed` and `toggled` for a moment to count, so keep actions there and not in `gui_input` or `button_down`. No screen may be built anew while a button is held.
- A slider follows the pointer (8 of 100 allowed, for the width of the grabber). A field takes letters after a click of any length.
- 0.2 s after a click on the farm, on a button, the edge of the panel or the 3D view, arrows and WASD walk, also when the menu had the focus before.

**In the finished exe** (before it is given to the user; not in CI, which has no graphics card): `tools/release/click-exe.ps1 -Exe <exe> -Out <folder>`
- starts a copy of the exe in a new empty folder, as a player does: no `--script`, no other main pack, nothing from inside the game. A `save` folder and a `seaded.json` (a window instead of full
  screen) may be laid beside it beforehand, with a made-up player.
- clicks with **window messages** (`PostMessage`: `WM_MOUSEMOVE`, `WM_LBUTTONDOWN`, 130 ms, `WM_LBUTTONUP`) or `SendInput`. Window messages leave the user's own mouse alone, and Godot 4.8 takes them: tried on
  2026-12-29 with a button in a window of its own, which acted after 125 ms. Text and Enter for the parent's gate go the same way (`WM_CHAR`, `WM_KEYDOWN`).
- writes `clicks.json`: `{exe_sha256, sent_by: "window messages" | "SendInput", clicks: [{button, held_ms, before, after, effect}]}`. `button` is at least once each of `farm_menu` (a button of the
  farm panel), `gear`, `pause` and `settings` (a choice in the settings); `held_ms` is measured; `before` and `after` are pictures of the window in the same folder, `effect` says what changed.
- then `MUSTANGIMAA_EXE=<exe> MUSTANGIMAA_CLICKS=<folder> node --test tests/acceptance/static/mouse.test.mjs`. Look at the pictures yourself too: the test only sees that they differ. `RUNBOOK.md` names this step.

## The controls page (FR-038, `suites/test_fr038_controls.gd`)

- `controls.title`, `pause.controls` and `start.controls` are all "Juhtimine". `common.back`, Esc and gamepad B lead back; Esc must not go on with the game at once.
- One row for each action, with the name `controls.walk`, `controls.ride`, `controls.jump`, `controls.menu`, `controls.press`, `controls.care`, `controls.skip`, `controls.pause` as a text of its own (`Label`). **Everything
  of a row is in one container that holds no other row's name**: the name, a picture of at least 40 pixels, and the keys as `Label`s.
- Keys are named by these texts: `key.arrows` (nooled), `key.space` (tühik), `key.click` (hiireklõps), `key.mouse` (hiir), `pad.stick` (juhtkang), `pad.dpad` (ristnupp), `pad.menu` (menüünupp), and
  literally WASD (or W A S D), Tab, Enter, Esc, E, A, B, X, Y. Pictures of keys may stand beside them. Every key named is pressed by the tests. Beside those of AC-2 only gamepad B (`controls.menu`) and
  Space (`controls.press`) may be named, because they work too.
- **Tab goes back to walking** when the menu of the farm has the focus, like Y: AC-2 says "talu menüüsse ja tagasi: Tab; Y", and AC-3 that every key does what the page says. Before, Tab went on to the next button.
  In all other menus Tab goes on as before.
- With read-aloud on, all eight names are read by themselves when the page opens. With it off nothing is.

## The graphics page (FR-039, `suites/test_fr039_settings.gd`, `test_fr039_page.gd`, `test_fr039_world.gd`)

- The settings keep their row of levels under `settings.graphics`, now with `gq.custom` ("Oma"), and full screen (FR-026 AC-3). `settings.graphics_more` ("Graafika täpsemalt") opens the page.
- **On the page:** the four levels again (AC-4), the titles `graphics.resolution`, `graphics.shadows`, `graphics.smoothing`, `graphics.grass`, `settings.fullscreen`, `graphics.window`, the advice about speed (with the words resolutsioon, varjud, kiiremaks, hakib and madal), and `common.back`.
  New texts may only use characters the handwriting font has: it must stay as it is (FR-036 AC-7), and it has no „ and “.
- **Choices** are buttons with `toggle_mode`; all choices of one question, and no others, have the same parent (a `GridContainer` for several lines). Their texts: `gq.*`; `"75 % · 1440 × 810"`; `shadows.off/low/medium/high`
  (väljas, lihtsad, keskmised, täpsed); `smoothing.0/2/4` (väljas, 2×, 4×); `grass.low/medium/high` (hõre, keskmine, tihe); `settings.on/off`; `"väike · 1280 × 720"` from `window.1024x576`, `window.1280x720`,
  `window.1600x900`, `window.1920x1080`, `window.2560x1440` (väga väike, väike, keskmine, suur, väga suur).
- With full screen on the window sizes are left out, or disabled with none shown as taken, and `graphics.window_note` says why.
- **Read on focus:** `num.75` and then a key with the text "protsenti"; `window.1280x720`; the others their own text. No pixels.
- The page is at most 960 pixels wide and everything fits in every letter case, also with full screen off. Nothing dark or tinted lies over the rest, and light and camera stay as they were.
- **In the picture**, within 1 s: `scaling_3d_scale` of the main window (bilinear), `msaa_3d` (no other smoothing), `shadow_enabled` of the sun with `world.shadow_size()` and the distance as on the level, grass as on
  the level. Everything else of FR-034 AC-1 stays.
- Headless the game leaves the window alone (size and full screen). With a real screen it must have the size of `window_rect()`.

### Above 100 % (assumption A-14)
Measured on the reference PC on 2026-12-29 (Godot 4.8, `gl_compatibility`, AMD Radeon) in an empty project: at 125 and 150 % the engine really draws 1200 × 675 and 1440 × 810 pixels for a window of 960 × 540, with
and without 4× smoothing; the test of step 6 also passed at 125 and 150 % in the main scene of the game on the full screen. So 125 and 150 % are asked for.
- **What counts as evidence**, for or against, is only the size the 3D picture is drawn in, read from its own pixels: step 6 of the display run. The value of `scaling_3d_scale`, a slow picture or one that looks no better
  prove nothing.
- If that test fails for 125 or 150 % **and** the same shader (`RULER` in `test_fr039_world.gd`) in an empty project fails too, the engine cannot do it. Then the developer changes nothing and leaves nothing out:
  he reports the output of both, the renderer and the graphics card. The orchestrator tells the human, and after the answer the test designer shortens `RESOLUTIONS` in `game/suite.gd`, from which all tests take
  the sizes. If only the game fails, it is a fault of the game.

## The exported game (`tools/ci/check-export.sh`)

All other tests run from the project folder, where every file is there anyway; once the exe had no texts and nobody noticed. So every new screen belongs in `tools/ci/check_export.gd`: in `_play()` call
`open_controls()` and then `_look("controls")`, `open_graphics()` and then `_look("graphics")` (in every letter case, once with full screen off), and raise `SCREENS`. `static/mouse.test.mjs` looks for these calls. Run it
on the pack and on the finished exe.

## Release rules (NFR-001, NFR-008, NFR-015; `static/release.test.mjs`)

The rules are a script that works on files only, so they can be checked without GitHub.

`node tools/release/plan.mjs --root <project folder> [--last-release <release.json>] [--withdrawn <withdrawn.json>]` prints one JSON object and
ends with 0: `{action, kind, reason, godot, previous_godot, game_hash}`. Without `--last-release` there has been no release yet, or none is left.

| `action` | When |
|---|---|
| `none` | Godot and the game are the same as in the last release (only tools, tests, workflows or documents changed) |
| `release`, `kind: "approved"` | the **newest** record is a valid yes to exactly this `game_hash` and Godot version |
| `release`, `kind: "engine_patch"` | the newest record is a valid yes to this `game_hash`, the last release had the same `game_hash`, and only the last part of the Godot version is higher than in the last release and otherwise the same as in the yes (`4.8` counts as `4.8.0`; only `-stable`) |
| `hold` | a withdrawn release stands in the way (below), and everything else: no record, a no as the newest record, an incomplete yes, a damaged file, a larger Godot update, a first release without its own yes |

- `godot` is `GODOT_VERSION` in `.github/workflows/ci.yml`.
- `game_hash` is a SHA-256 over names and contents of everything the game is made of. Not part of it: `.git*`, `.github/`, `.factory/`,
  `.godot/`, `.acceptance-tmp/`, `.unit-tmp/`, `tests/`, `src/tools/` (benchmark and picture command), `tools/` **except `tools/import/`** (it changes the imported models), `release/`, `build/`,
  `export/`, `save/`, `logs/`, `*.uid`, `*.log`, `i18n/texts.et.translation` (made from `texts.csv` by every import), `*.md` in the project folder, `LICENSE`, `LITSENTSID.txt`, `renovate.json`, `seaded.json`. Anything else,
  also a new folder, belongs to the game. It must be the same on Windows and Linux.
- **What is left out of the hash is left out of the exe:** a file there that Godot would export must be covered by `exclude_filter` in
  `export_presets.cfg`. Otherwise something could reach the exe that the user never said yes to.
- **Withdrawn releases (NFR-015).** `withdrawn.json` is a list of the `release.json` contents of all releases that were taken back (on GitHub: marked
  as pre-release): `[{version, godot, game_hash}, …]`, empty when there are none. A list that is missing, damaged or incomplete ends the script with an
  error. A withdrawn release of the present `game_hash` holds back **every** release of that game, also the next small Godot update, whatever the
  reason for taking it back was, until the newest record is a valid yes that is newer than the withdrawal. No clock is needed for that: the
  yes is to a higher Godot version than the withdrawn one, or to the same one with the withdrawn versions in
  `despite_withdrawn: ["0.1.8"]`. The `reason` names the withdrawn version. Another `game_hash` is not held back, and `none` stays `none`.
- `release/approvals.json` is `{"records": [...]}`, oldest first: `{decision: "yes"|"no", by: "human", decision_id, date, godot, game_hash,
  pictures: {"pilt-01.png": <sha256>, … "pilt-16.png", "video.avi"}, bench: {pony_course, jump, meadow_course, start_screen_seconds}}` with the
  numbers of level "madal". A yes without the human, a decision ID, all 17 hashes or all numbers within NFR-008 (at least 30, at
  most 15 s) does not count. **Only a real answer of the user may be recorded there.**

`node tools/release/followup.mjs --version <release> --from <Godot> --to <Godot> --released <ISO time>` prints `{title, body}` in Estonian: the
release, both Godot versions, the deadline 7 days after the release as `YYYY-MM-DD`, the picture and benchmark commands, and a
pointer to `RUNBOOK.md`.

Workflow: a job of its own runs `plan.mjs` with `--last-release` and `--withdrawn` (it fetches `release.json` of every pre-release; if one cannot
be fetched the job fails) and has the output `action` (and `kind`). The only job with
`gh release create` needs it together with `test` and `scan` and runs only when `needs.<job>.outputs.action == 'release'` on `main`. It
uploads `release.json` (`{version, godot, game_hash}`) with each release; that file is the next `--last-release`, taken from the
release that is "Latest" now. After publishing it opens the issue (`gh issue create`, text from `followup.mjs`) if the kind is
`engine_patch`; that may be a step of the same job or a job of its own that needs it. It needs `issues: write`. If the last release cannot be looked up the job must fail, not go on as if there were
none. The time limits along the longest chain still add up to at most 25 minutes.

## Benchmark and picture commands (NFR-008, NFR-015)

Both work from the project folder, need no player, read and write no saves or settings, and end by themselves with exit
code 0. They must also run with `--headless` (the suite runs them so, short, beside the other tests).

`godot --path . res://src/tools/bench.tscn -- --out=<file.json> [--seconds=<per view, default 10>]`
writes `{cpu, gpu, start_screen_seconds, resolution: [1920, 1080], vsync: false, views: [{view, quality, seconds, avg_fps,
worst1_ms, jumps, gaits}]}`: 15 entries, `view` one of `farm`, `horse_close`, `pony_course`, `jump`, `meadow_course` for each
`quality` `low`, `medium`, `high`. `worst1_ms` is the time of the slowest 1 % of frames. `jumps` (view `jump`) counts
take-offs; the first one comes at once and the horse never pauses. `gaits` (view `pony_course`) lists the gaits ridden;
all three also with `--seconds=1`.

`godot --path . res://src/tools/pictures.tscn -- --out=<folder> [--plan]`
writes `plan.json` and, without `--plan`, `pilt-01.png` … `pilt-16.png` (1920 × 1080) and `video.avi` (Godot's movie writer
may need a second process; start it from the same command). `plan.json`: `{resolution: [1920, 1080], pictures: [{file, subject,
quality, sample, camera: {position: [x, y, z], target: [x, y, z]}}], video: {file, seconds, views: ["side", "saddle"], parts}}`.
Subjects in order: `farm`, `stall_panel`, `horse_close`, `coats`, `paddock_gate`, `brushing`, `lying_horse`, `rider_side`,
`pony_course_saddle`, `jump_side`, `rail_falls`, `meadow_course_turn`, `quality_compare`, `new_player` (every choice made),
`gate_task` (a picture task for ages 5-6), `settings`. `quality` is `medium`, for `quality_compare`
`low+medium+high`. `sample` is the approved picture to show beside it (`talu`, `portree`, `karvad`, `sadul`, `hype`, for `gate_task` `liides`) or `""`.
Names in the pictures are made up.
Video `parts`: `walk`, `trot`, `canter`, `clean_jump`, `rail_falls`.

## The display run (before release, on the reference PC)

Headless Godot draws nothing. These need a real screen and graphics card:

1. `godot --path . --disable-vsync -s res://tests/acceptance/game/runner.gd -- "--filter=FR-032 / AC-1"` repeats the scenery
   check with a real renderer, where it also compares the listed copies of trees and grass with the drawn ones.
2. The benchmark command, then `MUSTANGIMAA_BENCH=<file.json> node --test tests/acceptance/static/graphics.test.mjs`.
3. The picture command, then `MUSTANGIMAA_LOOK=<folder> node --test tests/acceptance/static/graphics.test.mjs`.
4. The user looks at the pictures and the video (NFR-015) and, when a sound file has changed since the last yes, listens in the game to the sounds and music of
   stable, farm, arena and meadow.
5. The answer is recorded in `release/approvals.json`. After a small engine update steps 2 to 5 follow within 7 days of the release.
6. When the graphics choices or the engine changed: `godot --path . --disable-vsync -s res://tests/acceptance/game/runner.gd -- "--filter=FR-039 / AC-3 and"` measures the size of the 3D picture by its own pixels, and
   `"--filter=FR-039 / AC-5: choosing"` looks at the real window (it changes the window and full screen while it runs).
7. The clicks in the finished exe, see "The mouse".
