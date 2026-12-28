// Iteration 11: the exported game itself is checked, on every pull request as a pack and before a release as the real exe.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';

const ci = readFileSync(new URL('../../.github/workflows/ci.yml', import.meta.url), 'utf8').replaceAll('\r\n', '\n');

/** The commands of a job without comments. */
function job(name) {
  const start = ci.indexOf(`\n  ${name}:\n`);
  assert.ok(start >= 0, `no job ${name}`);
  const rest = ci.slice(start + 1);
  const next = rest.slice(1).search(/\n {2}[\w-]+:\n/);
  return (next < 0 ? rest : rest.slice(0, next + 1)).replace(/^\s*#.*$/gm, '');
}

test('the test job exports the game and checks the pack', () => {
  const body = job('test');
  const made = body.indexOf('--export-pack');
  const checked = body.indexOf('tools/ci/check-export.sh');
  assert.ok(made >= 0 && checked > made, 'export first, then the check');
  assert.doesNotMatch(body, /continue-on-error/);
});

test('the checks of the exe remove their copy of it (CODE-43) and no pipe hides an error (SEC-F-20)', () => {
  for (const file of ['tools/ci/check-export.sh', 'tools/release/check-no-appdata.sh']) {
    const script = readFileSync(new URL(`../../${file}`, import.meta.url), 'utf8');
    const folder = /^(\w+)="\$\(mktemp -d\)"$/m.exec(script)[1];
    assert.match(script, new RegExp(`^trap '.*rm -rf "\\$${folder}".*' EXIT`, 'm'), file);
    assert.doesNotMatch(script, /^[^#\n]*\| *grep -\w*q/m, file);
  }
});

test('the release job checks the real exe before anything is signed or published', () => {
  const body = job('release');
  const made = body.indexOf('--export-release');
  const checked = body.indexOf('tools/ci/check-export.sh build/Mustangimaa.exe');
  assert.ok(made >= 0 && checked > made, 'export first, then the check');
  for (const later of ['attest-build-provenance', 'gh release create']) assert.ok(body.indexOf(later) > checked, `${later} comes after the check`);
  assert.doesNotMatch(body, /continue-on-error/);
});
