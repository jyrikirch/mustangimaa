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
	w.walk_pos = Vector2(-9.5, 19)
	await hold(KEY_RIGHT, 0.2)
	w.walk_pos = Vector2(30, 19)
	await hold(KEY_UP, 1.0)
	L("on foot in arena: loc=%s pos=%s horse_loc=%s" % [c.location(), str(w.walk_pos), str(c.horse_location())])
	await shot("foot_in_arena")
	L("buttons=%s" % str(all_btns(main.ui, []).map(func(b): return b.text)))
	L("mount=%s" % str(c.mount()))
	await wait(0.5)
	await shot("mount_refused")
	L("speaking=%s screen=%s" % [str(c.speaking()), c.screen()])
	L("lead_to_stall=%s" % str(c.lead_horse_to("stall")))
	await wait(0.5)
	await shot("lead_wrong")
	# walk out of arena zone: location stale?
	w.walk_pos = Vector2(30, 19)
	await hold(KEY_DOWN, 1.5)
	L("walked out of arena south: loc=%s pos=%s" % [c.location(), str(w.walk_pos)])
	# walk to paddock via gate: find gate by sweeping x at y=7
	var found := []
	for x in range(-8, 9):
		w.walk_pos = Vector2(x, 8.5)
		await hold(KEY_UP, 0.45)
		found.append("%d:%.1f" % [x, w.walk_pos.y])
	L("paddock south sweep (x:y after walking up 2.2m from y=8.5): %s" % str(found))
	L("DONE")
	quit()
