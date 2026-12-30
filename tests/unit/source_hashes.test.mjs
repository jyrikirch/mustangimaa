// CODE-40, ARCH-40, SEC-F-13: assets/ASSETS.csv says which download every sound and the font were made from, with its SHA-256.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';

const read = (path) => readFileSync(new URL(`../../${path}`, import.meta.url));
const lines = read('assets/ASSETS.csv').toString('utf8').split(/\r?\n/);
const source = (line) => line.match(/ as (\S+) \(sha256 ([0-9a-f]{64})\)/);

test('every recording the sound script uses is named in ASSETS.csv with its SHA-256', () => {
  const used = [...read('tools/audio/cut_recordings.mjs').toString('utf8').matchAll(/'((?:bsb|muusika)-\w+)'/g)].map((m) => `${m[1]}.mp3`).sort();
  const named = lines.filter((l) => l.startsWith('audio/')).map(source).filter(Boolean);
  assert.equal(used.length, 9, used.join(', '));
  assert.deepEqual(named.map((m) => m[1]).sort(), used);
  assert.equal(new Set(named.map((m) => m[2])).size, used.length, 'each has a hash of its own');
});

test('the font is the file that was downloaded', () => {
  const [, name, hash] = source(lines.find((l) => l.startsWith('fonts/Nunito.ttf,')));
  assert.equal(name, 'Nunito.ttf');
  assert.equal(createHash('sha256').update(read('assets/fonts/Nunito.ttf')).digest('hex'), hash);
});
