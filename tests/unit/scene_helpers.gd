extends RefCounted
## Shared set-up for the scene-level unit tests (test_farm_walk.gd, test_input_focus.gd): a core with a profile
## on its own temporary folder, and the steps that bring it to the paddock, the arena and the end of a ride.
## Not a test file itself (no test_ prefix).

const Core = preload("res://src/core/core.gd")
const TMP := "res://.unit-tmp"


static func core_with_profile(tag: String, age := "5-6"):
	var dir := ProjectSettings.globalize_path(TMP).path_join(tag + "_" + str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(dir)
	var c = Core.new({"exe_dir": dir, "documents_dir": dir.path_join("docs"), "clock": func(): return 1767225600.0})
	c.start()
	c.begin_new_profile()
	c.create_profile({"name": "Mia", "gender": "girl", "face": "face1", "age_group": age, "letter_case": "lower",
		"read_aloud": false})
	for id in c.horses_needing_name():
		c.name_horse(id, c.suggested_horse_name(id))
	for h in c.horses():
		if h["type"] == "pony":
			c.select_horse(h["id"])
	for b in ["food", "water", "energy", "clean", "mood"]:
		c.debug_set_bar(c.selected_horse(), b, 100.0)
	c.drain_events()
	return c


static func wait_until(c, check: Callable, seconds := 60.0) -> bool:
	var t := 0.0
	while t < seconds:
		if check.call():
			return true
		c.advance(0.25)
		t += 0.25
	return check.call()


## Leads the selected horse to the paddock, through the gate (answering right) to the arena, and mounts.
static func mounted_in_arena(c) -> bool:
	c.lead_horse_to("paddock")
	wait_until(c, func(): return c.location() == "paddock")
	c.lead_horse_to("arena")
	if c.screen() != "gate":
		return false
	var task: Dictionary = c.current_task()
	var choices: Array = task["choices"]
	c.answer_choice(choices.find(task["answer"]))
	wait_until(c, func(): return c.location() == "arena")
	return bool(c.mount()["ok"])


## Rides the started course with clean jumps until it ends.
static func finish_ride(c) -> bool:
	var jumped := -1
	for i in 6000:
		var st: Dictionary = c.ride_state()
		if not st["on_course"]:
			return true
		var idx: int = int(st["obstacles_cleared"])
		if jumped != idx and float(st.get("takeoff_in", 999.0)) <= 0.0:
			c.ride_input("jump", true)
			c.ride_input("jump", false)
			jumped = idx
		c.advance(0.05)
	return false


static func key(code: Key, pressed: bool) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	return e


static func pad(button: JoyButton, pressed: bool) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	return e
