// Requirements version 3: what may be released (NFR-001), the speed and look behind a yes (NFR-008, NFR-015) and the
// follow-up of a small engine update. The rules run on made-up project folders with files as input; nothing here
// asks GitHub. The contract of the two scripts is in tests/acceptance/README.md, "Release rules".
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { after, test } from 'node:test';
import { abs, exists, jobs, read, workflows } from './lib.mjs';

const PLAN = 'tools/release/plan.mjs';
const FOLLOWUP = 'tools/release/followup.mjs';
const scratch = mkdtempSync(join(tmpdir(), 'mustangimaa-release-'));
after(() => rmSync(scratch, { recursive: true, force: true }));

// ---------------------------------------------------------------- made-up projects and records

const workflow = (godot) => `name: ci\non: { push: { branches: [main] } }\nenv:\n  GODOT_VERSION: ${godot}\njobs: {}\n`;

const FILES = {
  'project.godot': 'config_version=5\nconfig/name="Mustangimaa"\n',
  'export_presets.cfg': '[preset.0]\nplatform="Windows Desktop"\n',
  'src/core/core.gd': 'extends RefCounted\n',
  'src/game/main.tscn': '[gd_scene format=3]\n',
  'assets/models/hobune.gltf': '{"asset":{"version":"2.0"}}',
  'assets/models/hobune.gltf.import': '[remap]\nimporter="scene"\n',
  'i18n/texts.csv': 'keys,et\napp.title,Mustangimaa\n',
  'tools/import/model_import.gd': 'extends EditorScenePostImport\n',
  'tools/ci/check_scripts.gd': 'extends SceneTree\n',
  'src/tools/bench.gd': 'extends Node\n',
  'tests/unit/test_a.gd': 'extends RefCounted\n',
  'RUNBOOK.md': '# Runbook\n',
  'renovate.json': '{}',
};

let folders = 0;
/** A project folder with these files changed (null = left out), this Godot version and these approval records. */
function project({ godot = '4.8-stable', change = {}, records = null } = {}) {
  const root = join(scratch, `p${++folders}`);
  const files = { ...FILES, '.github/workflows/ci.yml': workflow(godot), ...change };
  if (records) files['release/approvals.json'] = typeof records === 'string' ? records : JSON.stringify({ records });
  for (const [rel, content] of Object.entries(files)) {
    if (content === null) continue;
    mkdirSync(dirname(join(root, rel)), { recursive: true });
    writeFileSync(join(root, rel), content);
  }
  return root;
}

function run(script, args) {
  assert.ok(exists(script), `NOT IMPLEMENTED: ${script} does not exist`);
  // No proxy, no token, no network name: the scripts work from local files.
  return spawnSync(process.execPath, [abs(script), ...args], { encoding: 'utf8', timeout: 60_000, cwd: scratch, env: { ...process.env, GH_TOKEN: '', GITHUB_TOKEN: '' } });
}

/** What the rules say about a project: {action, kind, reason, godot, previous_godot, game_hash}. withdrawn: the facts of releases
 * that were taken back. */
function plan(root, last = null, withdrawn = null) {
  const args = ['--root', root];
  if (withdrawn) {
    const f = join(scratch, `withdrawn${++folders}.json`);
    writeFileSync(f, JSON.stringify(withdrawn));
    args.push('--withdrawn', f);
  }
  if (last) {
    const f = join(scratch, `last${++folders}.json`);
    writeFileSync(f, JSON.stringify(last));
    args.push('--last-release', f);
  }
  const r = run(PLAN, args);
  assert.equal(r.status, 0, `plan.mjs ended with ${r.status}: ${r.stderr}`);
  const out = JSON.parse(r.stdout);
  assert.ok(['release', 'hold', 'none'].includes(out.action), `action must be release, hold or none, got ${r.stdout}`);
  assert.ok(typeof out.reason === 'string' && out.reason.length > 5, 'a reason in words is needed');
  return out;
}

const hashOf = (opts) => plan(project(opts)).game_hash;
const PICTURES = Object.fromEntries([...Array(16).keys()].map((i) => [`pilt-${String(i + 1).padStart(2, '0')}.png`, String(i % 10).repeat(64)]));

/** The user's yes to exactly this game with this Godot version. */
const yes = (game_hash, more = {}) => ({
  decision: 'yes', by: 'human', decision_id: '88AE461A-E772-4D57-ACD5-65F56C8E90C7', date: '2026-12-27T10:00:00Z', godot: '4.8-stable', game_hash,
  pictures: { ...PICTURES, 'video.avi': 'a'.repeat(64) },
  bench: { pony_course: 41.2, jump: 33.5, meadow_course: 40.1, start_screen_seconds: 8.5 }, ...more,
});
const no = (game_hash, more = {}) => ({ decision: 'no', by: 'human', decision_id: '70E6C204-0000-4000-8000-000000000000', date: '2026-12-30T10:00:00Z', godot: '4.8-stable', game_hash, ...more });
const released = (game_hash, godot = '4.8-stable', version = '0.1.7') => ({ version, godot, game_hash });

// ---------------------------------------------------------------- the rules

test('NFR-001 / NFR-015: without a recorded yes nothing is released, and the first release always needs one', () => {
  const hash = hashOf();
  assert.match(hash, /^[0-9a-f]{64}$/, 'game_hash must be a SHA-256 in hex');
  assert.equal(plan(project()).action, 'hold', 'first release without any record');
  assert.equal(plan(project({ records: [] })).action, 'hold', 'first release with an empty record file');
  const first = plan(project({ records: [yes(hash)] }));
  assert.equal(first.action, 'release', `first release with a yes: ${first.reason}`);
  assert.equal(first.kind, 'approved');
  assert.equal(plan(project({ godot: '4.8.1-stable', records: [yes(hash)] })).action, 'hold', 'the yes was for 4.8; a first release with 4.8.1 needs its own');
});

test('NFR-001: any change to code, assets, texts, project, import or export settings waits for a new yes', () => {
  const hash = hashOf();
  const last = released(hash);
  const changes = {
    code: { 'src/core/core.gd': 'extends RefCounted\n# new\n' },
    'a new script': { 'src/core/new.gd': 'extends Node\n' },
    'a removed scene': { 'src/game/main.tscn': null },
    'a model': { 'assets/models/hobune.gltf': '{"asset":{"version":"2.1"}}' },
    'texts': { 'i18n/texts.csv': 'keys,et\napp.title,Mustang\n' },
    'project settings': { 'project.godot': 'config_version=5\nconfig/name="Mustang"\n' },
    'import settings': { 'assets/models/hobune.gltf.import': '[remap]\nimporter="keep"\n' },
    'the import script': { 'tools/import/model_import.gd': 'extends EditorScenePostImport\n# new\n' },
    'export settings': { 'export_presets.cfg': '[preset.0]\nplatform="Windows Desktop"\nrunnable=true\n' },
    'a new folder of the game': { 'shaders/water.gdshader': 'shader_type spatial;\n' },
  };
  for (const [what, change] of Object.entries(changes)) {
    const same = plan(project({ change, records: [yes(hash)] }), last);
    assert.equal(same.action, 'hold', `${what} changed, Godot the same: ${same.reason}`);
    const both = plan(project({ change, godot: '4.8.1-stable', records: [yes(hash)] }), last);
    assert.equal(both.action, 'hold', `${what} changed together with a small Godot update: ${both.reason}`);
    const fresh = plan(project({ change, records: [yes(hash), yes(same.game_hash)] }), last);
    assert.equal(fresh.action, 'release', `${what} changed and the user said yes to it: ${fresh.reason}`);
  }
});

test('NFR-001: a small Godot update of an approved game is released without asking, also several in a row', () => {
  const hash = hashOf();
  for (const [from, to] of [['4.8-stable', '4.8.1-stable'], ['4.8.1-stable', '4.8.2-stable'], ['4.8.9-stable', '4.8.10-stable']]) {
    const p = plan(project({ godot: to, records: [yes(hash)] }), released(hash, from));
    assert.equal(p.action, 'release', `${from} -> ${to}: ${p.reason}`);
    assert.equal(p.kind, 'engine_patch', `${from} -> ${to} is a small engine update`);
    assert.equal(p.godot, to);
    assert.equal(p.previous_godot, from);
  }
});

test('NFR-001: a larger or unfinished Godot version waits for the yes', () => {
  const hash = hashOf();
  for (const to of ['4.9-stable', '4.9.1-stable', '4.10-stable', '5.0-stable', '5.8-stable', '4.8.1-rc1', '4.8.1-beta2']) {
    const p = plan(project({ godot: to, records: [yes(hash)] }), released(hash));
    assert.equal(p.action, 'hold', `4.8 -> ${to}: ${p.reason}`);
  }
  const p = plan(project({ godot: '4.9-stable', records: [yes(hash), yes(hash, { godot: '4.9-stable' })] }), released(hash));
  assert.equal(p.action, 'release', `4.9 with its own yes: ${p.reason}`);
});

test('NFR-001: a change to build or test tools only makes no release', () => {
  const hash = hashOf();
  const change = {
    'tools/ci/check_scripts.gd': 'extends SceneTree\n# new\n', 'src/tools/bench.gd': 'extends Node\n# new\n', 'src/tools/new.tscn': '[gd_scene format=3]\n', 'tests/unit/test_a.gd': 'extends RefCounted\n# new\n', 'tests/unit/test_b.gd': 'extends RefCounted\n',
    'RUNBOOK.md': '# Runbook 2\n', 'renovate.json': '{"extends":[]}', '.github/workflows/scan.yml': 'name: scan\n', '.factory/state.json': '{}', 'README.md': 'x\n',
  };
  const p = plan(project({ change, records: [yes(hash)] }), released(hash));
  assert.equal(p.game_hash, hash, 'tools, tests, workflows and documents are not part of the game');
  assert.equal(p.action, 'none', p.reason);
  assert.equal(plan(project({ change, godot: '4.8.1-stable', records: [yes(hash)] }), released(hash)).action, 'release', 'together with a small Godot update the game itself is unchanged');
});

test('NFR-015: after a no nothing is released, not even a small Godot update, until the user says yes again', () => {
  const hash = hashOf();
  const records = [yes(hash), no(hash, { godot: '4.8.1-stable' })];
  for (const godot of ['4.8.1-stable', '4.8.2-stable']) {
    // The bad release was taken back, so the last release may be 4.8 or 4.8.1 here.
    for (const from of ['4.8-stable', '4.8.1-stable']) {
      const p = plan(project({ godot, records }), released(hash, from));
      assert.notEqual(p.action, 'release', `no to 4.8.1, now ${godot} after ${from}: ${p.reason}`);
    }
  }
  const again = yes(hash, { godot: '4.8.2-stable', date: '2027-01-05T10:00:00Z' });
  assert.equal(plan(project({ godot: '4.8.2-stable', records: [...records, again] }), released(hash)).action, 'release', 'a yes to 4.8.2 after the no');
  assert.equal(plan(project({ godot: '4.8.3-stable', records: [...records, again] }), released(hash, '4.8.2-stable')).kind, 'engine_patch', 'small updates go on after the new yes');
  assert.equal(plan(project({ godot: '4.8.2-stable', records: [yes(hash), again, no(hash, { godot: '4.8.2-stable', date: '2027-01-06T10:00:00Z' })] }), released(hash)).action, 'hold', 'a no takes back an earlier yes to the same version');
});

test('NFR-008 / NFR-015: a yes counts only from the user, with 16 pictures, the video and measured speed within the limits', () => {
  const hash = hashOf();
  const bench = yes(hash).bench;
  const bad = {
    'not from the human': { by: 'orchestrator' },
    'without a decision ID': { decision_id: '' },
    'without pictures': { pictures: undefined },
    'with 15 pictures': { pictures: { ...PICTURES, 'pilt-16.png': undefined, 'video.avi': 'a'.repeat(64) } },
    'without the video': { pictures: PICTURES },
    'without a measured speed': { bench: undefined },
    'with 29.9 frames per second on Ponirada': { bench: { ...bench, pony_course: 29.9 } },
    'with 29.9 frames per second in the jump': { bench: { ...bench, jump: 29.9 } },
    'with 29.9 frames per second on Niidurada': { bench: { ...bench, meadow_course: 29.9 } },
    'with 15.1 seconds to the start screen': { bench: { ...bench, start_screen_seconds: 15.1 } },
    'with a missing number': { bench: { ...bench, jump: undefined } },
  };
  for (const [what, more] of Object.entries(bad)) {
    const p = plan(project({ records: [yes(hash, more)] }));
    assert.equal(p.action, 'hold', `a yes ${what} must not release: ${p.reason}`);
  }
  assert.equal(plan(project({ records: [yes(hash, { bench: { pony_course: 30, jump: 30, meadow_course: 30, start_screen_seconds: 15 } })] })).action, 'release', 'exactly at the limits');
});

test('NFR-001: a damaged record file never leads to a release', () => {
  const hash = hashOf();
  for (const records of ['', '{', '[]', '{"records":"yes"}', '{"records":[null]}', `{"records":[{"decision":"yes","game_hash":"${hash}"}]}`]) {
    const r = run(PLAN, ['--root', project({ records })]);
    if (r.status === 0) assert.equal(JSON.parse(r.stdout).action, 'hold', `records ${records}`);
  }
});

// ---------------------------------------------------------------- releases that were taken back

test('NFR-015: a game and Godot version that was withdrawn is held until a yes that knows of it, whatever the reason was', () => {
  const hash = hashOf();
  // The first release was withdrawn: there is no latest release left. The yes that let it out is older than the withdrawal.
  const bad = released(hash, '4.8-stable', '0.1.7');
  const again = plan(project({ records: [yes(hash)] }), null, [bad]);
  assert.equal(again.action, 'hold', `0.1.7 was withdrawn and would be published again: ${again.reason}`);
  assert.match(again.reason, /0\.1\.7/, 'the reason names the withdrawn release');
  // The latest release is an older game; the withdrawn one had a yes of its own.
  assert.equal(plan(project({ records: [yes('b'.repeat(64)), yes(hash)] }), released('b'.repeat(64), '4.8-stable', '0.1.6'), [bad]).action, 'hold', 'a withdrawn game change');
  // A yes that names the withdrawn release was given after it.
  const knows = yes(hash, { despite_withdrawn: ['0.1.7'], date: '2027-01-08T10:00:00Z' });
  assert.equal(plan(project({ records: [yes(hash), knows] }), null, [bad]).action, 'release', 'a newer yes to the withdrawn version');
  assert.equal(plan(project({ records: [knows, no(hash)] }), null, [bad]).action, 'hold', 'and a no after it');
  const twice = plan(project({ records: [yes(hash), knows] }), null, [bad, released(hash, '4.8-stable', '0.1.9')]);
  assert.equal(twice.action, 'hold', 'published again as 0.1.9 and withdrawn again: the yes knows only of 0.1.7');
});

test('NFR-015: a withdrawn small Godot update is not published again, and the next one waits for a yes too', () => {
  const hash = hashOf();
  const last = released(hash, '4.8-stable', '0.1.7');
  const bad = released(hash, '4.8.1-stable', '0.1.8');
  for (const godot of ['4.8.1-stable', '4.8.2-stable']) {
    const p = plan(project({ godot, records: [yes(hash)] }), last, [bad]);
    assert.equal(p.action, 'hold', `4.8.1 was withdrawn, now ${godot}: ${p.reason}`);
  }
  assert.equal(plan(project({ godot: '4.8.2-stable', records: [yes(hash), yes(hash, { godot: '4.8.2-stable' })] }), last, [bad]).action, 'release', 'a yes to 4.8.2');
  assert.equal(plan(project({ godot: '4.8.3-stable', records: [yes(hash), yes(hash, { godot: '4.8.2-stable' })] }), released(hash, '4.8.2-stable', '0.1.9'), [bad]).kind, 'engine_patch', 'small updates go on after the yes to 4.8.2');
  assert.equal(plan(project({ godot: '4.8.2-stable', records: [yes(hash), yes(hash, { godot: '4.8.1-stable', despite_withdrawn: ['0.1.8'] })] }), released(hash, '4.8.1-stable', '0.1.9'), [bad]).kind, 'engine_patch', 'and after a yes to 4.8.1 that knows of the withdrawal');
});

test('NFR-015: a withdrawn release does not hold back another game, and no withdrawn release changes nothing', () => {
  const hash = hashOf();
  const bad = released('b'.repeat(64), '4.8-stable', '0.1.7');
  assert.equal(plan(project({ records: [yes(hash)] }), released('c'.repeat(64), '4.8-stable', '0.1.6'), [bad]).action, 'release', 'the repaired game with its own yes');
  assert.equal(plan(project({ records: [yes(hash)] }), null, []).action, 'release', 'an empty list');
  assert.equal(plan(project({ records: [yes(hash)] }), released(hash), [bad]).action, 'none', 'nothing new since the last release');
});

test('NFR-015: a list of withdrawn releases that cannot be understood stops the release job', () => {
  const root = project({ records: [yes(hashOf())] });
  for (const text of ['', '{', '{}', '[null]', '[{"version":"0.1.7"}]', '[{"version":"0.1.7","godot":"4.8-stable","game_hash":"x"}]']) {
    const f = join(scratch, `broken${++folders}.json`);
    writeFileSync(f, text);
    const r = run(PLAN, ['--root', root, '--withdrawn', f]);
    assert.ok(r.status !== 0 && !/"action":"release"/.test(r.stdout), `withdrawn list ${text || '(empty file)'}: exit code ${r.status}, ${r.stdout}`);
    assert.doesNotMatch(r.stderr, /Unknown option/, 'NOT IMPLEMENTED: plan.mjs has no option --withdrawn');
  }
  const gone = run(PLAN, ['--root', root, '--withdrawn', join(scratch, 'missing.json')]);
  assert.notEqual(gone.status, 0, 'a missing file');
});

test('NFR-001: whatever is left out of the hash the user said yes to is left out of the exe too', () => {
  const filter = /^exclude_filter="([^"]*)"/m.exec(read('export_presets.cfg'))?.[1].split(',').map((x) => x.trim()).filter(Boolean) ?? [];
  // Godot compares the whole path with each pattern; * stands for any text, also with folders in it.
  const excluded = (path) => filter.some((p) => new RegExp(`^${p.replace(/[.+^${}()|[\]\\]/g, '\\$&').replaceAll('*', '.*').replaceAll('?', '.')}$`, 'i').test(path));
  const base = hashOf();
  const places = ['src/tools/x.tscn', 'tests/x.gd', 'tests/acceptance/x.json', 'tools/ci/x.gd', 'tools/release/x.json', 'release/x.json', 'build/x.png', 'export/x.png', 'save/x.json',
    'logs/x.json', 'renovate.json', 'seaded.json', 'i18n/other.translation', 'assets/x.translation', 'x.tres', 'src/x.json'];
  const loose = places.filter((path) => hashOf({ change: { [path]: '{"new":1}' } }) === base && !excluded(path));
  // i18n/texts.et.translation is the one exception: every import makes it from i18n/texts.csv, which is in the hash.
  assert.deepEqual(loose, [], `these could go into the exe without a yes: ${loose.join(', ')}`);
});

// ---------------------------------------------------------------- the follow-up notice

test('NFR-015: the notice after a small engine update names the release, both Godot versions, the deadline 7 days later and what to do', () => {
  for (const [at, deadline] of [['2027-01-02T10:00:00Z', '2027-01-09'], ['2026-12-28T23:30:00Z', '2027-01-04'], ['2028-02-25T08:00:00Z', '2028-03-03']]) {
    const r = run(FOLLOWUP, ['--version', '0.1.42', '--from', '4.8-stable', '--to', '4.8.1-stable', '--released', at]);
    assert.equal(r.status, 0, `followup.mjs ended with ${r.status}: ${r.stderr}`);
    const { title, body } = JSON.parse(r.stdout);
    assert.match(title, /0\.1\.42/, 'the title names the release');
    assert.match(body, /0\.1\.42/, 'release version');
    assert.match(body, /4\.8(?:-stable)?(?![.\d])/, 'old Godot version');
    assert.match(body, /4\.8\.1/, 'new Godot version');
    assert.ok(body.includes(deadline), `released ${at}: the deadline ${deadline} is missing`);
    assert.match(body, /res:\/\/src\/tools\/pictures\.tscn/, 'how to make the pictures and the video');
    assert.match(body, /res:\/\/src\/tools\/bench\.tscn/, 'how to measure the speed');
    assert.match(body, /RUNBOOK\.md/, 'where taking a release back is described');
    assert.match(`${title} ${body}`, /[õäöü]/, 'the notice is in Estonian');
  }
});

// ---------------------------------------------------------------- the workflow follows the rules

/** The workflow with the job that publishes releases. */
function publishing() {
  const all = workflows().flatMap((w) => jobs(w.text).filter((j) => /gh release create|action-gh-release/.test(j.body.replace(/^\s*#.*$/gm, ''))).map((j) => ({ ...j, file: w.file, text: w.text })));
  assert.equal(all.length, 1, `exactly one job may publish a release, found ${all.map((j) => `${j.file}#${j.name}`).join(', ') || 'none'}`);
  return all[0];
}
const needsOf = (body) => (/^ {4}needs:[ \t]*(?:\[([^\]]*)\]|([\w-]+)|((?:\n {6}- *[\w-]+)+))/m.exec(body)?.slice(1).find(Boolean) ?? '').split(/[\s,]+/).filter((x) => x && x !== '-');
const steps = (body) => body.split(/^ {6}- /m).slice(1);

test('NFR-001: CI publishes only when the release rules say so, after tests and scans, for the same commit', () => {
  const job = publishing();
  const rules = jobs(job.text).find((j) => /node tools\/release\/plan\.mjs/.test(j.body));
  assert.ok(rules, 'NOT IMPLEMENTED: no job runs tools/release/plan.mjs');
  assert.notEqual(rules.name, job.name, 'the rules run in a job of their own, before the release job');
  assert.match(rules.body, /^ {4}outputs:\s*\n(?: {6}.*\n)*? {6}action:/m, `the job ${rules.name} must have the output "action"`);
  assert.match(rules.body, /--last-release/, 'the rules need the last release');
  const needs = needsOf(job.body);
  for (const n of ['test', 'scan', rules.name]) assert.ok(needs.includes(n), `${job.name} must need the job ${n}, it needs ${needs.join(', ')}`);
  const cond = /^ {4}if:\s*(.+(?:\n {6,}.+)*)/m.exec(job.body)?.[1] ?? '';
  assert.match(cond, new RegExp(`needs\\.${rules.name}\\.outputs\\.action\\s*==\\s*'release'`), `${job.name} must run only when the rules say 'release', its condition is: ${cond}`);
  assert.doesNotMatch(cond, /\|\||always\(\)|failure\(\)/, 'nothing else may start a release');
  assert.match(cond, /refs\/heads\/main/, 'only main is released');
  assert.doesNotMatch(rules.body, /continue-on-error:\s*true/, 'a failed check of the rules must stop the release');
  assert.match(rules.body, /--withdrawn/, 'NOT IMPLEMENTED: the rules must be told which releases were withdrawn (NFR-015)');
});

test('NFR-001: each release carries the facts the next check of the rules needs', () => {
  const create = steps(publishing().body).find((s) => /gh release create/.test(s)) ?? '';
  assert.match(create, /release\.json/, 'release.json ({version, godot, game_hash}) must be one of the files of the release');
});

test('NFR-015: together with a small engine update CI opens the follow-up issue, and only then', () => {
  const publish = publishing();
  const at = (job) => steps(job.body).findIndex((s) => /gh issue create/.test(s));
  // In the publishing job after the release, or in a job of its own that needs it and can be run again alone.
  const job = at(publish) >= 0 ? publish : jobs(publish.text).find((j) => at(j) >= 0);
  assert.ok(job, 'NOT IMPLEMENTED: no job opens an issue');
  const step = steps(job.body)[at(job)];
  if (job.name === publish.name) {
    assert.ok(at(job) > steps(job.body).findIndex((s) => /gh release create/.test(s)), 'the issue comes after the release it is about');
    assert.match(step, /if:.*engine_patch/, 'the issue is only for small engine updates');
  } else {
    assert.ok(needsOf(job.body).includes(publish.name), `${job.name} must need ${publish.name}`);
    assert.match(`${/^ {4}if:.*/m.exec(job.body)?.[0] ?? ''}\n${step}`, /if:.*engine_patch/, 'the issue is only for small engine updates');
  }
  assert.match(step, /tools\/release\/followup\.mjs/, 'its text comes from tools/release/followup.mjs');
  assert.match(job.body, /^ {6}issues:\s*write/m, 'the job needs the permission issues: write');
});

test('NFR-001: Renovate merges small Godot updates by itself after the checks, larger ones never', () => {
  const r = JSON.parse(read('renovate.json'));
  const merged = (type) => {
    let auto = r.automerge ?? false;
    for (const rule of r.packageRules ?? []) {
      const names = rule.matchPackageNames ?? rule.matchDepNames;
      if (names && !names.includes('godotengine/godot')) continue;
      if (rule.matchUpdateTypes && !rule.matchUpdateTypes.includes(type)) continue;
      if (rule.automerge !== undefined) auto = rule.automerge;
    }
    return auto;
  };
  assert.equal(merged('patch'), true, 'Godot x.y.z -> x.y.(z+1)');
  assert.equal(merged('minor'), false, 'Godot x.y -> x.(y+1)');
  assert.equal(merged('major'), false, 'Godot x -> x+1');
  assert.doesNotMatch(JSON.stringify(r), /ignoreTests/, 'never without the checks');
});

test('NFR-015: the runbook tells how to record the yes or no, the 7-day follow-up and how to take a release back', () => {
  const rb = read('RUNBOOK.md');
  assert.match(rb, /release\/approvals\.json/, 'where the user\'s yes or no is recorded');
  assert.match(rb, /tools\/release\/plan\.mjs/, 'how to ask the rules');
  assert.match(rb, /7[ -]days?|seven days/i, 'the deadline of the follow-up');
  assert.match(rb, /pre-?release/i, 'how the previous release becomes the latest again');
  assert.match(rb, /despite_withdrawn/, 'NOT IMPLEMENTED: how a withdrawn version may be released again');
});
