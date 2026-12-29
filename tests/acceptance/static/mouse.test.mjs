// Requirements version 7: the click of 0.13 s in the finished exe (FR-037 AC-1), the parent's guide to the graphics choices
// (FR-039 AC-10), and the new pages in the check of the exported game (FR-038, FR-039).
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { test } from 'node:test';
import { exists, read } from './lib.mjs';

const TOOL = 'tools/release/click-exe.ps1';
const BUTTONS = ['farm_menu', 'gear', 'pause', 'settings'];
const sha256 = (file) => createHash('sha256').update(readFileSync(file)).digest('hex');

test('FR-037 / AC-1: a tool clicks in the finished exe with real mouse input, not through the inside of the game', () => {
  assert.ok(exists(TOOL), `NOT IMPLEMENTED: ${TOOL} does not exist`);
  const code = read(TOOL).replace(/<#[\s\S]*?#>/g, '').replace(/^\s*#.*$/gm, '');
  assert.match(code, /PostMessage|SendMessage|SendInput/, 'it sends no window messages and no SendInput');
  assert.match(code, /\b130\b/, 'it does not hold the button for 130 ms');
  assert.doesNotMatch(code, /res:\/\/|--script|--main-pack|push_input|parse_input_event|\.gd\b|(^|\s)["']?-s["']?\s/m, 'it reaches into the game');
  assert.match(read('RUNBOOK.md'), /click-exe\.ps1/, 'RUNBOOK.md does not name the check among the steps before an exe is handed over');
});

test('FR-037 / AC-1: in the finished exe clicks of 0.13 s work on the farm menu, the gear, the pause and the settings (MUSTANGIMAA_CLICKS)', (t) => {
  const dir = process.env.MUSTANGIMAA_CLICKS;
  if (!dir) { t.skip(`MUSTANGIMAA_CLICKS not set; run ${TOOL} on the finished exe first`); return; }
  const d = JSON.parse(readFileSync(join(dir, 'clicks.json'), 'utf8').replace(/^\uFEFF/, ''));
  assert.match(d.exe_sha256 ?? '', /^[0-9a-f]{64}$/i, 'the SHA-256 of the exe');
  if (process.env.MUSTANGIMAA_EXE) assert.equal(d.exe_sha256.toLowerCase(), sha256(process.env.MUSTANGIMAA_EXE), 'the clicks were tried in another exe');
  assert.ok(['window messages', 'SendInput'].includes(d.sent_by), `sent_by is ${d.sent_by}`);
  for (const b of BUTTONS) assert.ok(d.clicks.some((c) => c.button === b), `no click on ${b}`);
  for (const c of d.clicks) {
    assert.ok(c.held_ms >= 100 && c.held_ms <= 200, `${c.button}: held for ${c.held_ms} ms, 130 wanted`);
    assert.ok(c.effect, `${c.button}: what the click did is not written down`);
    for (const f of [c.before, c.after]) assert.ok(f && existsSync(join(dir, f)), `${c.button}: the picture ${f} is missing`);
    assert.notEqual(sha256(join(dir, c.before)), sha256(join(dir, c.after)), `${c.button}: the screen is the same before and after the click`);
  }
});

test('FR-039 / AC-10: JUHEND.md explains the graphics choices, slow and fast computers, and how to get the usual settings back', () => {
  const guide = read('JUHEND.md');
  const missing = Object.entries({
    'the page "Graafika täpsemalt"': /Graafika täpsemalt/i, resolution: /resolutsioon/i, shadows: /varju/i, 'smoothing of edges': /silumi/i, grass: /muru/i,
    'full screen': /täisekraan/i, 'size of the window': /akna suurus/i, 'own choices': /„oma“/i, 'a slow computer': /aegla/i, 'a fast computer': /kiire(s|ma|te|le)\S* arvuti/i,
  }).filter(([, re]) => !re.test(guide)).map(([what]) => what);
  assert.deepEqual(missing, [], `JUHEND.md says nothing about: ${missing.join(', ')}`);
  const about = guide.split(/\n\s*\n|\n(?=[-#])/).filter((p) => p.includes('seaded.json')).join('\n');
  assert.ok(about, 'JUHEND.md does not name seaded.json');
  for (const [what, re] of [['deleting the file', /kustuta/i], ['that the game does not open', /ei (avane|käivitu)/i], ['that the volumes are reset too', /valju/i], ['that the players stay', /mängija[^.]*(alles|jää)/i]]) {
    assert.match(about, re, `beside seaded.json JUHEND.md does not say ${what}`);
  }
});

test('FR-038 and FR-039: the check of the exported game looks at the controls page and the graphics page in every letter case', () => {
  const code = read('tools/ci/check_export.gd').replace(/^\s*#.*$/gm, '');
  const play = code.slice(code.indexOf('func _play('), code.indexOf('\nfunc ', code.indexOf('func _play(') + 1));
  for (const [open, name] of [['open_controls', 'controls'], ['open_graphics', 'graphics']]) {
    assert.match(play, new RegExp(`\\.${open}\\(\\)[\\s\\S]{0,120}_look\\("${name}`), `NOT IMPLEMENTED: _play() does not call ${open}() and then _look("${name}")`);
  }
});
