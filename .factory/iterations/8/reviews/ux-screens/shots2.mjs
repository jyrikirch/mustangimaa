import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { writeFileSync } from 'node:fs';

// Shape hint (FR-011 AC-3), and what one more Enter does right after the settings open.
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

func shot(name: String) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames()

func _run() -> void:
	s = load("res://src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("3-4")
	s.core.lead_horse_to("paddock")
	s.run(6.0)
	s.core._cur["math"]["stage"] = 4
	s.core.lead_horse_to("arena")
	await frames()
	await key(KEY_E)
	s.core._gate["task"]["hint"] = true
	s.ui.refresh(0.0, true)
	print("kind=", s.core.current_task()["kind"])
	await shot("15_shape_hint")
	s.close()
	s = load("res://src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("7-9")
	s.core._cur["math"]["stage"] = 4
	var p: Dictionary = s.core.open_parent_gate()
	await frames()
	for c in str(p["a"] * p["b"]):
		var e := InputEventKey.new()
		e.keycode = KEY_0 + int(c)
		e.unicode = c.unicode_at(0)
		e.pressed = true
		Input.parse_input_event(e)
		await frames()
	await key(KEY_ENTER)
	print("screen=", s.core.screen(), " age=", s.core.math_progress()["age_group"], " stage=", s.core.math_progress()["stage"])
	await key(KEY_ENTER)
	print("after one more Enter: age=", s.core.math_progress()["age_group"], " stage=", s.core.math_progress()["stage"])
	await shot("16_settings_after_enter")
	s.close()
	quit()
`;
writeFileSync(join(out, 'shots2.gd'), gd);
const r = spawnSync('C:/Users/jyrik/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe',
  ['--path', 'C:/Users/jyrik/Claude/projects/mustangimaa', '-s', join(out, 'shots2.gd'), '--', out], { encoding: 'utf8', timeout: 100000 });
console.log(r.status, r.error ?? '', r.stdout, (r.stderr ?? '').slice(0, 4000));
