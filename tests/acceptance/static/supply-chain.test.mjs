// NFR-001, NFR-002, NFR-005, NFR-007, NFR-009, NFR-012, NFR-013, SEC-007, NFR-006 (export).
import assert from 'node:assert/strict';
import { statSync } from 'node:fs';
import { test } from 'node:test';
import { exists, jobs, read, walk, workflows } from './lib.mjs';

function requireWorkflows() {
  const wf = workflows();
  assert.ok(wf.length > 0, 'NOT IMPLEMENTED: no .github/workflows/*.yml');
  return wf;
}

const usesLines = (text) =>
  [...text.matchAll(/^\s*-?\s*uses:\s*([^\s#]+)/gm)].map((m) => m[1]).filter((u) => !u.startsWith('./'));

/** The workflow that builds and publishes the release exe. */
function releaseWorkflow() {
  const wf = requireWorkflows();
  const rel = wf.find((w) => /--export-release/.test(w.text));
  assert.ok(rel, 'no workflow exports the game with godot --export-release');
  return rel;
}

test('NFR-001: every GitHub action is pinned to a full commit SHA', () => {
  const bad = [];
  for (const w of requireWorkflows()) for (const u of usesLines(w.text)) if (!/@[0-9a-f]{40}$/.test(u)) bad.push(`${w.file}: ${u}`);
  assert.deepEqual(bad, [], `unpinned actions:\n${bad.join('\n')}`);
});

test('NFR-001 / NFR-005: CI uses one exact Godot version (x.y[.z]-stable) everywhere', () => {
  const versions = new Set();
  for (const w of requireWorkflows()) for (const m of w.text.matchAll(/\b(4\.\d+(?:\.\d+)?)-stable\b/g)) versions.add(m[1]);
  assert.equal(versions.size, 1, `expected exactly one pinned Godot 4 version in the workflows, found: ${[...versions].join(', ') || 'none'}`);
  assert.ok(!requireWorkflows().some((w) => /godot[^\n]*(latest|4\.x)\b/i.test(w.text)), 'Godot must not be "latest" or "4.x"');
});

test('NFR-001: Renovate updates Godot and actions automatically, waiting 3 days for new versions', () => {
  assert.ok(exists('renovate.json'), 'renovate.json missing');
  const r = JSON.parse(read('renovate.json'));
  assert.equal(r.minimumReleaseAge, '3 days', 'minimumReleaseAge must be "3 days" (SMB-DEP-8)');
  assert.match(JSON.stringify(r), /godot/i, 'renovate.json must manage the Godot version (custom manager for godotengine/godot)');
});

test('NFR-001: CI runs on every push and pull request and publishes releases without manual steps', () => {
  const wf = requireWorkflows();
  assert.ok(wf.some((w) => /\bpull_request\b/.test(w.text)), 'no workflow runs on pull_request');
  const rel = releaseWorkflow();
  assert.match(rel.text, /\bon:\s*[\s\S]*?\b(push|release|workflow_run)\b/, 'the release workflow must start automatically (push, tag or workflow_run)');
  assert.doesNotMatch(rel.text, /^\s*environment:/m, 'the release job must not wait for a manual environment approval');
});

test('NFR-001: build, tests and release end within 25 minutes together (timeouts along every chain of jobs)', () => {
  let total = 0;
  const chains = [];
  for (const w of requireWorkflows()) {
    const all = new Map(jobs(w.text).map((j) => [j.name, j.body]));
    const minutes = (name) => {
      const m = /^ {4}timeout-minutes:\s*(\d+)\s*(?:#.*)?$/m.exec(all.get(name) ?? '');
      assert.ok(m, `${w.file}#${name}: no fixed timeout-minutes`);
      return Number(m[1]);
    };
    const needs = (name) => {
      const m = /^ {4}needs:[ \t]*(?:\[([^\]]*)\]|([\w-]+)|((?:\n {6}- *[\w-]+)+))/m.exec(all.get(name) ?? '');
      return m ? (m[1] ?? m[2] ?? m[3]).split(/[\s,]+/).filter((x) => x && x !== '-') : [];
    };
    // Jobs that do not wait for each other run at the same time, so the longest chain counts.
    const chain = (name) => {
      const before = needs(name).map(chain).sort((a, b) => b.sum - a.sum)[0] ?? { sum: 0, path: [] };
      return { sum: before.sum + minutes(name), path: [...before.path, `${name} ${minutes(name)}`] };
    };
    const longest = [...all.keys()].map(chain).sort((a, b) => b.sum - a.sum)[0];
    assert.ok(longest, `${w.file} has no jobs`);
    chains.push(`${w.file}: ${longest.path.join(' + ')} = ${longest.sum}`);
    // A workflow that starts after another one (workflow_run) adds to it.
    total = /\bworkflow_run:/.test(w.text) ? total + longest.sum : Math.max(total, longest.sum);
  }
  assert.ok(total <= 25, `the whole chain may take ${total} minutes, the limit is 25 (decision 5AA218FF):\n${chains.join('\n')}`);
});

test('NFR-002: no runtime addons or GDExtensions; at most 15 direct dependencies', () => {
  const files = walk('.');
  const addons = files.filter((f) => f.startsWith('addons/'));
  assert.deepEqual(addons, [], 'no addons may be shipped in the game');
  assert.deepEqual(files.filter((f) => /\.(gdextension|dll|so|dylib)$/.test(f)), [], 'no GDExtension or native libraries');
  if (exists('project.godot')) assert.doesNotMatch(read('project.godot'), /enabled\s*=\s*PackedStringArray\("res:\/\/addons/, 'no enabled editor plugins');
  const deps = new Set(['godot']);
  for (const w of requireWorkflows()) for (const u of usesLines(w.text)) deps.add(u.split('@')[0]);
  assert.ok(deps.size <= 15, `${deps.size} direct dependencies (Godot + actions), the limit is 15: ${[...deps].join(', ')}`);
});

test('NFR-005: GDScript only (no C#/.NET); RUNBOOK has the Godot end-of-life and Windows 10 plan', () => {
  const files = walk('.');
  assert.ok(files.some((f) => f.startsWith('src/') && f.endsWith('.gd')), 'NOT IMPLEMENTED: no GDScript under src/');
  assert.deepEqual(files.filter((f) => /\.(cs|csproj|sln)$/.test(f)), [], 'C# files found; the game must be GDScript only');
  assert.ok(exists('project.godot'), 'project.godot missing');
  assert.match(read('project.godot'), /config\/features=PackedStringArray\([^)]*"4\.\d+"/, 'project.godot must target Godot 4');
  const rb = read('RUNBOOK.md');
  assert.match(rb, /Godot/, 'RUNBOOK.md must name Godot');
  assert.match(rb, /3 kuu|three months|3 months/i, 'RUNBOOK.md must state the 3-month move to a supported Godot version');
  assert.match(rb, /Windows 10/, 'RUNBOOK.md must say when Windows 10 support ends');
});

test('NFR-006 / NFR-009: export preset is one Windows x86_64 exe with the data embedded; no other platforms', () => {
  assert.ok(exists('export_presets.cfg'), 'NOT IMPLEMENTED: export_presets.cfg missing');
  const e = read('export_presets.cfg');
  const platforms = [...e.matchAll(/^platform="([^"]+)"/gm)].map((m) => m[1]);
  assert.ok(platforms.length > 0, 'no export preset');
  assert.deepEqual([...new Set(platforms)], ['Windows Desktop'], `only Windows Desktop presets allowed, found ${platforms.join(', ')}`);
  assert.match(e, /binary_format\/embed_pck=true/, 'the pck must be embedded in the exe (one file)');
  assert.match(e, /binary_format\/architecture="x86_64"/, 'the exe must be x86_64');
  assert.doesNotMatch(e, /dotnet\//, 'no .NET export');
});

test('NFR-007: the exe is at most 800 MB (release job sets MUSTANGIMAA_EXE)', (t) => {
  const exe = process.env.MUSTANGIMAA_EXE;
  if (!exe) {
    t.skip('MUSTANGIMAA_EXE not set; the release job checks the built exe');
    return;
  }
  const size = statSync(exe).size;
  assert.ok(size <= 800 * 1000 * 1000, `exe is ${size} bytes, over 800 MB`);
});

test('NFR-007: the release workflow runs the size check on the built exe', () => {
  assert.match(releaseWorkflow().text, /MUSTANGIMAA_EXE/, 'the release workflow must run the acceptance checks with MUSTANGIMAA_EXE set');
});

test('NFR-012 / SEC-007: the release is built in CI and ships the exe, SHA-256 checksum, CycloneDX SBOM and signed provenance', () => {
  const rel = releaseWorkflow().text;
  assert.match(rel, /runs-on:\s*windows-/, 'build the release on a Windows runner');
  assert.match(rel, /sha256sum|Get-FileHash|shasum -a 256|SHA256/i, 'publish a SHA-256 checksum');
  assert.match(rel, /cyclonedx/i, 'publish a CycloneDX SBOM');
  assert.match(rel, /attest-build-provenance|cosign|slsa-github-generator/, 'publish signed provenance (sigstore)');
  assert.match(rel, /id-token:\s*write/, 'keyless sigstore signing needs id-token: write');
  assert.match(rel, /gh release|action-gh-release/, 'upload the files to the GitHub release');
  assert.match(rel, /LITSENTSID\.txt/, 'ship LITSENTSID.txt with the exe (NFR-011)');
});

test('SEC-007: no prebuilt exe or pck is committed; release files come only from CI', () => {
  const built = walk('.', { skipTests: false }).filter((f) => /\.(exe|pck|zip)$/i.test(f));
  assert.deepEqual(built, [], `built artefacts in the source tree: ${built.join(', ')}`);
});

test('NFR-012: the Estonian guide explains the SmartScreen warning and how to check the checksum', () => {
  assert.ok(exists('JUHEND.md'), 'JUHEND.md missing');
  const j = read('JUHEND.md');
  assert.match(j, /SmartScreen/, 'explain the SmartScreen warning');
  assert.match(j, /kontrollsumma/i, 'explain the checksum check (kontrollsumma)');
  assert.match(j, /SHA-?256/i, 'name SHA-256');
  assert.match(j, /[õäöü]/, 'the guide must be in Estonian');
});

test('NFR-013: CI runs the acceptance tests headless on Windows and checks the test lock', () => {
  const all = requireWorkflows().map((w) => w.text).join('\n');
  assert.match(all, /runs-on:\s*windows-/, 'a Windows runner');
  assert.match(all, /--headless[^\n]*tests\/acceptance\/game\/runner\.gd/, 'godot --headless ... -s res://tests/acceptance/game/runner.gd');
  assert.match(all, /node --test tests\/acceptance\/static/, 'node --test tests/acceptance/static/');
  assert.match(all, /tests\/acceptance\/\.lock/, 'verify tests/acceptance/.lock');
});
