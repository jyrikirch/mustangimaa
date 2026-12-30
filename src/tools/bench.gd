extends Node
## NFR-008: rides through five views on the three quality levels and writes the frame times to a file.
## godot --path . res://src/tools/bench.tscn -- --out=<file.json> [--seconds=<per view, default 10>]
##       [--only=<view>,...] [--levels=<level>,...]   (the last two only for trying things out)
## The game runs in real time on its real scene; vsync is off. Nothing about players is written.

const Stage = preload("res://src/tools/stage.gd")
const VIEWS := ["farm", "horse_close", "pony_course", "jump", "meadow_course"]
const LEVELS := ["low", "medium", "high"]
const GAITS := ["walk", "trot", "canter"]
const WARM_UP := 0.6           # seconds of a view that are not counted: pictures and shadows are being set up
const FIRST_JUMP := 6.5        # metres into the course: just before the first take-off

var _stage: Stage
var _seconds := 10.0
var _rows := []
var _frames: PackedFloat64Array = []
var _jumps := 0
var _gaits := []


func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	_seconds = maxf(0.1, float(Stage.option("seconds", "10")))
	_stage = Stage.new(self)
	_stage.step(0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var start := Time.get_ticks_msec() / 1000.0      # since the engine started; the start screen is drawn now
	_stage.player("7-9")
	var only := Stage.option("only").split(",", false)
	var levels := Stage.option("levels").split(",", false)
	for view in VIEWS:
		if not only.is_empty() and not only.has(view):
			continue
		call("_begin_" + view)
		for level in LEVELS:
			if levels.is_empty() or levels.has(level):
				await _measure(view, level)
	_write(start)
	_stage.close()
	get_tree().quit()


func _measure(view: String, level: String) -> void:
	_stage.quality(level)
	_stage.menus(true)
	await _frames_for(view, WARM_UP if DisplayServer.get_name() != "headless" else 0.05, 0.0)
	if view == "jump":
		_to_first_jump()
	_frames.clear()
	_jumps = 0
	_gaits = []
	var seconds := await _frames_for(view, _seconds, _seconds)
	var sorted := _frames.duplicate()
	sorted.sort()
	var slow := sorted.slice(mini(int(sorted.size() * 0.99), sorted.size() - 1))
	var sum := 0.0
	for f in slow:
		sum += f
	var row := {"view": view, "quality": level, "seconds": snappedf(seconds, 0.01),
		"avg_fps": snappedf(_frames.size() / seconds, 0.1), "worst1_ms": ceilf(sum / slow.size() * 100000.0) / 100.0}      # rounded up, never better than it was
	if view == "jump":
		row["jumps"] = _jumps
	if view == "pony_course":
		row["gaits"] = _gaits
	_rows.append(row)
	print("%-14s %-7s %6.1f fps  slowest 1 %% %6.1f ms  (%d drawn, %d k triangles)" % [view, level, row["avg_fps"], row["worst1_ms"],
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])


## Runs a view in real time and notes how long every frame took.
func _frames_for(view: String, seconds: float, whole: float) -> float:
	var begun := Time.get_ticks_usec()
	var last := begun
	while true:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1000000.0
		last = now
		_frames.append(dt)
		call("_move_" + view, minf(dt, 0.1), (now - begun) / 1000000.0 / maxf(whole, 0.001))
		if now - begun >= seconds * 1000000.0:
			return (now - begun) / 1000000.0
	return 0.0


func _write(start: float) -> void:
	var path := Stage.option("out", "bench.json")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var size := get_window().size
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"cpu": OS.get_processor_name(), "gpu": RenderingServer.get_video_adapter_name(),
		"start_screen_seconds": snappedf(start, 0.01), "resolution": [size.x, size.y],
		"vsync": DisplayServer.get_name() != "headless" and DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED,
		"views": _rows}, "  "))
	f.close()
	print("start screen after %.1f s; written to %s" % [start, path])


# ---------------------------------------------------------------- the five views

## Walking around in the paddock with the farm all around.
func _begin_farm() -> void:
	_stage.go("paddock")


func _move_farm(dt: float, _part: float) -> void:
	var a := Time.get_ticks_msec() / 1000.0
	_stage.world.walk(_stage.core, Vector2(cos(a * 0.9), sin(a * 0.9)), dt)
	_stage.step(dt)


func _begin_horse_close() -> void:
	_stage.go("paddock")
	var h: Vector3 = _stage.horse().position
	_stage.look(h + Vector3(-2.3, 1.55, 2.4), h + Vector3(0, 1.1, 0), 45.0)


func _move_horse_close(dt: float, _part: float) -> void:
	_stage.step(dt)


func _begin_pony_course() -> void:
	_stage.world.camera().make_current()
	_stage.ride("pony")


## A third of the time in each gait; the ride starts again when it is over.
func _move_pony_course(dt: float, part: float) -> void:
	var gait: String = GAITS[clampi(int(part * 3.0), 0, 2)]
	if not _stage.core.ride_state()["on_course"]:
		_stage.start("pony")
	_stage.steer(gait)
	_stage.step(dt)
	var now: String = _stage.core.ride_state()["gait"]
	if now in GAITS and not _gaits.has(now):
		_gaits.append(now)


## The jump from the side, as in the approved picture, with the camera moving along.
func _begin_jump() -> void:
	_stage.ride("pony")


func _to_first_jump() -> void:
	_stage.start("pony")
	_stage.ride_to("pony", FIRST_JUMP, "canter")


func _move_jump(dt: float, _part: float) -> void:
	if not _stage.core.ride_state()["on_course"]:
		_stage.start("pony")
		_stage.ride_to("pony", FIRST_JUMP - 3.0, "canter")
	var before: float = _stage.horse().jump_phase
	_stage.steer("canter")
	_stage.step(dt)
	if before < 0.0 and _stage.horse().jump_phase >= 0.0:
		_jumps += 1
	var h: Vector3 = _stage.horse().position
	_stage.look(h + Vector3(2.4, 1.5, 5.6), h + Vector3(0, 1.3, 0), 50.0)


func _begin_meadow_course() -> void:
	_stage.finish(0.05)
	_stage.core.dismount()
	_stage.ride("meadow")
	_stage.world.camera().make_current()


func _move_meadow_course(dt: float, _part: float) -> void:
	if not _stage.core.ride_state()["on_course"]:
		_stage.start("meadow")
	_stage.steer("canter")
	_stage.step(dt)
