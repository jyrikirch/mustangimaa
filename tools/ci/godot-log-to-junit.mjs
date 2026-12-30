#!/usr/bin/env node
// Turns the PASS/FAIL lines of the Godot acceptance runner (tests/acceptance/game/runner.gd) into JUnit XML for
// the factory status dashboard. The runner prints "PASS  <name>  (<ms> ms)" and "FAIL  <name> -- <reason>".
// Usage: node tools/ci/godot-log-to-junit.mjs <runner log> <junit xml out>
import { readFileSync, writeFileSync } from 'node:fs';

const [log, out] = process.argv.slice(2);
if (!log || !out) {
  console.error('usage: node tools/ci/godot-log-to-junit.mjs <log> <out.xml>');
  process.exit(3);
}
const esc = (s) => s.replace(/[<>&"]/g, (c) => ({ '<': '&lt;', '>': '&gt;', '&': '&amp;', '"': '&quot;' })[c]);
const cases = [];
for (const line of readFileSync(log, 'utf8').split(/\r?\n/)) {
  const pass = /^PASS\s+(.*?)\s+\((\d+) ms\)\s*$/.exec(line);
  if (pass) cases.push({ name: pass[1], time: Number(pass[2]) / 1000 });
  const fail = /^FAIL\s+(.*?) -- (.*)$/.exec(line);
  if (fail) cases.push({ name: fail[1], time: 0, failure: fail[2] });
}
const failures = cases.filter((c) => c.failure).length;
const body = cases
  .map((c) => `    <testcase classname="godot-acceptance" name="${esc(c.name)}" time="${c.time}">` +
    (c.failure ? `<failure message="${esc(c.failure.slice(0, 500))}"/>` : '') + '</testcase>')
  .join('\n');
writeFileSync(out, `<?xml version="1.0" encoding="UTF-8"?>\n<testsuites tests="${cases.length}" failures="${failures}">\n` +
  `  <testsuite name="godot-acceptance" tests="${cases.length}" failures="${failures}">\n${body}\n  </testsuite>\n</testsuites>\n`);
console.log(`${cases.length} test cases, ${failures} failed -> ${out}`);
process.exit(cases.length === 0 ? 1 : 0);
