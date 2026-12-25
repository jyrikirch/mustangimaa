// NFR-010 texts, FR-019 AC-4 voice files, FR-018 AC-2 wording, NFR-011 asset licences.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { exists, parseCsv, read, sources, texts, voiceFile, walk } from './lib.mjs';

test('NFR-010: all texts are in one Estonian translation file registered in project.godot', () => {
  const t = texts();
  assert.ok(t.size > 0, 'texts.csv has no texts');
  const rows = parseCsv(read('i18n/texts.csv')).slice(1).map((r) => r[0]);
  const dupes = rows.filter((k, i) => rows.indexOf(k) !== i);
  assert.deepEqual(dupes, [], `duplicate keys: ${dupes.join(', ')}`);
  const empty = [...t].filter(([, v]) => v.trim() === '').map(([k]) => k);
  assert.deepEqual(empty, [], `keys without Estonian text: ${empty.join(', ')}`);
  assert.ok(exists('project.godot'), 'project.godot missing');
  assert.match(read('project.godot'), /locale\/translations=PackedStringArray\([^)]*res:\/\/i18n\/texts\.[a-z]+\.translation/, 'register i18n/texts.csv (its .translation) in internationalization/locale/translations');
  const others = walk('.').filter((f) => /\.(csv|po|pot)$/.test(f) && f !== 'i18n/texts.csv' && !f.startsWith('assets/'));
  assert.deepEqual(others, [], `texts must be in one file; other translation files: ${others.join(', ')}`);
});

test('NFR-010: scene texts are translation keys, not hard-coded Estonian', () => {
  const t = texts();
  const bad = [];
  for (const f of sources(['.tscn'])) {
    for (const m of read(f).matchAll(/^(?:text|tooltip_text|placeholder_text)\s*=\s*"((?:[^"\\]|\\.)*)"/gm)) {
      if (m[1] !== '' && !t.has(m[1])) bad.push(`${f}: "${m[1]}"`);
    }
  }
  assert.deepEqual(bad, [], `scene texts that are not keys in texts.csv:\n${bad.join('\n')}`);
});

test('FR-019 / AC-4: every text and every number 0-1000 has an Estonian voice file; a missing one fails the build', () => {
  const t = texts();
  const missingKeys = [];
  for (let n = 0; n <= 1000; n++) if (!t.has(`num.${n}`)) missingKeys.push(`num.${n}`);
  assert.deepEqual(missingKeys.slice(0, 20), [], `number texts missing (${missingKeys.length}): ${missingKeys.slice(0, 20).join(', ')}`);
  const noVoice = [...t.keys()].filter((k) => !voiceFile(k));
  assert.deepEqual(noVoice.slice(0, 30), [], `${noVoice.length} texts without a voice file in assets/voice/, e.g. ${noVoice.slice(0, 30).join(', ')}`);
});

test('FR-018 / AC-2: no text calls a mistake wrong, and there is no losing or game over', () => {
  const harsh = /(^|[^\p{L}])(vale|valesti|kaotasid|kaotus|mäng läbi|game over)([^\p{L}]|$)/iu;
  const bad = [...texts()].filter(([, v]) => harsh.test(v)).map(([k, v]) => `${k}: ${v}`);
  assert.deepEqual(bad, [], `harsh wording:\n${bad.join('\n')}`);
});

const ALLOWED = new Set(['cc0', 'cc010', 'ccby40', 'ofl', 'ofl11', 'silofl', 'silofl11', 'mit', 'bsd', 'bsd2clause', 'bsd3clause', 'isc', 'zlib']);
const norm = (l) => l.toLowerCase().replace(/[^a-z0-9]/g, '');
const MEDIA = /\.(glb|gltf|fbx|obj|blend|png|jpe?g|webp|svg|ktx2?|exr|hdr|ogg|wav|mp3|ttf|otf|woff2?)$/i;

function register() {
  assert.ok(exists('assets/ASSETS.csv'), 'NOT IMPLEMENTED: assets/ASSETS.csv (asset register) missing');
  const rows = parseCsv(read('assets/ASSETS.csv'));
  assert.deepEqual(rows[0], ['path', 'source', 'license', 'author'], 'ASSETS.csv header must be path,source,license,author');
  return rows.slice(1).map(([path, source, license, author]) => ({ path, source, license, author }));
}

test('NFR-011: every asset file has a source, an allowed licence and an author in assets/ASSETS.csv', () => {
  const entries = register();
  // The only exception, by the user's decision 389EC9B3: CC BY-NC-SA 4.0 for the voice files, entry path exactly `voice/`.
  const byDecision = (e) => e.path === 'voice/' && e.license === 'CC-BY-NC-SA-4.0';
  const badLicence = entries.filter((e) => !ALLOWED.has(norm(e.license ?? '')) && !byDecision(e)).map((e) => `${e.path}: ${e.license}`);
  assert.deepEqual(badLicence, [], `licences outside CC0 / CC BY 4.0 / SIL OFL / MIT-BSD:\n${badLicence.join('\n')}`);
  const incomplete = entries.filter((e) => !e.path || !e.source || !e.author).map((e) => e.path);
  assert.deepEqual(incomplete, [], `entries without source or author: ${incomplete.join(', ')}`);
  const files = walk('assets').map((f) => f.slice('assets/'.length)).filter((f) => f !== 'ASSETS.csv' && !f.endsWith('.import'));
  assert.ok(files.length > 0, 'no assets yet');
  const covered = (f) => entries.some((e) => (e.path.endsWith('/') ? f.startsWith(e.path) : f === e.path));
  const missing = files.filter((f) => !covered(f));
  assert.deepEqual(missing.slice(0, 30), [], `${missing.length} asset files without a register entry, e.g.:\n${missing.slice(0, 30).join('\n')}`);
  const outside = walk('.').filter((f) => MEDIA.test(f) && !f.startsWith('assets/'));
  assert.deepEqual(outside, [], `media files outside assets/ (not covered by the register): ${outside.join(', ')}`);
});

test('NFR-011: LITSENTSID.txt names every asset author and licence', () => {
  const entries = register();
  assert.ok(exists('LITSENTSID.txt'), 'LITSENTSID.txt missing');
  const lic = read('LITSENTSID.txt');
  const missing = [...new Set(entries.map((e) => e.author))].filter((a) => a && !lic.includes(a));
  assert.deepEqual(missing, [], `authors missing from LITSENTSID.txt: ${missing.join(', ')}`);
  const licences = [...new Set(entries.map((e) => e.license))].filter((l) => l && !lic.includes(l));
  assert.deepEqual(licences, [], `licences missing from LITSENTSID.txt: ${licences.join(', ')}`);
});
