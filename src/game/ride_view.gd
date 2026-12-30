extends RefCounted
## What the ride looks like (FR-033), worked out from the logic's state without changing it. The logic knows one point
## on a line that stops 0.3 m before an obstacle; a horse is 2.5 m long. So the view holds the horse back in front of
## an obstacle until the jump is decided, and lets it catch up in the air.

const Catalog = preload("res://src/core/catalog.gd")
const Map = preload("res://src/game/farm_map.gd")
const Riding = preload("res://src/core/riding.gd")

const HOLD_FROM := 3.4         # metres before an obstacle where the horse starts to hang back
const HOLD_AT := 1.55          # where a refusing horse stands
const LOGIC_STOP := Riding.REFUSE_BEFORE      # where the logic stops it
const CUT := 5.0               # a jump of the logic's position longer than this is shown as a new start
## The jump clip by the horse's distance to the rail (metres of a horse of size 0.44): the fore hooves are highest
## when they cross the rail, and so are the hind hooves.
const JUMP := [[-3.4, 0.0], [-1.5, 0.50], [-0.9, 0.66], [0.1, 0.90], [1.35, 1.20], [2.35, 1.4666]]
const JUMP_LENGTH := 1.4667
const LATE_FROM := 0.22        # a late jump starts this far into the clip
const CLEARS := 0.76           # metres every hoof of the big horse clears by the clip alone
const MARGIN := 0.16
const HIT_AT := -0.45          # where a badly timed jump touches the rail
## The rider folds forward (FR-031 AC-7) from the take-off to shortly before the rail and sits up again after it: metres
## from the rail for a horse of size 0.44, and how fast at most (whole folds a second), so nothing jerks in a late jump.
const FOLD_IN := Vector2(-3.4, -1.3)
const FOLD_OUT := Vector2(1.0, 3.0)
const FOLD_RATE := 5.0

var place := Vector2.ZERO
var yaw := 0.0
var speed := 0.0
var turning := 0.0             # -1 left .. 1 right
var gait := "halt"
var jump_phase := -1.0
var lift := 0.0
var fold := 0.0                # how far the rider is folded forward for the jump, 0 .. 1
var cut := true               # the horse is somewhere else now, not on its way there
var knocked := -1              # number of the obstacle whose rail was hit in this step
var _course := ""
var _shown := 0.0              # the horse's distance along the track
var _heading := 0.0
var _press := {}               # the decided jump: {obstacle, clean, at, pos, lag, table, hit, extra}
var _next := {}                # the jump after it, when it is pressed before the landing


func leave() -> void:
	_course = ""
	_press = {}
	_next = {}
	jump_phase = -1.0
	lift = 0.0
	fold = 0.0


## The logic accepted a jump over obstacle number `which`. When the picture comes late, the logic may be past it already.
func press(clean: bool, which: int) -> void:
	if _press.has("obstacle"):
		_next = {"clean": clean, "which": which}      # pressed for the next obstacle while still in the air over this one
	else:
		_press = {"clean": clean, "which": which}


## st: the facade's ride_state(). size: 1.0 for the horse, 0.75 for the pony. small: ages 3-6, led along the track.
func step(course: String, st: Dictionary, size: float, small: bool, finished: bool, delta: float) -> void:
	knocked = -1
	var c: Dictionary = Catalog.COURSES[course]
	var finish := float(c["finish"])
	var pos := float(st["progress"]) * finish if st["on_course"] else (finish if finished else 0.0)
	var before := _shown
	var new_ride := course != _course
	_course = course
	if not st["on_course"]:
		_press = {}
		_next = {}
	_shown = _along(c, pos, int(st["obstacles_cleared"]), size, st["on_course"])
	cut = new_ride or absf(_shown - before) > CUT
	if cut:
		speed = 0.0
	_jump(size)
	fold = 0.0 if cut else move_toward(fold, _wanted_fold(size), FOLD_RATE * delta)
	var at := Map.track_point(course, _shown)
	place = at[0]
	gait = st["gait"] if st["on_course"] else "halt"
	var heading := float(st["heading"])
	var start: float = Map.TRACK_START[course][1]
	if not st["on_course"]:
		yaw = at[1]
	elif small:
		yaw = at[1] - wrapf(heading - float(st["track_heading"]), -180.0, 180.0)
	else:
		yaw = start - heading
	if delta <= 0.0:
		return
	var v := maxf(0.0, (_shown - before) / delta) if not cut else 0.0
	speed = 0.0 if gait == "halt" else lerpf(speed, v, 1.0 - exp(-14.0 * delta))
	var turned := wrapf(heading - _heading, -180.0, 180.0) if not cut else 0.0
	turning = clampf(turned / delta / 60.0, -1.0, 1.0) if absf(turned) < 45.0 else 0.0
	_heading = heading


## The horse's place on the track for the logic's position.
func _along(c: Dictionary, pos: float, cleared: int, size: float, on_course: bool) -> float:
	var obstacles: Array = c["obstacles"]
	if _press.has("obstacle"):
		if pos < float(_press["pos"]) - 0.01:      # a new ride
			_press = {}
			_next = {}
		elif pos > float(_press["at"]) + 3.0:      # landed
			_press = _next
			_next = {}
	if not _press.is_empty():
		if not _press.has("obstacle"):
			_begin(c, pos, size)
		return pos - float(_press["lag"]) * (1.0 - smoothstep(_press["pos"], float(_press["at"]) + 2.0 * size, pos))
	if not on_course or cleared >= obstacles.size():
		return pos
	return pos - _hold(float(obstacles[cleared]) - pos)


## How far the horse hangs back, left metres before an obstacle that is not decided yet.
static func _hold(left: float) -> float:
	if left >= HOLD_FROM:
		return 0.0
	var shown := HOLD_AT + (left - LOGIC_STOP) * (HOLD_FROM - HOLD_AT) / (HOLD_FROM - LOGIC_STOP)
	return shown - left


func _begin(c: Dictionary, pos: float, size: float) -> void:
	var i: int = _press["which"]
	var d := float(c["obstacles"][i])
	var lag := _hold(d - pos) if pos < d else 0.0
	var from := pos - lag - d
	var table := []
	for e in JUMP:
		table.append([float(e[0]) * size, e[1]])
	if from > -2.7 * size:      # pressed late: straight into the take-off
		var at_rail: Array = table.slice(2)
		table = [[minf(from, at_rail[0][0] - 0.05), LATE_FROM]] + at_rail
	_press.merge({"obstacle": i, "at": d, "pos": pos, "lag": lag, "table": table, "hit": false,
		"extra": maxf(0.0, float(c["heights_cm"][i]) / 100.0 + MARGIN - CLEARS * size)})


func _wanted_fold(size: float) -> float:
	if not _press.has("obstacle"):
		return 0.0
	var rel := (_shown - float(_press["at"])) / size
	return smoothstep(FOLD_IN.x, FOLD_IN.y, rel) * (1.0 - smoothstep(FOLD_OUT.x, FOLD_OUT.y, rel))


func _jump(size: float) -> void:
	jump_phase = -1.0
	lift = 0.0
	if not _press.has("obstacle"):
		return
	var rel := _shown - float(_press["at"])
	if not _press["clean"] and not _press["hit"] and rel >= HIT_AT * size:
		_press["hit"] = true
		knocked = _press["obstacle"]
	var table: Array = _press["table"]
	if rel < table[0][0] or rel >= table[-1][0]:
		return
	for i in table.size() - 1:
		if rel < table[i + 1][0]:
			var t := lerpf(table[i][1], table[i + 1][1], (rel - table[i][0]) / (table[i + 1][0] - table[i][0]))
			jump_phase = t / JUMP_LENGTH
			lift = float(_press["extra"]) * smoothstep(0.38, 0.62, t) * (1.0 - smoothstep(0.92, 1.16, t))
			return
