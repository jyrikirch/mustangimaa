import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { writeFileSync, readFileSync } from 'node:fs';

// UX walk of iteration 10. walk.gd.part holds the last steps run (create form and parent gate); the helpers come from the
// iteration 9 script.
const out = process.argv[2];
const first = readFileSync(join(out, '../../../9/reviews/ux-screens/shots.gd'), 'utf8');
const head = first.slice(0, first.indexOf('func gate('));
writeFileSync(join(out, 'shots.gd'), head + readFileSync(join(out, 'walk.gd.part'), 'utf8'));
const godot = join(process.env.LOCALAPPDATA,
  'Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe');
const r = spawnSync(godot, ['--path', join(out, '../../../../..'), '-s', join(out, 'shots.gd'), '--', out],
  { encoding: 'utf8', timeout: 500000 });
console.log(r.status, r.error ?? '', r.stdout, (r.stderr ?? '').slice(0, 3000));
