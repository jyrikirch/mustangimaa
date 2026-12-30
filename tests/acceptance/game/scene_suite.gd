extends "res://tests/acceptance/game/suite.gd"
## Base class of the 3D suites (requirements version 2). They run the real main scene and step it frame by frame
## (no waiting in real time), through the interface in tests/acceptance/README.md, "The 3D view". One game instance is
## shared by all 3D suites, because building the world is the slow part; every test starts from fresh().

const Body = preload("res://tests/acceptance/game/body.gd")
const MAIN := "res://src/game/main.tscn"
const SCREEN := Vector2i(1920, 1080)
const DT := 1.0 / 60.0
const PLACES := ["stall", "paddock", "arena", "meadow"]
const COATS := ["bay", "chestnut", "grey", "dun", "black", "white"]

## Bones of the approved models (assumption A-06); the game keeps these names.
const FEET := {"FL": "FF.L", "FR": "FF.R", "HL": "FFB.L", "HR": "FFB.R"}
const HORSE_BONES := ["Back", "Torso", "Torso2", "Torso3", "Neck1", "Neck2", "Neck3", "Head", "Tail1", "Tail7",
	"FrontUpperLeg.L", "FrontUpperLeg.R", "BackUpperLeg.L", "BackUpperLeg.R", "FF.L", "FF.R", "FFB.L", "FFB.R"]
const TAIL := ["Tail2", "Tail3", "Tail4", "Tail5", "Tail6", "Tail7"]
const NECK := ["Neck1", "Neck2", "Neck3"]
const BARREL := ["Torso", "Torso2", "Torso3", "Back", "FrontUpperLeg.L", "FrontUpperLeg.R", "BackLeg.L", "BackLeg.R"]
const HUMAN_BONES := ["Hips", "Head", "Wrist.L", "Wrist.R", "UpperLeg.L", "UpperLeg.R", "LowerLeg.L", "LowerLeg.R",
	"Foot.L", "Foot.R"]
const PELVIS := ["Hips", "Body", "Root", "Abdomen", "UpperLeg.L", "UpperLeg.R"]
const HANDS := {"L": ["Wrist.L", "Middle1.L", "Index1.L", "Ring1.L"], "R": ["Wrist.R", "Middle1.R", "Index1.R", "Ring1.R"]}

## The three players of the shared game: different age groups and clearly different faces.
const PLAYERS := {"5-6": {"name": "Mia", "face": "face1", "gender": "girl"},
	"7-9": {"name": "Oskar", "face": "face6", "gender": "boy"}, "13+": {"name": "Liis", "face": "face3", "gender": "girl"}}

const WORLD_METHODS := ["show_state", "walk", "player", "camera", "horse_node", "rider", "helmet", "saddle", "saddle_cloth",
	"reins", "obstacles", "scenery", "ground_height", "debug_place_player"]
const UI_METHODS := ["menu_panel"]

## The two commands of NFR-008 and NFR-015; the runner starts them at once, so they run beside the other tests.
const TOOLS := {"bench": {"scene": "res://src/tools/bench.tscn", "file": "bench.json", "args": ["--seconds=1"]},
	"pictures": {"scene": "res://src/tools/pictures.tscn", "file": "plan.json", "args": ["--plan"]}}
const TOOL_SECONDS := 300      # only a guard against a command that hangs; a busy PC may need more than a minute

static var _shared := {}
static var _shared_tools := {}

var main: Node
var core
var world: Node3D
var ui: Node


func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## Frees the shared game; the runner calls it once after the last suite.
static func close_game() -> void:
	if _shared.has("main") and is_instance_valid(_shared["main"]):
		if _shared["main"].core != null:
			_shared["main"].core.request_quit()      # lets go of the log file, so the scratch folder can be removed
		_shared["main"].get_parent().remove_child(_shared["main"])
		_shared["main"].free()
	_shared.clear()


# ---------------------------------------------------------------- the benchmark and picture commands

## Starts both commands headless as own processes. Called by the runner, or by the first test that needs them.
static func start_tools(folder: String) -> void:
	if not _shared_tools.is_empty():
		return
	_shared_tools = {"before": saved_state(), "started": Time.get_ticks_msec()}
	for t in TOOLS:
		var out := "%s/%s" % [folder, t]
		DirAccess.make_dir_recursive_absolute(out)
		var run := {"exists": ResourceLoader.exists(TOOLS[t]["scene"]), "file": out + "/" + TOOLS[t]["file"], "finished": false, "exit": -1, "pid": -1}
		if run["exists"]:
			var target: String = run["file"] if t == "bench" else out
			run["pid"] = OS.create_process(OS.get_executable_path(), PackedStringArray(["--headless", "--path",
				ProjectSettings.globalize_path("res://"), TOOLS[t]["scene"], "--", "--out=" + target] + TOOLS[t]["args"]))
		_shared_tools[t] = run


## Waits until a command has ended (or TOOL_SECONDS have passed): {exists, finished, exit, file}.
func tool_result(tool: String) -> Dictionary:
	start_tools(_tmp)
	var run: Dictionary = _shared_tools[tool]
	if run["pid"] > 0 and not run["finished"]:
		while OS.is_process_running(run["pid"]) and Time.get_ticks_msec() - _shared_tools["started"] < TOOL_SECONDS * 1000:
			OS.delay_msec(50)
		run["finished"] = not OS.is_process_running(run["pid"])
		if run["finished"]:
			run["exit"] = OS.get_process_exit_code(run["pid"])
		else:
			OS.kill(run["pid"])
	return run


## Names and hashes of the saves and settings in the project folder (the exe folder when run from source).
static func saved_state() -> Dictionary:
	var out := {}
	for f in ["res://seaded.json"]:
		out[f] = FileAccess.get_sha256(f)
	if DirAccess.dir_exists_absolute("res://save"):
		for f in DirAccess.get_files_at("res://save"):
			out[f] = FileAccess.get_sha256("res://save/" + f)
	return out


# ---------------------------------------------------------------- starting and stepping the game

## saved: the environment of a game closed before, to start it again on the same saves (after close_game()).
func open_game(saved := {}) -> bool:
	if _shared.has("main") and is_instance_valid(_shared["main"]):
		_take(_shared["main"])
		return true
	if not expect(ResourceLoader.exists(MAIN), "NOT IMPLEMENTED: %s does not exist" % MAIN):
		return false
	var m: Node = load(MAIN).instantiate()
	if not expect("core_config" in m, "NOT IMPLEMENTED: the main scene has no core_config, so tests cannot start it on a scratch folder"):
		m.free()
		return false
	tree().root.size = SCREEN
	var env := new_env("stseen") if saved.is_empty() else saved
	env["clock"] = _clock     # not the suite's own clock: the shared game outlives one suite
	m.core_config = env
	tree().root.add_child(m)
	m.set_process(false)     # from here on only step() moves the game
	for i in 5:
		await tree().process_frame
	_shared = {"main": m, "players": {}, "gaits": {}, "bodies": {}}
	_take(m)
	return true


static func _clock() -> float:
	return 1767225600.0 + Time.get_ticks_msec() / 1000.0


func _take(m: Node) -> void:
	main = m
	core = m.core
	world = m.world
	ui = m.ui


## Checks that the world and UI offer the documented methods, so a missing one is reported by name.
func offers(methods: Array) -> bool:
	var missing := methods.filter(func(n): return not (ui if UI_METHODS.has(n) else world).has_method(n))
	return expect(missing.is_empty(), "NOT IMPLEMENTED: %s has no method %s" % [
		"ui.gd" if missing.any(func(n): return UI_METHODS.has(n)) else "world.gd", ", ".join(PackedStringArray(missing))])


## Moves the whole game by dt seconds without waiting for a frame.
func tick(dt: float) -> void:
	main._process(dt)


## Moves the whole game by dt seconds and lets one engine frame pass (attachments, layout).
func step(dt := DT) -> void:
	main._process(dt)
	await tree().process_frame


func steps(seconds: float, dt := DT) -> void:
	for i in ceili(seconds / dt - 0.001):
		await step(dt)


## The given player on the farm in the stall with the big horse (or the pony) selected, fed, well and beside them.
func fresh(age := "7-9", type := "horse") -> bool:
	if not await open_game():
		return false
	_release_keys()
	if core.screen() == "settings":
		core.close_settings()
	if core.screen() in ["farm", "gate", "ride"]:
		core.pause()
	if core.screen() == "pause":
		core.pause_select("switch_player")
	if not (core.screen() in ["start", "profile_create"]):
		close_game()
		if not await open_game():
			return false
	var players: Dictionary = _shared["players"]
	if players.has(age):
		if not expect(core.select_profile(players[age]), "the player of the shared game does not open"):
			return false
	else:
		var p: Dictionary = PLAYERS[age]
		players[age] = create(core, p["name"], age, {"face": p["face"], "gender": p["gender"], "read_aloud": false})
		name_horses(core)
	for h in core.horses():
		refill(core, h["id"])
		if core.horse_status(h["id"])["colic"]:
			_pass_time(200.0)
	core.select_horse(horse_of_type(core, "horse")["id"])
	_to_stall()
	if type != "horse":
		core.select_horse(horse_of_type(core, type)["id"])
		_to_stall()
	refill(core)
	await steps(0.5, 0.1)
	return expect_eq(core.location(), "stall", "the player starts in the stall")


## A fourth player for one test, with named horses, on the farm in the stall with the big horse. remove_guest() deletes
## it again through the parent settings, so the shared game keeps room for a new player. One that a failed test left
## behind is deleted first.
func guest(name: String, opts := {}, age := "7-9", named := true) -> String:
	if not await open_game():
		return ""
	_release_keys()
	if _shared.get("guest", "") != "":
		await remove_guest(_shared["guest"])
	if core.screen() in ["farm", "gate", "ride"]:
		core.pause()
		core.pause_select("switch_player")
	await step(0.05)
	core.begin_new_profile()
	var with := {"read_aloud": false}
	with.merge(opts, true)
	var id := create(core, name, age, with)
	_shared["guest"] = id
	if named:
		name_horses(core)
		core.select_horse(horse_of_type(core, "horse")["id"])
		refill(core)
	await steps(0.3, 0.05)
	return id


func remove_guest(id: String) -> void:
	_release_keys()
	if _shared.get("guest", "") == id:
		_shared["guest"] = ""
	core.cancel_delete()
	if core.screen() != "settings":
		open_settings(core)
	core.request_delete_profile(id)
	expect(core.confirm_delete(), "the extra player of this test could not be deleted")
	core.close_settings()
	await step(0.05)


func _to_stall() -> void:
	core.lead_horse_to("stall")
	_until_location("stall")


func _until_location(place: String) -> void:
	for i in 240:
		if core.location() == place and core.travel_state().is_empty():
			return
		tick(0.25)
	fail("did not arrive at %s in 60 s" % place)


func _pass_time(seconds: float) -> void:
	for i in ceili(seconds):
		tick(1.0)


func _release_keys() -> void:
	for a in ["move_up", "move_down", "move_left", "move_right"]:
		Input.action_release(a)


## The player and the selected horse at one of the four places (through the gate task when needed).
func with_horse_at(place: String) -> bool:
	if place == "stall":
		_to_stall()
	else:
		core.lead_horse_to("paddock")
		_until_location("paddock")
		if place != "paddock":
			core.lead_horse_to(place)
			if not expect_eq(core.screen(), "gate", "the gate task"):
				return false
			solve(core)
			_until_location(place)
	await steps(0.3, 0.1)
	return expect_eq(core.location(), place, "the player with the horse")


## Mounted at the course and the course started. The meadow opens after enough Ponirada rides.
func start_ride(course: String) -> bool:
	if course == "meadow" and not core.course_unlocked("meadow"):
		if not await start_ride("pony"):
			return false
		for i in 6:
			_finish_quickly()
			if core.course_unlocked("meadow"):
				break
			core.start_course("pony")
		core.dismount()
	if not core.rider_state()["mounted"]:
		if core.location() != course_location(course):
			if not await with_horse_at(course_location(course)):
				return false
		refill(core)
		if not expect(bool(core.mount()["ok"]), "could not mount"):
			return false
	if core.ride_state()["on_course"]:
		end_ride_via_pause(core)
		await step(0.05)
	refill(core)
	if not expect(core.start_course(course), "could not start the course %s" % course):
		return false
	await steps(0.2, 0.05)
	return true


func _finish_quickly() -> void:
	var jumped := -1
	for i in 4000:
		var st: Dictionary = core.ride_state()
		if not st["on_course"]:
			return
		steer(st)
		if jumped != st["obstacles_cleared"] and float(st["takeoff_in"]) <= 0.0:
			core.ride_input("jump")
			jumped = st["obstacles_cleared"]
		core.advance(0.05)
	fail("the ride did not end")


## Ages 7+ need canter and steering along the track; small ones go by themselves.
func steer(st: Dictionary, gait := "canter") -> void:
	if SMALL.has(core.profile()["age_group"]):
		return
	var diff := wrapf(float(st["track_heading"]) - float(st["heading"]), -180.0, 180.0)
	core.ride_input("right", diff > 3.0)
	core.ride_input("left", diff < -3.0)
	if st["gait"] != gait and st["on_course"]:
		var order := ["halt", "walk", "trot", "canter"]
		core.ride_input("up" if order.find(st["gait"]) < order.find(gait) else "down")


## Brings a rider of age 7+ straight from standing to a gait.
func set_gait(gait: String) -> void:
	var order := ["halt", "walk", "trot", "canter"]
	for i in 4:
		var now: int = order.find(core.ride_state()["gait"])
		if now == order.find(gait):
			return
		core.ride_input("up" if now < order.find(gait) else "down")


# ---------------------------------------------------------------- looking at the models

## The measured model below a node. Reading a mesh is slow, so an unchanged model is read once.
func _body(node: Node3D) -> Body:
	var key := []
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		if mi.skin != null and mi.is_visible_in_tree():
			key.append([mi.get_instance_id(), mi.mesh.get_instance_id() if mi.mesh != null else 0])
	var known: Dictionary = _shared["bodies"]
	if key.is_empty() or not known.has(key) or not is_instance_valid(known[key].skeleton):
		known[key] = Body.new(node)
	return known[key]


func horse_body(id := "") -> Body:
	if not offers(["horse_node"]):
		return null
	var node = world.horse_node(id if id != "" else core.selected_horse())
	if not expect(node is Node3D and node.is_visible_in_tree(), "the horse is not shown"):
		return null
	var b := _body(node)
	expect(b.ok(), "the horse is not a skinned model with a skeleton")
	var missing := HORSE_BONES.filter(func(n): return not b.has_bone(n)) if b.ok() else []
	expect(missing.is_empty(), "the horse skeleton lacks the bones %s" % [missing])
	return b if b.ok() and missing.is_empty() else null


func human_body(node, who: String) -> Body:
	if not expect(node is Node3D and node.is_visible_in_tree(), "%s is not shown" % who):
		return null
	var b := _body(node)
	expect(b.ok(), "%s is not a skinned model with a skeleton" % who)
	var missing := HUMAN_BONES.filter(func(n): return not b.has_bone(n)) if b.ok() else []
	expect(missing.is_empty(), "the skeleton of %s lacks the bones %s" % [who, missing])
	return b if b.ok() and missing.is_empty() else null


func ground_under(p: Vector3) -> float:
	return world.ground_height(Vector2(p.x, p.z))


## The four hooves relative to the horse: x to its left, y above the ground (lowest point), z forward.
func legs(b: Body) -> Dictionary:
	var out := {}
	var o := b.skeleton.global_transform.origin
	for f in FEET:
		var p := b.bone(FEET[f])
		out[f] = Vector3((p - o).dot(b.left()), b.lowest(b.group([FEET[f]])) - ground_under(p), (p - o).dot(b.forward()))
	return out


func legs_distance(a: Dictionary, b: Dictionary) -> float:
	var s := 0.0
	for f in FEET:
		s += a[f].distance_squared_to(b[f])
	return sqrt(s)


## Distance of a leg position to the path that a recorded gait goes through.
func distance_to_gait(p: Dictionary, gait: Array) -> float:
	var best := INF
	for i in gait.size() - 1:
		var ab := 0.0
		var ap := 0.0
		for f in FEET:
			var d: Vector3 = gait[i + 1][f] - gait[i][f]
			ab += d.length_squared()
			ap += (p[f] - gait[i][f]).dot(d)
		var t := clampf(ap / ab, 0.0, 1.0) if ab > 0.0 else 0.0
		var mix := {}
		for f in FEET:
			mix[f] = gait[i][f].lerp(gait[i + 1][f], t)
		best = minf(best, legs_distance(p, mix))
	return best


## Records the legs for some seconds at 60 steps a second, or until stop() says so.
func record_legs(b: Body, seconds: float, stop := Callable()) -> Array:
	var out := [legs(b)]
	for i in roundi(seconds / DT):
		await step()
		out.append(legs(b))
		if stop.is_valid() and stop.call():
			break
	return out


## The legs in a steady gait on Ponirada, with the horse carrying a rider. Recorded once per horse and gait.
func gait_of(type: String, gait: String) -> Array:
	var key := type + "/" + gait
	if _shared.get("gaits", {}).has(key):
		return _shared["gaits"][key]
	if not await fresh("7-9", type) or not await start_ride("pony"):
		return []
	var b := horse_body()
	if b == null:
		return []
	set_gait(gait)
	await steps(0.6)
	var length := 4.0 if gait == "walk" else 3.0
	# Stops well before the first obstacle (12 m), where the horse may already do something else.
	var rec: Array = await record_legs(b, length, func(): return 58.0 * float(core.ride_state()["progress"]) > 9.5)
	_shared["gaits"][key] = rec
	return rec


func track(rec: Array, foot: String, axis: int) -> Array:
	return rec.map(func(l): return l[foot][axis])


func span(values: Array) -> float:
	return values.max() - values.min()


## The times (s) at which a hoof leaves the ground.
func lifts(rec: Array, foot: String) -> Array:
	var y := track(rec, foot, 1)
	var low: float = y.min()
	var h := span(y)
	var out := []
	var down := false
	for i in y.size():
		if y[i] <= low + 0.12 * h:
			down = true
		elif down and y[i] > low + 0.35 * h:
			var a: float = y[i - 1]
			out.append((i - 1 + clampf((low + 0.35 * h - a) / maxf(y[i] - a, 0.0001), 0.0, 1.0)) * DT)
			down = false
	return out


## Seconds of one stride (mean over the feet), or 0.0 when no foot lifts twice.
func stride(rec: Array) -> float:
	var sum := 0.0
	var n := 0
	for f in FEET:
		var l := lifts(rec, f)
		for i in l.size() - 1:
			sum += l[i + 1] - l[i]
			n += 1
	return sum / n if n > 0 else 0.0


## How far a direction points away from a target, on the ground plane, in degrees.
func angle_to(from: Vector3, dir: Vector3, target: Vector3) -> float:
	var t := target - from
	return absf(rad_to_deg(Vector2(dir.x, dir.z).angle_to(Vector2(t.x, t.z))))


## Lights and environments of the world itself, not of side viewports.
func in_world(type: String) -> Array:
	return world.find_children("*", type, true, false).filter(func(n): return n.get_viewport() == tree().root)


# ---------------------------------------------------------------- the scenery

## All things of a kind: [{node: GeometryInstance3D or Node3D, transform: Transform3D in the world}].
func things(kind: String) -> Array:
	var out: Array = world.scenery(kind)
	for t in out:
		if not (t is Dictionary and t.get("node") is Node3D and t.get("transform") is Transform3D):
			fail("scenery(%s) must return [{node: Node3D, transform: Transform3D}]" % kind)
			return []
	return out.filter(func(t): return t["node"].is_visible_in_tree())


func thing_nodes(kind: String) -> Array:
	var seen := {}
	for t in things(kind):
		seen[t["node"]] = true
	return seen.keys()


## World box of a thing: of one tree in a MultiMesh, or of everything drawn below its node.
func thing_box(t: Dictionary) -> AABB:
	if t["node"] is MultiMeshInstance3D:
		return t["transform"] * t["node"].multimesh.mesh.get_aabb()
	return Body.world_box(t["node"])


func footprint(b: AABB) -> Rect2:
	return Rect2(b.position.x, b.position.z, b.size.x, b.size.z)


func flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)
