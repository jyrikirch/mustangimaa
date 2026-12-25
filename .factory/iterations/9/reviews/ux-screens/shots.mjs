import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { writeFileSync } from 'node:fs';

// UX walk of iteration 9: every screen of FR-036, keyboard/gamepad reachability, focus on opening, scrolling, errors.
const out = process.argv[2];
const gd = `extends SceneTree
var out := ""
var s

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	_run.call_deferred()

func frames() -> void:
	for i in 4:
		s.step(0.05)
		await process_frame

func fid(f) -> String:
	if f == null or not is_instance_valid(f):
		return "none"
	return str(f.get_meta("fid", f.get_class())).get_slice("|res", 0)

func focus() -> String:
	return fid(root.gui_get_focus_owner())

func controls() -> Array:
	return s.ui._root.find_children("*", "Control", true, false).filter(func(c): return (c is BaseButton or c is LineEdit or c is Slider) and c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not c.is_queued_for_deletion())

# what arrows / d-pad reach from the focus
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
	return "%d/%d missed=%s" % [all.size() - missed.size(), all.size(), str(missed)]

func shot(name: String) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	var need: float = s.ui._pad.get_combined_minimum_size().y if is_instance_valid(s.ui._pad) else 0.0
	var has: float = s.ui._scroll.size.y if is_instance_valid(s.ui._scroll) else 0.0
	print(name, " | screen=", s.core.screen(), " focus=", focus(), " scroll=", ("YES %d>%d" % [need, has]) if need > has + 1.0 else "no", " reach=", reach())

func key(code: int, uni := 0) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = uni
		e.pressed = down
		Input.parse_input_event(e)
		await frames()

func begin() -> void:
	s = load("res://src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)

func gate(age: String, stage: int) -> void:
	s.player(age)
	s.core.lead_horse_to("paddock")
	s.run(6.0)
	s.core._cur["math"]["stage"] = stage
	s.core.lead_horse_to("arena")
	await frames()
	await key(KEY_E)

func solve_parent() -> void:
	var p: Dictionary = s.core.open_parent_gate()
	await frames()
	s.core.answer_parent_gate(str(p["a"] * p["b"]))
	await frames()

func _run() -> void:
	begin()
	s.core.begin_new_profile()
	await frames()
	await shot("01_create")
	s.ui._create_profile()
	await shot("02_create_no_name")
	s.ui._form["name"] = "Mari2"
	s.ui._create_profile()
	await shot("03_create_bad_name")
	s.ui._form["name"] = "Mari"
	s.ui._create_profile()
	await shot("04_create_no_age")
	s.ui._set_form("age", "5-6")
	s.ui._create_profile()
	await shot("05_name_horse")
	s.close()

	begin()
	s.player("3-4")
	await frames()
	await shot("06_farm_small_walk")
	await key(KEY_TAB)
	await shot("07_farm_small_menu")
	await key(KEY_ESCAPE)
	await shot("08_pause")
	await key(KEY_ESCAPE)
	print("after 2nd Esc screen=", s.core.screen())
	s.ui._open_panel("food")
	await shot("09_food")
	s.ui._open_panel("treats")
	await shot("10_treats")
	for i in 4:
		s.core.feed("carrot")
	s.ui._close_panel()
	await shot("11_colic")
	s.core._give_awards("pony", 3)
	s.core._give_awards("meadow", 3)
	s.ui._open_panel("cabinet")
	await shot("12_cabinet")
	s.close()

	begin()
	s.player("10-12", "face2", {"horse": "black", "pony": "white"}, "Kaur")
	s.core.lead_horse_to("paddock")
	await frames()
	await shot("13_on_the_way")
	s.run(6.0)
	await shot("14_paddock")
	s.close()

	for g in [["3-4", 3], ["5-6", 3], ["7-9", 5], ["10-12", 2], ["13+", 2], ["13+", 4]]:
		begin()
		await gate(g[0], g[1])
		await shot("15_gate_%s_%d" % [g[0].replace("+", "p"), g[1]])
		var t: Dictionary = s.core.current_task()
		var wrong: int = 0 if t["choices"][0] != t["answer"] else 1
		for n in 3:
			s.ui.GateUi._show_answer(s.ui, s.core.answer_choice(wrong))
			await frames()
			if n != 1:
				await shot("16_gate_%s_%d_wrong%d" % [g[0].replace("+", "p"), g[1], n + 1])
		s.close()

	begin()
	s.player("7-9")
	s.ride("pony")
	await frames()
	await shot("17_riding")
	await key(KEY_ESCAPE)
	await shot("18_pause_ride")
	await key(KEY_ESCAPE)
	s.finish(0.1)
	s.run(1.5)
	await shot("19_result")
	await solve_parent()
	await shot("20_settings_1player")
	await key(KEY_ESCAPE)
	print("Esc on settings -> ", s.core.screen())
	s.core.close_settings()
	var p: Dictionary = s.core.open_parent_gate()
	await frames()
	await shot("21_parent_gate")
	for c in "11":
		await key(KEY_0 + int(c), c.unicode_at(0))
	await key(KEY_ENTER)
	await shot("22_parent_gate_wrong")
	for n in ["Juku", "Liis", "Karl-Kristjan Tamm"]:
		s.core.begin_new_profile() if s.core.screen() == "start" else null
		if s.core.screen() != "profile_create":
			s.core.pause()
			s.core.pause_select("switch_player")
			s.core.begin_new_profile()
		var r = s.core.create_profile({"name": n, "gender": "boy", "face": "face3", "age_group": "7-9", "letter_case": "upper", "read_aloud": false})
		print("created ", n, " ok=", r["ok"])
		for h in s.core.horses():
			s.core.name_horse(h["id"], s.core.suggested_horse_name(h["id"]))
		await frames()
	await solve_parent()
	await shot("23_settings_4players")
	var first: String = s.core.math_overview()[1]["profile_id"]
	s.core.request_delete_profile(first)
	await shot("24_confirm_delete")
	s.core.cancel_delete()
	await frames()
	await shot("25_settings_after_cancel")
	s.core.close_settings()
	s.core.pause()
	s.core.pause_select("switch_player")
	await shot("26_start_4players")
	s.close()

	begin()
	s.player("7-9")
	await solve_parent()
	s.core.set_setting("reminder_minutes", 15)
	s.core.set_setting("letter_case", "cursive")
	s.ui.refresh(0.0, true)
	await shot("27_settings_cursive")
	s.core.close_settings()
	s.core._session_time = 901.0
	s.core.advance(0.1)
	await frames()
	await shot("28_reminder")
	s.close()
	quit()
`;
writeFileSync(join(out, 'shots.gd'), gd);
const r = spawnSync('C:/Users/jyrik/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe',
  ['--path', 'C:/Users/jyrik/Claude/projects/mustangimaa', '-s', join(out, 'shots.gd'), '--', out], { encoding: 'utf8', timeout: 500000 });
console.log(r.status, r.error ?? '', r.stdout, (r.stderr ?? '').slice(0, 4000));
