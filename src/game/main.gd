extends Node
## Entry scene: runs the logic facade in real time, shows it with the 3D world and the UI, plays voice, music
## and sounds, and turns keyboard, mouse and gamepad input into facade calls.

const Core = preload("res://src/core/core.gd")
const Texts = preload("res://src/core/texts.gd")
const World = preload("res://src/game/world.gd")
const Ui = preload("res://src/game/ui.gd")
const PlaceSounds = preload("res://src/game/place_sounds.gd")
const VOICE := "res://assets/voice/%s.%s"
const VOICE_EXTS := ["ogg", "wav", "mp3"]   # tools/voice/make_voice.py writes .ogg (or .wav when VLC is missing)
const RIDE_KEYS := {"move_up": "up", "move_down": "down", "move_left": "left", "move_right": "right", "jump": "jump"}
const STICK_PUSHED := 0.3      # of the way from the dead zone to the edge; let go only inside the dead zone

const NEW_WAY := deg_to_rad(20.0)      # a stick turned further than this from where the way was taken asks for a new one; keys always do

## Screens over a stopped game: the 3D world stands still behind them.
const STOPPED := ["pause", "parent_gate", "settings", "confirm_delete", "reminder"]

## Merged over the production config of the core when set before the scene enters the tree (tests, src/tools).
var core_config := {}
var own_window := true      # false when src/tools sets the size of the window
var core
var world: Node3D
var ui: CanvasLayer
var _voice: AudioStreamPlayer
var _horse: AudioStreamPlayer
var _sounds: PlaceSounds
var _spoken := ""
var _stick := {}               # actions the gamepad stick is pushed to on a ride
var _held := Vector2.ZERO      # keys or stick on the screen when the way was taken, or ZERO
var _way := Vector2.ZERO       # the way in the world they mean
var _stroke_motion := 0.0
var _applied := {}


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	var exe_dir := OS.get_executable_path().get_base_dir()
	if not OS.has_feature("template"):
		exe_dir = ProjectSettings.globalize_path("res://")   # running from source: keep saves in the project
	var config := {"exe_dir": exe_dir, "voice_length": _voice_length}
	config.merge(core_config, true)
	core = Core.new(config)
	core.start()
	if Texts.all().is_empty():
		_stop_without_texts()
		return
	world = World.new()
	add_child(world)
	ui = Ui.new()
	add_child(ui)
	ui.setup(core)
	_voice = _player("Voice")
	_horse = _player("SFX")
	_sounds = PlaceSounds.new()
	add_child(_sounds)


## Without the text file every button would show its key and no voice would be heard. That is a broken exe: the game says so and
## ends. This message cannot come from the text file.
func _stop_without_texts() -> void:
	set_process(false)
	set_process_unhandled_input(false)
	core.write_log("the texts of the game are missing; the game stops")
	if DisplayServer.get_name() != "headless":      # nobody could close the message there
		OS.alert("Mustangimaa fail on vigane: mängu tekstid puuduvad. Palun laadi mäng uuesti alla.", "Mustangimaa")
	get_tree().quit(1)


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _process(delta: float) -> void:
	core.advance(delta)
	if core.screen() == "quit":
		get_tree().quit()
		return
	for e in core.drain_events():
		_on_event(e)
	if core.screen() != "ride":
		_stick.clear()
	_farm_walk(delta)
	var stopped := STOPPED.has(core.screen())
	world.show_state(core, 0.0 if stopped else delta, delta)
	ui.refresh(delta)
	_play_voice()
	_sounds.update(core.rider_state()["mounted"], world.boxed_horse_distance(), {} if stopped else world.hooves(), delta)
	_apply_machine_settings()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		core.request_quit()
		get_tree().quit()


## NFR-006: the engine creates empty folders under %APPDATA%\Godot at start-up (no files: the shader cache and file
## logging are off in project.godot). Remove them again on exit; removal only succeeds for empty folders, so
## nothing with content (e.g. a developer's editor settings) is ever touched.
func _exit_tree() -> void:
	var dir := OS.get_user_data_dir()
	for d in [dir.path_join("shader_cache"), dir, dir.get_base_dir(), dir.get_base_dir().get_base_dir()]:
		if DirAccess.dir_exists_absolute(d):
			DirAccess.remove_absolute(d)


func _on_event(e: Dictionary) -> void:
	world.on_event(e)
	match e.get("type", ""):
		"say", "refusal", "course_unlocked":
			if not e.get("on_screen", false):
				ui.toast(e["key"])
			if e["type"] == "refusal":      # FR-020 AC-3: a horse that refuses is nervous
				_horse_sound("neigh")
		"praise":
			ui.praise(e["key"])
		"horse_reaction":
			_horse_sound("neigh" if e["kind"] == "happy" else "snort")
		"horse_signal":      # heard, and seen on the horse and on the blinking picture of the bar (FR-006 AC-5)
			_horse_sound("snort")
		"reminder":
			ui.toast_text(e["text"])


func _horse_sound(name: String) -> void:
	_horse.stream = load(PlaceSounds.AUDIO % name)
	_horse.play()


func _play_voice() -> void:
	var now: Array = core.speaking()
	var key: String = now[0] if not now.is_empty() else ""
	if key == _spoken:
		return
	_spoken = key
	var stream := _voice_stream(key)
	if stream == null:
		_voice.stop()
		return
	_voice.stream = stream
	_voice.play()


func _voice_stream(key: String) -> AudioStream:
	if key == "":
		return null
	for ext in VOICE_EXTS:
		var path := VOICE % [key, ext]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


## Seconds of a key's voice file, so the core holds the voice channel until the line is finished.
func _voice_length(key: String) -> float:
	var stream := _voice_stream(key)
	return 0.0 if stream == null else stream.get_length()


func _apply_machine_settings() -> void:
	var s: Dictionary = core.settings()
	var want := {"fullscreen": s["fullscreen"], "graphics_quality": s["graphics_quality"]}
	if want == _applied:
		return
	if want["graphics_quality"] != _applied.get("graphics_quality", ""):
		world.set_quality(want["graphics_quality"])
	if want["fullscreen"] != _applied.get("fullscreen") and DisplayServer.get_name() != "headless" and own_window:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if want["fullscreen"]
			else DisplayServer.WINDOW_MODE_WINDOWED)
	_applied = want


## FR-004 AC-1, AC-5, AC-6: on the farm the movement actions (arrows, WASD, gamepad stick and pad) walk the character, unless the
## player is using the menu (a menu control has the focus). They go by what is seen on the screen when they are pressed, and that
## way in the world stays until other keys are held or the stick is turned: the view turns meanwhile.
## With the same keys held through a pause or the menu the character walks on where it was going. Whatever puts the view or
## the character elsewhere (a trip, the gate, care, riding, another player) asks for a new way.
func _farm_walk(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var on_farm: bool = core.screen() == "farm" and core.travel_state().is_empty() and core.care_action() == ""
	var walks: bool = on_farm and ui.walk_allowed()
	if dir.is_zero_approx() or not (on_farm or STOPPED.has(core.screen())):
		_held = Vector2.ZERO
	elif _held == Vector2.ZERO or absf(_held.angle_to(dir)) > NEW_WAY:
		_held = dir if walks else Vector2.ZERO
		_way = world.from_screen(dir).normalized()
	if walks and _held != Vector2.ZERO:
		world.walk(core, _way * dir.length(), delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and core.screen() in ["settings", "confirm_delete"]:      # UX-42: Esc and gamepad B
		if core.screen() == "settings":
			core.close_settings()
		else:
			core.cancel_delete()      # the safe answer
		_handled()
		return
	if event.is_action_pressed("pause"):
		if not core.pause() and core.screen() == "pause":
			core.pause_select("continue")
		_handled()
		return
	if core.screen() == "ride":
		for action in RIDE_KEYS:
			if event is InputEventJoypadMotion:
				_push_stick(event, action)
			elif event.is_action_pressed(action):
				core.ride_input(RIDE_KEYS[action], true)
			elif event.is_action_released(action):
				core.ride_input(RIDE_KEYS[action], false)
		return
	if ui.care_active():
		_care_input(event)
		return
	if core.screen() == "farm":
		_farm_menu_input(event)


## FR-013 AC-2: a stick sends many events on its way out and back; one push is one press.
func _push_stick(event: InputEventJoypadMotion, action: String) -> void:
	if not event.is_action(action):
		return
	var was: bool = _stick.get(action, false)
	var pushed := event.get_action_strength(action) > (0.0 if was else STICK_PUSHED)
	if pushed != was:
		_stick[action] = pushed
		core.ride_input(RIDE_KEYS[action], pushed)


## The farm has two modes: walking (no menu focus) and the menu. Tab or gamepad Y ("menu") switches between them;
## gamepad B and a movement key the menu did not use (WASD, or an arrow at the menu's edge) go back to walking.
func _farm_menu_input(event: InputEvent) -> void:
	var leave := event.is_action_pressed("ui_cancel")
	for action in RIDE_KEYS:
		if action != "jump" and event.is_action_pressed(action):
			leave = true
	if event.is_action_pressed("menu"):
		if ui.menu_focused():
			ui.leave_menu()
		else:
			ui.enter_menu()
		_handled()
	elif leave and ui.menu_focused():
		ui.leave_menu()
		_handled()


func _handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


## FR-007: brushing is moving the mouse over the horse (the middle of the screen) or pressing jump/space.
func _care_input(event: InputEvent) -> void:
	var stroke := false
	var over := true
	if event is InputEventMouseMotion:
		_stroke_motion += event.relative.length()
		if _stroke_motion >= 140.0:
			_stroke_motion = 0.0
			stroke = true
			var vp := get_viewport().get_visible_rect().size
			over = absf(event.position.x - vp.x * 0.6) < vp.x * 0.3
	elif event.is_action_pressed("jump"):
		stroke = true
	if stroke:
		ui.care_progress(core.care_stroke(over))
