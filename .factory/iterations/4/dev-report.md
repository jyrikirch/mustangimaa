# Dev report: iteration 4 (the extra round the human chose after the iteration-3 ESCALATE, decision 9912FDD1)

## Summary of changes
- **Walking character on the farm (UX-17, FR-004 AC-1/AC-2/AC-3).**
  - `src/game/world.gd` now builds a visible walking character (`Player`: legs, body, arms, head, eyes showing the
    direction it faces) and moves it at 5 m/s with `walk(core, dir, delta)`.
  - Colliders: every building, fence run, the water trough and every tree trunk adds its ground footprint to
    `_solids` when it is built (`_solid()`), so the colliders are exactly what is drawn. A step moves one axis at a
    time and is undone on that axis if it would enter a footprint grown by the character's radius (0.35 m), so the
    character slides along walls and fences. Steps are at most 0.05 s (0.25 m), thinner than any collider, so it
    cannot tunnel. `BOUNDS` keeps it on the ground plane, so it cannot fall out of the world.
  - The paddock and the arena fences now have a gate opening on their south side (with brown gate posts), and the
    arena fence was moved from x 7..73 to x 9..73, so it no longer overlaps the paddock fence. The pony track
    (x 10..68) is still inside it.
  - Places on the farm are ground rectangles (`ZONES`). When the character walks into one, the world calls the new
    `core.arrive_on_foot(place)`, which sets the location; the horse stays where it is (only leading moves it). The
    math gate is not bypassed: mounting still needs the horse at the place, and the horse reaches the arena or
    meadow only through the gate.
  - Camera: on foot, the third-person camera follows the character from behind and above (looking north, so "up"
    walks away from the camera). Mounted, it follows the horse as before.
  - "Kuhu lähme?" and leading (FR-004 AC-2): during a trip the character walks along fixed waypoint routes, through
    the gates and a yard hub, timed by the core's 3 s trip. When leading, the horse walks 2.5 m behind it. The
    selected horse is now drawn at its own place (`core.horse_location()`), not at the player's.
  - `src/core/core.gd` gained three small methods: `arrive_on_foot(place)`, `travel_state()` (`{to, horse,
    progress}`) and `horse_location()`. Nothing that exists changed behaviour.
  - `src/game/main.gd` `_farm_walk()` polls `Input.get_vector(move_*)` on the farm when the UI allows walking.
- **Farm walking mode and menu mode (needed for UX-17 together with NFR-003).** Arrows, the gamepad stick and the
  d-pad are both `ui_*` and `move_*`, so they cannot walk while a menu button has the focus. The farm therefore
  starts with no menu focus (walking).
  - Tab or gamepad Y (new input action `menu` in `project.godot`) moves the focus into the menu, where the arrows
    move between buttons and Enter or Space presses them.
  - WASD, gamepad B or Y again go back to walking.
  - A mouse click on the farm leaves no focus behind.
  - A player who is already in the menu stays in it when the panel is rebuilt.
  - No new text key was added, so no new voice line is needed. `JUHEND.md` has a new "Juhtimine" section that
    describes the controls.
- **Jump never opens the pause menu (UX-18, FR-014, FR-013).**
  - On the ride screen the "Paus" button is `FOCUS_NONE`. During a course no control holds the focus, so Space and
    gamepad A reach `main._unhandled_input` as `jump` only.
  - Esc and the gamepad menu button still pause, and the mouse can still click "Paus".
  - `ui._rebuild()` now releases the focus before it builds, because the old buttons are only freed at the end of
    the frame and could otherwise keep it. `_focus_first()` skips controls that are `FOCUS_NONE`.
- **Same root cause found by the new test: brushing (FR-007).** While brushing, the panel focused the gear button,
  so the first Space (the brush key) opened the parent gate. The brushing view now has no focus. The new test was
  red with `Space brushed and opened no menu (screen parent_gate)`.
- **Result focus (UX-19).** After a ride, "Uuesti" gets the focus after 0.8 s (`RESULT_FOCUS_DELAY`), never "Paus".
  A jump pressed as the ride ends therefore neither pauses nor restarts the course.
- **Unit runner.** `tests/unit/runner.gd` now runs the tests on the first frame instead of in `_initialize`. The
  root viewport is not inside the tree before then, and the scene tests need it for focus and input. `RUNBOOK.md`
  says so.

## Rework items addressed (iteration > 1)
| Rework # | Finding ID | What changed | Evidence |
|---|---|---|---|
| 1 | UX-18 (high), UX-19 (low, same root) | <ul><li>**Ride:** "Paus" is not focusable on the ride screen, so Space and gamepad A only jump. Esc and the gamepad menu button still pause.</li><li>**Result:** the first focus goes to "Uuesti" after 0.8 s.</li><li>**Rebuild:** focus is released on every rebuild.</li><li>**Brushing:** the same root cause on the brushing view is fixed too.</li><li>**Code:** `src/game/ui.gd` (`_ride`, `_result`, `_rebuild`, `_focus_first`, `_live`) and `src/game/main.gd` (`_handled`).</li></ul> | <ul><li>**New `tests/unit/test_input_focus.gd`.** It sends real `InputEventKey` and `InputEventJoypadButton` events through the viewport, GUI first, then to main's routing.</li><li>`test_jumping_on_the_ride_never_opens_the_pause_menu`: 18 Space and 18 gamepad A taps during a course leave `core.screen()` at `ride`, then Esc and the Start button still pause. It was red before the fix (`the Pause button has no focus on the ride (focus: pause.title…)`).</li><li>`test_after_a_ride_the_focus_goes_to_a_result_action`: a late Space changes nothing, then the focus is `result.again`. It was red (`focus: pause.continue`).</li><li>`test_space_while_brushing_does_not_open_a_menu` was red (`screen parent_gate`).</li><li>All are green now.</li><li>The UX review should repeat the 18-tap ride.</li></ul> |
| 2 | UX-17 (high) | <ul><li>**Character:** a walkable character moves with arrows, WASD, the gamepad stick and the d-pad, and a third-person camera follows it.</li><li>**Colliders:** the stable, the trough, every fence run and every tree trunk block it, and the world edge stops it.</li><li>**Gates:** the paddock and arena fences have gates.</li><li>**Places:** walking into a place sets the core location.</li><li>**"Kuhu lähme?":** the character walks a route through the gates, and when leading, the horse follows.</li><li>**Menu:** Tab or gamepad Y switches between walking and the menu.</li><li>**Code:** `src/game/world.gd`, `src/game/main.gd`, `src/game/ui.gd`, `src/core/core.gd` (3 small methods) and `project.godot` (`menu` action).</li></ul> | <ul><li>**New `tests/unit/test_farm_walk.gd`.** It builds the real `World` scene in the tree.</li><li>Holding each movement action through `main._farm_walk()` walks the character more than 1 m the right way. It stops when nothing is held. The camera ends up behind and above the character and looks at it.</li><li>Walking for 4 s at every collider from all 4 sides never passes it and never ends inside it. The test asserts at least 2 tried sides per collider.</li><li>Walking 120 s in 6 directions stays inside `BOUNDS`.</li><li>Walking north through the paddock gate sets `location()` to `paddock` and leaves the horse in the stall.</li><li>Every route between the 4 places, sampled every 0.2 m, touches no collider. `travel_to` of paddock, meadow and stall moves the character during the trip and ends inside the target zone.</li><li>The character is hidden while mounted and shown in the arena after dismounting.</li><li>**`test_the_farm_starts_in_walk_mode_and_the_menu_is_one_press_away`:** covers the menu keys Y, Tab, W and B, and checks that arriving at a place leaves no focus.</li><li>**Red:** before the change the file did not parse (no `BOUNDS`/`SPOT`/`walk`), and the walk-mode test failed `the UI says when the movement keys walk`.</li><li>**Windowed check:** I ran the scene in a window with a scratch script (not committed). The screenshot shows the character stopped at the paddock's south fence next to the open gate, with the camera behind it.</li><li>The UX review should still record the collision walk along every fence and building.</li></ul> |

## Test results (paste summary lines)
- Lock: `sha256sum -c tests/acceptance/.lock`: 0 lines not OK.
- Lint/typecheck: `godot --headless --path . -s res://tools/ci/check_scripts.gd` printed
  `checked 28 scripts, 0 with errors`.
- Unit: `godot --headless --path . -s res://tests/unit/runner.gd` printed
  `==== Unit tests: 46 tests, 0 failed checks ====` (36 before, plus 10 new).
- Acceptance (game): `bash tools/ci/run-godot-acceptance.sh …` printed
  `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====` and `114 test cases, 0 failed`.
- Acceptance (static): `node --test tests/acceptance/static/` printed `tests 27 · pass 26 · fail 0 · skipped 1`. The
  skipped test is NFR-007 (exe size), which runs in the release job only.
- Voice guard: `python tools/voice/make_voice.py --check` printed
  `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`.
- npm audit: `npm error code ENOLOCK`. The project has no npm manifest or dependencies, so the audit does not apply.
- Security scan: `node .github/security-scan/scan.mjs . --out <scratchpad>` printed
  `SCAN COMPLETE: findings=1 blocking=1`. The one finding is the known, triaged false positive `SCAN-133d25ca`
  (`.github/security-scan/scan.mjs:46`). No new finding and no new suppression.
- JUnit results were written to `results/acceptance-api.xml` (node:test junit reporter) and `results/acceptance-ui.xml`
  (from the Godot runner log via `tools/ci/godot-log-to-junit.mjs`). A Godot project has no Playwright. They contain
  no secrets.

## Dependencies added or removed (link to ADRs)
None. The collision is about 60 lines of GDScript in `world.gd`, and no engine add-on is used. Decisions recorded:
- E70BD02F: rectangle colliders instead of physics bodies.
- 61756DE9: walking and menu mode on the farm.
- 25C2C4AE: Pause not focusable, no focus while brushing, delayed result focus.
- BEB2F419: waypoint routes for "Kuhu lähme?".

## Known limitations
- **Trip timing.** A "Kuhu lähme?" trip still takes the core's fixed 3 s, so the walk to the meadow (about 90 m) is
  quick, closer to a run. The locked FR-004 AC-2 test allows up to 60 s, so the timing could become distance-based
  later.
- **Location between places.** The location is the last place the character walked into. In the open yard between
  places, the panel keeps showing that place's actions, for example the stall's care buttons.
- **No menu hint.** There is no on-screen hint for "Tab / Y: menu", because a new text would need a new voice line
  (TartuNLP generation by the human). Keyboard and gamepad users learn it from `JUHEND.md`. When nothing has the
  focus, no focus ring is shown on the farm.
- **Things the character walks through.** Course obstacles, the finish posts and the horses are not colliders.
  FR-004 AC-3 names buildings, fences and other obstacles, and the jumps are meant to be crossed.
- **Not yet checked by a person.** Real keyboard and gamepad feel, real mouse clicks on the farm and the visual
  walk along every fence are left to the UX review playtest.
