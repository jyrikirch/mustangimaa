extends RefCounted
## FR-013 riding and FR-014 jump timing on a 1-D course track. The 3D scene places the horse with
## distance() and heading(); all rules live here so they run headless (NFR-013).

const Catalog = preload("res://src/core/catalog.gd")

const GAITS := ["halt", "walk", "trot", "canter"]
const SPEED := {"halt": 0.0, "walk": 1.6, "trot": 3.5, "canter": 6.0}
const SMALL_SPEED := 3.0          # FR-013 AC-3: steady pace for ages 3-6
const TAKEOFF_BEFORE := 4.0       # ideal take-off point, metres before the obstacle
const REFUSE_BEFORE := 0.3        # the horse stops here when no jump was pressed
const RUN_UP := 12.0              # a refused horse circles back this far for a new run
const STOP_TIME := 1.2            # seconds standing still after a refusal
const EARLY_MARGIN := 1.5         # presses earlier than window + this are ignored
const TURN_RATE := 90.0           # degrees per second while a direction is held
const SMALL_STEER_MAX := 20.0     # ages 3-6 may turn a little but never leave the track
const NO_TAKEOFF := 999.0

var age_group := "7-9"
var gait := "halt"
var heading := 0.0
var reins := ""
var on_course := false
var course_id := ""
var pos := 0.0
var elapsed := 0.0
var faults := 0
var cleared := 0

var _turn := 0
var _steer := 0.0
var _decided := false
var _stop_left := 0.0


func _init(group: String) -> void:
	age_group = group


func small() -> bool:
	return Catalog.is_small(age_group)


func course() -> Dictionary:
	return Catalog.COURSES.get(course_id, {})


func start(id: String) -> void:
	course_id = id
	on_course = true
	pos = 0.0
	elapsed = 0.0
	faults = 0
	cleared = 0
	_decided = false
	_stop_left = 0.0
	_steer = 0.0
	heading = track_heading()
	if small():
		gait = "trot"


func stop() -> void:
	on_course = false
	if small():
		gait = "halt"


## Handles one input. Returns events ({type:"jump", clean, obstacle}); obstacle: its number, for the 3D view.
func input(action: String, pressed: bool) -> Array:
	match action:
		"up", "down":
			if pressed and not (on_course and small()):
				var i := GAITS.find(gait) + (1 if action == "up" else -1)
				gait = GAITS[clampi(i, 0, GAITS.size() - 1)]
				reins = "faster" if action == "up" else "slower"
		"left", "right":
			var d := -1 if action == "left" else 1
			if pressed:
				_turn = d
				reins = action
			elif _turn == d:
				_turn = 0
		"jump":
			if pressed:
				return _jump()
	return []


func _jump() -> Array:
	var c := course()
	if not on_course or _decided or cleared >= c["obstacles"].size() or _stop_left > 0.0:
		return []
	var ti := takeoff_in()
	var w: float = Catalog.JUMP_WINDOW[age_group]
	if ti > w + EARLY_MARGIN or pos >= float(c["obstacles"][cleared]) - REFUSE_BEFORE:
		return []
	var clean := absf(ti) <= w
	_decided = true
	if not clean:
		faults += 1
	return [{"type": "jump", "clean": clean, "obstacle": cleared}]


## Advances the ride. Returns events: refusal, passed obstacle, finish.
func step(dt: float) -> Array:
	_steer_step(dt)
	if not on_course:
		return []
	elapsed += dt
	if _stop_left > 0.0:
		_stop_left -= dt
		if _stop_left <= 0.0:
			pos = maxf(0.0, float(course()["obstacles"][cleared]) - RUN_UP)
			gait = "trot"
		return []
	var c := course()
	var next_pos := pos + speed() * dt
	var obstacles: Array = c["obstacles"]
	if cleared < obstacles.size():
		var d := float(obstacles[cleared])
		if not _decided and next_pos >= d - REFUSE_BEFORE:
			faults += 1
			pos = d - REFUSE_BEFORE
			_stop_left = STOP_TIME
			gait = "halt"
			return [{"type": "_refusal"}]
		if next_pos >= d:
			cleared += 1
			_decided = false
	pos = next_pos
	if cleared >= obstacles.size() and pos >= float(c["finish"]):
		on_course = false
		return [{"type": "_finish"}]
	return []


func _steer_step(dt: float) -> void:
	if on_course and small():
		if _turn != 0:
			_steer = clampf(_steer + _turn * TURN_RATE * dt, -SMALL_STEER_MAX, SMALL_STEER_MAX)
		else:
			_steer = move_toward(_steer, 0.0, TURN_RATE * dt)
		heading = wrapf(track_heading() + _steer, -180.0, 180.0)
	elif _turn != 0:
		heading = wrapf(heading + _turn * TURN_RATE * dt, -180.0, 180.0)


## Speed along the track (m/s).
func speed() -> float:
	if _stop_left > 0.0:
		return 0.0
	if on_course and small():
		return SMALL_SPEED
	var v: float = SPEED[gait]
	if on_course:
		v *= maxf(0.0, cos(deg_to_rad(heading - track_heading())))
	return v


func track_heading() -> float:
	var h := 0.0
	for seg in course().get("segments", []):
		if pos >= float(seg[0]):
			h = float(seg[1])
	return h if on_course else heading


func takeoff_in() -> float:
	var obstacles: Array = course().get("obstacles", [])
	var v := speed()
	if not on_course or cleared >= obstacles.size() or v <= 0.01:
		return NO_TAKEOFF
	return (float(obstacles[cleared]) - TAKEOFF_BEFORE - pos) / v


func on_track() -> bool:
	return absf(wrapf(heading - track_heading(), -180.0, 180.0)) < 60.0


func glowing() -> bool:
	if not on_course or not Catalog.GLOW_GROUPS.has(age_group):
		return false
	var ti := takeoff_in()
	return ti != NO_TAKEOFF and absf(ti) <= float(Catalog.JUMP_WINDOW[age_group])


func state() -> Dictionary:
	var finish := float(course().get("finish", 1.0))
	return {
		"on_course": on_course, "gait": gait, "heading": heading, "track_heading": track_heading(),
		"on_track": on_track(), "progress": clampf(pos / finish, 0.0, 1.0) if on_course else 0.0,
		"obstacles_cleared": cleared, "faults": faults, "takeoff_in": takeoff_in(),
		"obstacle_glow": glowing(), "reins": reins, "elapsed": elapsed,
	}
