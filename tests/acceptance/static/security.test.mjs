// SEC-002, SEC-003, SEC-004, SEC-005, NFR-004: repository checks of the game's code and configuration.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { exists, read, sources, stripGdComments, texts } from './lib.mjs';

const gdFiles = () => sources(['.gd']);

function requireGameCode() {
  const files = gdFiles();
  assert.ok(files.some((f) => f.startsWith('src/')), 'NOT IMPLEMENTED: no GDScript files under src/ yet');
  return files;
}

const NETWORK = /\b(HTTPRequest|HTTPClient|StreamPeerTCP|StreamPeerTLS|StreamPeerSocket|TCPServer|PacketPeerUDP|UDPServer|PacketPeerDTLS|DTLSServer|WebSocketPeer|WebSocketMultiplayerPeer|WebRTC[A-Za-z]*|ENetConnection|ENetMultiplayerPeer|ENetPacketPeer|SceneMultiplayer|MultiplayerAPI|MultiplayerPeer|UPNP[A-Za-z]*|JavaScriptBridge)\b|\bIP\.(resolve_hostname|get_local_addresses)|\bOS\.shell_open\b/;

test('SEC-002: no Godot network classes, shell_open or web links in the game (CI check)', () => {
  const files = requireGameCode();
  const scanned = [...files, ...sources(['.tscn', '.tres', '.cfg', '.godot'])];
  const hits = [];
  for (const f of scanned) {
    const text = f.endsWith('.gd') ? stripGdComments(read(f)) : read(f);
    const m = NETWORK.exec(text);
    if (m) hits.push(`${f}: ${m[0]}`);
    if (/\.(gd|tscn|tres)$/.test(f) && /https?:\/\//i.test(text)) hits.push(`${f}: web link`);
  }
  assert.deepEqual(hits, [], `network use found:\n${hits.join('\n')}`);
});

test('SEC-002: the texts shown to the child contain no web links', () => {
  const links = [...texts()].filter(([, v]) => /https?:\/\/|www\./i.test(v)).map(([k]) => k);
  assert.deepEqual(links, [], `texts with links: ${links.join(', ')}`);
});

test('NFR-004: no telemetry, update check or crash-report endpoints in code or settings', () => {
  requireGameCode();
  const hits = [];
  for (const f of [...gdFiles(), 'project.godot'].filter((x) => exists(x))) {
    const t = f.endsWith('.gd') ? stripGdComments(read(f)) : read(f);
    if (/\b(telemetry|analytics|crash_?report(er|ing)?|update_?check(er)?|sentry|firebase)\b/i.test(t)) hits.push(f);
  }
  assert.deepEqual(hits, [], `data-sending code: ${hits.join(', ')}`);
});

const UNSAFE = [
  [/\bstr_to_var\s*\(/, 'str_to_var (can build objects)'],
  [/\bbytes_to_var_with_objects\s*\(/, 'bytes_to_var_with_objects'],
  [/\bdict_to_inst\s*\(/, 'dict_to_inst'],
  [/\bload_resource_pack\s*\(/, 'ProjectSettings.load_resource_pack'],
  [/\bto_native\s*\([^)]*,\s*true/, 'JSON.to_native with objects allowed'],
  [/\bget_var\s*\(\s*true/, 'FileAccess.get_var with objects allowed'],
];

test('SEC-003: save data is parsed as plain JSON; no deserialiser that can create objects or load packs', () => {
  const files = requireGameCode();
  const hits = [];
  for (const f of files) {
    const t = stripGdComments(read(f));
    for (const [re, what] of UNSAFE) if (re.test(t)) hits.push(`${f}: ${what}`);
  }
  assert.deepEqual(hits, [], hits.join('\n'));
});

test('SEC-004 / NFR-006: Godot file logging is off or kept out of user:// (no logs in %APPDATA%)', () => {
  assert.ok(exists('project.godot'), 'NOT IMPLEMENTED: project.godot missing');
  const p = read('project.godot');
  const off = /file_logging\/enable_file_logging(\.pc)?\s*=\s*false/.test(p);
  const path = /file_logging\/log_path\s*=\s*"([^"]*)"/.exec(p);
  const outside = path && !path[1].startsWith('user://');
  assert.ok(off || outside, 'set debug/file_logging/enable_file_logging.pc=false (or a log_path outside user://) in project.godot');
});

test('SEC-005: the guide documents the parent gate as a child lock, not a security mechanism', () => {
  assert.ok(exists('JUHEND.md'), 'JUHEND.md missing');
  assert.match(read('JUHEND.md').toLowerCase(), /lapselukk/, 'JUHEND.md must say the parent gate is a child lock (lapselukk)');
});

test('SEC-006: the settings text tells the parent that .rikutud files are kept until removed by hand', () => {
  const hits = [...texts()].filter(([, v]) => v.includes('.rikutud'));
  assert.ok(hits.length > 0, 'no text in texts.csv mentions .rikutud files');
});
