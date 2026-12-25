#!/usr/bin/env node
// Writes a CycloneDX 1.5 SBOM (JSON) for the release exe to stdout (NFR-012, SMB-SUP-2).
// The exe contains exactly one software component (the Godot engine export template, NFR-002) plus the assets
// listed in assets/ASSETS.csv, so the SBOM is built from those two sources with Node's standard library only.
// Usage: node tools/release/sbom.mjs <path to Mustangimaa.exe> <Godot version, e.g. 4.8-stable>
import { createHash, randomUUID } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
const [exe, godotVersion] = process.argv.slice(2);
if (!exe || !godotVersion) {
  console.error('usage: node tools/release/sbom.mjs <exe> <godot version>');
  process.exit(3);
}

function csvRows(text) {
  const rows = [];
  let row = [];
  let field = '';
  let quoted = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (quoted) {
      if (c === '"' && text[i + 1] === '"') { field += '"'; i++; } else if (c === '"') quoted = false; else field += c;
    } else if (c === '"') quoted = true;
    else if (c === ',') { row.push(field); field = ''; }
    else if (c === '\n') { row.push(field); rows.push(row); row = []; field = ''; }
    else if (c !== '\r') field += c;
  }
  if (field || row.length) { row.push(field); rows.push(row); }
  return rows;
}

const licence = (id) => (/^(MIT|OFL-1\.1|CC0-1\.0|CC-BY-4\.0|CC-BY-NC-SA-4\.0)$/.test(id) ?{ license: { id } } : { license: { name: id } });
const version = process.env.MUSTANGIMAA_VERSION
  ?? readFileSync(join(ROOT, 'project.godot'), 'utf8').match(/config\/version="([^"]+)"/)?.[1] ?? '0.0.0';
const assets = csvRows(readFileSync(join(ROOT, 'assets', 'ASSETS.csv'), 'utf8')).slice(1).filter((r) => r[0]);

const bom = {
  bomFormat: 'CycloneDX',
  specVersion: '1.5',
  serialNumber: `urn:uuid:${randomUUID()}`,
  version: 1,
  metadata: {
    timestamp: new Date().toISOString(),
    tools: { components: [{ type: 'application', name: 'tools/release/sbom.mjs' }] },
    component: {
      type: 'application',
      name: 'Mustangimaa',
      version,
      licenses: [{ license: { name: 'GPL-3.0 (LICENSE; the source code only, the assets below have their own licences)' } }],
      hashes: [{ alg: 'SHA-256', content: createHash('sha256').update(readFileSync(exe)).digest('hex') }],
    },
  },
  components: [
    {
      type: 'framework',
      name: 'Godot Engine (Windows export template)',
      version: godotVersion,
      purl: `pkg:github/godotengine/godot@${godotVersion}`,
      licenses: [licence('MIT')],
    },
    ...assets.map(([path, source, license, author]) => ({
      type: 'data',
      name: `assets/${path}`,
      author,
      description: source,
      licenses: [licence(license)],
    })),
  ],
};
process.stdout.write(`${JSON.stringify(bom, null, 2)}\n`);
