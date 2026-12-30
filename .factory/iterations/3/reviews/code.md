# Code review: iteration 3
**Verdict: PASS** · critical=0 · high=0

## Evidence (run by me)
- Lock: the lock check over all 17 entries printed no non-OK line. No mismatch.
- Lint/typecheck: `checked 25 scripts, 0 with errors`
- Unit: `==== Unit tests: 36 tests, 0 failed checks ====`
- Acceptance (game): `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`
- Acceptance (static): node --test: 0 fail (1 skip: NFR-007, release-only)
- `python tools/voice/make_voice.py --check`: `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders` (rc=0)
- Review scan: only SCAN-133d25ca (known false positive, scan.mjs:46); 4 inline suppressions, one new in make_voice.py.
- TRACEABILITY unchanged in scope; MANUAL rows are routed to the UX review (not my role).

## Rework items for my role
- ARCH-10: renovate.json now `automergeType: "pr"`, no `ignoreTests`; ci.yml has the `pull_request` trigger; the new
  tests/unit/test_renovate_ci.gd is meaningful (reads the real files, covers branch and PR mode, shown red before the fix).
- Voice: no placeholder left; CI step `No silent voice placeholder` runs in `test`, and `release` needs `test`.
  The core `voice_length` change (core.gd:236-237, main.gd:130) is small, defaults safely, and has a real unit test
  (test_voice_length.gd).

## Findings
| ID | Severity | Location | Finding | Fix |
|---|---|---|---|---|
| CODE-8 | medium | tools/voice/make_voice.py (retry, save, generate) | Retry/resume/atomic-write logic is tested only by a fake server kept in the scratchpad, not committed. CI exercises only `--check`. | Commit a small stdlib unit test (fake `post`, temp voice dir) for resume, 4xx stop and `{horse}` substitution. |
| CODE-9 | low | make_voice.py:93 | The `nosemgrep` for httpsconnection-detected is justified: `ssl.create_default_context()` verifies certificate and host, host is a constant. Judged acceptable; keep it on that one line. | none |
| CODE-10 | low | tests/unit/test_renovate_ci.gd:60,66 | Substring matches (`contains("renovate/")`, exact `if:` text): a comment in ci.yml could satisfy them, and reformatting the `if:` breaks the release test. | Strip comment lines before matching. |
| CODE-11 | low | make_voice.py:114-130 | `save()` leaves `.part.wav` if VLC fails; cleaned only at next `--generate`. Git-ignored. | try/finally unlink. |
| CODE-12 | low | main.gd:119-132 | `_voice_stream` resolves twice per line; `load` is cached, negligible. | none needed |
| Carried | medium/low | core.gd (1243 lines), ui.gd (772) | CODE-1 (split) and CODE-3..7 still open, accepted at gate 2. | Follow-up |

## Maintainability / simplification
Naming and comments explain why. No type-escape hatches. Nothing to delete; no dependency added.
Voice quality, TartuNLP licence (CC-BY-4.0 unconfirmed) and speaker choice are human release checks, outside code scope.
