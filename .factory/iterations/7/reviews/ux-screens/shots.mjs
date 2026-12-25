import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { writeFileSync } from 'node:fs';

const out = process.argv[2];
const gd = `extends SceneTree
# UX review shots, iteration 7: the real game through src/tools/stage.gd on a throw-away save folder.
var out := ""
var s

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	_run.call_deferred()

func shot(name: String) -> void:
	for i in 4:
		s.step(0.05)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	var f = root.gui_get_focus_owner()
	print(name, " screen=", s.core.screen(), " loc=", s.core.location(), " horse=", s.core.horse_location(),
		" content_h=", s.ui._pad.get_combined_minimum_size().y, " view_h=", s.ui._scroll.size.y,
		" focus=", (str(f.get_meta("fid", f.get_class())) if f != null and is_instance_valid(f) else "none"), " voice=", s.core.speaking())

func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
		s.step(0.02)
		await process_frame

func make(nm: String, age: String, letters: String, read := false) -> void:
	s.core.begin_new_profile()
	s.core.create_profile({"name": nm, "gender": "boy", "face": "face3", "age_group": age, "letter_case": letters, "read_aloud": read})

func name_all() -> void:
	for h in s.core.horses():
		s.core.name_horse(h["id"], s.core.suggested_horse_name(h["id"]))
	s.well()

func answer() -> void:
	var t: Dictionary = s.core.current_task()
	s.core.answer_choice(t["choices"].find(t["answer"]))

func _run() -> void:
	s = load("res://src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	await shot("01_first")
	s.ui._create_profile()
	await shot("02_create_name_error")
	make("Juku", "3-4", "lower", true)
	name_all()
	await shot("03_stall_small")
	# keyboard only: Tab into the menu, go to the food button, press Enter
	await key(KEY_TAB)
	await shot("04_tab_menu")
	s.ui._set_form("panel", "food")
	await shot("05_food_panel_focus")
	s.ui._set_form("panel", "")
	s.ui._cabinet()
	await shot("06_cabinet_empty")
	s.ui._begin_care("brush")
	await shot("07_care_explain")
	await key(KEY_TAB)
	await key(KEY_ENTER)
	await shot("08_care_explain_after_enter")
	for i in 40:
		if s.core.care_action() == "":
			break
		s.ui.care_progress(s.core.care_stroke(true))
	await shot("09_care_done")
	s.ui._switch_horse()
	await shot("10_switched")
	s.core.travel_to("meadow")
	s.run(4.0)
	await shot("11_meadow_on_foot")
	s.core.travel_to("arena")
	s.run(4.0)
	await shot("12_arena_on_foot")
	s.core.travel_to("stall")
	s.run(4.0)
	s.core.lead_horse_to("paddock")
	s.run(4.0)
	s.core.travel_to("stall")
	s.run(4.0)
	await shot("13_stall_horse_away")
	s.core.travel_to("paddock")
	s.run(4.0)
	s.core.lead_horse_to("arena")
	await shot("14_gate_small")
	answer()
	s.run(4.0)
	s.core.mount()
	await shot("15_mounted_helmet")
	s.start("pony")
	s.run(0.6)
	await shot("16_riding_explain")
	for i in 3000:
		if not s.core.ride_state()["on_course"]:
			break
		s.steer("canter")
		s.step(1.0 / 30.0)
	s.run(1.2)
	await shot("17_result_small")
	s.core.dismount()
	# nine awards
	for c in ["pony", "meadow"]:
		for n in [1, 2, 3]:
			s.core._give_awards(c, n)
	s.core.travel_to("stall")
	s.run(4.0)
	s.core.lead_horse_to("stall")
	s.run(4.0)
	for letters in ["lower", "upper", "cursive"]:
		s.core._cur["letter_case"] = letters
		s.ui.refresh(0.0, true)
		s.ui._set_form("panel", "")
		await shot("18_stall_" + letters)
		s.ui._cabinet()
		await shot("19_cabinet_" + letters)
		s.ui._set_form("panel", "")
	# older player: result, clock and hint tasks
	make("Kati", "7-9", "upper")
	name_all()
	await shot("20_stall_older_upper")
	s.go("arena")
	s.core.mount()
	s.core.skip_explanation()
	s.start("pony")
	for i in 3000:
		if not s.core.ride_state()["on_course"]:
			break
		s.steer("canter", 0.9)
		s.step(1.0 / 30.0)
	s.run(1.2)
	await shot("21_result_older_upper")
	s.core.dismount()
	s.core.lead_horse_to("paddock")
	s.run(4.0)
	s.core._cur["math"]["stage"] = 6
	s.core.lead_horse_to("meadow")
	await shot("22_clock")
	var t: Dictionary = s.core.current_task()
	var wrong := 0
	for i in t["choices"].size():
		if t["choices"][i] != t["answer"]:
			wrong = i
	print("task ", t["kind"], " input ", t["input_mode"])
	load("res://src/game/ui_gate.gd")._show_answer(s.ui, s.core.answer_choice(wrong))
	await shot("23_clock_wrong_once")
	s.core.pause()
	await shot("24_pause")
	s.close()
	quit()
`;
writeFileSync(join(out, 'shots.gd'), gd);
const r = spawnSync('C:/Users/jyrik/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe',
  ['--path', 'C:/Users/jyrik/Claude/projects/mustangimaa', '-s', join(out, 'shots.gd'), '--', out], { encoding: 'utf8', timeout: 500000 });
console.log(r.status, r.error ?? '', r.stdout, (r.stderr ?? '').slice(0, 4000));
