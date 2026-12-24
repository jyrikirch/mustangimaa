# Code review: iteration 5
Reviewer: code-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
Reviewed `git diff` against HEAD (`e6a3832`): `tools/ci/install-godot.sh`, `tools/release/sbom.mjs`, the header of
`tools/voice/make_voice.py`, `assets/ASSETS.csv`, `LITSENTSID.txt`, `JUHEND.md`, `RUNBOOK.md`, ADR-002,
`tests/acceptance/static/content.test.mjs` and `.lock`. `git diff --stat -- src project.godot tests/unit` is empty:
no game code or unit test changed.

Results of my own runs:
- Lock: `sha256sum -c tests/acceptance/.lock` printed OK for all 17 files. The tracked files under
  `tests/acceptance/` are the same 17 (plus `.lock`). Locally, the CI step's `find` also picks up the untracked,
  git-ignored `*.gd.uid` files; a fresh checkout does not have them.
- Lint/typecheck: `checked 28 scripts, 0 with errors`
- Unit: `==== Unit tests: 46 tests, 0 failed checks ====`
- Acceptance (game): `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`
- Acceptance (static): `tests 27, pass 26, fail 0, skipped 1` (NFR-007, needs the built exe)
- Voice guard: `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- SBOM: `node tools/release/sbom.mjs LITSENTSID.txt 4.8-stable` (any file serves as the hashed input) gives
  `"id": "CC-BY-NC-SA-4.0"` for `assets/voice/`.
- Review scan: SUMMARY.md says COMPLETE, findings 1, blocking 1 (SCAN-133d25ca, the known `scan.mjs:46` item).

Not run: `install-godot.sh` itself and a local simulation of its new steps (the reviewer may not write outside the
review folders), the export/release steps, and anything on the `windows-2025` runner. For the install script I
relied on reading it and on the developer's run recorded in `dev-report.md`. CI on the pull request is the real proof.

## Rework items for my role
- **CI install script (no `unzip`): correct as read.**
  - The SHA-512 checks are unchanged and still run before any extraction. `set -euo pipefail` stops on a failed
    `tar`.
  - `$SYSTEMROOT/System32/tar.exe` is bsdtar (3.8.9 on this PC), which reads zip files. `--strip-components=1`
    replaces `unzip -j` for the single `templates/` folder.
  - The `godot` launcher passes `"$@"` through and `exec` keeps the exit code, so failing tests still fail the step.
  - `godot` is now a shell script, so it works only from bash. Every `ci.yml` step that calls it uses bash
    (the `pwsh` checksum step does not call it), and I found no Node or Python code that spawns `godot`.
- **Voice licence records: consistent.** `ASSETS.csv`, `LITSENTSID.txt`, `JUHEND.md`, `RUNBOOK.md`, ADR-002, the
  `make_voice.py` header and the SBOM all say CC-BY-NC-SA-4.0. The only remaining mention of CC BY 4.0 for the voices
  is the history line in the ADR-002 amendment.
- **Acceptance test change: authorised and narrow** (human decision 776DBE82). The exception needs the path to be
  exactly `voice/` and the licence exactly `CC-BY-NC-SA-4.0`; any other entry with that licence still fails. The lock
  diff changes only the hash of `content.test.mjs`.

## Findings
Severity uses the one scale in `standards/security-maintainability-baseline.md` (section SEV): critical, high,
medium or low. Nothing else goes in the Severity cell.
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-13 | low | SMB-SUP-2 | tools/release/sbom.mjs:36: `CC-BY-4.0` was replaced by `CC-BY-NC-SA-4.0` in the list of SPDX ids, not joined by it | No effect today (no asset uses it). CC BY 4.0 is an allowed licence under NFR-011, so a future asset with it would be written to the SBOM as a free-text `name` instead of an SPDX `id`. | `/^(MIT\|OFL-1\.1\|CC0-1\.0\|CC-BY-4\.0\|CC-BY-NC-SA-4\.0)$/` |
| CODE-14 | low | - | .factory/requirements/TRACEABILITY.md:142 (NFR-011) does not mention the voice exception in the locked test | A reader of the matrix thinks only the listed licences can pass. | The test-designer adds "exception: `voice/` CC-BY-NC-SA-4.0, decisions 389EC9B3 and 776DBE82" to the row, together with CODE-12. |

Carried from earlier iterations and not touched in this one (none critical or high): CODE-1, CODE-3 to CODE-9
(CODE-1 and CODE-8 medium), CODE-10, CODE-11 and CODE-12 (low).

## Simplification
No dependency added. The change removes the need for `unzip` and for a copy of the Godot console exe. Nothing else to
delete.

## Strengths worth keeping
The comments in `install-godot.sh` say why `tar.exe` is called by full path and why the exe is not renamed, which is
what someone patching CI in a hurry needs.

## Summary
PASS. Both rework items are done, every suite I ran is green, and the lock is intact. Two new low findings. The
install script has not yet run on GitHub, so the green `test` job on the pull request is still to be seen.
