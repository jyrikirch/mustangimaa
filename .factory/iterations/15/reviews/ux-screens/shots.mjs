// Runs walk.gd with the delivered exe as Godot's main pack. Usage: node shots.mjs <ux-screens dir>
import { spawnSync } from 'node:child_process';
import { join, resolve } from 'node:path';
const out = resolve(process.argv[2]).replaceAll('\\', '/');
const project = resolve(out, '../../../../..').replaceAll('\\', '/');
const godot = join(process.env.LOCALAPPDATA,
  'Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe');
const r = spawnSync(godot, ['--main-pack', resolve(project, '../../mustangimaa-valjund/Mustangimaa.exe'), '-s', `${out}/${process.argv[3] ?? 'walk.gd'}`, '--', out, project],
  { cwd: out, encoding: 'utf8', timeout: 560000 });
console.log(r.status, r.error ?? '', r.stdout.replaceAll(process.env.USERNAME, '<user>'), (r.stderr ?? '').replaceAll(process.env.USERNAME, '<user>').slice(0, 3000));
