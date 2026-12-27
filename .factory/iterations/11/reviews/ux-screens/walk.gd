extends SceneTree
# UX walk of iteration 11, run with the delivered exe as main pack (only this script and stage.gd come from disk).
var out := ""
var project := ""
var s

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	project = OS.get_cmdline_user_args()[1]
	_run.call_deferred()

func frames(n := 4) -> void:
	for i in n:
		s.step(0.05)
		await process_frame

func fid(f) -> String:
	if f == null or not is_instance_valid(f):
		return "none"
	return str(f.get_meta("fid", f.get_class())).get_slice("|res", 0)

func controls() -> Array:
	return s.ui._root.find_children("*", "Control", true, false).filter(func(c): return (c is BaseButton or c is LineEdit or c is Slider) and c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not c.is_queued_for_deletion())

func reach() -> String:
	var all := controls()
	var start = root.gui_get_focus_owner()
	if all.is_empty():
		return "no controls"
	if start == null:
		start = all[0]
	var seen := [start]
	var todo := [start]
	while not todo.is_empty():
		var c: Control = todo.pop_back()
		var sides := [SIDE_TOP, SIDE_BOTTOM]
		if not (c is LineEdit or c is Slider):
			sides.append_array([SIDE_LEFT, SIDE_RIGHT])
		for side in sides:
			var n = c.find_valid_focus_neighbor(side)
			if n != null and not seen.has(n):
				seen.append(n)
				todo.append(n)
	var missed := all.filter(func(c): return not seen.has(c)).map(fid)
	return "%d/%d %s" % [all.size() - missed.size(), all.size(), "" if missed.is_empty() else "missed=" + str(missed)]

func save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.save_png(out.path_join(name + ".png"))

func shot(name: String) -> void:
	await frames()
	await save(name)
	print(name, " | screen=", s.core.screen(), " focus=", fid(root.gui_get_focus_owner()), " reach=", reach())

func move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = root.get_final_transform() * p
	e.global_position = e.position
	Input.parse_input_event(e)

func wait(sec: float) -> void:
	var until := Time.get_ticks_msec() + int(sec * 1000)
	while Time.get_ticks_msec() < until:
		await frames(1)

# rests the mouse on every picture-only button; reports the name tag and what it lies on
func hover_all(where: String, keep := 1) -> void:
	await wait(0.2)
	var list: Array = s.ui._root.find_children("*", "Button", true, false).filter(func(c): return c.is_visible_in_tree() and not c.is_queued_for_deletion() and c.tooltip_text != "" and not c.has_meta("titled"))
	var kept := 0
	var n := 0
	for b in list:
		move(Vector2(5, 500))
		await frames(2)
		move(b.get_global_rect().get_center())
		await wait(0.7)
		var tag: Label = s.ui._overlay._name
		if not tag.visible:
			print("  HOVER ", where, ": NO NAME for ", fid(b), " '", b.tooltip_text, "'")
			continue
		var r := tag.get_global_rect()
		var covers := []
		for c in controls():
			if c != b and c.get_global_rect().intersects(r):
				covers.append(fid(c))
		var box = s.ui._overlay._box
		if box != null and box.get_global_rect().intersects(r):
			covers.append("EXPLANATION BOX OVER NAME")
		var own: bool = b.get_global_rect().intersects(r)
		n += 1
		if not covers.is_empty() or own or not Rect2(Vector2.ZERO, s.ui._overlay.size).encloses(r):
			print("  HOVER ", where, ": '", tag.text, "' ", r, " own=", own, " covers=", covers)
			if kept < keep:
				kept += 1
				await save("hover_%s_%d" % [where, kept])
		elif n == 1:
			await save("hover_%s" % where)
	print("  hovered ", where, ": ", n, "/", list.size())
	move(Vector2(5, 500))
	await frames(2)

func begin() -> void:
	s = load(project + "/src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)

func _run() -> void:
	for letters in ["upper", "lower", "cursive"]:
		var L: String = letters.substr(0, 1)
		begin()
		s.core.begin_new_profile()
		await frames()
		await shot(L + "_create")
		if letters == "upper":
			await hover_all(L + "_create")
		s.core.create_profile({"name": "Mari", "gender": "girl", "face": "face1", "age_group": "3-4", "letter_case": letters, "read_aloud": true})
		await shot(L + "_naming_first")
		var i := 0
		for id in s.core.horses_needing_name():
			i += 1
			await shot(L + "_naming%d" % i)
			s.core.name_horse(id, s.core.suggested_horse_name(id))
		await shot(L + "_stall")
		await hover_all(L + "_stall", 2)
		s.ui._open_panel("food")
		await shot(L + "_food")
		await hover_all(L + "_food")
		s.ui._open_panel("treats")
		for k in 4:
			s.core.feed("carrot")
		await shot(L + "_treats")
		await hover_all(L + "_treats")
		s.ui._close_panel()
		s.core.lead_horse_to("paddock")
		for k in 300:
			if s.core.location() == "paddock": break
			await frames(1)
		await shot(L + "_paddock")
		await hover_all(L + "_paddock")
		s.core.lead_horse_to("arena")
		await shot(L + "_gate")
		await hover_all(L + "_gate", 2)
		var t: Dictionary = s.core.current_task()
		s.core.answer_choice(t["choices"].find(t["answer"]))
		for k in 400:
			if s.core.location() == "arena": break
			await frames(1)
		s.well()
		s.core.mount()
		await shot(L + "_riding")
		await hover_all(L + "_riding")
		s.core.start_course("pony")
		await frames(10)
		s.core.pause()
		await shot(L + "_pause")
		await hover_all(L + "_pause")
		s.core.pause_select("continue")
		s.core.pause()
		s.core.pause_select("switch_player")
		await shot(L + "_start")
		await hover_all(L + "_start")
		s.close()
	begin()
	s.player("7-9")
	var g: Dictionary = s.core.open_parent_gate()
	await shot("p_parent_gate")
	await hover_all("p_parent_gate")
	s.core.answer_parent_gate(str(int(g["a"]) * int(g["b"])))
	await frames()
	print("settings | screen=", s.core.screen(), " reach=", reach())
	await hover_all("p_settings")
	s.core.request_delete_profile(s.core.profile()["id"])
	await shot("p_delete")
	s.close()
	quit()
