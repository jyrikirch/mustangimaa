# Code review: mustangimaa, iteration 2

Verdict: PASS (0 critical, 0 high)

## Evidence (re-run by me)
- Lock: `sha256sum -c` over the acceptance lock file printed no mismatch (all 17 files OK).
- Lint (check_scripts.gd): `checked 23 scripts, 0 with errors`.
- Unit: `==== Unit tests: 32 tests, 0 failed checks ====`.
- Acceptance game: `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`.
- Acceptance static: `tests 27, pass 26, fail 0, skipped 1` (NFR-007, release job only).
- Review scan: COMPLETE, 1 finding, SCAN-133d25ca = known false positive (factory scan.mjs:46).
- Traceability: FR-019 AC-2 and NFR-003 contrast stay MANUAL/PARTIAL (UX and UI review). The new unit tests
  (read-aloud decision, project settings) are not in TRACEABILITY, which is fine for unit tests.
- Rework items for my role from iteration 1: none assigned. SEC-F-1 (no ADR-004) is open by human decision B962569E; not a code finding.

## Findings
- CODE-1 (medium, maintainability) src/core/core.gd (1237 lines) and src/game/ui.gd (772 lines, up from 584): still
  the god-object and single-file UI. No function exceeds ~47 lines. Fix: split before stage 2 (carried from iteration 1 CODE-1/CODE-2).
- CODE-2 (medium, correctness/unverified) .github/SCAN-TRIAGE.md:SCAN-20b54c78 and the ci.yml scan step: the Linux
  finding ID was computed, never observed on a runner. If it is wrong, the scan job fails and no release is made
  (fails safe, but blocks). Fix: confirm on the first CI run, and have the security review confirm the mechanism.
  The Windows ID row SCAN-133d25ca is unused in CI (dead entry); keep only if the local gate needs it.
- CODE-3 (low, correctness) src/game/main.gd:76-80 `_exit_tree` removes empty directories up to `%APPDATA%\Godot`.
  Safe because `remove_absolute` fails on non-empty folders, but it deletes empty folders other Godot apps or the editor
  may have made, and it also runs in the editor. Fix: guard with `not OS.has_feature("editor")` and comment why.
  Not cleaned if the process is killed (documented).
- CODE-4 (low, tests) src/game/ui.gd:304-319 `voice()` (focus, 0.5 s hover, `_quiet`, `_mouse_moved_at > _rebuilt_at`)
  has no automated test; the unit tests cover only `names_read_aloud` and `speak_name`. The dev report's windowed check is
  not repeatable. Fix: add a small scene-based unit test that emits `focus_entered` and checks `core.speaking()`.
- CODE-5 (low, tests) tests/unit/test_project_settings.gd asserts config values only; it proves nothing about runtime
  behaviour. Real proof is `tools/release/check-no-appdata.sh`, which has never run on an exported exe (no templates
  locally). Fix: confirm on the first CI release run; `--quit-after 300` on a GUI exe launched from bash is untested.
- CODE-6 (low) src/game/ui.gd:312-318 each `mouse_entered` creates a new timer without cancelling old ones. Harmless (token
  check), but noisy. Fix: one timer per control, or a comment saying why tokens are used.
- CODE-7 (low, tests) iteration 1 CODE-4 (unit tests for the core.gd facade: travel, colic timing) is still open.

## Simplification
- Delete the duplicated Windows-ID row in SCAN-TRIAGE.md if not needed. No dependencies to remove; no `any`/`@ts-ignore`
  equivalents or TODO/FIXME found in src.
