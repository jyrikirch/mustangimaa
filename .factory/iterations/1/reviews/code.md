# Code review: mustangimaa, iteration 1

Verdict: PASS (0 critical, 0 high)

## Evidence
- Lock: `sha256sum -c tests/acceptance/.lock` all files OK (no mismatch).
- Lint (check_scripts.gd): checked 21 scripts, 0 with errors.
- Unit: 26 tests, 0 failed checks.
- Acceptance game: 114 tests, 114 passed. Static: 27 tests, 26 pass, 1 skipped (NFR-007, release job only).
- Traceability: every FR/NFR row maps to a test; MANUAL items (3D movement, collisions, visuals) are listed and need UX review.
- Scan SCAN-133d25ca (child_process in factory scan.mjs:46): factory-owned file, fixed pinned args; false positive, for the security review.

## Findings
- CODE-1 (medium, maintainability) src/core/core.gd (1222 lines, 125 functions): god-object facade, hard to patch in a hurry. Fix: move care, travel and saving into own modules behind the facade, as done for bars/riding.
- CODE-2 (low) src/game/ui.gd (584 lines): all screens in one file. Fix: split per screen group, as ui_settings.gd.
- CODE-3 (low) src/core/core.gd:636: debug test hook in production code, guarded by OS.is_debug_build(). Fix: note in RUNBOOK that debug builds never ship.
- CODE-4 (low, tests) tests/unit: no unit tests for the core.gd facade (travel, colic timing); covered only by acceptance. Fix: add a few.
- CODE-5 (info) No TODO/FIXME or warning suppressions in src.

## Simplification
Nothing to delete found.
