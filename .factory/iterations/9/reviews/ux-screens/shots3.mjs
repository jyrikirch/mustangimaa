import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { writeFileSync, readFileSync } from 'node:fs';

// UX-38 and UX-37: the explanation box, and one more Enter after the parent gate.
const out = process.argv[2];
const first = readFileSync(join(out, 'shots.gd'), 'utf8');
const head = first.slice(0, first.indexOf('func gate('));
const gd = head + `func _run() -> void:
	begin()
	s.player("3-4")
	await frames()
	s.ui._begin_care("comb")
	await frames()
	await shot("30_care_explain")
	await key(KEY_E)
	print("after E box=", s.ui._overlay.explaining())
	s.close()
	begin()
	s.player("10-12")
	s.core.lead_horse_to("paddock")
	s.run(6.0)
	s.core.lead_horse_to("arena")
	await frames()
	await shot("31_gate_explain")
	s.close()
	begin()
	s.player("7-9")
	var p: Dictionary = s.core.open_parent_gate()
	await frames()
	for c in str(p["a"] * p["b"]):
		await key(KEY_0 + int(c), c.unicode_at(0))
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	print("after gate + one more Enter: screen=", s.core.screen(), " age=", s.core.math_progress()["age_group"])
	s.close()
	quit()
`;
writeFileSync(join(out, 'shots3.gd'), gd);
const r = spawnSync('C:/Users/jyrik/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe',
  ['--path', 'C:/Users/jyrik/Claude/projects/mustangimaa', '-s', join(out, 'shots3.gd'), '--', out], { encoding: 'utf8', timeout: 300000 });
console.log(r.status, r.error ?? '', r.stdout, (r.stderr ?? '').slice(0, 3000));
