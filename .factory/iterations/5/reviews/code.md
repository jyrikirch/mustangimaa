# Code review: iteration 5
Reviewer: code-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

This report replaces the one written before the second CI fix. It covers the working tree on top of `ec3ca18`.

**One point needs a human decision before merge: CODE-15.** The benchmark scene that NFR-008 names does not exist.
I rate it medium, so it does not fail this review, but nobody has waived it.

## Method (what you did, including commands run and tools that were unavailable)
Read `git diff HEAD` outside `.factory/`: only `.github/workflows/ci.yml` and `RUNBOOK.md` differ from `ec3ca18`.
The install script, voice licence records and locked test are as committed in `ec3ca18`.
`git diff --stat cd67629 -- src tests/unit project.godot` is empty: no game code or unit test changed in this iteration.

Results of my own runs on the current tree:
- Lock: `sha256sum -c tests/acceptance/.lock` printed OK for all 17 files.
- Lint/typecheck: `checked 28 scripts, 0 with errors`
- Unit: `==== Unit tests: 46 tests, 0 failed checks ====`
- Acceptance (game): `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`
- Acceptance (static), with the new CI command: `tests 27, pass 26, fail 0, skipped 1` (NFR-007, needs the built exe)
- Voice guard: `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- Empty-match check: `shopt -s failglob` with a pattern that matches no file printed `no match`, rc=1, and the command
  after it did not run.
- Review scan (read `SUMMARY.md`): COMPLETE, findings 1, blocking 1 (SCAN-133d25ca, the known `scan.mjs:46` item).
- CI history (`gh run view 51540135065`, commit `ec3ca18`): install, import, lint, unit and game acceptance steps
  passed on `windows-2025`; the static step failed with `MODULE_NOT_FOUND` on Node v24.24.0.

Not run: Node 24 (this PC has 26.13.0), a fresh-clone run (the factory guard does not let this role create one), the
export and release steps, and anything on a GitHub runner with the new `ci.yml`.

## Rework items for my role
- **CI install script: done and now proven.** The step passed on GitHub in run 51540135065.
- **Static checks on Node 24: correct as read, not yet proven.** Bash expands the pattern to the three `*.test.mjs`
  files, so Node gets file names, not a folder. `failglob` covers the case where `node --test` would pass with zero
  tests. Both jobs use bash and the same command. The locked NFR-013 test still matches the command. The pattern does
  not look into subfolders; today there are none.
- **Voice licence records and the test change (decision 776DBE82):** unchanged since `ec3ca18`; the lock matches.

## Findings
Severity uses the one scale in `standards/security-maintainability-baseline.md` (section SEV): critical, high,
medium or low. Nothing else goes in the Severity cell.
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-15 | medium | - (NFR-008) | `.factory/requirements/REQUIREMENTS.md:277` requires measurement by an automatic benchmark scene that writes frame times to a file. A search of `src`, `tests`, `tools`, `project.godot` and `RUNBOOK.md` for benchmark and frame-time code finds nothing. `TRACEABILITY.md:139` marks NFR-008 MANUAL and cites that scene as if it existed. Orchestrator decision 3BC2E1B1 records the same gap. Status: confirmed. | A signed-off requirement is partly not delivered. Frame rate and start time can only be checked by hand (for example Windows Game Bar and a stopwatch), with no repeatable record and no way to compare releases. Earlier reviews, mine included, missed it. Medium and not high: no security control or data is involved, and the thresholds themselves can still be checked by hand before release. | The human chooses before merge: (a) waive the scene for version 1 and record that the check is manual, or (b) build it: a small scene, started by a command-line flag, that rides a fixed route on `low` quality and writes frame times to a file in the game folder, plus one RUNBOOK step. Either way the test-designer corrects the NFR-008 row. |
| CODE-13 | low | SMB-SUP-2 | tools/release/sbom.mjs:36: `CC-BY-4.0` was replaced by `CC-BY-NC-SA-4.0` in the list of SPDX ids, not joined by it | No effect today (no asset uses it). A future CC BY 4.0 asset would be written to the SBOM as a free-text `name` instead of an SPDX `id`. | `/^(MIT\|OFL-1\.1\|CC0-1\.0\|CC-BY-4\.0\|CC-BY-NC-SA-4\.0)$/` |
| CODE-14 | low | - | .factory/requirements/TRACEABILITY.md:142 (NFR-011) does not mention the voice exception in the locked test | A reader of the matrix thinks only the listed licences can pass. | The test-designer adds "exception: `voice/` CC-BY-NC-SA-4.0, decisions 389EC9B3 and 776DBE82" to the row, together with CODE-12. |
| CODE-16 | low | SMB-MNT | tests/acceptance/README.md:12 and :18, .factory/requirements/TRACEABILITY.md:8 still give `node --test tests/acceptance/static/` | On Node 24 the documented command fails with `Cannot find module`. `RUNBOOK.md` is already correct. | The test-designer changes them to `node --test tests/acceptance/static/*.test.mjs` and updates the lock. |

Carried from earlier iterations and not touched in this one (none critical or high): CODE-1 and CODE-8 (medium);
CODE-3 to CODE-7 and CODE-9 to CODE-12 (low).

## Simplification
No dependency added. Nothing to delete in this change.

## Strengths worth keeping
The comment above the static step in `ci.yml` says why files are passed and why `failglob` is on, which is what someone
patching CI in a hurry needs.

## Summary
PASS. The second CI fix is small and right as far as it can be checked here, every suite I ran is green, and the lock
is intact. It still needs a green `test` job on GitHub with Node 24, and the `release` job has never run. CODE-15 is a
missing part of NFR-008: put it to the human with the manual release checks, as waive or build.
