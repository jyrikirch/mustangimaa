// Requirements version 2: model licences and leftovers (NFR-011), no harsh animations (FR-030 AC-7), the threat model
// (SEC-008), and the files of the display run on the reference PC (NFR-008 numbers, NFR-015 pictures and video).
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { test } from 'node:test';
import { abs, exists, parseCsv, read, sources, stripGdComments, walk } from './lib.mjs';

const MODEL = /\.(gltf|glb|fbx|obj)$/i;
const PICTURE = /\.(jpe?g|png|webp|ktx2?|exr|hdr)$/i;

/** Model files and the texture pictures of the 3D world, as paths below assets/. */
const worldFiles = () =>
  walk('assets').map((f) => f.slice('assets/'.length)).filter((f) => (MODEL.test(f) || PICTURE.test(f)) && !f.startsWith('ui/'));

function entries() {
  return parseCsv(read('assets/ASSETS.csv')).slice(1).map(([path, source, license, author]) => ({ path, source, license, author }));
}
const entryOf = (list, f) => list.filter((e) => (e.path.endsWith('/') ? f.startsWith(e.path) : f === e.path)).sort((a, b) => b.path.length - a.path.length)[0];

function requireModels() {
  const files = worldFiles();
  assert.ok(files.some((f) => MODEL.test(f)), 'NOT IMPLEMENTED: no 3D model files under assets/');
  return files;
}

test('NFR-011: every 3D model and ground texture is CC0 with the address of its page', () => {
  const list = entries();
  const bad = [];
  for (const f of requireModels()) {
    const e = entryOf(list, f);
    if (!e) { bad.push(`${f}: no entry in ASSETS.csv`); continue; }
    if (!/^cc0/i.test(e.license)) bad.push(`${f}: licence ${e.license}`);
    const own = /Mustangimaa/.test(e.author);
    if (!own && !/https:\/\/([\w-]+\.)*(quaternius\.com|ambientcg\.com)\//.test(e.source)) bad.push(`${f}: no page address (quaternius.com or ambientcg.com) in "${e.source}"`);
  }
  assert.deepEqual([...new Set(bad)].slice(0, 20), [], bad.slice(0, 20).join('\n'));
});

test('NFR-011: the licence file of every model collection is kept beside its models', () => {
  const list = entries();
  const missing = new Set();
  for (const f of requireModels().filter((x) => MODEL.test(x))) {
    if (/Mustangimaa/.test(entryOf(list, f)?.author ?? '')) continue;
    let dir = `assets/${f}`;
    let ok = false;
    while (!ok && dir.includes('/')) {
      dir = dir.slice(0, dir.lastIndexOf('/'));
      if (dir === 'assets') break;
      const lic = readdirSync(abs(dir)).find((n) => /^licen[sc]e\.txt$/i.test(n));
      ok = Boolean(lic) && /CC0 1\.0/.test(read(`${dir}/${lic}`));
    }
    if (!ok) missing.add(f.slice(0, f.lastIndexOf('/')) || f);
  }
  assert.deepEqual([...missing], [], `no License.txt with the CC0 text above: ${[...missing].join(', ')}`);
});

test('NFR-011: only used model files are in the game', () => {
  const files = requireModels();
  // Texts that can name an asset: the game's scripts, scenes and resources, and the models themselves (their textures).
  const users = [
    ...sources(['.gd', '.tscn', '.tres', '.gdshader']).map((f) => [f, read(f)]),
    ...files.filter((f) => MODEL.test(f)).map((f) => [f, readFileSync(abs(`assets/${f}`), 'latin1')]),
  ];
  const unused = files.filter((f) => {
    const name = f.slice(f.lastIndexOf('/') + 1);
    const stem = name.replace(/\.[^.]+$/, '');
    // "Rock_3" may be written as "Rock_%d" in a script.
    const names = [stem, stem.replace(/\d+/, '%d')];
    return !users.some(([u, t]) => u !== f && names.some((n) => t.includes(n)));
  });
  assert.deepEqual(unused, [], `model or texture files that nothing uses:\n${unused.join('\n')}`);
});

test('FR-030 / AC-7: the game never names a falling, hitting or dying animation', () => {
  requireModels();
  const harsh = /["'&/](Death|Attack_\w+|Idle_HitReact\d*|HitRecieve\w*|Punch_\w+|Kick_\w+|Sword_\w+|Idle_Sword|Gun_\w+|Idle_Gun\w*|Run_Shoot)["']/;
  const hits = sources(['.gd', '.tscn', '.tres']).filter((f) => f.startsWith('src/')).flatMap((f) => {
    const m = harsh.exec(f.endsWith('.gd') ? stripGdComments(read(f)) : read(f));
    return m ? [`${f}: ${m[1]}`] : [];
  });
  assert.deepEqual(hits, [], hits.join('\n'));
});

test('SEC-008: a written threat model covers saves, downloaded models and textures, the build and the release', () => {
  const dir = '.factory/adr';
  const docs = (exists(dir) ? readdirSync(abs(dir)) : []).filter((f) => f.endsWith('.md')).map((f) => read(`${dir}/${f}`));
  const doc = docs.find((t) => /^#.*(ohumudel|threat model)/im.test(t));
  assert.ok(doc, 'NOT IMPLEMENTED: no document in .factory/adr/ has a heading with "ohumudel" or "threat model"');
  for (const [what, re] of [
    ['save files', /salvestus|save file/i], ['models', /3D[- ]?mudel|allalaaditud mudel|hobusemudel|(3D|downloaded) model/i], ['textures', /tekstuur|texture/i],
    ['the build', /ehitami|\bbuild/i], ['the release', /väljala|release/i],
  ]) assert.match(doc, re, `the threat model does not cover ${what}`);
  assert.ok(doc.length > 1500, 'the threat model is only a stub');
});

// ---------------------------------------------------------------- the display run on the reference PC

const VIEWS = ['farm', 'horse_close', 'pony_course', 'jump', 'meadow_course'];
const LEVELS = ['low', 'medium', 'high'];

test('NFR-008: on the reference PC low quality rides at 30 frames per second or more and starts within 15 s (MUSTANGIMAA_BENCH)', (t) => {
  const file = process.env.MUSTANGIMAA_BENCH;
  if (!file) { t.skip('MUSTANGIMAA_BENCH not set; run the benchmark with a display on the reference PC first'); return; }
  const d = JSON.parse(readFileSync(file, 'utf8'));
  assert.ok(d.cpu && d.gpu, 'processor and graphics card names');
  assert.doesNotMatch(d.gpu, /llvmpipe|swiftshader|basic render/i, 'measured without a graphics card');
  assert.deepEqual(d.resolution, [1920, 1080]);
  assert.equal(d.vsync, false);
  const slow = [];
  for (const quality of LEVELS) for (const view of VIEWS) {
    const r = d.views.find((x) => x.view === view && x.quality === quality);
    assert.ok(r, `${view} on ${quality} is missing`);
    assert.ok(r.seconds >= 10, `${view} on ${quality} lasted ${r.seconds} s, at least 10 needed`);
    assert.ok(r.avg_fps > 0 && r.worst1_ms > 0, `${view} on ${quality}: numbers`);
    if (view === 'jump') assert.ok(r.jumps >= r.seconds / 4, `${quality}: the horse jumped ${r.jumps} times in ${r.seconds} s, it must jump all the time`);
    if (quality === 'low' && ['pony_course', 'jump', 'meadow_course'].includes(view) && r.avg_fps < 30) slow.push(`${view}: ${r.avg_fps}`);
    if (quality === 'medium' && r.avg_fps < 30) t.diagnostic(`TELL THE USER: medium quality runs under 30 in ${view}: ${r.avg_fps}`);
  }
  assert.deepEqual(slow, [], `under 30 frames per second on low: ${slow.join(', ')}`);
  assert.ok(d.start_screen_seconds <= 15, `the start screen took ${d.start_screen_seconds} s`);
});

test('NFR-015: the picture set has 13 different 1920 × 1080 pictures and a video of up to a minute (MUSTANGIMAA_LOOK)', (t) => {
  const dir = process.env.MUSTANGIMAA_LOOK;
  if (!dir) { t.skip('MUSTANGIMAA_LOOK not set; make the pictures with a display first'); return; }
  const seen = new Set();
  for (let i = 1; i <= 13; i++) {
    const f = join(dir, `pilt-${String(i).padStart(2, '0')}.png`);
    assert.ok(existsSync(f), `${f} is missing`);
    const b = readFileSync(f);
    assert.equal(b.toString('latin1', 1, 4), 'PNG', `${f} is not a PNG`);
    assert.deepEqual([b.readUInt32BE(16), b.readUInt32BE(20)], [1920, 1080], `${f}: size`);
    assert.ok(b.length > 200_000, `${f} is nearly empty (${b.length} bytes)`);
    seen.add(createHash('sha256').update(b).digest('hex'));
  }
  assert.equal(seen.size, 13, 'some pictures are the same');
  const v = readFileSync(join(dir, 'video.avi')).subarray(0, 4096);
  const at = v.indexOf('avih');
  assert.ok(v.toString('latin1', 0, 4) === 'RIFF' && at > 0, 'video.avi is not an AVI file');
  const h = at + 8;
  const seconds = (v.readUInt32LE(h) * v.readUInt32LE(h + 16)) / 1e6;
  assert.ok(seconds > 5 && seconds <= 60, `the video lasts ${seconds} s`);
  assert.deepEqual([v.readUInt32LE(h + 32), v.readUInt32LE(h + 36)], [1920, 1080], 'video size');
});
