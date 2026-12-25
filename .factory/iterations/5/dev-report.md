# Dev report: iteration 5 (extra round allowed by the human, decision 550D8D90)

## Summary of changes
- **`tools/ci/install-godot.sh` works without `unzip`.** It unpacks both archives with the `tar.exe` that ships with
  Windows. The SHA-512 checks before it are unchanged.
- **A second failure in the same script is fixed.** It was hidden behind the `unzip` error. Godot's console build
  refuses to run when it is renamed to `godot.exe` (`Invalid wrapper executable name.`, exit 127). `godot` is now a
  one-line bash launcher for the console build.
- **The voice licence is corrected from CC-BY-4.0 to CC-BY-NC-SA-4.0** in every project record.
- **The static checks run on Node 24.** `ci.yml` passes the test files instead of the folder (second CI fix, below).
- `JUHEND.md` also said the voices were still silent placeholders. That has been untrue since iteration 3 and
  contradicted the new licence section, so I replaced the line.

## Rework items addressed (iteration > 1)
The previous gate verdict was PASS. These items come from the first real CI run and a licence decision.

| Rework # | Finding ID | What changed | Evidence |
|---|---|---|---|
| 1 | CI run 51534752718, job `test`, exit 127 | `tools/ci/install-godot.sh`: Windows `tar.exe` instead of `unzip`, and a `godot` launcher instead of the renamed console build. | The script ran on this Windows PC, which has no `unzip` either, into throw-away folders: both hashes `OK`, then `4.8.stable.official.6b1d9928d`, rc=0. The later steps are covered under "CI steps run locally". |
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
other missing tool in these steps. This run could not show the Node 24 problem fixed in the next section. `python`, `gh` and `pwsh` are not part of Git Bash; the jobs rely on
the runner image for them.

## Second CI fix: static checks on Node 24 (run 51540135065, commit ec3ca18)
On GitHub the install script, import, lint, unit tests and all 114 game tests passed. The next step failed with
`Cannot find module '…\tests\acceptance\static'`: Node 24.24.0 on the runner loads a folder argument as a module, while
Node 26.13.0 on this PC accepts it.

- **Fix:** both jobs in `ci.yml` now run `shopt -s failglob` and `node --test tests/acceptance/static/*.test.mjs`. Bash
  expands the pattern, so Node gets three file names.
- **Zero tests:** here, `node --test` with a pattern that matches nothing reports 0 tests and rc=0. With `failglob` the
  step stops with `no match` and rc=1. The lock step in the `test` job guards the content of the files.
- **Docs:** `RUNBOOK.md` has the new command. No unit test quotes it. `tests/acceptance/README.md` (locked) and
  `.factory/requirements/TRACEABILITY.md` still show the folder form; those belong to the test-designer.

Steps that have not run on GitHub yet, checked for version differences. None needed a change:

| Step | Check |
|---|---|
| Voice check (runner's Python) | Runs here on Python 3.15.2 with cp1252 output. The script parses with the grammar levels 3.9, 3.12 and 3.14; it was not run on those versions. |
| Export, static checks on the exe | Run here with the new command: 27 pass, 0 skipped. |
| `%APPDATA%` check | Run here, also with an 8.3 short temp path like GitHub's `RUNNER~1`: nothing written. |
| Checksum (`pwsh` 7) | Not run on 7. The same two lines ran in Windows PowerShell; the hash verified. |
| SBOM (Node 24) | Run on Node 26: valid JSON. It uses only long-standing `node:` modules. |
| Provenance | Not run. The repository is public, so attestations are available to it. |
| `gh release create` | Not run. The flags it uses exist in `gh` 2.108.0 here. |

**Not run with Node 24:** nothing. This PC has only Node 26.13.0 and the guard blocks downloads. The proof on Node 24 is
the next CI run.

## Test results (paste summary lines)
Rerun after the second CI fix.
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
None. `tar.exe` is part of Windows. Decisions recorded: 313F56C8 (install script), 46E91F29 (licence records),
8F624B54 (static test command).

## Known limitations
- **Not yet run on GitHub:** the corrected static step, the voice check and the whole `release` job. Provenance signing
  and `gh release create` have not run anywhere. See the table above.
- **Model card not re-read.** The factory guard blocks downloads by the developer, so the licence and the citation come
  from the brief. The records link the voices to the `fastpitch-est` model card; I did not verify that the online
  service uses exactly that model.
- **Godot messages with rc=0.** A first import prints errors about the not yet built `texts.et.translation` and two
  `p_image.is_null()` errors. The exported exe prints a resource-leak message on exit in the `%APPDATA%` check. No step
  fails on them, and I did not investigate them further.
- The follow-ups in the iteration-4 approval are untouched.
