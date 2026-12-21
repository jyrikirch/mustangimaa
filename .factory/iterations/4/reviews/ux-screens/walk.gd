extends SceneTree
var main
var out := ""
var n := 0
const Main = preload("res://src/game/main.tscn")

func L(s) -> void:
	print("UXLOG ", s)

func wait(sec: float) -> void:
	await create_timer(sec).timeout

func focus() -> String:
	var f = root.gui_get_focus_owner()
	if f == null: return "none"
	return "%s '%s' fid=%s" % [f.get_class(), (f.text if "text" in f else ""), str(f.get_meta("fid", ""))]

func shot(name: String) -> void:
	await process_frame
	await process_frame
	n += 1
	root.get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, name])
	var c = main.core
	L("[%s] screen=%s loc=%s speaking=%s focus=%s pos=%s" % [name, c.screen(), c.location(), str(c.speaking()), focus(), str(main.world.walk_pos)])

func key(code, pressed := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)

func tap(code) -> void:
	key(code, true)
	await wait(0.08)
	key(code, false)

func hold(code, sec: float) -> void:
	key(code, true)
	await wait(sec)
	key(code, false)
	await wait(0.1)

func fresh() -> void:
	if main:
		main.queue_free()
		await process_frame
	main = Main.instantiate()
	root.add_child(main)
	await wait(0.5)

func mk(name, gender, face, age, case_ := "lower") -> void:
	var c = main.core
	c.begin_new_profile()
	var r = c.create_profile({"name": name, "gender": gender, "face": face, "age_group": age, "letter_case": case_})
	L("create %s -> %s" % [name, str(r)])

func all_btns(n_: Node, acc: Array) -> Array:
	for ch in n_.get_children():
		if ch is BaseButton and ch.is_visible_in_tree():
			acc.append(ch)
		all_btns(ch, acc)
	return acc

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	_run.call_deferred()

func _run() -> void:
	await fresh()
	root.size = Vector2i(1280, 720)
	var c = main.core
	mk("Karl", "boy", "face2", "7-9")
	for h in c.horses(): c.name_horse(h["id"], "Tuisk" if h["type"]=="horse" else "Täpi")
	await wait(0.6)
	var w = main.world
	await shot("farm_start_7_9")
	L("farm start: walk_allowed=%s focus=%s buttons=%s" % [str(main.ui.walk_allowed()), focus(), str(all_btns(main.ui, []).map(func(b): return b.text))])
	# 1. movement keys
	for k in [[KEY_RIGHT, "right"], [KEY_LEFT, "left"], [KEY_UP, "up"], [KEY_DOWN, "down"], [KEY_D, "D"], [KEY_A, "A"], [KEY_W, "W"], [KEY_S, "S"]]:
		var p0 = w.walk_pos
		await hold(k[0], 0.5)
		L("move %s: %s -> %s loc=%s focus=%s" % [k[1], str(p0), str(w.walk_pos), c.location(), focus()])
	await shot("after_moves")
	# 2. collision walk: from several start points, hold direction 4 s
	var starts = [Vector2(-16, 12), Vector2(-9.5, 12), Vector2(30, 19), Vector2(-2, 12), Vector2(0, -30), Vector2(100, 5)]
	for s in starts:
		for d in [[KEY_UP, "N"], [KEY_DOWN, "S"], [KEY_LEFT, "W"], [KEY_RIGHT, "E"]]:
			w.walk_pos = s
			await wait(0.05)
			var inside0 = w.blocked(s)
			await hold(d[0], 2.0)
			L("collide start=%s dir=%s -> %s blocked_at_end=%s startblocked=%s" % [str(s), d[1], str(w.walk_pos), str(w.blocked(w.walk_pos)), str(inside0)])
	# screenshots against fence and stable
	w.walk_pos = Vector2(-2, 12)
	await hold(KEY_UP, 3.0)
	await shot("at_paddock_fence_or_gate")
	w.walk_pos = Vector2(-16, 12)
	await hold(KEY_UP, 3.0)
	await shot("at_stable_wall")
	w.walk_pos = Vector2(30, 19)
	await hold(KEY_UP, 3.0)
	await shot("at_arena_fence")
	w.walk_pos = Vector2(-9.5, 12)
	await hold(KEY_DOWN, 1.0)
	# 3. walk into zone
	w.walk_pos = Vector2(-9.5, 12)
	await hold(KEY_LEFT, 1.0)
	L("walk to stall zone loc=%s pos=%s" % [c.location(), str(w.walk_pos)])
	await shot("walked_to_stall")
	# 4. Tab menu
	await tap(KEY_TAB)
	await wait(0.4)
	await shot("tab_menu")
	L("after Tab: walk_allowed=%s focus=%s" % [str(main.ui.walk_allowed()), focus()])
	var p0 = w.walk_pos
	await hold(KEY_RIGHT, 0.4)
	L("arrow in menu: focus=%s pos %s -> %s" % [focus(), str(p0), str(w.walk_pos)])
	await tap(KEY_W)
	await wait(0.3)
	L("after W: walk_allowed=%s focus=%s" % [str(main.ui.walk_allowed()), focus()])
	await tap(KEY_TAB)
	await wait(0.3)
	await tap(KEY_TAB)
	await wait(0.3)
	L("Tab twice: walk_allowed=%s focus=%s" % [str(main.ui.walk_allowed()), focus()])
	await tap(KEY_ESCAPE)
	await wait(0.3)
	L("Esc in menu: screen=%s focus=%s" % [c.screen(), focus()])
	await shot("esc_after_menu")
	if c.screen() == "pause": await tap(KEY_ESCAPE)
	await wait(0.3)
	# 5. Gate, mount, ride
	c.lead_horse_to("paddock")
	await wait(5.0)
	c.lead_horse_to("arena")
	await wait(0.6)
	await shot("gate_task")
	var t = c.current_task()
	L("task=%s" % str(t))
	for i in range(8):
		c.answer_choice(i)
		if c.screen() != "gate": break
	await wait(0.8)
	L("mount=%s screen=%s" % [str(c.mount()), c.screen()])
	await wait(1.0)
	await shot("mounted")
	c.start_course("pony")
	await wait(0.6)
	await shot("ride_start")
	L("ride focus=%s" % focus())
	var pauses := 0
	var taps := 0
	var t0 := Time.get_ticks_msec()
	var k := 0
	while Time.get_ticks_msec() - t0 < 110000:
		var rs = c.ride_state()
		if not rs["on_course"]:
			break
		if rs["takeoff_in"] < 0.12:
			taps += 1
			await tap(KEY_SPACE)
			await wait(0.1)
			if c.screen() != "ride":
				pauses += 1
				L("SCREEN CHANGED to %s after Space" % c.screen())
				await shot("paused_by_space")
				if c.screen() == "pause": c.pause_select("continue")
		await wait(0.05)
		k += 1
		if k % 150 == 0:
			await shot("riding_%d" % k)
	L("ride taps=%d pauses=%d faults=%s last=%s" % [taps, pauses, str(c.ride_state()["faults"]), str(c.last_ride_result())])
	await wait(0.3)
	await shot("ride_result_early")
	# late jump press on result must not do anything
	await tap(KEY_SPACE)
	await wait(0.3)
	L("space right after ride end: screen=%s focus=%s" % [c.screen(), focus()])
	await wait(1.2)
	await shot("ride_result_focus")
	L("result focus after 1.5s=%s" % focus())
	# Esc pauses during ride? restart
	await tap(KEY_ESCAPE)
	await wait(0.4)
	await shot("pause_from_result")
	L("Esc on result: screen=%s focus=%s" % [c.screen(), focus()])
	# 6. 3-4 profile travel menu
	c.pause_select("switch_player") if c.screen() == "pause" else null
	await wait(0.3)
	mk("Mari", "girl", "face1", "3-4")
	for h in c.horses(): c.name_horse(h["id"], "Tuisk" if h["type"]=="horse" else "Täpi")
	await wait(0.6)
	await shot("farm_age_3_4")
	L("3-4 farm buttons=%s speaking=%s" % [str(all_btns(main.ui, []).map(func(b): return b.text)), str(c.speaking())])
	c.travel_to("paddock")
	await wait(1.2)
	await shot("trip_mid")
	await wait(3.5)
	L("trip done loc=%s pos=%s" % [c.location(), str(main.world.walk_pos)])
	await shot("trip_done_paddock")
	L("DONE")
	quit()
