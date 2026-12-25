extends RefCounted
## Runs the real game for the benchmark and the picture command (NFR-008, NFR-015): on a throw-away folder outside the
## project, with a made-up player, moved only by the command. Not part of the exe (export_presets.cfg).

const Map = preload("res://src/game/farm_map.gd")
const MAIN := "res://src/game/main.tscn"
const SIZE := Vector2i(1920, 1080)

var main: Node
var core
var world: Node3D
var ui: CanvasLayer
var camera := Camera3D.new()       # the command's own camera, used by look()
var _host: Node
var _folder := ""


func _init(host: Node) -> void:
	_host = host
	var w := host.get_window()
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_position(Vector2i.ZERO)
	w.size = SIZE
	_folder = OS.get_temp_dir().path_join("mustangimaa-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(_folder)
	main = load(MAIN).instantiate()
	main.core_config = {"exe_dir": _folder, "documents_dir": _folder.path_join("docs"), "seed": 1,
		"clock": func(): return 1767225600.0}
	main.own_window = false
	host.add_child(main)
	main.set_process(false)
	main.set_process_unhandled_input(false)
	core = main.core
	world = main.world
	ui = main.ui
	camera.far = 420.0
	host.add_child(camera)


## A value of the command line: --key=value.
static func option(key: String, default := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
		if a == "--" + key:
			return "yes"
	return default


func close() -> void:
	_host.remove_child(main)
	main.free()
	_remove(_folder)


func _remove(dir: String) -> void:
	for d in DirAccess.get_directories_at(dir):
		_remove(dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func step(dt: float) -> void:
	main._process(dt)


func run(seconds: float, dt := 0.05) -> void:
	for i in ceili(seconds / dt):
		step(dt)


## A player of an age group on the farm, both horses named, with these coats.
func player(age: String, face := "face1", coats := {"horse": "bay", "pony": "dun"}, name := "Mari") -> void:
	core.begin_new_profile()
	core.create_profile({"name": name, "gender": "girl", "face": face, "age_group": age, "letter_case": "lower",
		"read_aloud": false})
	for h in core.horses():
		core.name_horse(h["id"], core.suggested_horse_name(h["id"]))
		core.set_coat(h["id"], coats[h["type"]])
	pick("horse")
	well()
	step(0.05)


func pick(type: String) -> void:
	for h in core.horses():
		if h["type"] == type:
			core.select_horse(h["id"])


func well() -> void:
	for h in core.horses():
		for b in ["food", "water", "energy", "clean", "mood"]:
			core.debug_set_bar(h["id"], b, 100.0)


## Leads the selected horse to a place, through the gate task when there is one.
func go(place: String) -> void:
	if place == core.location() and place == core.horse_location():
		return
	if place != "stall":
		core.lead_horse_to("paddock")
		_wait("paddock")
	core.lead_horse_to(place)
	if core.screen() == "gate":
		var t: Dictionary = core.current_task()
		core.answer_choice(t["choices"].find(t["answer"]))
	_wait(place)
	run(0.5)


func _wait(place: String) -> void:
	for i in 200:
		if core.location() == place and core.travel_state().is_empty():
			return
		step(0.1)


## Mounted at the start of a course. The meadow opens after enough rides on the pony course.
func ride(course: String) -> void:
	var place: String = "arena" if course == "pony" else "meadow"
	if course == "meadow" and not core.course_unlocked("meadow"):
		ride("pony")
		for i in 6:
			finish(0.1)
			core.drain_events()
			if core.course_unlocked("meadow"):
				break
			start("pony")
		core.dismount()
	if not core.rider_state()["mounted"]:
		if core.location() != place or core.horse_location() != place:
			go(place)
		well()
		core.mount()
	start(course)
	step(0.05)


func start(course: String) -> void:
	_jumped = -1
	core.start_course(course)


func finish(dt: float) -> void:
	for i in 3000:
		if not core.ride_state()["on_course"]:
			return
		steer("canter")
		core.advance(dt)


var _jumped := -1

## Holds a gait along the track and jumps every obstacle; early: seconds before the right moment.
func steer(gait: String, early := 0.0) -> void:
	var st: Dictionary = core.ride_state()
	if not st["on_course"]:
		return
	var order := ["halt", "walk", "trot", "canter"]
	if st["gait"] != gait and core.profile()["age_group"] in ["7-9", "10-12", "13+"]:
		core.ride_input("up" if order.find(st["gait"]) < order.find(gait) else "down")
	var off := wrapf(float(st["track_heading"]) - float(st["heading"]), -180.0, 180.0)
	core.ride_input("right", off > 3.0)
	core.ride_input("left", off < -3.0)
	if _jumped != int(st["obstacles_cleared"]) and float(st["takeoff_in"]) <= early:
		core.ride_input("jump")
		_jumped = int(st["obstacles_cleared"])


## Rides on until the horse has come `far` metres along the course.
func ride_to(course: String, far: float, gait: String, early := 0.0, dt := 1.0 / 60.0) -> void:
	var whole := float(world.Catalog.COURSES[course]["finish"])
	for i in 6000:
		if float(core.ride_state()["progress"]) * whole >= far or not core.ride_state()["on_course"]:
			return
		steer(gait, early)
		step(dt)


func horse() -> Node3D:
	return world.horse_node(core.selected_horse())


## Looks from the command's own camera.
func look(at: Vector3, target: Vector3, angle := 60.0) -> void:
	camera.fov = angle
	camera.position = at
	camera.look_at(target)
	camera.make_current()


func quality(level: String) -> void:
	world.set_quality(level)


func menus(on: bool) -> void:
	ui.visible = on
