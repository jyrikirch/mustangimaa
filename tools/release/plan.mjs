#!/usr/bin/env node
// Decides whether this version of the project may be released (NFR-001, NFR-008, NFR-015). It reads only local files, so
// the same question can be asked in CI and on any PC, and it never releases anything itself. Whatever is unknown, damaged
// or incomplete holds the release back.
// Usage: node tools/release/plan.mjs --root <project folder> [--last-release <release.json of the latest release>]
//        [--withdrawn <list of the release.json contents of all releases that were taken back>]
// Prints {action: release|hold|none, kind: approved|engine_patch|"", reason, godot, previous_godot, game_hash}.
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { join, relative } from 'node:path';
import { parseArgs } from 'node:util';

// ---------------------------------------------------------------- what the game is made of

const NOT_GAME_DIRS = new Set(['.factory', '.godot', '.acceptance-tmp', '.unit-tmp', 'tests', 'release', 'build', 'export', 'save', 'logs']);
const NOT_GAME_FILES = new Set(['LICENSE', 'LITSENTSID.txt', 'renovate.json', 'seaded.json']);
const NOT_GAME = /\.(uid|log)$/;
// Made from i18n/texts.csv by every import and never in git, so a PC that has imported the project and a fresh checkout must
// not differ because of it.
const MADE = 'i18n/texts.et.translation';

/** Whether a file (path from the project folder, with /) is part of the game. A new folder always is. What is left out here
 * must be left out of the exe too: exclude_filter in export_presets.cfg. */
function isGame(path) {
  const [top, ...rest] = path.split('/');
  if (top.startsWith('.git') || NOT_GAME_DIRS.has(top) || NOT_GAME.test(path) || path === MADE) return false;
  if (path.startsWith('src/tools/')) return false;      // the benchmark and the picture command
  if (top === 'tools') return path.startsWith('tools/import/');      // the import script changes the models
  return rest.length > 0 || !(NOT_GAME_FILES.has(path) || path.endsWith('.md'));
}

function gameFiles(root) {
  return readdirSync(root, { recursive: true, withFileTypes: true })
    .filter((e) => !e.isDirectory())
    .map((e) => relative(root, join(e.parentPath, e.name)).replaceAll('\\', '/'))
    .filter(isGame)
    .sort((a, b) => (a < b ? -1 : 1));
}

const sha256 = (data) => createHash('sha256').update(data).digest('hex');

/** Text files count with LF line ends, so a Windows and a Linux checkout give the same hash. */
function contentHash(file) {
  const data = readFileSync(file);
  return sha256(data.includes(0) ? data : Buffer.from(data.toString('latin1').replaceAll('\r\n', '\n'), 'latin1'));
}

const gameHash = (root) => sha256(gameFiles(root).map((f) => `${f}\0${contentHash(join(root, f))}\n`).join(''));

// ---------------------------------------------------------------- Godot versions

/** "4.8-stable" -> [4, 8, 0]; null for anything that is not a stable version. */
function stable(version) {
  const m = /^(\d+)\.(\d+)(?:\.(\d+))?-stable$/.exec(version ?? '');
  return m && [Number(m[1]), Number(m[2]), Number(m[3] ?? 0)];
}
const same = (a, b) => a.every((n, i) => n === b[i]);
const sameLine = (a, b) => a[0] === b[0] && a[1] === b[1];
const isLater = (a, b) => {
  const differs = a.findIndex((n, i) => n !== b[i]);
  return differs >= 0 && a[differs] > b[differs];
};

function godotVersion(root) {
  const found = readFileSync(join(root, '.github/workflows/ci.yml'), 'utf8').match(/^\s*GODOT_VERSION:\s*["']?([\w.-]+)/m);
  if (!found) throw new Error('GODOT_VERSION is not in .github/workflows/ci.yml');
  return found[1];
}

// ---------------------------------------------------------------- the user's answers

const PICTURES = [...Array.from({ length: 16 }, (_, i) => `pilt-${String(i + 1).padStart(2, '0')}.png`), 'video.avi'];
const isHash = (s) => typeof s === 'string' && /^[0-9a-f]{64}$/.test(s);
const atLeast = (n, limit) => Number.isFinite(n) && n >= limit;

/** The newest answer, or null when there is none. Throws when the file cannot be understood. */
function newestRecord(root) {
  const file = join(root, 'release/approvals.json');
  if (!existsSync(file)) return null;
  const { records } = JSON.parse(readFileSync(file, 'utf8'));
  if (!Array.isArray(records)) throw new Error('there is no list "records"');
  return records.at(-1) ?? null;
}

/** What is missing for the newest answer to be a yes to this game; "" when it is one. */
function missing(record, hash) {
  if (!record || typeof record !== 'object') return 'the user has not said yes to anything yet';
  if (record.decision !== 'yes') return `the newest answer is not a yes (decision ${record.decision_id ?? '?'})`;
  if (record.by !== 'human') return 'the newest yes is not from the user';
  if (typeof record.decision_id !== 'string' || record.decision_id === '') return 'the newest yes has no decision ID';
  if (!PICTURES.every((p) => isHash(record.pictures?.[p]))) return 'the newest yes does not name all 16 pictures and the video';
  const b = record.bench ?? {};
  if (![b.pony_course, b.jump, b.meadow_course].every((fps) => atLeast(fps, 30))) return 'the measured speed is missing or under 30 frames per second';
  if (!(atLeast(b.start_screen_seconds, 0) && b.start_screen_seconds <= 15)) return 'the time to the start screen is missing or over 15 seconds';
  // nosemgrep: ajinabraham.njsscan.crypto.timing_attack_node.node_timing_attack -- two public file hashes, no secret
  if (record.game_hash !== hash) return 'the game has changed since the newest yes';
  return '';
}

/** Whether a valid yes was given after this release was taken back: it is to a higher Godot version, or to the same one and
 * names the release in despite_withdrawn. */
function knowsOf(record, withdrawn) {
  const [yes, bad] = [stable(record.godot), stable(withdrawn.godot)];
  if (!yes) return false;
  if (same(yes, bad)) return Array.isArray(record.despite_withdrawn) && record.despite_withdrawn.includes(withdrawn.version);
  return isLater(yes, bad);
}

// ---------------------------------------------------------------- the decision

function decide(root, last, withdrawn) {
  const godot = godotVersion(root);
  const hash = gameHash(root);
  const say = (action, kind, reason) => ({ action, kind, reason, godot, previous_godot: last?.godot ?? null, game_hash: hash });

  if (last && last.game_hash === hash && last.godot === godot) return say('none', '', 'the game and Godot are the same as in the last release');
  const now = stable(godot);
  if (!now) return say('hold', '', `${godot} is not a stable Godot version`);
  let record;
  try {
    record = newestRecord(root);
  } catch (e) {
    return say('hold', '', `release/approvals.json cannot be read: ${e.message}`);
  }
  const why = missing(record, hash);
  // Taking this game back stops every further release of it, whatever the reason was, until a yes that knows of it.
  const bad = withdrawn.filter((w) => w.game_hash === hash && (why || !knowsOf(record, w))).map((w) => w.version);
  if (bad.length) return say('hold', '', `this game was withdrawn as ${bad.join(', ')} and no newer yes covers that${why && ` (${why})`}`);
  if (why) return say('hold', '', why);
  const seen = stable(record.godot);
  if (!seen) return say('hold', '', 'the newest yes names no stable Godot version');
  if (same(now, seen)) return say('release', 'approved', `the user said yes to this game with Godot ${godot} (decision ${record.decision_id})`);

  const before = stable(last?.godot);
  if (!before) return say('hold', '', `the yes is for Godot ${record.godot}, and the first release needs a yes of its own`);
  if (last.game_hash === hash && sameLine(now, seen) && sameLine(now, before) && now[2] > before[2]) {
    // An engine version that was taken back with one game must not come back by itself with another one (SEC-F-17). The next small
    // version may still have the same fault, so it waits for a yes too.
    const engine = withdrawn.filter((w) => isLater(stable(w.godot), seen) && !isLater(stable(w.godot), now)).map((w) => `${w.version} (Godot ${w.godot})`);
    if (engine.length) return say('hold', '', `withdrawn before: ${engine.join(', ')}; the newest yes is for the older Godot ${record.godot}`);
    return say('release', 'engine_patch', `small engine update ${last.godot} -> ${godot} of an approved game; look and speed are checked within 7 days`);
  }
  return say('hold', '', `the yes is for Godot ${record.godot}; ${godot} is not a small update of the last release`);
}

const { values } = parseArgs({ options: { root: { type: 'string' }, 'last-release': { type: 'string' }, withdrawn: { type: 'string' } } });
if (!values.root) {
  console.error('usage: node tools/release/plan.mjs --root <project folder> [--last-release <release.json>] [--withdrawn <withdrawn.json>]');
  process.exit(3);
}
const isRelease = (r) => isHash(r?.game_hash) && stable(r.godot) !== null;
let last = null;
if (values['last-release'] !== undefined) {
  last = JSON.parse(readFileSync(values['last-release'], 'utf8'));
  // Never go on as if there had been no release: a damaged file stops the workflow.
  if (!isRelease(last)) throw new Error(`${values['last-release']} is not a release.json`);
}
let withdrawn = [];
if (values.withdrawn !== undefined) {
  withdrawn = JSON.parse(readFileSync(values.withdrawn, 'utf8'));
  // The same here: a release that was taken back must never be forgotten.
  if (!Array.isArray(withdrawn) || !withdrawn.every((w) => isRelease(w) && typeof w.version === 'string' && w.version !== '')) {
    throw new Error(`${values.withdrawn} is not a list of release.json contents`);
  }
}
console.log(JSON.stringify(decide(values.root, last, withdrawn)));
