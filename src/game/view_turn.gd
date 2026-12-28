extends RefCounted
## The direction of the view on foot (FR-004 AC-4 to AC-8): it swings gently behind the walking character and comes to rest when the
## character stands. Only numbers, no nodes. Degrees as in farm_map: 0 = east, growing to the left, 90 = north.

const FASTEST := 90.0          # degrees a second; a quarter turn takes about 1.1 s, turning round about 2.1 s
const EASE := 240.0            # degrees a second, every second: how softly a turn begins, ends and comes to rest
const BRAKE := 500.0           # the same when it is turning too fast or the wrong way for a new direction
const SOFT := 5.0              # the last degrees: so many degrees a second for every degree that is left
const ROUND := 1.0             # so near to half a turn counts as turning round, and that always goes to the right
const STEP := 1.0 / 120.0      # seconds; a slow computer turns the same way as a fast one

var yaw := 90.0
var left := 0.0                # degrees still to turn, 0 at rest; over half a turn when it still swings the other way
var _rate := 0.0               # degrees a second
var _asked := NAN              # the direction it turns to, or NAN at rest


## Looks there at once.
func cut(to: float) -> void:
	yaw = to
	left = 0.0
	_rate = 0.0
	_asked = NAN


## The character walks towards `to`.
func turn(to: float, delta: float) -> void:
	if is_nan(_asked) or absf(wrapf(to - _asked, -180.0, 180.0)) > 0.01:
		_asked = to
		left = wrapf(to - yaw, -180.0, 180.0)      # the shorter way, and kept to until there is a new direction
		if left > 180.0 - ROUND:
			left -= 360.0
	_move(delta, func(): return signf(left) * minf(FASTEST, _speed(absf(left))))


## The character stands or the game is stopped.
func rest(delta: float) -> void:
	_asked = NAN
	_move(delta, func(): return 0.0)
	left = 0.0


func _move(delta: float, wanted: Callable) -> void:
	var n := ceili(delta / STEP)
	for i in n:
		var dt := delta / n
		var to: float = wanted.call()
		var hard := not is_nan(_asked) and (absf(to) < absf(_rate) or to * _rate < 0.0)
		_rate = move_toward(_rate, to, (BRAKE if hard else EASE) * dt)
		left -= _rate * dt
		yaw = wrapf(yaw + _rate * dt, -180.0, 180.0)


## How fast it may turn with so many degrees left, to stop there without going past.
static func _speed(degrees: float) -> float:
	var end := EASE / (SOFT * SOFT)
	return SOFT * degrees if degrees < end else sqrt(2.0 * EASE * (degrees - end / 2.0))
