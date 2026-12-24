# Dev report: iteration 1

## Summary of changes
- **Game logic facade** `src/core/core.gd` (NFR-013) with small modules: `catalog.gd` (game data), `texts.gd`
  (text keys, letter case, fonts), `math_tasks.gd` (22 math stages, number/clock speech), `math_progress.gd`
  (adaptive difficulty, hints, solutions, typed answers), `bars.gd` (needs and care), `riding.gd` (1-D course
  track: gaits, steering, jump window, refusals, finish), `profile_schema.gd` (strict JSON/UTF-8 save schema),
  `profile_store.gd` (atomic save with .tmp/.bak, `.rikutud` quarantine, delete), `game_log.gd` (≤1 MB,
  rotation, names masked).
- **Playable game shell** `src/game/`: `main.tscn`/`main.gd` (real-time loop, voice/music/ambience/hoof/horse
  sounds, keyboard/mouse/gamepad input, quit handling, graphics and full-screen settings), `world.gd` (3D farm,
  stable, paddock, arena, meadow, both courses, horses with coat colours, rider with helmet, follow camera),
  `ui.gd` + `ui_settings.gd` (all screens: start, profile creation, horse naming, farm HUD with blinking bars,
  care, food, treats, gate tasks with picture choices and typed answers, ride HUD and result, pause, parent gate,
  settings, delete confirmation, reminder). All texts come from `i18n/texts.csv` keys.
- **Content**: `i18n/texts.csv` (≈250 UI keys + num.0..num.1000 from `tools/i18n/numbers_et.py`); 85 SVG pictures
  (`tools/art/make_icons.py`); fonts Open Sans SemiBold (OFL, from Godot) and own handwriting font Kirjatahed
  (`tools/fonts/make_cursive_font.py`); synthesised sounds and guitar music (`tools/audio/make_sounds.py`);
  1254 voice placeholders (`tools/voice/make_voice.py`); `assets/ASSETS.csv` (+ `.import` "keep" so Godot does
  not turn it into a translation); `LITSENTSID.txt`.
- **Project / delivery**: `project.godot` (Godot 4.8, GL Compatibility, input map incl. ui_* gamepad, file
  logging off), `export_presets.cfg` (one Windows x86_64 exe, embedded pck), `.gitattributes` (LF so the test
  lock hashes hold on Windows runners), `.gitignore` (*.uid, seaded.json).
- **CI/CD**: `.github/workflows/ci.yml` rewritten for Godot (Windows test job + Ubuntu scan job with the
  template's unchanged install/scan steps; image jobs dropped, ADR-003), new `release.yml` (export, size check,
  SHA-256, CycloneDX SBOM via `tools/release/sbom.mjs`, attest-build-provenance, `gh release`),
  `tools/ci/install-godot.sh` (SHA512-checked Godot + export templates), `tools/ci/check_scripts.gd` (lint),
  `tools/ci/run-godot-acceptance.sh` + `tools/ci/godot-log-to-junit.mjs` (JUnit), `renovate.json` custom manager
  for `GODOT_VERSION`.
- **Docs**: `RUNBOOK.md` (build, release, rollback, urgent patch, logs, Godot 3-month EOL plan, Windows 10),
  `JUHEND.md` (Estonian parent guide: download, kontrollsumma SHA-256, SmartScreen, lapselukk, saves, privacy).
- **ADRs**: ADR-001 Godot/GDScript stack, ADR-002 assets made in-project, ADR-003 CI/release on Windows.
- **Unit tests** `tests/unit/` (GDScript runner + 5 suites: math progress, bars, riding, profile schema, math
  tasks).
- Decisions recorded with record-decision.sh (facade architecture, riding model, save files, voice placeholders,
  fonts).

## Rework items addressed (iteration > 1)
n/a (iteration 1)

## Test results (paste summary lines)
- Lint (GDScript parse check, `tools/ci/check_scripts.gd`): `checked 21 scripts, 0 with errors`
- Typecheck: GDScript is checked by the same parse/compile step (typed variables, inference errors fail it).
- Unit: `==== Unit tests: 26 tests, 0 failed checks ====`
- Acceptance (game, headless Godot 4.8): `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`
- Acceptance (static, `node --test tests/acceptance/static/`): `tests 27 · pass 26 · fail 0 · skipped 1`
  (skipped: NFR-007 exe size, runs only with `MUSTANGIMAA_EXE` in the release job; no export templates locally).
- npm audit: not applicable (no package.json / package-lock.json; no npm dependencies).
- Security scan (`.github/security-scan/scan.mjs`, unchanged copy): COMPLETE, 1 finding, blocking:
  `SCAN-133d25ca` semgrep `detect-child-process` at `.github/security-scan/scan.mjs:46`, which is the factory's
  own scan code. I cannot fix or suppress it because the copy must stay unchanged (sha256 identical to the
  template). It needs triage by the security reviewer. An earlier finding in my code (`tools/audio/make_sounds.py`,
  subprocess with argv) is fixed: the VLC path is now a constant.
- JUnit results written to `results/acceptance-api.xml` (node:test junit reporter) and `results/acceptance-ui.xml`
  (converted from the Godot runner output by `tools/ci/godot-log-to-junit.mjs`; there is no Playwright in a
  Godot project): yes. `acceptance-api.xml` contains the local absolute paths of the test files (node's `file`
  attribute), but no secrets.

## Dependencies added or removed (link to ADRs)
- Added: Godot Engine 4.8-stable (runtime, MIT), see `.factory/adr/ADR-001-godot-gdscript-stack.md`.
- CI actions: unchanged set from the template (checkout, setup-node, attest-build-provenance); docker/cosign/sbom
  actions removed. See `.factory/adr/ADR-003-ci-release-on-windows.md`.
- No addons, no GDExtensions, no npm or pip packages. Developer tools only: Python 3 stdlib, VLC (audio encoding).
  See `.factory/adr/ADR-002-assets-made-in-project.md`.

## Known limitations
- **Voice is silent.** All 1254 voice files are silent placeholders. No Estonian TTS and no network were
  available. FR-019 AC-4 (a file per key) passes. Spoken read-aloud, praise and explanations (FR-018, FR-019
  AC-1..3) are not audible yet. Real lines must replace the files (e.g. TartuNLP synthesis or a recording).
- **Sounds are synthesised, not recorded** (FR-020 says "päris salvestatud"). Hooves per surface, neigh/snort,
  birds/stable ambience and guitar loops exist, but they are not recordings. FR-020 AC-1..3 are MANUAL checks.
- **3D art is primitive**: box horses, stable, fences, obstacles. It is functional and readable, but not polished.
- **Not verified locally**: the exe export (no export templates on this PC, and downloads are blocked), the size
  check, and the release and CI workflows (no push done). Godot console output during the runs also shows
  engine-exit leak warnings, which are not test failures.
- **Manual release checks** in TRACEABILITY (NFR-008 fps, kill during save, read-only USB, second PC, nothing in
  %APPDATA%) are still to do.
- Care strokes with the mouse count motion near the middle of the screen rather than a hit test on the horse
  mesh. Space or the gamepad "A" button also counts as a stroke.
