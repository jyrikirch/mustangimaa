import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { writeFileSync } from 'node:fs';

const out = process.argv[2];
const gd = `extends SceneTree
# UX review shots: runs the real game through src/tools/stage.gd on a throw-away save folder.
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
	var p = s.ui.menu_panel()
	var sc = s.ui._scroll
	var f = root.gui_get_focus_owner()
	print(name, " screen=", s.core.screen(), " loc=", s.core.location(), " panel=", p.get_rect(), " content_h=", s.ui._pad.get_combined_minimum_size().y,
		" view_h=", sc.size.y, " focus=", (str(f.get_meta("fid", f.get_class())) if f != null else "none"))

func make(nm: String, age: String, letters: String) -> void:
	s.core.begin_new_profile()
	s.core.create_profile({"name": nm, "gender": "boy", "face": "face3", "age_group": age, "letter_case": letters, "read_aloud": false})

func name_all(nm := "") -> void:
	for h in s.core.horses():
		s.core.name_horse(h["id"], nm if nm != "" else s.core.suggested_horse_name(h["id"]))
	s.well()

func answer() -> void:
	var t: Dictionary = s.core.current_task()
	print("task ", t["input_mode"], " ", t["choices"], " ", t["answer"])
	s.core.answer_choice(t["choices"].find(t["answer"]))

func _run() -> void:
	var Stage = load("res://src/tools/stage.gd")
	s = Stage.new(root)
	await shot("01_first_launch")
	s.ui._create_profile()
	await shot("02_create_name_error")
	make("Juku", "3-4", "lower")
	await shot("03_name_horse_lower")
	name_all()
	await shot("04_stall_3-4_lower")
	for letters in ["upper", "cursive"]:
		s.core._cur["letter_case"] = letters
		s.ui.refresh(0.0, true)
		await shot("05_stall_" + letters)
		s.ui._set_form("panel", "treats")
		await shot("06_treats_" + letters)
		s.ui._set_form("panel", "")
	s.ui._cabinet()
	await shot("07_cabinet_toast")
	s.core._cur["letter_case"] = "lower"
	s.core.pause()
	await shot("08_pause")
	s.core.pause_select("continue")
	s.core.lead_horse_to("paddock")
	s.run(1.5)
	await shot("09_trip_mid")
	s.run(3.0)
	await shot("10_paddock")
	s.core.lead_horse_to("arena")
	await shot("11_gate_small")
	answer()
	s.run(4.0)
	await shot("12_arena_before_mount")
	s.core.mount()
	await shot("13_mounted")
	s.start("pony")
	s.run(1.0)
	await shot("14_ride_small_start")
	for i in 600:
		if s.core.ride_state()["obstacle_glow"]:
			break
		s.step(1.0 / 30.0)
	await shot("15_ride_glow")
	s.run(9.0)
	await shot("16_ride_no_press_refusal")
	for i in 3000:
		if not s.core.ride_state()["on_course"]:
			break
		s.steer("canter")
		s.step(1.0 / 30.0)
	s.run(1.5)
	await shot("17_result")
	s.core.dismount()
	s.core.arrive_on_foot("meadow")
	await shot("18_meadow_without_horse")
	s.core.arrive_on_foot("stall")
	await shot("19_back_at_stall_horse_away")
	s.core.open_parent_gate()
	s.ui.refresh(0.0, true)
	await shot("20_parent_gate")
	var g: Dictionary = s.core.open_parent_gate()
	s.core.answer_parent_gate(str(g["a"] * g["b"]))
	await shot("21_settings")
	s.ui._scroll.scroll_vertical = 100000
	await shot("22_settings_bottom")
	s.core.close_settings()
	make("Mari-Liis Testnimi", "13+", "upper")
	name_all("WWWWWWWWWWWWWWWWWWWW")
	await shot("23_long_names_stall")
	s.core.lead_horse_to("paddock")
	s.run(4.0)
	s.core.lead_horse_to("meadow")
	await shot("24_gate_13plus")
	answer()
	s.run(4.0)
	make("Kati", "10-12", "cursive")
	make("Peeter", "7-9", "lower")
	s.core.pause()
	s.core.pause_select("switch_player")
	await shot("25_start_4_profiles")
	s.close()
	quit()
`;
writeFileSync(join(out, 'shots.gd'), gd);
const r = spawnSync('C:/Users/jyrik/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe', ['--path', 'C:/Users/jyrik/Claude/projects/mustangimaa', '-s', join(out, 'shots.gd'), '--', out],
  { encoding: 'utf8', timeout: 400000 });
console.log(r.status, r.error ?? '', r.stdout, (r.stderr ?? '').slice(0, 5000));
