// Shared helpers for the repository-level acceptance checks (node:test, no npm packages).
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

export const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..', '..');

// Scratch folders of other suites are left out too: they come and go while this one runs.
const SKIP_DIRS = new Set(['.git', '.godot', 'node_modules', '.acceptance-tmp', '.unit-tmp', '.factory', 'build', 'export']);

export const abs = (rel) => join(ROOT, rel);
export const exists = (rel) => existsSync(abs(rel));
export const read = (rel) => readFileSync(abs(rel), 'utf8');

/** Relative POSIX paths of all files below dirRel (default: whole project), skipping build and VCS folders. */
export function walk(dirRel = '.', { skipTests = true } = {}) {
  const out = [];
  const start = abs(dirRel);
  if (!existsSync(start)) return out;
  const stack = [start];
  while (stack.length) {
    const dir = stack.pop();
    for (const name of readdirSync(dir)) {
      const full = join(dir, name);
      const rel = relative(ROOT, full).split(sep).join('/');
      let st;
      try { st = statSync(full); } catch { continue; }
      if (st.isDirectory()) {
        if (SKIP_DIRS.has(name)) continue;
        if (skipTests && rel === 'tests') continue;
        stack.push(full);
      } else {
        out.push(rel);
      }
    }
  }
  return out.sort();
}

/** Minimal RFC 4180 CSV parser (quotes, doubled quotes, newlines inside quotes). */
export function parseCsv(text) {
  const rows = [];
  let row = [];
  let field = '';
  let quoted = false;
  const s = text.replace(/^\uFEFF/, '');
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (quoted) {
      if (c === '"') {
        if (s[i + 1] === '"') { field += '"'; i++; } else quoted = false;
      } else field += c;
    } else if (c === '"') quoted = true;
    else if (c === ',') { row.push(field); field = ''; }
    else if (c === '\n' || c === '\r') {
      if (c === '\r' && s[i + 1] === '\n') i++;
      row.push(field); rows.push(row); row = []; field = '';
    } else field += c;
  }
  if (field !== '' || row.length) { row.push(field); rows.push(row); }
  return rows.filter((r) => !(r.length === 1 && r[0] === ''));
}

export const TEXTS_CSV = 'i18n/texts.csv';

/** Map key -> Estonian text from the one translation file. Throws a readable error when missing. */
export function texts() {
  if (!exists(TEXTS_CSV)) throw new Error(`${TEXTS_CSV} does not exist (NFR-010: all texts in one translation file)`);
  const rows = parseCsv(read(TEXTS_CSV));
  const header = rows[0] ?? [];
  const col = header.indexOf('et');
  if (header[0] !== 'keys' || col < 0) throw new Error(`${TEXTS_CSV} header must be "keys,et", got ${header.join(',')}`);
  const map = new Map();
  for (const r of rows.slice(1)) if (r[0]) map.set(r[0], r[col] ?? '');
  return map;
}

export const VOICE_DIR = 'assets/voice';
export const voiceFile = (key) =>
  ['ogg', 'wav', 'mp3'].map((e) => `${VOICE_DIR}/${key}.${e}`).find((p) => exists(p)) ?? null;

/** Workflow files as [{file, text}]. */
export function workflows() {
  const dir = '.github/workflows';
  if (!exists(dir)) return [];
  return readdirSync(abs(dir))
    .filter((f) => /\.ya?ml$/.test(f))
    .map((f) => ({ file: `${dir}/${f}`, text: read(`${dir}/${f}`) }));
}

/** Source files of the game itself (not tests), by extension list. */
export function sources(exts) {
  return walk('.').filter((f) => exts.some((e) => f.endsWith(e)));
}

/** Strips GDScript comments (# to end of line, outside strings). */
export function stripGdComments(src) {
  return src
    .split('\n')
    .map((line) => {
      let q = null;
      for (let i = 0; i < line.length; i++) {
        const c = line[i];
        if (q) {
          if (c === '\\') i++;
          else if (c === q) q = null;
        } else if (c === '"' || c === "'") q = c;
        else if (c === '#') return line.slice(0, i);
      }
      return line;
    })
    .join('\n');
}

/** Jobs of a workflow as [{name, body}] using indentation (2-space YAML under `jobs:`). */
export function jobs(text) {
  const lines = text.split('\n');
  const start = lines.findIndex((l) => /^jobs:\s*$/.test(l));
  if (start < 0) return [];
  const out = [];
  let cur = null;
  for (const l of lines.slice(start + 1)) {
    if (/^\S/.test(l)) break;
    const m = /^ {2}([A-Za-z0-9_-]+):\s*$/.exec(l);
    if (m) { cur = { name: m[1], body: '' }; out.push(cur); continue; }
    if (cur) cur.body += `${l}\n`;
  }
  return out;
}
