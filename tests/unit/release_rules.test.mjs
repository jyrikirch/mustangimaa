// The release rules where the locked tests do not look (SEC-F-17): an engine version that was withdrawn with one game must not come
// back by itself with a newer game. Runs the real script on a made-up project.
// Usage: node --test tests/unit/release_rules.test.mjs
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, test } from 'node:test';
import { fileURLToPath } from 'node:url';

const PLAN = fileURLToPath(new URL('../../tools/release/plan.mjs', import.meta.url));
const root = mkdtempSync(join(tmpdir(), 'mustangimaa-rules-'));
after(() => rmSync(root, { recursive: true, force: true }));
for (const dir of ['.github/workflows', 'release', 'src']) mkdirSync(join(root, dir), { recursive: true });
writeFileSync(join(root, 'src/game.gd'), 'extends Node\n');

const pictures = Object.fromEntries([...Array(16).keys()].map((i) => [`pilt-${String(i + 1).padStart(2, '0')}.png`, 'c'.repeat(64)]));
const yes = (game_hash, godot = '4.8-stable') => ({ decision: 'yes', by: 'human', decision_id: 'TEST', date: '2027-01-02T10:00:00Z', godot, game_hash,
  pictures: { ...pictures, 'video.avi': 'd'.repeat(64) }, bench: { pony_course: 40, jump: 40, meadow_course: 40, start_screen_seconds: 5 } });

function plan(godot, records, last, withdrawn) {
  const file = (name, data) => {
    writeFileSync(join(root, name), JSON.stringify(data));
    return join(root, name);
  };
  writeFileSync(join(root, '.github/workflows/ci.yml'), `env:\n  GODOT_VERSION: ${godot}\n`);
  file('release/approvals.json', { records });
  const args = [PLAN, '--root', root, '--withdrawn', file('release/withdrawn.json', withdrawn)];
  if (last) args.push('--last-release', file('release/last.json', last));
  const r = spawnSync(process.execPath, args, { encoding: 'utf8' });
  assert.equal(r.status, 0, r.stderr);
  return JSON.parse(r.stdout);
}

const hash = plan('4.8-stable', [], null, []).game_hash;
const last = { version: '0.1.9', godot: '4.8-stable', game_hash: hash };
const bad = { version: '0.1.8', godot: '4.8.1-stable', game_hash: 'a'.repeat(64) };      // an older game with the bad engine

test('SEC-F-17: a withdrawn engine version does not come back by itself with a newer game', () => {
  const p = plan('4.8.1-stable', [yes(hash)], last, [bad]);
  assert.equal(p.action, 'hold', p.reason);
  assert.match(p.reason, /0\.1\.8/, 'the reason names the withdrawn release');
  assert.equal(plan('4.8.2-stable', [yes(hash)], last, [bad]).action, 'hold', 'the next small version may have the same fault');
});

test('SEC-F-17: the user can still say yes to it, and small updates go on where nothing was withdrawn', () => {
  assert.equal(plan('4.8.1-stable', [yes(hash), yes(hash, '4.8.1-stable')], last, [bad]).kind, 'approved');
  assert.equal(plan('4.8.2-stable', [yes(hash), yes(hash, '4.8.1-stable')], { ...last, godot: '4.8.1-stable' }, [bad]).kind, 'engine_patch');
  assert.equal(plan('4.8.1-stable', [yes(hash)], last, []).kind, 'engine_patch');
  assert.equal(plan('4.8.1-stable', [yes(hash)], last, [{ ...bad, godot: '4.8-stable' }]).kind, 'engine_patch', 'withdrawn for another reason, with the approved engine');
});
