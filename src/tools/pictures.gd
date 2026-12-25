extends Node
## NFR-015: makes the 16 pictures and the video the user judges the look by, always the same way.
## godot --path . res://src/tools/pictures.tscn -- --out=<folder> [--plan] [--only=<number>] [--no-video]
## --plan writes only plan.json and needs no screen. The video is made by a second process with Godot's movie writer.

const Stage = preload("res://src/tools/stage.gd")
const FPS := 30

## subject, quality, approved sample beside it, camera position, camera target, angle of view.
const PICTURES := [
	["farm", "medium", "talu", Vector3(-0.6, 2.05, 5.7), Vector3(0.2, 1.9, -6.0), 58.0],
	["stall_panel", "medium", "", Vector3(-18.0, 1.95, 9.8), Vector3(-18.0, 1.25, 2.8), 60.0],
	["horse_close", "medium", "portree", Vector3(-2.35, 1.65, 2.75), Vector3(0.05, 1.2, 0.15), 46.0],
	["coats", "medium", "karvad", Vector3(0.0, 2.5, 6.9), Vector3(0.0, 1.1, -2.5), 55.0],
	["paddock_gate", "medium", "", Vector3(3.9, 2.0, 8.6), Vector3(-0.7, 1.0, 3.4), 52.0],
	["brushing", "medium", "", Vector3(-16.6, 1.9, 10.4), Vector3(-18.6, 0.95, 5.2), 60.0],
	["lying_horse", "medium", "", Vector3(-18.1, 1.95, 3.6), Vector3(-16.8, 0.5, -0.2), 50.0],
	["rider_side", "medium", "", Vector3(21.8, 1.75, 7.4), Vector3(21.7, 1.35, 4.0), 45.0],
	["pony_course_saddle", "medium", "sadul", Vector3(17.8, 2.85, 4.0), Vector3(26.5, 1.15, 4.0), 60.0],
	["jump_side", "medium", "hype", Vector3(42.1, 1.5, 9.6), Vector3(39.6, 1.35, 4.0), 50.0],
	["rail_falls", "medium", "", Vector3(43.1, 1.6, 9.2), Vector3(40.1, 0.95, 4.0), 50.0],
	["meadow_course_turn", "medium", "", Vector3(4.2, 2.85, -102.0), Vector3(12.9, 1.15, -101.6), 60.0],
	["quality_compare", "low+medium+high", "", Vector3(17.8, 2.85, 4.0), Vector3(26.5, 1.15, 4.0), 60.0],
	["new_player", "medium", "", Vector3(-0.6, 2.05, 5.7), Vector3(0.2, 1.9, -6.0), 58.0],
	["gate_task", "medium", "liides", Vector3(-3.4, 1.7, 3.2), Vector3(0.6, 1.3, -1.4), 55.0],
	["settings", "medium", "", Vector3(-18.0, 1.95, 9.8), Vector3(-18.0, 1.25, 2.8), 60.0]]
## The pictures on which the menus are seen; the others show only the world.
const WITH_MENUS := ["stall_panel", "brushing", "new_player", "gate_task", "settings"]
## The screen of the game a picture is taken on, when it is not the farm.
const SCREEN := {"rider_side": "ride", "pony_course_saddle": "ride", "jump_side": "ride", "rail_falls": "ride", "meadow_course_turn": "ride",
	"quality_compare": "ride", "new_player": "profile_create", "gate_task": "gate", "settings": "settings"}

## The video: what is shown, from where, and from which metre of the pony course to which.
const FILM := [["walk", "side", 1.0, 7.0], ["walk", "saddle", 7.0, 10.0], ["trot", "side", 0.5, 10.0],
	["trot", "saddle", 0.5, 9.5], ["canter", "side", 0.5, 8.5], ["clean_jump", "side", 8.5, 20.0],
	["clean_jump", "saddle", 14.0, 34.0], ["rail_falls", "side", 30.0, 43.0], ["rail_falls", "saddle", 40.0, 52.0],
	["clean_jump", "far", 2.0, 30.0]]
const PARTS := ["walk", "trot", "canter", "clean_jump", "rail_falls"]
const FILM_SECONDS := 26.4

var _stage: Stage
var _out := ""
var _film := []
var _scene := []
var _frames := 0
var _ended := false


func _ready() -> void:
	_out = Stage.option("out", ".")
	if Stage.option("film") != "":
		_start_film()
		return
	set_process(false)
	DirAccess.make_dir_recursive_absolute(_out)
	var f := FileAccess.open(_out.path_join("plan.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(_plan(), "  "))
	f.close()
	if Stage.option("plan") != "" or DisplayServer.get_name() == "headless":
		get_tree().quit()
		return
	var errors := ScriptErrors.new()
	errors.found = func(): _end("a script error, see above")
	OS.add_logger(errors)
	var fault: String = await _take_pictures()
	if fault == "" and Stage.option("no-video") == "" and Stage.option("only") == "" and _make_video() != OK:
		fault = "the video could not be made"
	_end.call_deferred(fault)      # after an error of the last picture


## Ends the command, with exit code 1 when something went wrong (CODE-39). The first call counts.
func _end(fault: String) -> void:
	if _ended:
		return
	_ended = true
	_stage.close()
	if fault != "":
		push_error("The picture command failed: " + fault)
	get_tree().quit(0 if fault == "" else 1)


func _plan() -> Dictionary:
	var list := []
	for i in PICTURES.size():
		var p: Array = PICTURES[i]
		list.append({"file": "pilt-%02d.png" % (i + 1), "subject": p[0], "quality": p[1], "sample": p[2],
			"camera": {"position": _xyz(p[3]), "target": _xyz(p[4])}})
	return {"resolution": [Stage.SIZE.x, Stage.SIZE.y], "pictures": list, "video": {"file": "video.avi",
		"seconds": FILM_SECONDS, "views": ["side", "saddle"], "parts": PARTS}}


func _xyz(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]


# ---------------------------------------------------------------- pictures

## Returns what went wrong, "" when every picture asked for was made. It stops at the first fault.
func _take_pictures() -> String:
	_stage = Stage.new(self)
	if _stage.world == null or _stage.world.scenery("building").is_empty():
		return "the world is only half built"
	_stage.player("7-9")
	_stage.quality("medium")
	var wanted := Stage.option("only").split(",", false)
	for w in wanted:
		if not range(1, PICTURES.size() + 1).map(func(n): return str(n)).has(w):
			return "there is no picture \"%s\"" % w
	for i in PICTURES.size():
		if not wanted.is_empty() and not wanted.has(str(i + 1)):
			continue
		var p: Array = PICTURES[i]
		_stage.menus(p[0] in WITH_MENUS)
		await call("_set_" + p[0])
		var fault := set_up_fault(p[0], _stage.core)
		if fault != "":
			return "picture %d, %s: %s" % [i + 1, p[0], fault]
		_stage.look(p[3], p[4], p[5])
		var img: Image
		if p[0] == "quality_compare":
			img = await _three_levels()
		else:
			img = await _shot()
		if img.save_png(_out.path_join("pilt-%02d.png" % (i + 1))) != OK:
			return "picture %d cannot be written to %s" % [i + 1, _out]
		print("pilt-%02d %s" % [i + 1, p[0]])
	return ""


## Whether the game is where a picture needs it; "" when it is.
static func set_up_fault(subject: String, core) -> String:
	var wanted: String = SCREEN.get(subject, "farm")
	if core.screen() != wanted:
		return "the game shows the screen \"%s\" and not \"%s\"" % [core.screen(), wanted]
	if subject == "gate_task" and not _few_apples(core.current_task()):
		return "no task with four or five apples was found"
	return ""


static func _few_apples(t: Dictionary) -> bool:
	return t["item"] == "apple" and t["kind"] == "count" and t["answer"] in [4, 5]


## Tells of script errors: one ends a set-up half-way, and then a wrong picture is taken or the command waits for ever.
class ScriptErrors extends Logger:
	var found: Callable

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			found.call_deferred()


func _shot() -> Image:
	for i in 4:
		await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


## The same view on the three levels, a third of the picture each, cut from the middle.
func _three_levels() -> Image:
	var out := Image.create(Stage.SIZE.x, Stage.SIZE.y, false, Image.FORMAT_RGB8)
	var third := Stage.SIZE.x / 3
	for i in 3:
		_stage.quality(["low", "medium", "high"][i])
		var img := await _shot()
		img.convert(Image.FORMAT_RGB8)
		out.blit_rect(img, Rect2i(third, 0, third - 4, Stage.SIZE.y), Vector2i(i * third, 0))
	_stage.quality("medium")
	return out


func _set_farm() -> void:
	_stage.go("paddock")
	_stage.run(2.0)


func _set_stall_panel() -> void:
	_stage.go("stall")
	_stage.run(2.0)
	await _menu_ready()


## A menu needs a few frames for its layout.
func _menu_ready() -> void:
	for i in 6:
		_stage.step(0.05)
		await get_tree().process_frame


func _set_horse_close() -> void:
	_stage.go("paddock")
	_stage.world.debug_place_player(Vector2(5.5, -3.5))
	_stage.run(2.0)


func _set_coats() -> void:
	var made := []
	var x := -6.3
	for coat in _stage.world.Catalog.COATS:
		var h = _stage.world.Horse.new()
		h.setup("horse")
		_stage.world.add_child(h)
		h.set_coat(coat)
		h.position = Vector3(x, 0, -2.5)
		h.yaw = -52.0
		h.update(0.3 * made.size() + 0.05)
		made.append(h)
		x += 2.35
	_stage.horse().visible = false
	_stage.world.player().visible = false
	_after = func():
		for h in made:
			h.free()


var _after := Callable()


func _clean() -> void:
	if _after.is_valid():
		_after.call()
	_after = Callable()


func _set_paddock_gate() -> void:
	_clean()
	_stage.go("paddock")
	_stage.world.debug_place_player(_stage.Map.SPOT["paddock"])
	_stage.core.lead_horse_to("stall")
	_stage.run(0.80, 0.02)       # on the way out, just inside the gate


func _set_brushing() -> void:
	_stage.go("stall")
	_stage.core.begin_care("brush")
	_stage.core.skip_explanation()
	for i in 20:
		_stage.step(0.05)
		await get_tree().process_frame


func _set_lying_horse() -> void:
	for i in 40:
		if _stage.core.care_stroke(true) >= 1.0:
			break
	_stage.run(5.0)
	for i in 4:
		_stage.core.feed("carrot")
	_stage.world.debug_place_player(Vector2(-20.6, 4.2))
	_stage.run(5.0)


func _set_rider_side() -> void:
	_stage.run(190.0, 0.5)       # well again
	_stage.ride("pony")
	_stage.ride_to("pony", 6.2, "walk")


## At the start of the pony course: mounted already after the picture before, or not yet when this one is asked for alone.
func _at_start() -> void:
	if _stage.core.screen() == "ride":
		_stage.start("pony")
	else:
		_stage.ride("pony")


func _set_pony_course_saddle() -> void:
	_at_start()
	_stage.ride_to("pony", 8.0, "canter")


func _set_jump_side() -> void:
	_at_start()
	_stage.ride_to("pony", 23.8, "canter")


func _set_rail_falls() -> void:
	_at_start()
	_stage.ride_to("pony", 14.0, "canter")
	_stage.ride_to("pony", 25.6, "canter", 0.6)


func _set_meadow_course_turn() -> void:
	_stage.finish(0.05)
	_stage.core.dismount()
	_stage.ride("meadow")
	_stage.ride_to("meadow", 50.0, "canter")


func _set_quality_compare() -> void:
	_stage.finish(0.05)
	_stage.core.dismount()
	_stage.ride("pony")
	_stage.ride_to("pony", 8.0, "canter")


## The menus (FR-036): the form with every choice made, a task in pictures and the parent's settings. All names are made up.
func _set_new_player() -> void:
	_stage.finish(0.05)
	_stage.core.dismount()
	_stage.core.skip_explanation()
	_to_start()
	_stage.core.begin_new_profile()
	_stage.step(0.05)
	_stage.ui._form = {"for": "create", "name": "Liisa", "gender": "girl", "face": "face3", "age": "5-6", "case": "lower", "read": true}
	_stage.ui._rebuild(true)
	await _menu_ready()


func _set_gate_task() -> void:
	if _stage.core.screen() != "profile_create":      # asked for alone: the way through the form gives the same picture
		await _set_new_player()
	_stage.core.cancel_new_profile()
	_stage.step(0.05)
	_stage.player("5-6", "face3", {"horse": "bay", "pony": "dun"}, "Liisa")
	_stage.go("paddock")
	_stage.core.lead_horse_to("arena")
	_stage.core.skip_explanation()
	# The task of the approved sample: a few apples to count (stage 4 of this age group).
	for i in 500:
		var t: Dictionary = _stage.core.generate_task("5-6", 4)
		if _few_apples(t):
			_stage.core._gate["task"] = t
			break
	await _menu_ready()


func _set_settings() -> void:
	if _stage.core.screen() != "gate":      # asked for alone
		await _set_gate_task()
	var t: Dictionary = _stage.core.current_task()
	_stage.core.answer_choice(t["choices"].find(t["answer"]))
	_stage.run(8.0)
	_stage.go("stall")
	_stage.run(6.0)
	var g: Dictionary = _stage.core.open_parent_gate()
	_stage.core.answer_parent_gate(str(int(g["a"]) * int(g["b"])))
	for p in _stage.core.math_overview():      # only this player is left, so everything is seen without scrolling
		if p["profile_id"] != _stage.core.profile()["id"]:
			_stage.core.request_delete_profile(p["profile_id"])
			_stage.core.confirm_delete()
	await _menu_ready()


func _to_start() -> void:
	_stage.core.pause()
	_stage.core.pause_select("switch_player")
	_stage.step(0.05)


# ---------------------------------------------------------------- the video

func _make_video() -> int:
	var args := ["--path", ProjectSettings.globalize_path("res://"), "--write-movie", _out.path_join("video.avi"),
		"--fixed-fps", str(FPS), "--resolution", "%dx%d" % [Stage.SIZE.x, Stage.SIZE.y], "--windowed",
		"res://src/tools/pictures.tscn", "--", "--film", "--out=" + _out]
	var code := OS.execute(OS.get_executable_path(), PackedStringArray(args))
	print("video.avi: exit code %d" % code)
	return code


func _start_film() -> void:
	_stage = Stage.new(self)
	_stage.player("7-9")
	_stage.quality("medium")
	_stage.menus(false)
	_stage.ride("pony")
	_film = FILM.duplicate(true)
	_next_scene()


func _next_scene() -> void:
	_scene = _film.pop_front()
	var gait: String = _scene[0] if _scene[0] in ["walk", "trot", "canter"] else "canter"
	_stage.finish(0.1)
	_stage.core.drain_events()
	_stage.start("pony")
	_stage.ride_to("pony", _scene[2], gait, 0.0)
	_scene.append(gait)


## One frame of the video: the movie writer calls this 30 times for every second of film.
func _process(_delta: float) -> void:
	_frames += 1
	if _stage.world == null or _frames > 60 * FPS:
		get_tree().quit(1)      # something is wrong; never film for ever
		return
	var at := float(_stage.core.ride_state()["progress"]) * 58.0
	if at >= float(_scene[3]) or not _stage.core.ride_state()["on_course"]:
		if _film.is_empty():
			set_process(false)
			_stage.close()
			get_tree().quit()
			return
		_next_scene()
	_stage.steer(_scene[4], 0.55 if _scene[0] == "rail_falls" else 0.0)
	_stage.step(1.0 / FPS)
	var h: Vector3 = _stage.horse().position
	match _scene[1]:
		"side":
			_stage.look(h + Vector3(0.6, 1.5, 5.2), h + Vector3(0.5, 1.15, 0.0), 50.0)
		"far":
			_stage.look(Vector3(32.0, 1.8, 12.5), h + Vector3(0, 1.1, 0), 45.0)
		"saddle":
			_stage.world.camera().make_current()
