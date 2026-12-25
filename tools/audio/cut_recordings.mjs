#!/usr/bin/env node
// Makes the game's sounds (assets/audio/*.ogg) from real recordings (FR-020 AC-5 to AC-7). Nothing is synthesised: the
// recordings are cut, joined, evened out in loudness and changed in tone, and that is what the "changes:" notes in
// assets/ASSETS.csv say. Decision A0FA0B46 names the recordings; their page addresses, authors, file names and
// SHA-256 are in ASSETS.csv, and a file with another hash is not used.
//
// Usage: node tools/audio/cut_recordings.mjs <folder with the downloaded .mp3 files> [name ...]
// Needs VLC in its default folder (decoding and Ogg Vorbis). Prints what it measured in every finished file.
// Afterwards: godot --headless --path . --import, then the tests of FR-020.
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cutAt, samplesOf } from './ogg_cut.mjs';

const VLC = 'C:/Program Files/VideoLAN/VLC/vlc.exe';      // fixed tool path; only file names below reach it
const OUT = fileURLToPath(new URL('../../assets/audio/', import.meta.url));
const RATE = 44100;
const [folder, ...only] = process.argv.slice(2);
if (!folder) {
  console.error('usage: node tools/audio/cut_recordings.mjs <folder with the recordings> [name ...]');
  process.exit(3);
}
const work = mkdtempSync(join(tmpdir(), 'mustangimaa-'));

// ---------------------------------------------------------------- files. A sound is a list of channels (Float64Array).

function vlc(input, transcode, mux, output) {
  const win = (p) => resolve(p).replaceAll('/', '\\');
  const r = spawnSync(VLC, ['-I', 'dummy', win(input), '--sout', `#transcode{${transcode}}:std{access=file,mux=${mux},dst='${win(output)}'}`, 'vlc://quit']);
  if (r.status !== 0) throw new Error(`VLC failed for ${input}: ${r.error ?? r.status}`);
}

function readWav(file) {
  const b = readFileSync(file);
  let p = 12;
  let channels = 2;
  let float = false;
  while (b.toString('latin1', p, p + 4) !== 'data') {
    if (b.toString('latin1', p, p + 4) === 'fmt ') {
      channels = b.readUInt16LE(p + 10);
      float = b.readUInt16LE(p + 22) === 32;
    }
    p += 8 + b.readUInt32LE(p + 4);
  }
  p += 8;
  const wide = float ? 4 : 2;
  const n = Math.floor((b.length - p) / wide / channels);
  return Array.from({ length: channels }, (_, c) => Float64Array.from({ length: n },
    (_, i) => (float ? b.readFloatLE(p + (i * channels + c) * 4) : b.readInt16LE(p + (i * channels + c) * 2) / 32768)));
}

function writeWav(file, sound) {
  const [n, channels] = [sound[0].length, sound.length];
  const b = Buffer.alloc(44 + n * channels * 2);
  b.write('RIFF', 0, 'latin1');
  b.writeUInt32LE(b.length - 8, 4);
  b.write('WAVEfmt ', 8, 'latin1');
  b.writeUInt32LE(16, 16);
  b.writeUInt16LE(1, 20);
  b.writeUInt16LE(channels, 22);
  b.writeUInt32LE(RATE, 24);
  b.writeUInt32LE(RATE * channels * 2, 28);
  b.writeUInt16LE(channels * 2, 32);
  b.writeUInt16LE(16, 34);
  b.write('data', 36, 'latin1');
  b.writeUInt32LE(n * channels * 2, 40);
  for (let i = 0; i < n; i++) {
    for (let c = 0; c < channels; c++) b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, sound[c][i])) * 32767), 44 + (i * channels + c) * 2);
  }
  writeFileSync(file, b);
}

// The downloads as they were on 2026-12-25: file name -> SHA-256. The cut times fit only these files.
const SOURCES = new Map([...readFileSync(new URL('../../assets/ASSETS.csv', import.meta.url), 'utf8')
  .matchAll(/ as (\S+\.mp3) \(sha256 ([0-9a-f]{64})\)/g)].map((m) => [m[1], m[2]]));

const decoded = {};
function recording(name) {
  if (!decoded[name]) {
    const found = createHash('sha256').update(readFileSync(join(folder, `${name}.mp3`))).digest('hex');
    if (found !== SOURCES.get(`${name}.mp3`)) throw new Error(`${name}.mp3 is not the recording named in assets/ASSETS.csv (SHA-256 ${found})`);
    const wav = join(work, `${name}.wav`);
    vlc(join(folder, `${name}.mp3`), `acodec=fl32,channels=2,samplerate=${RATE}`, 'wav', wav);
    decoded[name] = readWav(wav);
  }
  return decoded[name];
}

/** Writes assets/audio/<name>.ogg, exactly as long as the sound. VLC leaves out a bit of the end, so it gets a second more: the
 * beginning of a loop once again, or silence. */
function encode(name, sound, kbps, loops = false) {
  const n = sound[0].length;
  const wav = join(work, `out-${name}.wav`);
  writeWav(wav, map(sound, (c) => Float64Array.from({ length: n + RATE }, (_, i) => (i < n || loops ? c[i % n] : 0))));
  const ogg = join(OUT, `${name}.ogg`);
  vlc(wav, `acodec=vorb,ab=${kbps},channels=${sound.length},samplerate=${RATE}`, 'ogg', ogg);
  writeFileSync(ogg, cutAt(readFileSync(ogg), n));
}

// ---------------------------------------------------------------- tone, loudness

const map = (sound, f) => sound.map((c) => f(c));
const cut = (sound, from, to) => map(sound, (c) => c.slice(Math.round(from * RATE), Math.round(to * RATE)));
const gain = (sound, db) => map(sound, (c) => c.map((v) => v * 10 ** (db / 20)));
const mono = (sound) => [sound[0].map((v, i) => (v + sound.at(-1)[i]) / 2)];

/** Second-order filters (R. Bristow-Johnson's formulas): high pass, low pass, high shelf, peak. */
function filter(sound, kind, hz, { q = 0.707, db = 0 } = {}) {
  const w = (2 * Math.PI * hz) / RATE;
  const [cos, alpha, A] = [Math.cos(w), Math.sin(w) / (2 * q), 10 ** (db / 40)];
  const s = 2 * Math.sqrt(A) * alpha;
  const [b0, b1, b2, a0, a1, a2] = {
    high: [(1 + cos) / 2, -(1 + cos), (1 + cos) / 2, 1 + alpha, -2 * cos, 1 - alpha],
    low: [(1 - cos) / 2, 1 - cos, (1 - cos) / 2, 1 + alpha, -2 * cos, 1 - alpha],
    peak: [1 + alpha * A, -2 * cos, 1 - alpha * A, 1 + alpha / A, -2 * cos, 1 - alpha / A],
    shelf: [A * (A + 1 + (A - 1) * cos + s), -2 * A * (A - 1 + (A + 1) * cos), A * (A + 1 + (A - 1) * cos - s),
      A + 1 - (A - 1) * cos + s, 2 * (A - 1 - (A + 1) * cos), A + 1 - (A - 1) * cos - s],
  }[kind];
  return map(sound, (c) => {
    const out = new Float64Array(c.length);
    let [x1, x2, y1, y2] = [0, 0, 0, 0];
    for (let i = 0; i < c.length; i++) {
      out[i] = (b0 * c[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0;
      [x2, x1, y2, y1] = [x1, c[i], y1, out[i]];
    }
    return out;
  });
}

/** Loudness as the ear weighs it (ITU-R BS.1770, with its gates), in LUFS. */
function loudness(sound) {
  const k = filter(filter(sound, 'shelf', 1682, { db: 4 }), 'high', 38, { q: 0.5 });
  const block = Math.round(0.4 * RATE);
  const powers = [];
  for (let at = 0; at === 0 || at + block <= k[0].length; at += block / 4) {
    let sum = 0;
    for (const c of k) for (let i = at; i < Math.min(c.length, at + block); i++) sum += c[i] * c[i];
    powers.push((sum / block) * (k.length === 1 ? 2 : 1));      // a mono file is played on both sides
  }
  const lufs = (p) => -0.691 + 10 * Math.log10(Math.max(p, 1e-12));
  const mean = (list) => list.reduce((a, b) => a + b, 0) / Math.max(1, list.length);
  const heard = powers.filter((p) => lufs(p) > -70);
  return lufs(mean(heard.filter((p) => lufs(p) > lufs(mean(heard)) - 10)));
}

/** Holds back what is louder than the limit, softly: the gain goes down before a peak and comes back slowly. */
function limit(sound, limitDb, backSeconds = 0.15) {
  const most = 10 ** (limitDb / 20);
  const n = sound[0].length;
  const ahead = Math.round(0.005 * RATE);
  const need = new Float64Array(n);
  for (let i = 0; i < n; i++) need[i] = Math.min(1, most / Math.max(1e-9, ...sound.map((c) => Math.abs(c[i]))));
  const back = 1 - Math.exp(-1 / (backSeconds * RATE));
  const least = need.slice();      // the least gain in the 5 ms to come
  for (let step = 1; step < ahead; step *= 2) for (let i = 0; i + step < n; i++) least[i] = Math.min(least[i], least[i + step]);
  const g = new Float64Array(n);
  let now = 1;
  for (let i = 0; i < n; i++) {
    now = least[i] < now ? now + (least[i] - now) * 0.03 : now + (least[i] - now) * back;
    g[i] = Math.min(now, need[i]);
  }
  return map(sound, (c) => c.map((v, i) => v * g[i]));
}

/** To the wanted loudness, with no sample over -1.5 dB. */
function level(sound, lufs, peakDb = -1.5) {
  let out = sound;
  for (let i = 0; i < 4; i++) out = limit(gain(out, lufs - loudness(out)), peakDb);
  return out;
}

// ---------------------------------------------------------------- loops

/** A loop of `length` samples from second `from`: what follows its end is faded into its beginning, so it goes on without a join.
 * alike: the two are the same music (their sum keeps its loudness); otherwise they are different noise (their power does). */
function loop(sound, from, length, fadeSeconds, alike) {
  const s = Math.round(from * RATE);
  const f = Math.round(fadeSeconds * RATE);
  if (s + length + f > sound[0].length) throw new Error(`the recording is too short for a loop of ${length / RATE} s`);
  return map(sound, (c) => Float64Array.from({ length }, (_, i) => {
    if (i >= f) return c[s + i];
    const t = (i + 0.5) / f;
    const [a, b] = alike ? [1 - t, t] : [Math.cos((t * Math.PI) / 2), Math.sin((t * Math.PI) / 2)];
    return c[s + length + i] * a + c[s + i] * b;
  }));
}

/** Music: from second `from` to where the same bars come again, `seconds` later. */
function piece(name, source, from, seconds) {
  const s = filter(recording(source), 'high', 40);
  encode(name, level(loop(s, from, Math.round(seconds * RATE), 0.2, true), LOUD.music), 144, true);
}

/** Length and loudness of a finished file. Tones and joins are measured by the tests of FR-020 AC-6 and AC-7. */
function report(name) {
  const wav = join(work, `check-${name}.wav`);
  vlc(join(OUT, `${name}.ogg`), 'acodec=s16l', 'wav', wav);
  const done = readWav(wav);
  const peak = Math.max(...done.map((c) => c.reduce((a, v) => Math.max(a, Math.abs(v)), 0)));
  const seconds = samplesOf(readFileSync(join(OUT, `${name}.ogg`))) / RATE;
  console.log(`  ${seconds.toFixed(2)} s, ${loudness(done).toFixed(1)} LUFS, peak ${(20 * Math.log10(peak)).toFixed(1)} dB`);
}

// ---------------------------------------------------------------- hooves

/** The clearest single steps of a recording, as short pieces with the hoof landing `before` seconds after their beginning.
 * band: where the landing is heard best. */
function steps(sound, { band, before, after, count, apart, from = 0, to = Infinity }) {
  const hop = Math.round(0.005 * RATE);
  const envelope = (c) => Array.from({ length: Math.floor(c.length / hop) - 4 }, (_, i) => {
    let sum = 0;
    for (let j = i * hop; j < (i + 4) * hop; j++) sum += c[j] * c[j];
    return Math.sqrt(sum / (4 * hop));
  });
  const env = envelope(filter(filter(mono(sound), 'high', band[0]), 'low', band[1])[0]);
  const whole = envelope(mono(sound)[0]);
  const wide = Math.round(apart / 0.005);
  const middle = [...env].sort((a, b) => a - b)[Math.floor(env.length * 0.9)];
  const found = [];
  for (let i = wide; i < env.length - wide; i++) {
    const at = i * 0.005;
    if (at < from + before || at > to - after || env[i] < middle || env[i] < Math.max(...env.slice(i - wide, i + wide + 1))) continue;
    // Clear: little is heard just before and well after it, in the band of the landing and in all of the sound.
    const clear = [env, whole].map((e) => {
      const around = [...e.slice(i - wide, i - 6), ...e.slice(i + 30, i + 30 + wide)];
      return Math.max(...e.slice(i - 4, i + 5)) / (around.reduce((a, b) => a + b, 0) / around.length);
    });
    found.push({ at, clear: clear[0] * clear[1] });
  }
  found.sort((a, b) => b.clear - a.clear);
  const chosen = found.slice(0, count).sort((a, b) => a.at - b.at);
  if (chosen.length < count) throw new Error(`only ${chosen.length} clear steps`);
  console.log('  steps at', chosen.map((s) => s.at.toFixed(2)).join(' '));
  return chosen.map(({ at }) => {
    const piece = mono(cut(sound, at - before, at + after));
    const n = piece[0].length;
    const [up, down] = [before * 0.8 * RATE, after * 0.7 * RATE];
    return map(piece, (c) => c.map((v, i) => v * Math.sin((Math.PI / 2) * Math.min(1, i / up)) ** 2 * Math.sin((Math.PI / 2) * Math.min(1, (n - i) / down)) ** 2));
  });
}

/** The gaits: seconds of one stride, how many strides, and when in the stride hooves land, how loud (dB) each. A horse walks in
 * four even beats, trots in two (two hooves nearly together) and canters in three with a pause after them. The same numbers
 * are in src/game/place_sounds.gd (PARTS); tests/unit/test_place_sounds.gd compares them with the finished files. */
const GAITS = [
  { gait: 'walk', stride: 0.96, strides: 10, beats: [[0, 0], [0.25, -2], [0.5, -0.5], [0.75, -2.5]] },
  { gait: 'trot', stride: 0.64, strides: 14, beats: [[0, 0], [0.03, -4], [0.5, -0.5], [0.535, -4.5]] },
  { gait: 'canter', stride: 0.54, strides: 16, beats: [[0, -2.5], [0.23, -1], [0.27, -4], [0.48, 1]] },
];
const RUN_ON = 0.6;      // after a part its beginning comes once more, so the game may jump back a little late

function gaits(pieces, before) {
  const each = pieces.map((p) => level(p, -20, -3));
  let next = 0;
  let turn = 7;      // a small fixed sequence of numbers: no two strides are quite the same, and every run makes the same file
  const dice = () => (turn = (turn * 16807) % 2147483647) / 2147483647 - 0.5;
  const parts = GAITS.map(({ stride, strides, beats }) => {
    const n = Math.round(stride * strides * RATE);
    const out = new Float64Array(n + Math.round(RUN_ON * RATE));
    for (let s = 0; s < strides; s++) {
      for (const [when, db] of beats) {
        const piece = each[(next = (next + 1 + Math.floor((dice() + 0.5) * (each.length - 2))) % each.length)][0];
        const at = Math.round(((s + when) * stride + dice() * 0.012 - before + 0.12) * RATE);
        const loud = 10 ** ((db + dice() * 2) / 20);
        for (let i = 0; i < piece.length; i++) out[(at + i) % n] += piece[i] * loud;
      }
    }
    out.copyWithin(n, 0, out.length - n);
    return out.map((v, i) => v * Math.min(1, (out.length - i) / (0.05 * RATE)));
  });
  const all = new Float64Array(parts.reduce((a, p) => a + p.length, 0));
  parts.reduce((at, p) => (all.set(p, at), at + p.length), 0);
  return [all];
}

// ---------------------------------------------------------------- the sounds of the game

const LOUD = { hooves: -22, voice: -17, ambience: -30, music: -24 };      // LUFS; the spoken lines are at about -14

const MAKE = {
  hoof_grass() {
    // Trot in tall grass: the soft thud stands out more and the hiss of the grass less than in the recording.
    let s = filter(filter(recording('bsb-1852'), 'high', 45), 'shelf', 1800, { db: -11 });
    s = filter(s, 'peak', 110, { q: 0.8, db: 7 });
    const before = 0.06;
    encode('hoof_grass', level(gaits(steps(s, { band: [60, 260], before, after: 0.19, count: 10, apart: 0.16 }), before), LOUD.hooves), 128);
  },
  hoof_sand() {
    let s = filter(filter(recording('bsb-1854'), 'high', 50), 'shelf', 3000, { db: -7 });
    s = filter(s, 'peak', 160, { q: 0.8, db: 4 });
    const before = 0.05;
    encode('hoof_sand', level(gaits(steps(s, { band: [80, 900], before, after: 0.2, count: 9, apart: 0.16 }), before), LOUD.hooves), 128);
  },
  hoof_wood() {
    // Shod hooves on concrete: less of the hard click and more body, like the planks of a stable floor.
    let s = filter(filter(recording('bsb-0496'), 'high', 60), 'shelf', 2200, { db: -12 });
    s = filter(filter(s, 'peak', 190, { q: 2.5, db: 8 }), 'peak', 420, { q: 2.5, db: 6 });
    const before = 0.05;
    encode('hoof_wood', level(gaits(steps(s, { band: [150, 2500], before, after: 0.2, count: 12, apart: 0.12 }), before), LOUD.hooves), 128);
  },
  neigh: () => single('neigh', cut(recording('bsb-1212'), 0.04, 1.37), 6000, -4, LOUD.voice),
  snort: () => single('snort', cut(recording('bsb-1543'), 0.03, 0.66), 5000, -4, LOUD.voice - 2),
  // The same bars come again there; found by comparing the notes and the beats of all moments with each other.
  music_farm: () => piece('music_farm', 'muusika-happiness', 26.302, 72.78),
  music_ride: () => piece('music_ride', 'muusika-valss', 82.742, 147.13),
  amb_birds() {
    // After the call of a cow at 14-18 s. The sharp chirps are softened, so that no single one stands out.
    let s = filter(filter(recording('bsb-0935'), 'high', 200), 'peak', 2500, { q: 1, db: -3 });
    s = filter(filter(s, 'peak', 7000, { q: 1, db: -6 }), 'shelf', 4500, { db: -5 });
    s = limit(gain(s, LOUD.ambience - loudness(s)), LOUD.ambience + 13, 0.4);
    encode('amb_birds', level(loop(s, 18.6, 49 * RATE, 3, false), LOUD.ambience), 128, true);
  },
  amb_stall() {
    let s = filter(filter(recording('bsb-0986'), 'high', 70), 'shelf', 3000, { db: -8 });
    s = limit(gain(s, LOUD.ambience - loudness(s)), LOUD.ambience + 13, 0.3);
    encode('amb_stall', level(loop(s, 2.0, 48 * RATE, 2, false), LOUD.ambience), 128, true);
  },
};

/** One call of the horse, faded in and out. */
function single(name, sound, shelfHz, shelfDb, lufs) {
  let s = filter(filter(mono(sound), 'high', 70), 'shelf', shelfHz, { db: shelfDb });
  const n = s[0].length;
  s = map(s, (c) => c.map((v, i) => v * Math.min(1, i / (0.03 * RATE)) * Math.min(1, (n - i) / (0.12 * RATE))));
  encode(name, level(s, lufs), 128);
}

try {
  for (const [name, make] of Object.entries(MAKE)) {
    if (only.length && !only.includes(name)) continue;
    console.log(name);
    make();
    report(name);
  }
} finally {
  rmSync(work, { recursive: true, force: true });
}
