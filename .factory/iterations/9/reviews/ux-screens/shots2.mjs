import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { writeFileSync, readFileSync } from 'node:fs';

// UX-39: size and duration of a message that wraps, with real key events and real frames.
const out = process.argv[2];
const first = readFileSync(join(out, 'shots.gd'), 'utf8');
const head = first.slice(0, first.indexOf('func gate('));
const gd = head + `func toast(tag: String) -> void:
	var t: Label = s.ui._overlay._toast
	print(tag, " visible=", t.visible, " size=", t.size, " text=", t.text.left(40))

func play(age: String, letters: String) -> void:
	begin()
	s.player(age)
	s.core._cur["letter_case"] = letters
	await frames()
	await key(KEY_TAB)
	s.ui._open_panel("treats")
	await frames()
	for i in 4:
		await key(KEY_ENTER)
	toast(letters + " just after 4th treat")
	for i in 60:
		s.step(1.0 / 60.0)
		await process_frame
	toast(letters + " 1 s later")
	await shot("29_colic_keys_" + letters)
	s.ui._overlay.message(s.core.text("msg.too_many_treats"))
	await frames()
	toast(letters + " same message again")
	s.close()

func _run() -> void:
	await play("3-4", "upper")
	await play("7-9", "lower")
	begin()
	s.player("5-6")
	s.core.lead_horse_to("paddock")
	s.run(6.0)
	for k in ["gate.solution", "course.meadow_unlocked", "msg.too_many_treats"]:
		s.ui._overlay.message(s.core.text(k))
		await frames()
		toast("farm " + k)
	s.close()
	quit()
`;
writeFileSync(join(out, 'shots2.gd'), gd);
const r = spawnSync('C:/Users/jyrik/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe',
  ['--path', 'C:/Users/jyrik/Claude/projects/mustangimaa', '-s', join(out, 'shots2.gd'), '--', out], { encoding: 'utf8', timeout: 300000 });
console.log(r.status, r.error ?? '', r.stdout, (r.stderr ?? '').slice(0, 3000));
