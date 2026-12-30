import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { writeFileSync } from 'node:fs';

// Two checks: the cabinet text with all nine awards, and whether "Vaheta hobust" changes anything visible.
const out = process.argv[2];
const gd = `extends SceneTree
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
	print(name, " selected=", s.core.selected_horse(), " toast_w=", s.ui._toast.size.x, " toast_x=", s.ui._toast.position.x)

func _run() -> void:
	s = load("res://src/tools/stage.gd").new(root)
	s.player("7-9")
	s.run(5.0)
	await shot("26_selected_first")
	s.ui._switch_horse()
	s.run(1.0)
	await shot("27_selected_after_switch")
	var all := []
	for c in ["pony", "meadow"]:
		all.append("award.rosette." + c)
		for t in ["bronze", "silver", "gold"]:
			all.append("award.medal." + t + "." + c)
	all.append("award.trophy")
	s.ui.toast_text(", ".join(all.map(func(k): return s.core.text(k))))
	await shot("28_cabinet_nine_awards")
	s.close()
	quit()
`;
writeFileSync(join(out, 'shots2.gd'), gd);
const r = spawnSync('C:/Users/jyrik/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe',
  ['--path', 'C:/Users/jyrik/Claude/projects/mustangimaa', '-s', join(out, 'shots2.gd'), '--', out], { encoding: 'utf8', timeout: 200000 });
console.log(r.status, r.error ?? '', r.stdout, (r.stderr ?? '').slice(0, 3000));
