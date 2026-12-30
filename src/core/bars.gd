extends RefCounted
## FR-006..FR-008: the five horse bars (0-100) and what changes them. Rates are per second of game time.

const LOW := 25.0                 # FR-006 AC-5/AC-6 threshold
const BLINK_HZ := 0.5             # NFR-003: well under 3 flashes a second
const MOUNT_ENERGY := 10.0        # FR-013 AC-4
const STROKES := 12               # care strokes for ages 7+
const STROKES_SMALL := 8          # ages 3-6 (every stroke counts)
const TREAT_WINDOW := 600.0       # FR-008 AC-3: 10 minutes
const TREATS_OK := 3
const COLIC_SECONDS := 180.0      # FR-008 AC-4: 3 minutes

const BASE := {"food": 0.04, "water": 0.05, "clean": 0.02}
const OUT_ENERGY := 0.02
const STALL_ENERGY := 0.03        # resting in the stall restores energy
const MOOD_FALL := 0.1
const GAIT_INDEX := {"halt": 0, "walk": 1, "trot": 2, "canter": 3}
const CARE := {"brush": {"clean": 30.0, "mood": 5.0}, "comb": {"clean": 15.0, "mood": 10.0},
	"hooves": {"clean": 15.0, "mood": 3.0}}


## mode: "stall", "out" (outside, not ridden) or "ride".
static func step(b: Dictionary, mode: String, gait: String, dt: float) -> void:
	var extra := 1.5 if mode == "ride" else 1.0
	b["food"] -= BASE["food"] * extra * dt
	b["water"] -= BASE["water"] * extra * dt
	match mode:
		"ride":
			var g: int = GAIT_INDEX.get(gait, 0)
			b["energy"] -= (0.06 + 0.04 * g) * dt
			b["clean"] -= (0.04 + 0.02 * g) * dt
		"stall":
			b["energy"] += STALL_ENERGY * dt
			b["clean"] -= BASE["clean"] * dt
		_:
			b["energy"] -= OUT_ENERGY * dt
			b["clean"] -= BASE["clean"] * dt
	if b["food"] < LOW or b["water"] < LOW or b["energy"] < LOW or b["clean"] < LOW:
		b["mood"] -= MOOD_FALL * dt
	_clamp(b)


static func apply_care(b: Dictionary, action: String) -> void:
	for k in CARE.get(action, {}):
		b[k] += CARE[action][k]
	_clamp(b)


static func apply_food(b: Dictionary) -> void:
	b["food"] += 40.0
	_clamp(b)


static func apply_water(b: Dictionary) -> void:
	b["water"] += 50.0
	_clamp(b)


static func apply_treat(b: Dictionary) -> void:
	b["mood"] += 15.0
	b["food"] += 2.0
	_clamp(b)


static func _clamp(b: Dictionary) -> void:
	for k in b:
		b[k] = clampf(float(b[k]), 0.0, 100.0)
