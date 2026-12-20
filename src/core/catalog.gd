extends RefCounted
## Fixed game data (requirements v1): age groups, faces, coats, places, courses, menus.
## Pure constants, no state.

const AGE_GROUPS := ["3-4", "5-6", "7-9", "10-12", "13+"]
const SMALL := ["3-4", "5-6"]
const LETTER_CASES := ["upper", "lower", "cursive"]
const GENDERS := ["boy", "girl"]
const PLACES := ["stall", "paddock", "arena", "meadow"]
const OUTSIDE_GATE := ["arena", "meadow"]
const BARS := ["food", "water", "energy", "clean", "mood"]
const NEEDS := {"food": "food", "water": "water", "energy": "energy", "clean": "clean"}
const CARE_ACTIONS := ["brush", "comb", "hooves"]
const FEEDS := ["hay", "oats"]
const TREATS := ["carrot", "apple", "bread_crust", "sugar_cube", "swede"]
const REMINDER_OPTIONS := [0, 15, 30, 45, 60]
const GRAPHICS := ["low", "medium", "high"]
const EXPLAIN_TOPICS := ["care", "gate", "riding", "helmet"]
const MAX_PROFILES := 4
const NAME_MAX := 20

## FR-002 AC-3: 8 prepared faces that differ in skin and hair.
const FACES := [
	{"id": "face1", "skin": "light", "hair": "blond"},
	{"id": "face2", "skin": "light", "hair": "brown"},
	{"id": "face3", "skin": "light", "hair": "red"},
	{"id": "face4", "skin": "medium", "hair": "black"},
	{"id": "face5", "skin": "medium", "hair": "brown"},
	{"id": "face6", "skin": "dark", "hair": "black"},
	{"id": "face7", "skin": "dark", "hair": "curly"},
	{"id": "face8", "skin": "light", "hair": "curly"},
]

## FR-005 AC-3: six real coat colours (kõrb, raudjas, hallik, kõrvik, must, valge).
const COATS := ["bay", "chestnut", "grey", "dun", "black", "white"]
const COAT_RGB := {
	"bay": Color(0.45, 0.26, 0.13), "chestnut": Color(0.62, 0.32, 0.15), "grey": Color(0.66, 0.66, 0.68),
	"dun": Color(0.80, 0.66, 0.42), "black": Color(0.10, 0.09, 0.09), "white": Color(0.93, 0.92, 0.89),
}

## FR-014 jump window (± seconds) per age group.
const JUMP_WINDOW := {"3-4": 0.60, "5-6": 0.60, "7-9": 0.35, "10-12": 0.25, "13+": 0.18}
## FR-014 AC-4: the obstacle glows for these groups.
const GLOW_GROUPS := ["3-4", "5-6", "7-9"]
## FR-015 target times.
const TARGET_TIME := {
	"pony": {"7-9": 60.0, "10-12": 50.0, "13+": 45.0},
	"meadow": {"7-9": 90.0, "10-12": 75.0, "13+": 65.0},
}

## FR-015 courses. Distances in metres along the track; `segments` are [start_distance, heading_degrees].
const COURSES := {
	"pony": {
		"name_key": "course.pony", "location": "arena", "turns": 0,
		"obstacles": [12.0, 24.0, 36.0, 48.0], "heights_cm": [30, 35, 35, 40],
		"finish": 58.0, "segments": [[0.0, 0.0]],
	},
	"meadow": {
		"name_key": "course.meadow", "location": "meadow", "turns": 1,
		"obstacles": [15.0, 30.0, 45.0, 70.0, 85.0, 100.0], "heights_cm": [50, 50, 55, 55, 60, 60],
		"finish": 112.0, "segments": [[0.0, 0.0], [56.0, 90.0]],
	},
}

const AWARD_TIERS := {1: "bronze", 2: "silver", 3: "gold"}

const ICON_DIR := "res://assets/ui"


static func is_small(age_group: String) -> bool:
	return SMALL.has(age_group)


static func face_ids() -> Array:
	return FACES.map(func(f): return f["id"])
