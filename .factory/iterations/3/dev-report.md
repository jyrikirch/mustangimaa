# Dev report: iteration 3 (final, after the human's voice run)

## Summary of changes
- **Renovate and CI (ARCH-10).** `renovate.json` now automerges with `automergeType: "pr"`. Every update is a pull
  request, so the `pull_request` run of `test` and `scan` in `ci.yml` gates every automerge. `ignoreTests` is not used.
  The new static unit test `tests/unit/test_renovate_ci.gd` fails if a branch automerge has no CI trigger for
  `renovate/**`, if `ignoreTests` appears, or if the release job is no longer limited to a push to `main`. It was red
  against the old `"branch"` value and is green now.
- **Voice generator (UX-12; human decision 228A8358).** `tools/voice/make_voice.py --generate` uses the Python
  standard library only.
  - It reads `i18n/texts.csv` and sends each game text to `POST https://api.tartunlp.ai/text-to-speech/v2` as
    `{"text","speaker","speed"}`. The defaults are speaker `mari` and speed `0.9`, a little slower for children. Both
    can be changed with `--speaker` and `--speed`.
  - It sends only game texts. Profile and horse names are never in `texts.csv`. The one placeholder (`{horse}` in
    `reminder.rest`) is replaced with the generic "Sinu hobune" before sending, and any other `{…}` text is skipped.
  - It uses HTTPS to a fixed host, verified with `ssl.create_default_context()`. It checks that each response is a
    RIFF/WAVE file.
  - It is polite: a 0.5 s pause between requests (`--delay`). It retries 408/429/5xx and network errors up to 4 times
    with exponential backoff and honours `Retry-After`. It stops after 3 client errors in a row (for example a wrong
    speaker name).
  - It is resumable. It replaces only files that are missing or byte-identical to `assets/audio/vaikus.ogg`, and each
    write goes to a `.part` file first and is then renamed atomically. Leftover `.part` files are cleaned up and
    git-ignored. `--limit N` allows a trial run.
  - Output: Ogg Vorbis through VLC (the same encoder path as `tools/audio/make_sounds.py`). Without VLC it writes
    `<key>.wav` and removes the placeholder `.ogg` and its `.import` file.
  - At the end it prints a summary: lines made, failed, skipped, still silent, and explanations over 15 s
    (FR-018 AC-3). The exit code is 1 while anything is left.
  - `--check` exits 1 while any file in `assets/voice/` equals the silent placeholder. `--report` and the default
    placeholder mode are kept.
- **CI check (item 2).** The `test` job in `ci.yml` has a new last step, `No silent voice placeholder`, which runs
  `python tools/voice/make_voice.py --check`. `release` needs `test`, so a silent game cannot be published.
- **Real voice lines are never cut off.** Real voice lines last longer than the core's estimate of 0.065 s per
  character, so the core would have ended the line early and `main.gd` would have stopped the audio.
  - `src/core/core.gd` takes an optional `voice_length` callable. It holds the voice channel for the estimate or the
    file length + 0.2 s, whichever is longer.
  - `src/game/main.gd` passes that callable and loads voice as `.ogg`, `.wav` or `.mp3`.
  - The headless tests do not pass the callable, so they keep the estimate. The new unit test
    `tests/unit/test_voice_length.gd` was red, then green.
- **Content fix.** `i18n/texts.csv` had `explain.riding` unquoted with a comma, so the game cut it off after "tõkke
  ees". It is quoted now, and the tool warns about rows that do not have exactly 2 columns.
- **Provenance.**
  - The `voice/` row in `assets/ASSETS.csv` and item 5 in `LITSENTSID.txt` now name TartuNLP / Tartu Ülikool
    (Neurokõne), the API, the speaker and speed, the tool, and the attribution "Kõnesüntees: TartuNLP Neurokõne".
  - The licence is recorded as CC-BY-4.0 and is explicitly marked **to be confirmed by the project owner before the
    first release**. I could not read TartuNLP's terms offline.
- **RUNBOOK.**
  - The voice workflow is documented, and confirming the licence is a release check.
  - "Dependency updates and urgent security patch" now describes the real path: Renovate PR, then CI (`test`, `scan`),
    then automerge, then release.
  - It asks for branch protection on `main` with required checks `test` and `scan`, and gives the `gh api` check.
- `.gitattributes` treats `*.wav` as binary. `.gitignore` excludes `__pycache__/` and `.part` files.

## Rework items addressed (iteration > 1)
| Rework # | Finding ID | What changed | Evidence |
|---|---|---|---|
| 1 | ARCH-10 | `renovate.json:10` changed from `automergeType: "branch"` to `"pr"`, with a description explaining why. `ignoreTests` appears nowhere. `ci.yml` is unchanged, so `release` stays on push to `main` only. New static unit test `tests/unit/test_renovate_ci.gd`. The RUNBOOK section is rewritten (Renovate PR, then CI, then automerge, then release) and asks for branch protection on `main` with `test` and `scan`. | Red run: `FAIL test_renovate_ci.test_renovate_updates_get_ci_before_automerge: automergeType branch needs a ci.yml push trigger for renovate/** branches`. Green run: `==== Unit tests: 36 tests, 0 failed checks ====`. The branch protection itself is merge condition 3 (orchestrator, `gh api`). |
| 2 | UX-12 | **Done.** The human ran `python tools/voice/make_voice.py --generate` on their PC, and it reported `Summary: 1254 voice lines made, 0 failed, 0 skipped, 0 still silent placeholders`. The generator is `tools/voice/make_voice.py --generate` and the CI step is `No silent voice placeholder` in the `test` job. Provenance is in `assets/ASSETS.csv` and `LITSENTSID.txt`. The core and `main.gd` changes keep real lines from being cut off. Tested offline against a local fake TTS server in the scratchpad (not committed), with and without VLC: 503 then retry, 400 reported as failed, `{horse}` sent as "Sinu hobune", an explanation over 15 s flagged, and a second run that skips finished lines. | Before the run, `--check` printed `FAIL: 1254 files … equal the silent placeholder` (rc=1). After the run and `godot --headless --path . --import`, `--check` printed `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders` (rc=0). `sha256sum assets/voice/*` found 0 files equal to `vaikus.ogg`, and all 1254 `.ogg` hashes are distinct. Lengths are shown under Test results. |
| 3 | GATE-UX-2 | Assigned to the ux-reviewer, not the developer. | n/a |

## Test results (paste summary lines)
- Lock: `sha256sum -c tests/acceptance/.lock`: 17 OK.
- Lint/typecheck: `godot --headless --path . -s res://tools/ci/check_scripts.gd` printed `checked 25 scripts, 0 with errors`.
- Unit: `godot --headless --path . -s res://tests/unit/runner.gd` printed `==== Unit tests: 36 tests, 0 failed checks ====`.
- Acceptance (game): `bash tools/ci/run-godot-acceptance.sh …` printed `114 test cases, 0 failed`
  (`==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`).
- Acceptance (static): `node --test tests/acceptance/static/` printed `tests 27 · pass 26 · fail 0 · skipped 1`. The
  skipped test is NFR-007 (exe size), which runs in the release job only.
- npm audit: `npm error code ENOLOCK`. The project has no npm manifest or dependencies, so the audit does not apply.
- Voice check, final run after the human's generation and the import: `python tools/voice/make_voice.py --check`
  printed `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders` (rc=0).
  - `assets/voice/` holds 1254 `.ogg` files and their 1254 `.import` files. There are no `.wav` files, because VLC
    was used, and no `.part` leftovers.
  - 0 files have the sha256 of `assets/audio/vaikus.ogg`, and every hash is unique.
  - The folder is 32 MB. The smallest file is `common.no.ogg` at 9800 B (the placeholder is 3574 B).
- Voice lengths, measured with `AudioStreamOggVorbis.load_from_file` over all 1254 files:
  - All files: minimum 1.32 s (`common.no`), maximum 11.28 s (`settings.rikutud`), 3177 s in total. No file is
    shorter than 0.2 s or longer than 15 s.
  - Explanations: `explain.care` 8.52 s, `explain.gate` 8.28 s, `explain.helmet` 5.87 s, `explain.riding` 6.87 s,
    all within the 15 s limit (FR-018 AC-3). The locked test `t_fr018_ac3` measured the real files and passed.
- The lock, lint, unit, acceptance and static lines above are from the final run after the import, and were the same
  before it.
- Security scan: `node .github/security-scan/scan.mjs . --out <scratchpad>` printed
  `SCAN COMPLETE: findings=1 blocking=1`. The one finding is the known, triaged `SCAN-133d25ca` (scan.mjs:46).
  - The first draft triggered semgrep `dynamic-urllib-use-detected`, so I moved to `http.client`.
  - That triggered `httpsconnection-detected`, an audit rule about old Python versions that did not verify
    certificates. I fixed it with an explicit `ssl.create_default_context()` and one inline
    `nosemgrep: python.lang.security.audit.httpsconnection-detected.httpsconnection-detected -- …` at
    `tools/voice/make_voice.py`, in the `post()` function. **The reviewer should judge this suppression.**
- JUnit results written to `results/acceptance-api.xml` (node:test junit reporter) and `results/acceptance-ui.xml`
  (from the Godot runner log via `tools/ci/godot-log-to-junit.mjs`; a Godot project has no Playwright): yes. They
  contain no secrets.

## Dependencies added or removed (link to ADRs)
None. The script uses only the Python standard library. VLC is an optional local tool that `tools/audio` already uses.
TartuNLP is an external service used once at development time and is never contacted by the game. Decisions recorded:
F0929E1C (Renovate PR automerge), B162D013 (voice generator), 71547941 (voice length in the core), 7EFABDC3 (voice
licence to be confirmed).

## Known limitations
- **The voice has not been listened to.** I checked that the files are distinct, valid Ogg Vorbis files of plausible
  length, but an agent cannot hear whether the Estonian is correct and clear. Listening to a sample stays a human
  release check (merge condition 5, "audio listening"). Its result is not recorded yet.
- **Voice and speed not confirmed.** The human's summary reported counts only. `assets/ASSETS.csv` and
  `LITSENTSID.txt` record the defaults (speaker `mari`, speed 0.9). If the human passed `--speaker` or `--speed`,
  those two lines need to be updated. Otherwise no change is needed.
- **Licence not confirmed.** It is recorded as CC-BY-4.0 with attribution. The project owner still has to check
  TartuNLP's terms for synthesised speech before the first release (RUNBOOK release check).
- **Commit size.** The 1254 changed voice files (32 MB in total) are not committed yet. The orchestrator commits
  them with the iteration.
