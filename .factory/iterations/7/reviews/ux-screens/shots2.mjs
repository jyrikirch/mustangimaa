import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { writeFileSync } from 'node:fs';

// Keyboard path: where does the focus land after a side-panel change, and can an explanation be skipped by key or pad?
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
		root.push_input(x)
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

func to_focus(fid_start: String) -> bool:
	var b = find(s.ui._box, fid_start)
	if b == null:
		return false
	b.grab_focus()
	await frames()
	return true

func _run() -> void:
	s = load("res://src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("3-4")
	await frames()
	await key(KEY_TAB)
	print("after Tab: ", focus())
	for target in ["stall.feed", "stall.cabinet"]:
		if target == "stall.cabinet":
			s.core._give_awards("pony", 3)
		var ok: bool = await to_focus(target)
		print("reached ", target, " ", ok, " ", focus())
		await key(KEY_ENTER)
		print("after Enter on ", target, ": focus=", focus(), " panel=", s.ui._form.get("panel", ""), " voice=", s.core.speaking())
		await shot("25_after_" + target.replace(".", "_"))
		var back: bool = await to_focus("common.back")
		await key(KEY_ENTER)
		print("after Back: focus=", focus())
	print("enter twice from food: ")
	await to_focus("stall.treats")
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	print("screen=", s.core.screen(), " focus=", focus())
	await shot("26_enter_twice")
	if s.core.screen() == "parent_gate":
		s.core.answer_parent_gate("")
	s.ui._set_form("panel", "")
	s.ui.leave_menu()
	# skip the care explanation with keys and the gamepad
	s.ui._begin_care("comb")
	await frames()
	print("care explain voice=", s.core.speaking())
	for c in [KEY_TAB, KEY_ENTER, KEY_ESCAPE]:
		await key(c)
		print(" after key ", c, " voice=", s.core.speaking(), " screen=", s.core.screen())
		if s.core.screen() == "pause":
			s.core.pause_select("continue")
	for b in [3, 1, 0, 2]:
		await pad(b)
		print(" after pad ", b, " voice=", s.core.speaking(), " screen=", s.core.screen())
	# horse away, then switch horse
	s.core.begin_care("brush")
	for i in 40:
		s.core.care_stroke(true)
	s.go("paddock")
	s.core.travel_to("stall")
	s.run(4.0)
	print("sel=", s.core.selected_horse(), " horse_loc=", s.core.horse_location())
	s.ui._switch_horse()
	s.run(1.0)
	print("sel=", s.core.selected_horse(), " horse_loc=", s.core.horse_location())
	await shot("27_switch_while_away")
	s.close()
	quit()
`;
writeFileSync(join(out, 'shots2.gd'), gd);
const r = spawnSync('C:/Users/jyrik/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe',
  ['--path', 'C:/Users/jyrik/Claude/projects/mustangimaa', '-s', join(out, 'shots2.gd'), '--', out], { encoding: 'utf8', timeout: 300000 });
console.log(r.status, r.error ?? '', r.stdout, (r.stderr ?? '').slice(0, 3000));
