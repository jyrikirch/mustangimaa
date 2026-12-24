# Runbook: mustangimaa

Mustangimaa is a single portable Windows exe (Godot 4, GDScript). There is no server, no database, no network
traffic and no secret in the runtime. The parent-facing guide is `JUHEND.md` (Estonian).

## Build and test locally
Prerequisite: the Godot version pinned in `.github/workflows/*.yml` (`GODOT_VERSION`), console build on `PATH` as
`godot`, Node.js LTS and Python 3 (tools only).
1. `godot --headless --path . --import` (once after a checkout; creates `.godot/` and `i18n/texts.et.translation`, and
   prepares the 3D models with `tools/import/model_import.gd`).
2. Lint: `godot --headless --path . -s res://tools/ci/check_scripts.gd`. Unit tests:
   `godot --headless --path . -s res://tests/unit/runner.gd` (all unit tests are GDScript; they run on the first
   frame, so the scene tests `test_farm_walk.gd` and `test_input_focus.gd` can build the world and the UI and send
   real key and gamepad events through the viewport).
3. Acceptance tests: `godot --headless --path . -s res://tests/acceptance/game/runner.gd` and
   `node --test tests/acceptance/static/*.test.mjs` (the files, not the folder: Node 24, used in CI, does not accept
   a folder; the summary must show 34 tests).
4. Play from source: `godot --path .`.
5. Build the exe: `godot --headless --path . --export-release "Windows Desktop" build/Mustangimaa.exe`
   (needs the export templates of the same Godot version).

Generated content (commit the results; last generated with Python 3.15.2 and VLC 3.0.20 on Windows 11):
- Number words `num.0`..`num.1000`: `python tools/i18n/numbers_et.py`.
- Voice lines (FR-018, FR-019): `python tools/voice/make_voice.py --generate` (needs internet; Python standard
  library only). It sends each game text from `i18n/texts.csv` (never a profile or horse name) to the TartuNLP
  public Estonian text-to-speech service (`https://api.tartunlp.ai`, `text-to-speech/v2`, speaker `mari`, speed
  0.9), and replaces only files that are still the silent placeholder, as Ogg Vorbis via VLC (WAV without VLC). It
  pauses 0.5 s between requests, retries busy answers, can be stopped and started again, and prints a summary
  (failed, skipped, explanations over 15 s). Then run `godot --headless --path . --import` and the tests, and commit
  `assets/voice/`. For a new text: `python tools/voice/make_voice.py` adds its placeholder, `--generate` speaks it.
  `--check` (run in CI) fails while any file in `assets/voice/` equals `assets/audio/vaikus.ogg`.
  Licence of the voices: CC-BY-NC-SA-4.0, so no commercial use; the game must stay free while it contains them.
  This is the licence of the TartuNLP model (<https://huggingface.co/tartuNLP/fastpitch-est>); TartuNLP does not
  state terms for the generated audio, and the project owner accepted that (decision 389EC9B3). The repository's
  GPL-3.0 `LICENSE` covers the code, not `assets/voice/`. Records: `assets/ASSETS.csv` and `LITSENTSID.txt` (with
  the paper the model card asks to cite).
- Handwriting font after a new character appears in a text: `python tools/fonts/make_cursive_font.py`.
- 3D models and ground pictures (CC0, `assets/models/`, `assets/textures/`): `python tools/art/prepare_models.py
  --copy <folder with the packs>`, `--import`, `python tools/art/prepare_models.py --imports`, `--import` again. Every
  new file needs its row in `assets/ASSETS.csv` and its author in `LITSENTSID.txt`.
- Own textures: `godot --headless --path . -s res://tools/art/make_textures.gd`. Pictures of the far trees (needs a
  screen; again after a change to a tree, its material or the light): `godot --path . res://tools/art/make_far_trees.tscn`.
  After both: `--import`, `prepare_models.py --imports`, `--import`.
- Icons: `python tools/art/make_icons.py`. Sounds and music: `python tools/audio/make_sounds.py` (needs VLC for
  the Ogg Vorbis encoding, see the script header).

## Release
Every merge to `main` runs `.github/workflows/ci.yml`. Its `release` job (Windows runner) starts only after the
`test` job (lock check, lint, unit, acceptance and static tests) and the `scan` job (the factory's security scan)
succeeded for the same commit in the same run. It exports the exe, runs the static checks with `MUSTANGIMAA_EXE`
set (exe at most 800 MB, NFR-007), runs the exe once with `%APPDATA%` pointed at an empty folder and fails if
anything is left there (`tools/release/check-no-appdata.sh`, NFR-006), then makes the SHA-256 checksum, CycloneDX
SBOM (`tools/release/sbom.mjs`), sigstore build provenance (`actions/attest-build-provenance`) and a GitHub
release `v0.1.<run number>` with the exe, checksum, SBOM, `LITSENTSID.txt` and `JUHEND.md`. No manual step.
Only release builds ship: debug builds and runs from source are never published.

Scan findings: the scan job fails on an INCOMPLETE scan, and on any finding whose ID is not listed in
`.github/SCAN-TRIAGE.md`. Fix a finding in the code; list an ID there only after the security review confirmed it
as a false positive.

CI limits: the time limits of `test` (or `scan`) and `release` add up to 24 minutes, because tests and release may take
25 together (NFR-001). If a job runs into its limit, make it faster; do not raise the limit above 25 in total.

**Before merging a change to the 3D world: speed and look on the reference PC** (the owner's PC, Ryzen 5 5500U with
integrated Radeon, plugged in, nothing else running, one command at a time):
1. Speed (NFR-008, about 3.5 minutes): `godot --path . res://src/tools/bench.tscn -- --out=<folder>/bench.json`, then
   `MUSTANGIMAA_BENCH=<folder>/bench.json node --test tests/acceptance/static/graphics.test.mjs`. "madal" must reach 30
   frames per second on both courses and in the jump, and the start screen must come within 15 s; otherwise no release.
2. Look (NFR-015, about 2.5 minutes): `godot --path . res://src/tools/pictures.tscn -- --out=<folder>`, then
   `MUSTANGIMAA_LOOK=<folder> node --test tests/acceptance/static/graphics.test.mjs`. The owner looks at the 13 pictures
   and the video; without a yes there is no release.
3. Trees and grass where the game says they are: `godot --path . --disable-vsync
   -s res://tests/acceptance/game/runner.gd -- "--filter=FR-032 / AC-1"`.

Both commands use a made-up player in a throw-away folder and never touch saves. They are not in the exe.

Before announcing a release, run the manual release checks listed in `.factory/requirements/TRACEABILITY.md`
(MANUAL rows): kill during autosave (FR-021 AC-3), read-only USB stick
(FR-022 AC-2), second PC (FR-023 AC-1), nothing in `%APPDATA%` on a clean PC after a windowed session
(NFR-006; the release job checks a headless run). The engine creates empty `%APPDATA%\Godot\app_userdata\Mustangimaa`
folders at start-up; the game removes them again on a normal exit (`src/game/main.gd`), and the shader cache and
Godot's file logging are off in `project.godot`, so no file is ever written there.

Settings hardening: `project.godot` sets `application/config/disable_project_settings_override=true`, so an
`override.cfg` placed next to the exe (for example on a copied USB stick) is ignored.

## Roll back
Releases are immutable files. To roll back, mark the bad release as a pre-release (or delete it) on the GitHub
Releases page so the previous one is "Latest" again, then revert the faulty merge on `main`; the revert produces a
new release automatically. Players keep their `save` folder; the save format is versioned (`format: 1`) and a
newer game never deletes an older file.

## Dependency updates and urgent security patch (target: < 1 h)
The automatic path (SMB-DEP-4, NFR-001): Renovate opens a pull request, the `pull_request` run of `ci.yml` runs
`test` and `scan` on it, Renovate automerges the PR (patch, minor, digest, pin, security alerts; never majors or
Godot minors) only when both checks passed, and the merge to `main` starts the release job. Renovate never
automerges by direct branch push (`automergeType: "pr"`, checked by `tests/unit/test_renovate_ci.gd`) and
`ignoreTests` is never set.

One-time setup on GitHub (repository owner): protect `main` (Settings, Branches) with "Require status checks to
pass before merging" and the required checks `test` and `scan`, so neither Renovate nor a person can merge past CI.
Check: `gh api repos/{owner}/{repo}/branches/main/protection --jq .required_status_checks.contexts` lists both.

Urgent fix:
1. Renovate opens a PR (Godot or an action), or bump `GODOT_VERSION` in `ci.yml` by hand in a PR. Renovate waits 3
   days for new versions (SMB-DEP-8); for an urgent fix merge the PR by hand and record why.
2. CI goes green on the PR (`test`, `scan`).
3. Merge; the release job publishes the new exe, checksum, SBOM and provenance.
4. Download, verify the checksum, start the exe.

## Rotating secrets
The game has no secrets. CI uses only the job's own `GITHUB_TOKEN` and keyless sigstore signing (`id-token`);
there is nothing to rotate.

## Logs and troubleshooting
- Game log: `mustangimaa.log` (and the previous `mustangimaa.1.log`) next to the exe, or in
  `Documents\Mustangimaa` when the exe folder is read-only. At most 1 MB each, no profile or horse names
  (SEC-004). Godot's own file logging is off.
- A profile that cannot be read is renamed to `<id>.json.rikutud` and is never deleted (FR-024).
- Security-relevant events (unreadable save files, failed saves) are written to the log as plain lines; there is
  no alerting because nothing leaves the PC. Review path: ask the parent for the log file.

## Runtime end-of-life plan (Godot, Windows 10)
- Godot: the engine version is pinned exactly (`GODOT_VERSION` in the workflows) and Renovate proposes every new
  stable release. When the pinned Godot minor line stops receiving fixes, the game moves to a supported Godot
  version within 3 months (NFR-005): bump the version, run the full test suite, fix the scenes, release.
- Windows 10: Microsoft ended mainstream support for Windows 10 22H2 on 14 October 2025. Mustangimaa supports
  Windows 10 22H2 x64 for as long as the pinned Godot version supports it. When a Godot release drops Windows 10,
  the release notes and `JUHEND.md` announce the last Mustangimaa version that runs on Windows 10, at least one
  release ahead. Windows 11 x64 is the main platform.

## Contacts / escalation
Project owner: the repository owner on GitHub (issues on the project repository). There is no on-call service;
the game runs offline on the family PC.
