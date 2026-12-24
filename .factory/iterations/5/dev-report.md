# Dev report: iteration 5 (extra round allowed by the human, decision 550D8D90)

## Summary of changes
- **`tools/ci/install-godot.sh` works without `unzip`.** It unpacks both archives with the `tar.exe` that ships with
  Windows. The SHA-512 checks before it are unchanged.
- **A second failure in the same script is fixed.** It was hidden behind the `unzip` error. Godot's console build
  refuses to run when it is renamed to `godot.exe` (`Invalid wrapper executable name.`, exit 127). `godot` is now a
  one-line bash launcher for the console build.
- **The voice licence is corrected from CC-BY-4.0 to CC-BY-NC-SA-4.0** in every project record.
- `JUHEND.md` also said the voices were still silent placeholders. That has been untrue since iteration 3 and
  contradicted the new licence section, so I replaced the line.

## Rework items addressed (iteration > 1)
The previous gate verdict was PASS. These items come from the first real CI run and a licence decision.

| Rework # | Finding ID | What changed | Evidence |
|---|---|---|---|
| 1 | CI run 51534752718, job `test`, exit 127 | `tools/ci/install-godot.sh`: Windows `tar.exe` instead of `unzip`, and a `godot` launcher instead of the renamed console build. `ci.yml` is unchanged. | The script ran on this Windows PC, which has no `unzip` either, into throw-away folders: both hashes `OK`, then `4.8.stable.official.6b1d9928d`, rc=0. The later steps are covered under "CI steps run locally". |
| 2 | Decision 389EC9B3 (gate condition 5, ARCH-14) | `assets/ASSETS.csv`, `LITSENTSID.txt`, `JUHEND.md`, `RUNBOOK.md`, ADR-002 (amendment), the `make_voice.py` header, and the licence list in `tools/release/sbom.mjs`. The first five say that this is the model's licence, that TartuNLP does not state terms for generated audio, that the owner accepted this, that commercial use is not allowed, and that GPL-3.0 does not cover `assets/voice/`. `LITSENTSID.txt` cites the paper. | A search for the old licence finds only the requirement's list of allowed licences, the locked test's message and the ADR's history note. The SBOM gives `"id": "CC-BY-NC-SA-4.0"` for `assets/voice/`. |

The locked NFR-011 test was changed during this iteration by the test-designer, with the human's permission (decision
776DBE82). I did not touch `tests/acceptance/`.

## CI steps run locally
I ran the shell steps of the `test` and `release` jobs in a fresh clone, with `APPDATA` and `LOCALAPPDATA` pointed at
throw-away folders and the freshly installed Godot first on `PATH`. Every step ended with rc=0:

- **Test job:** lock check, install, import, lint, unit, game acceptance, static checks, voice check.
- **Release job:** export (136 MB exe), static checks on the exe (27 pass, 0 skipped), `%APPDATA%` check, checksum,
  SBOM, copying the release files.

The install step was not repeated in the last pass, because the script had not changed since it passed. I found no
other tool in these steps that needs replacing. `python`, `gh` and `pwsh` are not part of Git Bash; the jobs rely on
the runner image for them.

## Test results (paste summary lines)
- Lock: `sha256sum -c tests/acceptance/.lock`: 0 lines not OK (17 files).
- Lint/typecheck: `checked 28 scripts, 0 with errors`.
- Unit: `==== Unit tests: 46 tests, 0 failed checks ====`. No unit test was added; no game code changed.
- Acceptance (game): `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`.
- Acceptance (static): `tests 27, pass 26, fail 0, skipped 1`. The skipped test is NFR-007 (exe size), which needs the
  built exe; it passed in the local release run.
- Voice guard: `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`.
- npm audit: `npm error code ENOLOCK`. The project has no npm manifest, so the audit does not apply.
- Security scan: `SCAN COMPLETE: findings=1 blocking=1`, then `TRIAGED: every finding ID appears in the report`.
- JUnit results written: `results/acceptance-api.xml` (static) and `results/acceptance-ui.xml` (game): yes.

## Dependencies added or removed (link to ADRs)
None. `tar.exe` is part of Windows. Decisions recorded: 313F56C8 (install script), 46E91F29 (licence records).

## Known limitations
- **Not yet run on GitHub.** This PC is Windows 11, not the `windows-2025` runner. These were not run at all: the
  checkout and setup-node actions, provenance signing and `gh release create`. The checksum step ran in Windows
  PowerShell, because `pwsh` is not installed here.
- **Model card not re-read.** The factory guard blocks downloads by the developer, so the licence and the citation come
  from the brief. The records link the voices to the `fastpitch-est` model card; I did not verify that the online
  service uses exactly that model.
- **Godot messages with rc=0.** A first import prints errors about the not yet built `texts.et.translation` and two
  `p_image.is_null()` errors. The exported exe prints a resource-leak message on exit in the `%APPDATA%` check. No step
  fails on them, and I did not investigate them further.
- The follow-ups in the iteration-4 approval are untouched.
