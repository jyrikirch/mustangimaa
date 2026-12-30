# Runbook: mustangimaa

Mustangimaa is a single portable Windows exe (Godot 4, GDScript). There is no server, no database, no network
traffic and no secret in the runtime. The parent-facing guide is `JUHEND.md` (Estonian).

## Build and test locally
Prerequisite: the Godot version pinned in `.github/workflows/*.yml` (`GODOT_VERSION`), console build on `PATH` as
`godot`, Node.js LTS and Python 3 (tools only).
1. `godot --headless --path . --import` (once after a checkout; creates `.godot/` and `i18n/texts.et.translation`, and
   prepares the 3D models with `tools/import/model_import.gd`).
2. Lint: `godot --headless --path . -s res://tools/ci/check_scripts.gd`. Unit tests:
   `godot --headless --path . -s res://tests/unit/runner.gd` (they run on the first frame, so the scene tests
   `test_farm_walk.gd` and `test_input_focus.gd` can build the world and the UI and send real key and gamepad events
   through the viewport) and `node --test tests/unit/*.test.mjs` (release rules).
3. Acceptance tests: `godot --headless --path . -s res://tests/acceptance/game/runner.gd` and
   `node --test tests/acceptance/static/*.test.mjs` (the files, not the folder: Node 24, used in CI, does not accept
   a folder; the summary must show 60 tests).
4. Play from source: `godot --path .`.
5. Build the exe: `godot --headless --path . --export-release "Windows Desktop" build/Mustangimaa.exe`
   (needs the export templates of the same Godot version).
6. Check the exported game: `bash tools/ci/check-export.sh build/Mustangimaa.exe`, or without export templates
   `godot --headless --path . --export-pack "Windows Desktop" build/game.pck` and `bash tools/ci/check-export.sh build/game.pck`.
   It loads every text, voice, sound, font, picture and model from the pack in an empty folder, goes through the screens in the
   three letter styles and fails on a text key, a missing file or any error. Only this check sees a file that is in the project
   folder and not in the exe; steps 2 and 3 cannot.
   Godot puts an imported file (one with an `.import` file beside it) into the exe only in its imported form: read it with `load()`,
   never with `FileAccess`. `include_filter` does not change that. The texts are such a file, so after a change to
   `i18n/texts.csv` do step 1 again.
7. Before an exe is handed to the user, click in it as a person does (FR-037; needs a screen that is not locked, not possible in CI):
   `powershell -ExecutionPolicy Bypass -File tools/release/click-exe.ps1 -Exe build/Mustangimaa.exe -Out <folder>`, once more with
   `-FullScreen`, then `MUSTANGIMAA_EXE=build/Mustangimaa.exe MUSTANGIMAA_CLICKS=<folder> node --test tests/acceptance/static/mouse.test.mjs`.
   With `-FullScreen` leave the game in front until it ends: it stops when another window comes before it, so that no picture shows one.
   It clicks for 130 ms with window messages in a copy of the exe with a made-up player and leaves the mouse and all other games alone.
   Look at the pictures in the folder: the test only sees that they differ. The places of the buttons are written in the script.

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
- Pictures of the menus: the SVG files in `assets/ui/` are the source, edit them by hand. No black outlines; a pale shape gets an
  edge in a darker tone of its own colour (the tests of FR-036 AC-5 check it).
- Sounds and music (FR-020): download the nine recordings below into one folder under these names, then
  `node tools/audio/cut_recordings.mjs <folder> [name ...]` (needs VLC), `--import` and the tests. Page address, author and SHA-256
  of each are in its row of `assets/ASSETS.csv`; the script stops when a file has another hash, because the cut times fit only
  these files. A new recording needs its new hash there and new cut times. Tests measure tones, joins and gaits; whether a sound
  is pleasant only a listener can say.

  | File | Recording | Makes |
  |---|---|---|
  | `bsb-1852.mp3`, `bsb-1854.mp3`, `bsb-0496.mp3` | bigsoundbank.com, numbers 1852, 1854 and 0496 | `hoof_grass`, `hoof_sand`, `hoof_wood` |
  | `bsb-1212.mp3`, `bsb-1543.mp3` | bigsoundbank.com, numbers 1212 and 1543 | `neigh`, `snort` |
  | `bsb-0935.mp3`, `bsb-0986.mp3` | bigsoundbank.com, numbers 0935 and 0986 | `amb_birds`, `amb_stall` |
  | `muusika-happiness.mp3` | archive.org, "Happiness" (Nancy Hollo) | `music_farm` |
  | `muusika-valss.mp3` | archive.org, "St Louis Waltz" (Lucas Gonze) | `music_ride` |
- Print font: `assets/fonts/Nunito.ttf` is the unchanged download; its address and SHA-256 are in `assets/ASSETS.csv`, and
  `tests/unit/source_hashes.test.mjs` compares them. After an update of the font change the hash in the same pull request.

## Release
Every merge to `main` runs `.github/workflows/ci.yml`. Its `release` job (Windows runner) starts only after three jobs
succeeded for the same commit in the same run: `test` (lock check, lint, unit, acceptance and static tests, check of the
exported pack), `scan` (the factory's security scan) and `plan`, which must answer `release` (next section). It exports the exe,
runs the static checks with `MUSTANGIMAA_EXE` set (exe at most 800 MB, NFR-007), checks the real exe
(`tools/ci/check-export.sh`), runs the exe once with `%APPDATA%` pointed at an empty
folder and fails if anything is left there (`tools/release/check-no-appdata.sh`, NFR-006), then makes the SHA-256
checksum, CycloneDX SBOM (`tools/release/sbom.mjs`), sigstore build provenance (`actions/attest-build-provenance`) and a
GitHub release `v0.1.<run number>` with the exe, checksum, SBOM, `LITSENTSID.txt`, `JUHEND.md` and `release.json`
(version, Godot version and `game_hash`; the next run compares itself with it, so never delete it from a release).
Only release builds ship: debug builds and runs from source are never published.

### What may be released
`node tools/release/plan.mjs --root . [--last-release <release.json of the latest release>] [--withdrawn <list of the
release.json contents of all pre-releases>]` decides from local files; the `plan` job runs it on `main` and writes the answer
and its reason to the summary page of the run.

| Answer | When | What happens |
|---|---|---|
| `release`, `approved` | the newest record in `release/approvals.json` is the user's yes to exactly this game and Godot version | the release goes out |
| `release`, `engine_patch` | only the last part of the Godot version is higher than in the last release (4.8 -> 4.8.1), and the game is the one the user said yes to | the release goes out by itself, and CI opens the follow-up issue |
| `none` | the game and Godot are those of the last release; only tools, tests, workflows or documents changed | nothing; the change goes along with the next release |
| `hold` | everything else, also a no, an incomplete yes, the very first release without its own yes, a game that was withdrawn (marked as pre-release) until a newer yes, and a small Godot update after a version that was withdrawn with any game, until a yes to that version or a higher one | nothing until the user has said yes |

`game_hash` covers every file the game is made of (code, assets, texts, project, import and export settings), but not
`src/tools/` (benchmark and picture commands). Whatever it leaves out is left out of the exe too (`exclude_filter` in
`export_presets.cfg`; a static test compares the two). When `plan` fails, GitHub could not be asked, or the latest release or a
pre-release has no `release.json`: fix that and run the job again.

### The user's yes or no
1. On the version to be released, measure speed and make the pictures and the video (below). The user looks at them and
   answers. The answer is recorded as a decision first (`record-decision.sh`, actor `human`).
2. Add one record at the end of `records` in `release/approvals.json`, in a pull request. **Only a real answer of the user may
   be written there, never one given for them.** The newest record counts.
   ```json
   {"decision": "yes", "by": "human", "decision_id": "<ID of the decision>", "date": "2027-01-02T10:00:00Z",
    "godot": "4.8-stable", "game_hash": "<game_hash from plan.mjs>",
    "pictures": {"pilt-01.png": "<sha256>", "pilt-02.png": "<sha256>", "video.avi": "<sha256>"},
    "bench": {"pony_course": 0, "jump": 0, "meadow_course": 0, "start_screen_seconds": 0}}
   ```
   `pictures` needs all 16 pictures and the video (`sha256sum *.png video.avi`), `bench` the average frames per second on
   "madal" and the time to the start screen from `bench.json`. For a no, `"decision": "no"` with the same first six fields is
   enough. A yes to a game and Godot version that was withdrawn before also needs all its withdrawn versions, for example
   `"despite_withdrawn": ["0.1.8"]`; without them nothing is released. A yes to a higher Godot version does not need it.
3. Ask `plan.mjs` again; it must say `release` or give the reason why not. Any later change to the game needs a new yes.

### After a small engine update (within 7 days)
CI has opened an issue with the release, both Godot versions and the deadline. Do steps 1 and 2 above with the newest
version. Yes: record it and close the issue. No, or under 30 frames per second on "madal", or over 15 s to the start screen:
first record and merge the no, then roll back ("Roll back"); after a no nothing is released until a new yes. When the deadline
passes without an answer, the issue stays open and the release stays: silence is not a yes. Later small updates still go
out, and the check is then made with the newest one. If the issue is missing (the last step of the `release` job failed),
make its text with `node tools/release/followup.mjs` and open it by hand.

Scan findings: the scan job fails on an INCOMPLETE scan, and on any finding whose ID is not listed in
`.github/SCAN-TRIAGE.md`. Fix a finding in the code; list an ID there only after the security review confirmed it
as a false positive.

CI limits: the time limits of `test` (or `scan`) and `release` add up to 24 minutes, because tests and release may take
25 together (NFR-001); `plan` runs beside `test`. If a job runs into its limit, make it faster; do not raise the limit
above 25 in total.

### Speed and look on the reference PC
Before every yes (the owner's PC, Ryzen 5 5500U with integrated Radeon, plugged in, screen not locked, nothing else running,
one command at a time):
1. Speed (NFR-008, about 3.5 minutes): `godot --path . res://src/tools/bench.tscn -- --out=<folder>/bench.json`, then
   `MUSTANGIMAA_BENCH=<folder>/bench.json node --test tests/acceptance/static/graphics.test.mjs`. "madal" must reach 30
   frames per second on both courses and in the jump, and the start screen must come within 15 s; otherwise no release.
2. Look (NFR-015, about 2.5 minutes): `godot --path . res://src/tools/pictures.tscn -- --out=<folder>` (`--only=16` makes
   one picture; exit code 1 means that a picture or the video could not be made, and the log says which), then
   `MUSTANGIMAA_LOOK=<folder> node --test tests/acceptance/static/graphics.test.mjs`. The owner looks at the 16 pictures
   and the video and, when a file in `assets/audio/` has changed since the last yes, listens in the game to the sounds and music
   of stable, farm, arena and meadow; without a yes there is no release.
3. Trees and grass where the game says they are: `godot --path . --disable-vsync
   -s res://tests/acceptance/game/runner.gd -- "--filter=FR-032 / AC-1"`.
4. After a change to the graphics choices or the engine, the same command with `"--filter=FR-039 / AC-3 and"` (is the 3D picture really
   drawn at 50 to 150 %) and with `"--filter=FR-039 / AC-5: choosing"` (the real window; it changes while the test runs).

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
Releases are immutable files. To take a release back, whatever the reason:
1. Ask the user, record the no as a decision and in `release/approvals.json` ("The user's yes or no"), and merge it **before**
   the next step. From then on nothing goes out by itself.
2. On the GitHub Releases page mark the bad release as a pre-release (`gh release edit v0.1.<n> --prerelease`), so the
   previous one is "Latest" again. Check it: `gh release view --json tagName`. Never delete the release or its
   `release.json`: a pre-release is how the rules know that this game was withdrawn.
3. Revert the faulty merge on `main`, or fix it. A revert that gives exactly the game and Godot version of the release that
   is now "Latest" makes no new release, because players have that one already (`plan` says `none`). Anything else waits for
   the user's yes like every other change.

In an emergency step 2 may come first: `plan` then holds the withdrawn game back by itself, also its next small Godot updates.
Still record the no right after. To release the same game and Godot version again, the new yes names every withdrawn version of
it in `despite_withdrawn`.

Players keep their `save` folder; the save format is versioned (`format: 1`) and a newer game never deletes an older file.

## Dependency updates and urgent security patch (target: < 1 h)
The automatic path (SMB-DEP-4, NFR-001): Renovate opens a pull request, the `pull_request` run of `ci.yml` runs
`test` and `scan` on it, Renovate automerges the PR (patch, minor, digest, pin, security alerts; never majors or
Godot minors) only when both checks passed, and the merge to `main` starts CI again. A small Godot update of an approved
game is then released by itself; an update of a tool or action makes no release ("What may be released"). Renovate never
automerges by direct branch push (`automergeType: "pr"`, checked by `tests/unit/test_renovate_ci.gd`) and
`ignoreTests` is never set.

One-time setup on GitHub (repository owner): protect `main` (Settings, Branches) with "Require status checks to
pass before merging" and the required checks `test` and `scan`, so neither Renovate nor a person can merge past CI.
Check: `gh api repos/{owner}/{repo}/branches/main/protection --jq .required_status_checks.contexts` lists both.

Urgent fix:
1. Renovate opens a PR (Godot or an action), or bump `GODOT_VERSION` in `ci.yml` by hand in a PR. Renovate waits 3
   days for new versions (SMB-DEP-8); for an urgent fix merge the PR by hand and record why.
2. CI goes green on the PR (`test`, `scan`).
3. Merge. A small Godot update goes out by itself. A fix in the game's own code needs the user's yes first, so make the
   pictures and the measurement on the branch and put the record into the same pull request.
4. Download, verify the checksum, start the exe.

## Rotating secrets
The game has no secrets. CI uses only the job's own `GITHUB_TOKEN` and keyless sigstore signing (`id-token`);
there is nothing to rotate.

## Logs and troubleshooting
- "Mustangimaa fail on vigane: mängu tekstid puuduvad": the exe is broken or incomplete, and the game ends with exit code 1.
  Download it again and compare the checksum; if it is the released file, take the release back ("Roll back").
- Game log: `mustangimaa.log` (and the previous `mustangimaa.1.log`) next to the exe, or in
  `Documents\Mustangimaa` when the exe folder is read-only. At most 1 MB each, no profile or horse names
  (SEC-004). Godot's own file logging is off.
- A profile that cannot be read is renamed to `<id>.json.rikutud` and is never deleted (FR-024).
- Security-relevant events (unreadable save files, failed saves) are written to the log as plain lines; there is
  no alerting because nothing leaves the PC. Review path: ask the parent for the log file.

## Runtime end-of-life plan (Godot, Windows 10)
- Godot: the engine version is pinned exactly (`GODOT_VERSION` in the workflows) and Renovate proposes every new
  stable release. When the pinned Godot minor line stops receiving fixes, the game moves to a supported Godot
  version within 3 months (NFR-005): bump the version, run the full test suite, fix the scenes, get the user's yes, release.
- Windows 10: Microsoft ended mainstream support for Windows 10 22H2 on 14 October 2025. Mustangimaa supports
  Windows 10 22H2 x64 for as long as the pinned Godot version supports it. When a Godot release drops Windows 10,
  the release notes and `JUHEND.md` announce the last Mustangimaa version that runs on Windows 10, at least one
  release ahead. Windows 11 x64 is the main platform.

## Contacts / escalation
Project owner: the repository owner on GitHub (issues on the project repository). There is no on-call service;
the game runs offline on the family PC.
