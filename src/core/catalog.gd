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
const GRAPHICS := ["low", "medium", "high", "custom"]
## FR-039: what a parent can choose for each part of the 3D picture (resolution in percent of the screen), and what the levels mean.
const PART_CHOICES := {"resolution": [50, 60, 75, 85, 100, 125, 150], "shadows": ["off", "low", "medium", "high"], "smoothing": [0, 2, 4],
	"grass": ["low", "medium", "high"]}
const LEVEL_PARTS := {"low": {"resolution": 60, "shadows": "low", "smoothing": 0, "grass": "low"},
	"medium": {"resolution": 85, "shadows": "medium", "smoothing": 4, "grass": "medium"},
	"high": {"resolution": 100, "shadows": "high", "smoothing": 4, "grass": "high"}}
const WINDOW_SIZES := ["1024x576", "1280x720", "1600x900", "1920x1080", "2560x1440"]
const CONTROLS := ["walk", "ride", "jump", "menu", "press", "care", "skip", "pause"]      # the rows of the page of controls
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
## Body and mane/tail colours of the model (FR-030 AC-5). In sunlight they look lighter than these numbers.
const COAT_RGB := {
	"bay": Color(0.27, 0.125, 0.06), "chestnut": Color(0.43, 0.175, 0.07), "grey": Color(0.40, 0.40, 0.41),
	"dun": Color(0.58, 0.41, 0.21), "black": Color(0.055, 0.05, 0.052), "white": Color(0.79, 0.765, 0.71),
}
const HAIR_RGB := {
	"bay": Color(0.045, 0.036, 0.032), "chestnut": Color(0.36, 0.15, 0.06), "grey": Color(0.66, 0.66, 0.65),
	"dun": Color(0.05, 0.04, 0.032), "black": Color(0.03, 0.028, 0.03), "white": Color(0.90, 0.87, 0.80),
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
