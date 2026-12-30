extends RefCounted
## Mustangimaa logic facade (NFR-013). The 3D scenes and the UI drive the game only through these methods;
## the acceptance tests use the same methods headless. The contract is in tests/acceptance/README.md.

const Catalog = preload("res://src/core/catalog.gd")
const Texts = preload("res://src/core/texts.gd")
const MathTasks = preload("res://src/core/math_tasks.gd")
const Riding = preload("res://src/core/riding.gd")
const Store = preload("res://src/core/profile_store.gd")
const Schema = preload("res://src/core/profile_schema.gd")
const MachineSettings = preload("res://src/core/machine_settings.gd")
const GameLog = preload("res://src/core/game_log.gd")
const Bars = preload("res://src/core/bars.gd")
const Mathprog = preload("res://src/core/math_progress.gd")

const GAME_SCREENS := ["farm", "gate", "ride"]
const TRAVEL_SECONDS := 3.0
const AUTOSAVE_DELAY := 1.0
const PERIODIC_SAVE := 60.0
const SIGNAL_REPEAT := 15.0
const PRAISE_KEYS := ["praise.1", "praise.2", "praise.3", "praise.4", "praise.5", "praise.6", "praise.7", "praise.8"]
const BUSES := {"volume_music": "Music", "volume_sfx": "SFX", "volume_voice": "Voice"}

var _exe_dir := ""
var _docs_dir := ""
var _clock: Callable
var _rng := RandomNumberGenerator.new()
var _base_dir := ""
var _save_dir := ""
var _store: Store
var _log: GameLog
var _machine: MachineSettings
var _display: Callable        # answers what the screen is like; empty: the system does

var _profiles := {}          # id -> {profile, from_backup}
var _unreadable := []
var _screen := "start"
var _cur_id := ""
var _cur := {}
var _events := []
var _voice := []             # [{key, left, explain}], the one voice channel (FR-019 AC-5)
var _voice_length := Callable()   # key -> seconds of its voice file (set by the game; empty in headless tests)
var _travel := {}
var _save_due := -1.0
var _since_save := 0.0
var _ride: Riding = null
var _mounted := false
var _last_result := {}
var _gate := {}
var _last_sig := {}
var _parent := {}
var _last_pair := ""
var _settings_back := "start"
var _pause_back := ""
var _controls_back := "start"
var _reminder_back := "farm"
var _delete_id := ""
var _session_time := 0.0
var _signal_timers := {}
var _praise_bag := []
var _care := {}


func _init(config: Dictionary = {}) -> void:
	_exe_dir = str(config.get("exe_dir", OS.get_executable_path().get_base_dir())).replace("\\", "/")
	_docs_dir = str(config.get("documents_dir", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS))).replace("\\", "/")
	_clock = config.get("clock", Callable(self, "_system_clock"))
	_voice_length = config.get("voice_length", Callable())
	_display = config.get("display", Callable())
	if config.has("seed"):
		_rng.seed = int(config["seed"])
	else:
		_rng.randomize()


func _system_clock() -> float:
	return Time.get_unix_time_from_system()


# ================================================================ start-up

func start() -> void:
	_choose_folders()
	_log = GameLog.new(_base_dir)
	_machine = MachineSettings.new(_base_dir, _display)
	_machine.load_file()
	_ensure_buses()
	_apply_volumes()
	_store = Store.new(_save_dir)
	for id in _store.candidate_ids():
		var r := _store.load_profile(id)
		if r.is_empty():
			_store.quarantine(id)
			_unreadable.append(id)
			write_log("a profile file could not be read and was renamed to .rikutud")
		else:
			_profiles[id] = r
	_screen = "profile_create" if _profiles.is_empty() and _unreadable.is_empty() else "start"
	if _profiles.size() >= Catalog.MAX_PROFILES:
		_say("start.full")
	write_log("game started")


func _choose_folders() -> void:
	var exe_save := _exe_dir + "/save"
	if Store.folder_writable(exe_save):
		_base_dir = _exe_dir
		_save_dir = exe_save
	else:
		_base_dir = _docs_dir + "/Mustangimaa"
		_save_dir = _base_dir + "/save"
		DirAccess.make_dir_recursive_absolute(_save_dir)


func _ensure_buses() -> void:
	for key in BUSES:
		var name: String = BUSES[key]
		if AudioServer.get_bus_index(name) < 0:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, name)
			AudioServer.set_bus_send(idx, "Master")


func _apply_volumes() -> void:
	for key in BUSES:
		var idx := AudioServer.get_bus_index(BUSES[key])
		var v := float(_machine.volumes[key])
		AudioServer.set_bus_mute(idx, v <= 0.0)
		AudioServer.set_bus_volume_db(idx, -80.0 if v <= 0.0 else linear_to_db(v / 100.0))


# ================================================================ time, events, voice

func screen() -> String:
	return _screen


func advance(seconds: float) -> void:
	if seconds <= 0.0 or _screen == "quit":
		return
	_voice_step(seconds)
	if _cur_id == "":
		return
	if GAME_SCREENS.has(_screen):
		_game_step(seconds)
	if _screen == "farm":
		_travel_step(seconds)
	if _save_due >= 0.0:
		_save_due -= seconds
		if _save_due <= 0.0:
			_save_now()
	_since_save += seconds
	if _since_save >= PERIODIC_SAVE:
		_save_now()


func _game_step(dt: float) -> void:
	_cur["play_time"] += dt
	_cur["math"]["stage_play_time"] += dt
	_session_time += dt
	var sel := _selected()
	for h in _cur["horses"]:
		var mode := "stall"
		if h == sel:
			mode = "ride" if _mounted else ("stall" if _cur["horse_location"] == "stall" else "out")
		Bars.step(h["bars"], mode, _ride.gait if _mounted else "halt", dt)
		if h["colic_until"] > 0.0 and _cur["play_time"] >= h["colic_until"]:
			h["colic_until"] = 0.0
			_mark_dirty()
	_signals_step(sel, dt)
	if _screen == "ride" and _mounted:
		for e in _ride.step(dt):
			_on_ride_event(e)
	_reminder_check()


func drain_events() -> Array:
	var out := _events
	_events = []
	return out


func _emit(e: Dictionary) -> void:
	_events.append(e)


func _voice_step(dt: float) -> void:
	if _voice.is_empty():
		return
	_voice[0]["left"] -= dt
	if _voice[0]["left"] <= 0.0:
		_voice.pop_front()


func _voice_play(keys: Array, interrupt := true, explain := false) -> void:
	if interrupt:
		_voice.clear()
	for k in keys:
		# The text-length estimate is the minimum; a longer recording is never cut off.
		var secs := 0.6 + 0.065 * Texts.raw(k).length()
		if _voice_length.is_valid():
			secs = maxf(secs, float(_voice_length.call(k)) + 0.2)
		_voice.append({"key": k, "left": secs, "explain": explain})


## A voice message: always spoken (praise-like messages, the horse talking, kind warnings).
func _say(key: String) -> void:
	_voice_play([key])
	_emit({"type": "say", "key": key})


## Screen texts: spoken only when the profile has read-aloud on (FR-019 AC-1). on_screen: the text is shown already,
## so nobody needs to show it once more as a message.
func _read(keys: Array, interrupt := true) -> void:
	if _cur.is_empty() or not _cur["read_aloud"] or keys.is_empty():
		return
	_voice_play(keys, interrupt)
	for k in keys:
		_emit({"type": "say", "key": k, "on_screen": true})


## FR-018 AC-3: a short first-time explanation; returns true when it started.
func _explain(topic: String) -> bool:
	if _cur.is_empty() or _cur["explained"].has(topic):
		return false
	_cur["explained"].append(topic)
	var key := "explain." + topic
	_voice_play([key], true, true)
	_emit({"type": "explain", "topic": topic, "key": key})
	_mark_dirty()
	return true


func _praise() -> void:
	if _praise_bag.is_empty():
		_praise_bag = PRAISE_KEYS.duplicate()
		for i in range(_praise_bag.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var tmp = _praise_bag[i]
			_praise_bag[i] = _praise_bag[j]
			_praise_bag[j] = tmp
	var key: String = _praise_bag.pop_back()
	_voice_play([key])
	_emit({"type": "praise", "key": key})


func speak(key: String) -> void:
	if not Texts.has_key(key):
		return
	_voice_play([key])
	_emit({"type": "say", "key": key})


## The speaker button of a text made of several parts (FR-019 AC-3): reads them one after the other, also when
## read-aloud is off. The parts are on the screen already, so there is no event.
func speak_all(keys: Array) -> void:
	_voice_play(keys.filter(Texts.has_key))


## FR-019 AC-2: is a control's name read when it gets focus or the mouse rests on it? With a profile its read-aloud
## setting decides. Before a profile exists (start screen, new-player form) a child who cannot read yet could not
## turn it on, so names are read unless the form's own read-aloud choice (`form_choice`, null = not chosen) is off.
func names_read_aloud(form_choice = null) -> bool:
	if not _cur.is_empty():
		return bool(_cur["read_aloud"])
	return true if form_choice == null else bool(form_choice)


## Reads a control's name (FR-019 AC-2). Unlike speak(), no text is shown: the name is already on the screen.
## A first explanation is heard only once in the game, so a name waits until it is over or skipped.
## name: a text key, or several that make up the name ("veerand" + "neli").
func speak_name(name) -> void:
	var keys: Array = (name if name is Array else [name]).filter(Texts.has_key)
	if keys.is_empty():
		return
	var explaining := _voice.filter(func(v): return v["explain"])
	_voice_play(keys)
	_voice = explaining + _voice


func speaking() -> Array:
	return [] if _voice.is_empty() else [_voice[0]["key"]]


func skip_explanation() -> void:
	while not _voice.is_empty() and _voice[0]["explain"]:
		_voice.pop_front()


func request_quit() -> void:
	if _cur_id != "":
		_save_now()
	write_log("game closed")
	if _log != null:
		_log.close()
	_screen = "quit"


# ================================================================ texts

func text(key: String, params := {}) -> String:
	return Texts.format_case(Texts.fill(Texts.raw(key), params), _letter_case())


func format_case(s: String, letter_case: String) -> String:
	return Texts.format_case(s, letter_case)


func font_path(letter_case: String) -> String:
	return Texts.font_path(letter_case)


func _letter_case() -> String:
	return "lower" if _cur.is_empty() else str(_cur["letter_case"])


func name_hint_key() -> String:
	return "name.hint"


func letter_cases() -> Array:
	return Catalog.LETTER_CASES.duplicate()


func default_read_aloud(age_group: String) -> bool:
	return Catalog.is_small(age_group)


func avatar_options() -> Dictionary:
	return {"genders": Catalog.GENDERS.duplicate(), "faces": Catalog.FACES.duplicate(true)}


func age_groups() -> Array:
	return Catalog.AGE_GROUPS.map(func(g): return {"id": g, "icon": "%s/age/%s.svg" % [Catalog.ICON_DIR, g.replace("+", "plus")]})


# ================================================================ profiles

func start_screen() -> Dictionary:
	var ids := _profiles.keys()
	ids.sort_custom(func(a, b): return _profiles[a]["profile"]["last_played"] > _profiles[b]["profile"]["last_played"])
	var list := []
	for id in ids.slice(0, Catalog.MAX_PROFILES):
		var p: Dictionary = _profiles[id]["profile"]
		list.append({"id": id, "name": p["name"], "avatar": p["avatar"].duplicate(), "readable": true, "message_key": ""})
	for id in _unreadable:
		list.append({"id": id, "name": "", "avatar": {"gender": "", "face": ""}, "readable": false,
			"message_key": "start.unreadable"})
	var room := _profiles.size() < Catalog.MAX_PROFILES
	return {"profiles": list, "new_player_button": room, "message_key": "" if room else "start.full"}


func select_profile(id: String) -> bool:
	if not _profiles.has(id) or _screen == "quit":
		return false
	if _cur_id != "" and _cur_id != id:
		_close_profile()
	_open_profile(id)
	return true


func begin_new_profile() -> bool:
	if _profiles.size() >= Catalog.MAX_PROFILES or _screen == "quit":
		return false
	_close_profile()
	_screen = "profile_create"
	return true


## The way back from the new-player form to the start screen; there is none before the first player.
func can_cancel_new_profile() -> bool:
	return _screen == "profile_create" and not (_profiles.is_empty() and _unreadable.is_empty())


func cancel_new_profile() -> void:
	if can_cancel_new_profile():
		_screen = "start"


func validate_profile_name(name) -> Dictionary:
	var r := _check_name(name)
	if r["ok"]:
		var low: String = str(name).strip_edges().to_lower()
		for id in _profiles:
			if _profiles[id]["profile"]["name"].to_lower() == low:
				return {"ok": false, "reason": "duplicate", "message_key": "name.duplicate"}
	return r


func _check_name(name) -> Dictionary:
	if typeof(name) != TYPE_STRING:
		return {"ok": false, "reason": "invalid_chars", "message_key": "name.invalid_chars"}
	var s: String = name.strip_edges()
	if s.is_empty():
		return {"ok": false, "reason": "empty", "message_key": "name.empty"}
	if s.length() > Catalog.NAME_MAX:
		return {"ok": false, "reason": "too_long", "message_key": "name.too_long"}
	if not Schema.name_chars_ok(s):
		return {"ok": false, "reason": "invalid_chars", "message_key": "name.invalid_chars"}
	return {"ok": true, "reason": "", "message_key": ""}


func create_profile(data: Dictionary) -> Dictionary:
	if _screen != "profile_create" or _profiles.size() >= Catalog.MAX_PROFILES:
		return {"ok": false, "id": "", "reason": "not_allowed"}
	var check := validate_profile_name(data.get("name"))
	if not check["ok"]:
		return {"ok": false, "id": "", "reason": check["reason"]}
	var age = data.get("age_group")
	var read = data.get("read_aloud", default_read_aloud(str(age)))
	if not Catalog.AGE_GROUPS.has(age) or not Catalog.GENDERS.has(data.get("gender")) \
			or not Catalog.face_ids().has(data.get("face")) or not Catalog.LETTER_CASES.has(data.get("letter_case")) \
			or typeof(read) != TYPE_BOOL:
		return {"ok": false, "id": "", "reason": "invalid"}
	var id := "p" + Crypto.new().generate_random_bytes(8).hex_encode()
	var p := _new_profile(str(data["name"]).strip_edges(), data, read)
	_profiles[id] = {"profile": p, "from_backup": false}
	_open_profile(id)
	_save_now()
	return {"ok": true, "id": id, "reason": ""}


func _new_profile(name: String, data: Dictionary, read: bool) -> Dictionary:
	return {
		"format": Schema.FORMAT, "name": name, "avatar": {"gender": data["gender"], "face": data["face"]},
		"age_group": data["age_group"], "letter_case": data["letter_case"], "read_aloud": read,
		"reminder_minutes": 0, "last_played": float(_clock.call()), "play_time": 0.0,
		"location": "stall", "horse_location": "stall", "selected_horse": "h1",
		"horses": [_new_horse("h1", "pony", 1), _new_horse("h2", "horse", 2)],
		"math": Mathprog.fresh(), "meadow_unlocked": false, "pony_finishes": 0, "best": {}, "awards": [],
		"explained": [],
	}


func _new_horse(id: String, type: String, stall: int) -> Dictionary:
	return {"id": id, "type": type, "name": "", "coat": "bay", "stall": stall,
		"bars": {"food": 80.0, "water": 80.0, "energy": 90.0, "clean": 70.0, "mood": 80.0},
		"treats": [], "colic_until": 0.0}


func profile() -> Dictionary:
	if _cur.is_empty():
		return {}
	return {"id": _cur_id, "name": _cur["name"], "avatar": _cur["avatar"].duplicate(), "age_group": _cur["age_group"],
		"letter_case": _cur["letter_case"], "read_aloud": _cur["read_aloud"]}


func _open_profile(id: String) -> void:
	_cur_id = id
	_cur = _profiles[id]["profile"]
	_cur["last_played"] = float(_clock.call())
	_ride = Riding.new(_cur["age_group"])
	_mounted = false
	_travel = {}
	_gate = {}
	_care = {}
	_last_result = {}
	_session_time = 0.0
	_signal_timers = {}
	_since_save = 0.0
	_screen = "farm"
	_read(naming_speech())


func _close_profile() -> void:
	if _cur_id == "":
		return
	_save_now()
	_voice.clear()      # what was read to this player is not read on to the next one (CODE-33)
	_cur_id = ""
	_cur = {}
	_mounted = false
	_gate = {}
	_care = {}
	_travel = {}


func _mark_dirty() -> void:
	if _save_due < 0.0:
		_save_due = AUTOSAVE_DELAY


func _save_now() -> void:
	_save_due = -1.0
	_since_save = 0.0
	if _cur_id == "" or not _profiles.has(_cur_id):
		return
	_cur["last_played"] = float(_clock.call())
	var entry: Dictionary = _profiles[_cur_id]
	if _store.save(_cur_id, _cur, entry["from_backup"]):
		entry["from_backup"] = false
	else:
		write_log("profile could not be saved")


func save_dir() -> String:
	return _save_dir


# ================================================================ farm and horses

func location() -> String:
	return "" if _cur.is_empty() else str(_cur["location"])


func where_to_go_options() -> Array:
	if _cur.is_empty() or not Catalog.is_small(_cur["age_group"]):
		return []
	return Catalog.PLACES.duplicate()


func travel_to(place) -> bool:
	if not _can_walk() or not Catalog.PLACES.has(place):
		return false
	_care = {}
	_travel = {} if place == _cur["location"] else {"to": place, "left": TRAVEL_SECONDS, "horse": false}
	return true


func lead_horse_to(place) -> bool:
	if not _can_walk() or not Catalog.PLACES.has(place):
		return false
	_care = {}
	if place == _cur["location"] and place == _cur["horse_location"]:
		_travel = {}
		return true
	if Catalog.OUTSIDE_GATE.has(place):
		if _cur["location"] != "paddock":
			return false
		_travel = {}
		_cur["horse_location"] = "paddock"
		_open_gate(place)
		return true
	_travel = {"to": place, "left": TRAVEL_SECONDS, "horse": true}
	return true


## FR-004 AC-1: the player's character walked into a place on the farm (the 3D world decides where the places are).
## The horse stays where it is; only leading (lead_horse_to) takes it along. Ignored during a trip.
func arrive_on_foot(place) -> bool:
	if not _can_walk() or not _travel.is_empty() or not Catalog.PLACES.has(place):
		return false
	if place != _cur["location"]:
		_care = {}
		_cur["location"] = place
		_mark_dirty()
	return true


## The trip started by travel_to or lead_horse_to: {to, horse, progress 0..1}, or {} when there is none.
func travel_state() -> Dictionary:
	if _travel.is_empty():
		return {}
	return {"to": _travel["to"], "horse": _travel["horse"],
		"progress": clampf(1.0 - float(_travel["left"]) / TRAVEL_SECONDS, 0.0, 1.0)}


func horse_location() -> String:
	return "" if _cur.is_empty() else str(_cur["horse_location"])


func _can_walk() -> bool:
	return not _cur.is_empty() and _screen == "farm" and not _mounted


func _travel_step(dt: float) -> void:
	if _travel.is_empty():
		return
	_travel["left"] -= dt
	if _travel["left"] > 0.0:
		return
	_cur["location"] = _travel["to"]
	if _travel["horse"]:
		_cur["horse_location"] = _travel["to"]
	_travel = {}


func horses() -> Array:
	if _cur.is_empty():
		return []
	return _cur["horses"].map(func(h): return {"id": h["id"], "type": h["type"], "name": h["name"],
		"coat": h["coat"], "stall": int(h["stall"])})


func horses_needing_name() -> Array:
	if _cur.is_empty():
		return []
	return _cur["horses"].filter(func(h): return h["name"] == "").map(func(h): return h["id"])


## The question for the next horse without a name, as texts to read aloud (FR-019 AC-1); empty when all have one.
func naming_speech() -> Array:
	var need := horses_needing_name()
	return [] if need.is_empty() else ["horse.name_title", "horse." + str(_horse(need[0])["type"]), "name.hint", "horse.coat_title"]


func _horse(id: String) -> Dictionary:
	if _cur.is_empty():
		return {}
	for h in _cur["horses"]:
		if h["id"] == id:
			return h
	return {}


func _selected() -> Dictionary:
	return {} if _cur.is_empty() else _horse(_cur["selected_horse"])


func suggested_horse_name(id: String) -> String:
	var h := _horse(id)
	return "" if h.is_empty() else Texts.raw("horse.suggest.%s" % h["type"])


func name_horse(id: String, name) -> Dictionary:
	var h := _horse(id)
	if h.is_empty():
		return {"ok": false, "reason": "unknown_horse", "message_key": "msg.try_again"}
	var r := _check_name(name)
	if r["ok"]:
		h["name"] = str(name).strip_edges()
		_mark_dirty()
		_read(naming_speech())
	return r


func coat_colors() -> Array:
	return Catalog.COATS.map(func(c): return {"id": c, "name_key": "coat.%s" % c})


func set_coat(horse_id: String, coat_id) -> bool:
	var h := _horse(horse_id)
	if h.is_empty() or not Catalog.COATS.has(coat_id):
		return false
	h["coat"] = coat_id
	_mark_dirty()
	return true


func select_horse(id: String) -> bool:
	if _horse(id).is_empty() or _mounted or _screen != "farm":
		return false
	if _cur["selected_horse"] != id:
		_cur["selected_horse"] = id
		_cur["horse_location"] = "stall"
		_care = {}
		_mark_dirty()
	return true


func selected_horse() -> String:
	return "" if _cur.is_empty() else str(_cur["selected_horse"])


func bars(horse_id := "") -> Dictionary:
	var h := _horse(horse_id if horse_id != "" else selected_horse())
	return {} if h.is_empty() else h["bars"].duplicate()


func bar_icons() -> Dictionary:
	var out := {}
	for b in Catalog.BARS:
		out[b] = "%s/bars/%s.svg" % [Catalog.ICON_DIR, b]
	return out


func bar_indicator(bar: String) -> Dictionary:
	var v := float(bars().get(bar, 100.0))
	return {"blinking": v < Bars.LOW, "blink_hz": Bars.BLINK_HZ if v < Bars.LOW else 0.0}


func horse_status(horse_id := "") -> Dictionary:
	var h := _horse(horse_id if horse_id != "" else selected_horse())
	var ill: bool = not h.is_empty() and h["colic_until"] > _cur["play_time"]
	return {"colic": ill, "resting": ill}


## Test hook (tests/acceptance/README.md). Works only in debug builds; the release exe ignores it.
func debug_set_bar(horse_id: String, bar: String, value: float) -> void:
	if not OS.is_debug_build():
		return
	var h := _horse(horse_id)
	if not h.is_empty() and Catalog.BARS.has(bar):
		h["bars"][bar] = clampf(value, 0.0, 100.0)


func _signals_step(h: Dictionary, dt: float) -> void:
	if h.is_empty():
		return
	for need in Catalog.NEEDS:
		if float(h["bars"][need]) >= Bars.LOW:
			_signal_timers[need] = 0.0
			continue
		_signal_timers[need] = float(_signal_timers.get(need, 0.0)) - dt
		if _signal_timers[need] <= 0.0:
			_signal_timers[need] = SIGNAL_REPEAT
			_emit({"type": "horse_signal", "horse_id": h["id"], "need": need})


# ================================================================ care

func _in_stall_with_horse() -> bool:
	return not _cur.is_empty() and _screen == "farm" and not _mounted and _travel.is_empty() \
		and _cur["location"] == "stall" and _cur["horse_location"] == "stall"


func begin_care(action) -> bool:
	if not Catalog.CARE_ACTIONS.has(action) or not _in_stall_with_horse():
		return false
	_care = {"action": action, "count": 0}
	if not _explain("care"):
		_read(["care.stroke"])
	return true


func care_stroke(over_horse: bool) -> float:
	if _care.is_empty():
		return 0.0
	var small := Catalog.is_small(_cur["age_group"])
	if over_horse or small:
		_care["count"] += 1
	var progress := minf(1.0, float(_care["count"]) / float(Bars.STROKES_SMALL if small else Bars.STROKES))
	if progress >= 1.0:
		var h := _selected()
		Bars.apply_care(h["bars"], _care["action"])
		_care = {}
		_cared(h, "groom")
	return progress


## The grooming that is going on: its action, or "" (the 3D view brings the horse out for it).
func care_action() -> String:
	return str(_care.get("action", ""))


## cause ("groom", "food", "water" or "treat") tells the 3D view what the horse does now; the rules do not use it.
func _cared(h: Dictionary, cause: String) -> void:
	_emit({"type": "horse_reaction", "horse_id": h["id"], "kind": "content", "cause": cause})
	_praise()
	_mark_dirty()


func feed(item) -> bool:
	if not (Catalog.FEEDS.has(item) or Catalog.TREATS.has(item)) or not _in_stall_with_horse():
		return false
	var h := _selected()
	if Catalog.FEEDS.has(item):
		Bars.apply_food(h["bars"])
		_cared(h, "food")
		return true
	var now: float = _cur["play_time"]
	var recent: Array = h["treats"].filter(func(t): return t > now - Bars.TREAT_WINDOW)
	if recent.size() >= Bars.TREATS_OK:
		h["colic_until"] = now + Bars.COLIC_SECONDS
		_say("msg.too_many_treats")
	recent.append(now)
	h["treats"] = recent.slice(-10)
	Bars.apply_treat(h["bars"])
	_emit({"type": "horse_reaction", "horse_id": h["id"], "kind": "happy", "cause": "treat"})
	_mark_dirty()
	return true


func fill_water() -> bool:
	if not _in_stall_with_horse():
		return false
	var h := _selected()
	Bars.apply_water(h["bars"])
	_cared(h, "water")
	return true


# ================================================================ math gate

func stage_count(age_group: String) -> int:
	return MathTasks.stage_count(age_group)


func stage_name_key(age_group: String, stage: int) -> String:
	return MathTasks.stage_name_key(age_group, stage)


## Pure generator; never returns the same task twice in a row for one stage (FR-010 AC-2).
func generate_task(age_group: String, stage: int) -> Dictionary:
	var k := "%s/%d" % [age_group, stage]
	var t := {}
	for i in 20:
		t = MathTasks.generate(age_group, stage, _rng)
		if _signature(t) != _last_sig.get(k, ""):
			break
	_last_sig[k] = _signature(t)
	return t


func _signature(t: Dictionary) -> String:
	var c := t.duplicate(true)
	c.erase("hint")
	return var_to_str(c)


func _open_gate(dest: String) -> void:
	var age: String = _cur["age_group"]
	Mathprog.maybe_promote(_cur["math"], MathTasks.stage_count(age))
	var m: Dictionary = _cur["math"]
	var stage: int = m["stage"]
	if m["mixed"]:
		stage = _rng.randi_range(1, MathTasks.stage_count(age))
	var task := generate_task(age, stage)
	task["hint"] = Mathprog.hint_needed(m)
	_gate = {"dest": dest, "task": task, "attempts": 0}
	_screen = "gate"
	var explained := _explain("gate")
	_read(task["speech"], not explained)


func current_task() -> Dictionary:
	return {} if _gate.is_empty() else _gate["task"].duplicate(true)


func math_progress() -> Dictionary:
	if _cur.is_empty():
		return {}
	var m: Dictionary = _cur["math"]
	return {"age_group": _cur["age_group"], "stage": m["stage"], "stage_play_time": m["stage_play_time"],
		"recent": m["recent"].duplicate(), "solved": m["solved"]}


func answer_choice(index) -> Dictionary:
	if _screen != "gate" or _gate.is_empty():
		return _result(false, false, "")
	var ch: Array = _gate["task"]["choices"]
	if typeof(index) != TYPE_INT or index < 0 or index >= ch.size():
		return _result(false, true, "gate.choose")
	return _answer(ch[index] == _gate["task"]["answer"])


func answer_typed(text) -> Dictionary:
	if _screen != "gate" or _gate.is_empty() or typeof(text) != TYPE_STRING:
		return _result(false, false, "")
	var v = Mathprog.parse_typed(text, _gate["task"])
	if v == null:
		_read(["gate.type_number"])
		return _result(false, true, "gate.type_number")
	return _answer(v == _gate["task"]["answer"])


func _result(correct: bool, retry: bool, hint_key: String) -> Dictionary:
	return {"correct": correct, "retry": retry, "hint_key": hint_key, "show_solution": false,
		"solution_steps": [], "gate_open": false}


func _answer(correct: bool) -> Dictionary:
	var task: Dictionary = _gate["task"]
	if correct:
		Mathprog.record(_cur["math"], _gate["attempts"] == 0)
		var dest: String = _gate["dest"]
		_gate = {}
		_cur["location"] = dest
		_cur["horse_location"] = dest
		_screen = "farm"
		_praise()
		_mark_dirty()
		var r := _result(true, false, "")
		r["gate_open"] = true
		return r
	_gate["attempts"] += 1
	if _gate["attempts"] >= 3:
		var steps := Mathprog.solution_steps(task)
		_read(["gate.solution"] + steps)
		var r2 := _result(false, true, "gate.solution")
		r2["show_solution"] = true
		r2["solution_steps"] = steps
		return r2
	var hint := "hint.1" if _gate["attempts"] == 1 else "hint.2"
	_read([hint])
	return _result(false, true, hint)


func math_overview() -> Array:
	if _screen != "settings":
		return []
	var out := []
	for id in _profiles:
		var p: Dictionary = _profiles[id]["profile"]
		var m: Dictionary = p["math"]
		out.append({"profile_id": id, "name": p["name"], "age_group": p["age_group"], "stage": m["stage"],
			"stage_name_key": MathTasks.stage_name_key(p["age_group"], m["stage"]), "solved": m["solved"],
			"recent20_percent": Mathprog.percent(m["history"]), "total_play_time": p["play_time"]})
	return out


# ================================================================ riding

func can_mount() -> Dictionary:
	var h := _selected()
	if h.is_empty():
		return {"ok": false, "reason": "no_horse", "message_key": "msg.try_again"}
	if horse_status()["colic"]:
		return {"ok": false, "reason": "colic", "message_key": "mount.colic"}
	if float(h["bars"]["energy"]) < Bars.MOUNT_ENERGY:
		return {"ok": false, "reason": "tired", "message_key": "mount.tired"}
	return {"ok": true, "reason": "", "message_key": ""}


func mount() -> Dictionary:
	var r := can_mount()
	if r["ok"] and (_screen != "farm" or _mounted or not Catalog.OUTSIDE_GATE.has(_cur["location"]) \
			or _cur["horse_location"] != _cur["location"] or not _travel.is_empty()):
		r = {"ok": false, "reason": "place", "message_key": "mount.place"}
	if not r["ok"]:
		if r["message_key"] != "" and not _cur.is_empty():
			_say(r["message_key"])
		return r
	_mounted = true
	_last_result = {}      # a result belongs to its own ride: another course starts with its own menu (FR-016)
	_ride = Riding.new(_cur["age_group"])
	_screen = "ride"
	var explained := _explain("helmet")
	for id in Catalog.COURSES:
		if Catalog.COURSES[id]["location"] == _cur["location"] and not course_unlocked(id):
			_read(["course.locked"], not explained)
	return r


func dismount() -> void:
	if not _mounted:
		return
	_ride.stop()
	_mounted = false
	_screen = "farm"


func rider_state() -> Dictionary:
	return {"mounted": _mounted, "helmet": _mounted}


func courses() -> Array:
	var out := []
	for id in Catalog.COURSES:
		var c: Dictionary = Catalog.COURSES[id]
		out.append({"id": id, "name_key": c["name_key"], "location": c["location"], "obstacles": c["obstacles"].size(),
			"heights_cm": c["heights_cm"].duplicate(), "turns": c["turns"]})
	return out


func course_unlocked(id: String) -> bool:
	if id == "pony":
		return true
	return id == "meadow" and not _cur.is_empty() and bool(_cur["meadow_unlocked"])


func target_time(course_id: String, age_group: String) -> float:
	return float(Catalog.TARGET_TIME.get(course_id, {}).get(age_group, -1.0))


func jump_window(age_group: String) -> float:
	return float(Catalog.JUMP_WINDOW.get(age_group, 0.0))


func start_course(course_id: String) -> bool:
	if not _mounted or _screen != "ride" or not Catalog.COURSES.has(course_id) or not course_unlocked(course_id):
		return false
	if Catalog.COURSES[course_id]["location"] != _cur["location"]:
		return false
	_ride.start(course_id)
	_last_result = {}
	_explain("riding")
	return true


func ride_input(action: String, pressed := true) -> void:
	if not _mounted or _screen != "ride":
		return
	for e in _ride.input(action, pressed):
		_emit(e)
		if e["clean"]:
			_praise()


func ride_state() -> Dictionary:
	if _ride == null:
		return Riding.new("7-9").state()
	return _ride.state()


func _on_ride_event(e: Dictionary) -> void:
	match e["type"]:
		"_refusal":
			_voice_play(["ride.press_jump"])
			_emit({"type": "refusal", "key": "ride.press_jump"})
		"_finish":
			_finish_ride()


func _finish_ride() -> void:
	var course := _ride.course_id
	var time := roundf(_ride.elapsed * 10.0) / 10.0
	var stars := score_ride(course, _cur["age_group"], time, _ride.faults, float(_selected()["bars"]["mood"]))
	var n := stars.values().filter(func(s): return s).size()
	var tenths := int(roundf(time * 10.0))
	_last_result = {"course": course, "time": time, "time_text": "%d,%d" % [tenths / 10, tenths % 10],
		"faults": _ride.faults, "stars": stars, "star_count": n}
	_praise()
	_update_best(course, time, n, _ride.faults)
	_give_awards(course, n)
	if course == "pony":
		_cur["pony_finishes"] += 1
		if not _cur["meadow_unlocked"] and (n == 3 or _cur["pony_finishes"] >= 5):
			_cur["meadow_unlocked"] = true
			_emit({"type": "course_unlocked", "course": "meadow", "key": "course.meadow_unlocked"})
			_voice_play(["course.meadow_unlocked"], false)      # after the praise, not over it
			_emit({"type": "say", "key": "course.meadow_unlocked", "on_screen": true})      # shown for the event above
	_read(result_speech(), false)
	_mark_dirty()


## The last result as texts to read aloud (FR-015 AC-1): the time as it is shown ("9,7": "üheksa sekundit seitse", because
## there is no voice line for "koma"), faults, the stars that were won.
func result_speech() -> Array:
	if _last_result.is_empty():
		return []
	var tenths := roundi(float(_last_result["time"]) * 10.0)
	var out: Array = ["result.title", "ride.time"] + MathTasks.number_speech(tenths / 10) + ["ride.seconds"]
	if tenths % 10 > 0:
		out += MathTasks.number_speech(tenths % 10)
	out += ["ride.faults"] + MathTasks.number_speech(int(_last_result["faults"]))
	for s in _last_result["stars"]:
		if _last_result["stars"][s]:
			out.append("result.star." + s)
	return out


func score_ride(course_id: String, age_group: String, time: float, faults: int, mood: float) -> Dictionary:
	var target := target_time(course_id, age_group)
	return {"time": Catalog.is_small(age_group) or (target > 0.0 and time <= target), "clean": faults == 0,
		"mood": mood >= 50.0}


func _update_best(course: String, time: float, stars: int, faults: int) -> void:
	var key := "%s/%s" % [selected_horse(), course]
	var old: Dictionary = _cur["best"].get(key, {})
	if old.is_empty() or stars > old["star_count"] or (stars == old["star_count"] and time < old["time"]):
		_cur["best"][key] = {"time": time, "star_count": stars, "faults": faults}


func _give_awards(course: String, stars: int) -> void:
	_add_award("rosette", course, "")
	if Catalog.AWARD_TIERS.has(stars):
		_add_award("medal", course, Catalog.AWARD_TIERS[stars])
	var golds: Array = _cur["awards"].filter(func(a): return a["type"] == "medal" and a["tier"] == "gold")
	if golds.size() >= Catalog.COURSES.size():
		_add_award("trophy", "", "")


func _add_award(type: String, course: String, tier: String) -> void:
	for a in _cur["awards"]:
		if a["type"] == type and a["course"] == course and a["tier"] == tier:
			return
	_cur["awards"].append({"type": type, "course": course, "tier": tier})


func last_ride_result() -> Dictionary:
	return _last_result.duplicate(true)


func best_result(horse_id: String, course_id: String) -> Dictionary:
	if _cur.is_empty():
		return {}
	return _cur["best"].get("%s/%s" % [horse_id, course_id], {}).duplicate()


func awards() -> Array:
	if _cur.is_empty():
		return []
	var out := []
	for a in _cur["awards"]:
		var key := "award.trophy"
		if a["type"] == "rosette":
			key = "award.rosette.%s" % a["course"]
		elif a["type"] == "medal":
			key = "award.medal.%s.%s" % [a["tier"], a["course"]]
		out.append({"type": a["type"], "course": a["course"], "tier": a["tier"], "label_key": key, "label": text(key)})
	return out


# ================================================================ pause, parent gate, settings

func pause() -> bool:
	if _cur_id == "" or not GAME_SCREENS.has(_screen):
		return false
	_pause_back = _screen
	for way in ["left", "right"]:      # a key let go in the menu is not heard of, and the horse would turn on for ever
		_ride.input(way, false)
	_screen = "pause"
	return true


func pause_menu() -> Array:
	var out := []
	var ids := ["continue", "controls", "switch_player", "quit"]
	if _ride != null and _ride.on_course:
		ids.append("end_ride")
	for id in ids:
		out.append({"id": id, "icon": "%s/menu/%s.svg" % [Catalog.ICON_DIR, id]})
	return out


func pause_select(id: String) -> void:
	if _screen != "pause":
		return
	match id:
		"continue":
			_screen = _pause_back
		"end_ride":
			if _ride != null and _ride.on_course:
				_ride.stop()
				_last_result = {}
			_screen = _pause_back
		"controls":
			open_controls()
		"switch_player":
			_close_profile()
			_screen = "start"
		"quit":
			request_quit()


## FR-038: the page of controls, from the start screen or the pause. It needs no parent, and everything stands still.
func open_controls() -> bool:
	if not _screen in ["start", "pause"]:
		return false
	_controls_back = _screen
	_screen = "controls"
	_read(controls_speech())
	return true


func close_controls() -> void:
	if _screen == "controls":
		_screen = _controls_back
		_voice.clear()      # the rest of the page is not read behind the menu


func controls_speech() -> Array:
	return Catalog.CONTROLS.map(func(id): return "controls." + id)


func open_parent_gate() -> Dictionary:
	if _screen == "parent_gate":
		return {"a": _parent["a"], "b": _parent["b"]}
	if _screen in ["quit", "settings", "graphics", "controls", "confirm_delete"]:
		return {}
	_parent = _new_parent_task(_screen, "settings")
	_screen = "parent_gate"
	return {"a": _parent["a"], "b": _parent["b"]}


func _new_parent_task(back: String, purpose: String) -> Dictionary:
	var a := 0
	var b := 0
	for i in 50:
		a = _rng.randi_range(6, 9)
		b = _rng.randi_range(6, 9)
		if "%d×%d" % [a, b] != _last_pair:
			break
	_last_pair = "%d×%d" % [a, b]
	return {"a": a, "b": b, "back": back, "purpose": purpose}


func answer_parent_gate(text) -> bool:
	if _screen != "parent_gate" or _parent.is_empty():
		return false
	var p := _parent
	_parent = {}
	if typeof(text) != TYPE_STRING or text.strip_edges() != str(p["a"] * p["b"]):
		_screen = p["back"]
		return false
	if p["purpose"] == "reminder":
		_session_time = 0.0
		_screen = _reminder_back
		return true
	_settings_back = p["back"]
	_screen = "settings"
	return true


func settings() -> Dictionary:
	var s := _machine.now()
	s["save_dir"] = _save_dir
	var has := not _cur.is_empty()
	s["age_group"] = _cur["age_group"] if has else ""
	s["letter_case"] = _cur["letter_case"] if has else ""
	s["read_aloud"] = _cur["read_aloud"] if has else false
	s["reminder_minutes"] = _cur["reminder_minutes"] if has else 0
	return s


func set_setting(key: String, value) -> bool:
	if not _screen in ["settings", "graphics"]:
		return false
	if _machine.choose(key, value):
		_apply_volumes()
		if not _machine.save_file():
			write_log("machine settings could not be written")
		return true
	if _cur.is_empty() or not _profile_setting(key, value):
		return false
	_mark_dirty()
	return true


func _profile_setting(key: String, value) -> bool:
	match key:
		"age_group":
			if not Catalog.AGE_GROUPS.has(value):
				return false
			if value != _cur["age_group"]:
				_cur["age_group"] = value
				Mathprog.restart(_cur["math"])
				_ride.age_group = value
		"letter_case":
			if not Catalog.LETTER_CASES.has(value):
				return false
			_cur["letter_case"] = value
		"read_aloud":
			if typeof(value) != TYPE_BOOL:
				return false
			_cur["read_aloud"] = value
		"reminder_minutes":
			if not (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) or not Catalog.REMINDER_OPTIONS.has(int(value)):
				return false
			_cur["reminder_minutes"] = int(value)
			_session_time = 0.0
		_:
			return false
	return true


func close_settings() -> void:
	if _screen == "settings":
		_screen = _settings_back


## FR-039: the page of the parent's own graphics choices, only from the settings.
func open_graphics() -> bool:
	if _screen != "settings":
		return false
	_screen = "graphics"
	return true


func close_graphics() -> void:
	if _screen == "graphics":
		_screen = "settings"


## What can be chosen on this screen now.
func graphics_options() -> Dictionary:
	return _machine.options()


## The parts of the 3D picture that hold now. The game asks every frame, and settings() is more than it needs.
func picture_parts() -> Dictionary:
	return _machine.parts()


func window_rect() -> Rect2i:
	return _machine.window_rect()


## Another number each time a window or full screen was chosen.
func window_turn() -> int:
	return _machine.window_turn


func reminder_options() -> Array:
	return Catalog.REMINDER_OPTIONS.duplicate()


func _reminder_check() -> void:
	var minutes: int = _cur["reminder_minutes"]
	if minutes <= 0 or _session_time < minutes * 60.0 or not GAME_SCREENS.has(_screen):
		return
	_reminder_back = _screen
	_screen = "reminder"
	var name: String = _selected().get("name", "")
	if name == "":
		name = Texts.raw("horse.%s" % _selected().get("type", "horse"))
	_voice_play(["reminder.rest"])
	_emit({"type": "reminder", "key": "reminder.rest", "text": text("reminder.rest", {"horse": name})})
	_save_now()


func reminder_menu() -> Array:
	return [{"id": "end_game"}, {"id": "continue"}]


func reminder_select(id: String) -> void:
	if _screen != "reminder":
		return
	if id == "end_game":
		request_quit()
	elif id == "continue":
		_parent = _new_parent_task("reminder", "reminder")
		_screen = "parent_gate"


func request_delete_profile(id: String) -> bool:
	if _screen != "settings" or not _profiles.has(id):
		return false
	_delete_id = id
	_screen = "confirm_delete"
	return true


## The player the question on the confirm_delete screen is about: {name, avatar}, or {} on the other screens.
func player_to_delete() -> Dictionary:
	if _screen != "confirm_delete" or not _profiles.has(_delete_id):
		return {}
	var p: Dictionary = _profiles[_delete_id]["profile"]
	return {"name": p["name"], "avatar": p["avatar"].duplicate()}


func confirm_delete() -> bool:
	if _screen != "confirm_delete" or not _profiles.has(_delete_id):
		return false
	_store.delete(_delete_id)
	_profiles.erase(_delete_id)
	if _delete_id == _cur_id:
		_cur_id = ""
		_cur = {}
		_mounted = false
		_settings_back = "start"
	_delete_id = ""
	_screen = "settings"
	return true


func cancel_delete() -> void:
	if _screen == "confirm_delete":
		_delete_id = ""
		_screen = "settings"


# ================================================================ log

func write_log(message: String) -> void:
	if _log == null:
		return
	var secrets := []
	for id in _profiles:
		var p: Dictionary = _profiles[id]["profile"]
		secrets.append(p["name"])
		for h in p["horses"]:
			secrets.append(h["name"])
	_log.write(message, secrets)
