import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { writeFileSync } from 'node:fs';

// UX walk of iteration 8: focus after panels, skipping explanations by key and pad, gate tasks, result, parent screens.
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

func focus() -> String:
	var f = root.gui_get_focus_owner()
	return str(f.get_meta("fid", f.get_class())) if f != null and is_instance_valid(f) else "none"

func press(e: InputEvent) -> void:
	for down in [true, false]:
		var x = e.duplicate()
		x.pressed = down
		Input.parse_input_event(x)
		await frames()

func key(code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	await press(e)

func pad(button: int) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	await press(e)

func find(n: Node, fid: String):
	for c in n.get_children():
		if c is Button and not c.is_queued_for_deletion() and str(c.get_meta("fid", "")).begins_with(fid):
			return c
		var r = find(c, fid)
		if r != null:
			return r
	return null

func to_focus(fid_start: String) -> void:
	var b = find(s.ui._box, fid_start)
	if b == null:
		print("NOT FOUND ", fid_start)
		return
	b.grab_focus()
	await frames()

func begin() -> void:
	s = load("res://src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)

func _run() -> void:
	begin()
	await frames()
	print("first screen=", s.core.screen(), " focus=", focus())
	await shot("01_first")
	s.player("3-4")
	await frames()
	await key(KEY_TAB)
	print("after Tab: ", focus())
	await to_focus("stall.feed")
	await key(KEY_ENTER)
	print("food panel focus=", focus())
	await shot("02_food")
	await key(KEY_ENTER)
	print("after feeding focus=", focus())
	await to_focus("common.back")
	await key(KEY_ENTER)
	print("after Back focus=", focus())
	s.core._give_awards("pony", 3)
	await to_focus("stall.cabinet")
	await key(KEY_ENTER)
	print("cabinet focus=", focus())
	await to_focus("common.back")
	await key(KEY_ENTER)
	print("after Back focus=", focus())
	s.ui._begin_care("comb")
	await frames()
	print("care explain voice=", s.core.speaking(), " focus=", focus())
	await shot("03_care_explain")
	await key(KEY_E)
	print(" after E voice=", s.core.speaking(), " box=", s.ui._overlay.explaining(), " care=", s.core.care_action())
	await shot("04_care_after_E")
	for i in 60:
		s.core.care_stroke(true)
	s.run(1.0)
	await frames()
	print("after care focus=", focus())
	s.core.lead_horse_to("paddock")
	s.run(6.0)
	s.core.lead_horse_to("arena")
	await frames()
	print("screen=", s.core.screen(), " voice=", s.core.speaking(), " focus=", focus())
	await shot("05_gate_explain_small")
	await pad(2)
	print(" after pad X voice=", s.core.speaking(), " box=", s.ui._overlay.explaining(), " focus=", focus())
	await shot("06_gate_small")
	var t: Dictionary = s.core.current_task()
	s.core.answer_choice(t["choices"].find(t["answer"]))
	s.run(6.0)
	await frames()
	print("loc=", s.core.location(), " focus=", focus())
	s.core.mount()
	await frames()
	print("mounted voice=", s.core.speaking())
	await shot("07_helmet")
	await pad(2)
	print(" after pad X voice=", s.core.speaking())
	s.core.start_course("pony")
	await frames()
	print("course voice=", s.core.speaking(), " focus=", focus())
	await shot("08_riding_explain")
	await key(KEY_E)
	print(" after E voice=", s.core.speaking(), " box=", s.ui._overlay.explaining())
	s.finish(0.1)
	s.run(1.5)
	await frames()
	print("result=", s.core.last_ride_result(), " speech=", s.core.result_speech(), " focus=", focus())
	await shot("09_result")
	s.close()

	begin()
	s.player("7-9")
	s.core.lead_horse_to("paddock")
	s.run(6.0)
	s.core._cur["math"]["stage"] = 6
	s.core.lead_horse_to("arena")
	await frames()
	await key(KEY_E)
	print("task=", s.core.current_task(), " focus=", focus())
	await shot("10_clock")
	var typed = root.find_children("*", "LineEdit", true, false)
	if not typed.is_empty():
		var f: LineEdit = typed[-1]
		f.grab_focus()
		f.text = "345"
		f.text_submitted.emit("345")
		await frames()
		print("after 345: focus=", focus(), " text='", f.text, "' placeholder=", f.placeholder_text)
		await shot("11_clock_bad_format")
	var t2: Dictionary = s.core.current_task()
	var wrong: int = 0 if t2["choices"][0] != t2["answer"] else 1
	for n in 3:
		s.ui.GateUi._show_answer(s.ui, s.core.answer_choice(wrong))
		await frames()
		print("wrong ", n + 1, " focus=", focus())
		await shot("12_clock_wrong_%d" % (n + 1))
	var p: Dictionary = s.core.open_parent_gate()
	await frames()
	print("parent focus=", focus())
	s.core.answer_parent_gate(str(p["a"] * p["b"]))
	await frames()
	print("screen=", s.core.screen(), " focus=", focus())
	await shot("13_settings")
	s.close()

	begin()
	s.core.begin_new_profile()
	await frames()
	print("create focus=", focus(), " can_cancel=", s.core.can_cancel_new_profile())
	await shot("14_create")
	s.close()
	quit()
`;
writeFileSync(join(out, 'shots.gd'), gd);
const r = spawnSync('C:/Users/jyrik/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe',
  ['--path', 'C:/Users/jyrik/Claude/projects/mustangimaa', '-s', join(out, 'shots.gd'), '--', out], { encoding: 'utf8', timeout: 300000 });
console.log(r.status, r.error ?? '', r.stdout, (r.stderr ?? '').slice(0, 4000));
