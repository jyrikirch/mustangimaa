// FR-020 AC-5 (requirements version 5): every sound and piece of music is a real recording with a row of its own in
// assets/ASSETS.csv: page address, author, licence and what was changed. The voice lines (assets/voice/) and the silent
// helper file vaikus.ogg are not meant.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { abs, exists, parseCsv, read, walk } from './lib.mjs';

const HELPER = 'audio/vaikus.ogg';
const files = walk('assets/audio').map((f) => f.slice('assets/'.length)).filter((f) => !f.endsWith('.import') && f !== HELPER);
const rows = () => parseCsv(read('assets/ASSETS.csv')).slice(1).map(([path, source, license, author]) => ({ path, source: source ?? '', license: license ?? '', author: author ?? '' }));
const isSound = (f) => /\.(ogg|wav|mp3)$/i.test(f);

/** The synthesised files of iterations 1 to 8. */
const SYNTHESISED = new Set([
  '2a3457e4910868b8b1243861556d9c451f737d7973bde0b56cfe72f0db6959da', '4aee2cc04b33e98d5437222775bb36b86e001a563aa32a8c2743979ea64f03f5',
  '12ebd3305603cc79dd013fd71245ec99c17840678e033c46d83d5965600d750d', '3f6e8b684651b4eee0f4aa04525572f47fb464162860df21ba9d772945b27b05',
  'a36d035e07c3e93a3a34b007b560e22faf5e00467b11777834b9aef358827a32', '6d80305928d1643628635cc06144dd296c5e4206104b469d3325d5d348faf3fd',
  '1daefd0854873ef9e8b97b6eddf13468421adf39b5fe635f59d449b0cbce2778', 'aadcb9b1e21829b68104f69b3b4b0bb4529d138b6585c2b013be1469027f3396',
  '0e72930a651c81a370edafa438e3da45ff92874fb0a20c8a9608c6fd10ce473b',
]);

test('FR-020 / AC-5: hooves on three kinds of ground, neighing, snorting, bird song, stable sounds and music each have a file', () => {
  const names = files.filter(isSound).map((f) => f.slice('audio/'.length));
  const count = (re) => names.filter((n) => re.test(n)).length;
  assert.ok(count(/^hoof/) >= 3, `hooves on grass, sand and wood: ${names.join(', ')}`);
  assert.ok(count(/^amb/) >= 2, `bird song and stable sounds: ${names.join(', ')}`);
  assert.ok(count(/^music/) >= 1, `music: ${names.join(', ')}`);
  assert.ok(count(/^(?!hoof|amb|music)/) >= 2, `neighing and snorting: ${names.join(', ')}`);
});

test('FR-020 / AC-5: every sound file has a row of its own with page address, author, licence and what was changed', () => {
  const list = rows();
  const bad = list.filter((r) => r.path.endsWith('/') && 'audio/x'.startsWith(r.path)).map((r) => `${r.path}: one row for the whole folder`);
  for (const f of files.filter(isSound)) {
    const own = list.filter((r) => r.path === f);
    if (own.length !== 1) { bad.push(`${f}: ${own.length} rows of its own`); continue; }
    const { source, license, author } = own[0];
    if (!/https:\/\/[\w.-]+\.[a-z]{2,}\/[^\s",;]{3,}/i.test(source)) bad.push(`${f}: no address of the recording's page (https) in "${source}"`);
    if (!/(changes|muudetud)\s*:\s*\S{3,}/i.test(source)) bad.push(`${f}: "${source}" does not say what was changed (changes: ...)`);
    if (author.trim().length < 3 || /mustangimaa/i.test(author)) bad.push(`${f}: author "${author}"`);
    if (!/^(CC0-1\.0|CC-BY-4\.0|OFL-1\.1|MIT|BSD-[23]-Clause)$/i.test(license.trim())) bad.push(`${f}: licence "${license}"`);
  }
  assert.deepEqual(bad, [], bad.join('\n'));
});

test('FR-020 / AC-5: no sound file is synthesised', () => {
  const list = rows();
  const bad = [];
  for (const f of files.filter(isSound)) {
    if (SYNTHESISED.has(createHash('sha256').update(readFileSync(abs(`assets/${f}`))).digest('hex'))) bad.push(`${f} is still the synthesised file of iteration 8`);
    const r = list.find((x) => x.path === f || (x.path.endsWith('/') && f.startsWith(x.path)));
    if (/synthesi[sz]|make_sounds|sünte/i.test(r?.source ?? '')) bad.push(`${f}: ${r.source}`);
  }
  const script = 'tools/audio/make_sounds.py';
  if (exists(script)) {
    const made = files.filter(isSound).map((f) => f.slice('audio/'.length).replace(/\.\w+$/, '')).filter((n) => read(script).includes(`"${n}"`));
    if (made.length) bad.push(`${script} still makes ${made.join(', ')}`);
  }
  assert.deepEqual(bad, [], bad.join('\n'));
});
