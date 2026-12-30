# Architecture review: iteration 3
Reviewer: architecture-reviewer · Date: 2026-12-20 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- Read `.factory/iterations/2/approval.md`, which assigns the confirmation of item 1 (ARCH-10) to this role. I also
  read my own iteration-2 review, `.factory/iterations/3/dev-report.md`, the three ADRs, `RUNBOOK.md`,
  `renovate.json`, `.github/workflows/ci.yml`, `tools/voice/make_voice.py`, `tests/unit/test_renovate_ci.gd`,
  REQUIREMENTS NFR-001..014, and the baseline sections SEV, DEP, SUP, MNT-3..6 and RUN-6. I did not read any other
  review in `reviews/`.
- `git diff HEAD --stat` (excluding `assets/voice` and `.factory`) shows 11 files changed. I read the full diff of
  `renovate.json`, `src/core/core.gd`, `src/game/main.gd`, `.gitignore`, `.gitattributes`, `assets/ASSETS.csv` and
  `LITSENTSID.txt`.
- `git status --short | wc -l` gives 1271, so nothing in iteration 3 is committed. `git log`: HEAD is `3a3fa47`
  (iteration 2).
- `git ls-remote --heads origin` gives `main 597a3e4…`. `git cat-file -t 597a3e4` gives "Not a valid object name",
  and local `main` is `cebcf2d`.
- `gh` is not installed (`gh: No such file or directory`), so I could not check PRs, runs or branch protection.
- Ran `godot --headless --path . -s res://tests/unit/runner.gd` and got `==== Unit tests: 36 tests, 0 failed checks ====`.
- Ran `python tools/voice/make_voice.py --check` and got `1254 texts, 0 placeholders added, 0 removed, 0 still silent
  placeholders`, rc=0.
- `sha256sum assets/voice/*.ogg`: 0 files equal `vaikus.ogg`, and there are 1254 unique hashes. There are no
  `.wav` or `.mp3` files. `du -sh assets/voice` gives 32M.
- Timestamps: `i18n/texts.csv` changed at 14:04, and every voice file was written between 18:44 and 20:08. So the
  `explain.riding` quoting fix came before the generation.
- Dependency budget: there is no `package.json`. `npm ls --omit=dev --all` prints `(empty)`, which means 0 npm
  dependencies.
  - Runtime: 1 (the Godot 4.8 export template).
  - CI: 3 SHA-pinned actions, plus Node 24, plus Python from the runner image (unpinned, new use this iteration),
    plus the pinned scanners.
  - Development only: Python 3.15, VLC, and the TartuNLP web service (new).
- Static scan `.factory/iterations/3/scans/review/SUMMARY.md`: COMPLETE, 1 finding (`SCAN-133d25ca`, already
  triaged). It lists 1 new inline suppression in `tools/voice/make_voice.py:87`. The security review judges that
  suppression; I only note it.

## Findings
Severity uses the one scale in `standards/security-maintainability-baseline.md` (section SEV): critical, high,
medium or low. Nothing else goes in the Severity cell.

| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-14 | medium | NFR-011, SMB-MNT-3 | <ul><li>`assets/ASSETS.csv:6` and `LITSENTSID.txt` item 5 record the voice as CC-BY-4.0, "LICENCE TO BE CONFIRMED by the project owner … before the first release".</li><li>Decision 7EFABDC3 says the terms could not be read.</li><li>`RUNBOOK.md:28-29` makes confirming the licence a "release check".</li><li>`ci.yml:88-90` publishes automatically on every push to `main`, and `RUNBOOK.md:48` runs release checks only "before announcing", which is after publishing.</li><li>The gate's merge condition 5 (iteration 2) does not include the licence.</li><li>Status: needs_validation. The missing fact is TartuNLP's terms for synthesised output. The safe check is that the owner reads them and records a decision.</li></ul> | <ul><li>The first merge to `main` publishes 1254 assets whose licence nobody has confirmed. NFR-011 allows licences other than CC0, CC BY, OFL and MIT only by the user's decision.</li><li>Unpublishing is possible, but the exe would already be public.</li></ul> | <ul><li>Add "TartuNLP licence confirmed" to the gate's merge condition 5, which applies before the first merge, and record it as a human decision.</li><li>Then remove the "to be confirmed" text from `ASSETS.csv` and `LITSENTSID.txt` and correct the licence ID if needed.</li><li>If the terms do not fit NFR-011, the human decides (card).</li></ul> |
| ARCH-15 | medium | SMB-MNT-4 (decision traceability), SMB-SUP-1 | <ul><li>`ADR-002-assets-made-in-project.md` still says:<ul><li>"Voice: … creates a silent Ogg placeholder"</li><li>"TartuNLP speech: blocked here"</li><li>"Known gap: voice lines are silent"</li><li>"New dependencies: none … Python 3 and VLC"</li></ul></li><li>The real voice now comes from an external web service (`make_voice.py:39`, `HOST = "api.tartunlp.ai"`).</li><li>That choice exists only in decisions.jsonl (228A8358, B162D013, 7EFABDC3). No ADR amendment records it.</li></ul> | <ul><li>The ADR set states the opposite of the shipped design.</li><li>The new development-time dependency (a third-party service with no SLA, unpinned model and speaker versions, and output that cannot be reproduced on regeneration) has no exit plan or alternatives on record.</li><li>The build stays reproducible only because the outputs are committed.</li></ul> | <ul><li>Amend ADR-002 (Status: amended, iteration 3), covering:<ul><li>Voice from TartuNLP Neurokõne, speaker and speed, and that only game texts are sent.</li><li>The committed WAV/Ogg files are the source of truth, and regeneration is not byte-reproducible.</li><li>The fallback if the service disappears: keep the committed files, or use recordings.</li><li>The pending licence.</li><li>The CI `--check` guard.</li></ul></li><li>Remove the "known gap" line.</li></ul> |
| ARCH-16 | medium | NFR-003 (read-aloud covers all texts), FR-019, SMB-MNT-2 | <ul><li>`make_voice.py --generate` replaces only files that are missing or equal to the placeholder (dev report; `main()` at `make_voice.py:198-223`).</li><li>`--check` tests only for placeholder bytes.</li><li>Nothing links a voice file to the text it speaks. A changed text in `i18n/texts.csv` keeps its old audio, and CI stays green.</li><li>RUNBOOK.md:26 covers only a *new* text ("adds its placeholder"), not a changed one.</li><li>This iteration's `explain.riding` fix shows that text changes happen. It was safe only because of timing (the CSV changed at 14:04 and the voice was written from 18:44).</li></ul> | <ul><li>After any text edit merges and is auto-released, the game reads out the old wording, which can contradict the screen. The primary users cannot read, so they cannot notice.</li><li>The CI guard added for FR-019 does not protect this regression path.</li></ul> | <ul><li>Have `--generate` write `assets/voice/manifest.csv` (key, sha256 of the spoken text, speaker, speed).</li><li>Make `--check` fail when a key's text hash differs from the manifest, and make `--generate` regenerate those keys.</li><li>Document in the RUNBOOK that "changed text" means regenerating.</li></ul> |
| ARCH-4 | medium | NFR-001, SMB-SUP-1, SMB-MNT-3 | <ul><li>Carried over and still open: `git status --short \| wc -l` gives 1271, and `git log -1` is `3a3fa47`.</li><li>The CI workflow, the new `No silent voice placeholder` step (`ci.yml:47-48`), the Renovate PR path and the release job have never run on GitHub.</li><li>New this time: remote `main` is `597a3e4`, which is not in the local repo, while local `main` is `cebcf2d`. The PR base may contain a commit that is not related to the iteration branches.</li><li>The worst case by job timeouts is still 30 + 45 = 75 min, which is more than NFR-001's 1 h (`ci.yml:21,57,92`).</li></ul> | <ul><li>NFR-001 and the ARCH-10 fix are only shown in config, not in a real run.</li><li>If `597a3e4` is not an ancestor of the iteration branches, the PR shows a conflict or "unrelated histories", and merge condition 1 cannot be met as is.</li></ul> | <ul><li>The orchestrator runs `git fetch origin` and then `git merge-base --is-ancestor origin/main iteration-3` before opening the PR, and rebases or merges if needed.</li><li>Commit, push and open the PR; merge condition 1 asks for `gh pr checks` all green.</li><li>Lower `release` `timeout-minutes` to 30 so that max(test, scan) + release is at most 60.</li><li>Record the real job durations after the first release.</li></ul> |
| ARCH-17 | low | SMB-SUP-4, SMB-MNT-6 | <ul><li>`ci.yml:47-48` runs `python …` on `windows-2025` with no `actions/setup-python`.</li><li>Python is the image's unpinned default.</li><li>ADR-003 lists no Python in CI.</li><li>RUNBOOK.md:18 pins the local Python to 3.15.2.</li></ul> | <ul><li>This adds a second CI runtime whose version changes with the runner image.</li><li>The risk is small because the script uses only the standard library and `--check` reads files only.</li></ul> | <ul><li>Note Python as a CI tool in ADR-003 (standard library only, image-provided, `--check` is read-only).</li><li>Alternatively, move the placeholder check into the existing Node static tests or the Godot unit runner, which removes the extra runtime from CI. I recommend this; it is about 15 lines.</li></ul> |
| ARCH-18 | low | SMB-MNT-5 (no clever code), simplest architecture | <ul><li>`main.gd` `VOICE_EXTS := ["ogg", "wav", "mp3"]` and `_voice_stream()` probe three formats.</li><li>The generator writes only `.ogg`, or `.wav` without VLC, and all 1254 shipped files are `.ogg`.</li><li>`.mp3` has no producer.</li><li>`_voice_length` loads the stream separately from `_play_voice` (both go through `load()`, which is cached, so the cost is small).</li></ul> | <ul><li>A speculative code path and format in the runtime.</li><li>WAV files would be about 10 times larger, pushing towards NFR-007, if someone generated without VLC.</li></ul> | <ul><li>Support only `.ogg`: drop `.mp3`, and make `--generate` fail without VLC instead of writing WAV.</li><li>Or keep `.wav` as a dev-only fallback that `--check` rejects.</li></ul> |
| ARCH-19 | low | SMB-SUP-1 (repo hygiene) | <ul><li>`du -sh assets/voice` gives 32M across 1254 binary files.</li><li>Git LFS is not used.</li><li>Each full regeneration (another speaker or speed, or a TTS model change) adds about 32 MB to history permanently.</li></ul> | Clone and CI checkout times grow with every regeneration. This is not urgent at this size. | Record in the ADR-002 amendment that full regenerations are rare and need a decision. Consider Git LFS if the history goes past about 200 MB. |
| ARCH-5, 6, 7, 8, 11, 12, 13 | low | as in iteration 2 | <ul><li>Unchanged: there is no test that matches `config/features` with `GODOT_VERSION` (`grep config/features tests tools` finds nothing).</li><li>The SBOM still lists only Godot (`sbom.mjs:56`).</li><li>Line counts: `core.gd` 1243 (was 1237), `ui.gd` 772.</li><li>No save-format rollback rule.</li><li>No `.github/CODEOWNERS` (`ls .github`).</li><li>ADR-003 does not mention the empty `%APPDATA%` folders.</li><li>The exe version is still `0.1.0` (`project.godot:8`, `export_presets.cfg:35-36`).</li></ul> | As in iteration 2. | As in iteration 2. These are tracked follow-ups. |

## Rework items assigned to this role (iteration-2 gate)
| Item | Status | Evidence |
|---|---|---|
| #1 ARCH-10: Renovate updates get CI before automerge | **resolved (confirmed in config and test)** | <ul><li>`renovate.json:10` has `"automergeType": "pr"`. No other `automergeType` exists, and the top level has none.</li><li>`grep ignoreTests` finds nothing.</li><li>`ci.yml:10` has the `pull_request:` trigger, so every Renovate PR runs `test` and `scan`.</li><li>`ci.yml:90` still limits `release` to a push to `main`.</li><li>`tests/unit/test_renovate_ci.gd:40-57` walks every `automergeType` in the config, including `packageRules`. It requires a `renovate/` push trigger for `branch`, or `pull_request` otherwise, forbids `ignoreTests`, and pins the release `if:`. I ran it and it is green; the dev report shows it was red against `"branch"`.</li><li>RUNBOOK.md:64-73 describes the real path (PR, then CI, then automerge, then release) and the one-time branch protection with `test` and `scan`, with a `gh api` check.</li><li>Remaining: branch protection and a real Renovate PR run are not shown yet. These are merge conditions 1 and 3 (ARCH-4); `gh` is not installed here.</li><li>With `automergeType: pr`, Renovate merges only after checks pass even without protection. Protection additionally stops people from merging before CI.</li></ul> |
| Merge condition 2 (no silent voice ships) | met in the working tree | <ul><li>0 of 1254 files equal `vaikus.ogg`.</li><li>`--check` rc=0.</li><li>The CI step exists at `ci.yml:47-48`, inside `test`, which `release` needs (`ci.yml:89`).</li></ul> |

## Architecture assessment
- **Simplest architecture?** Yes, and it is unchanged:
  - One portable exe and one runtime dependency (the Godot template).
  - There is no server, database or container.
  - The core/game boundary holds. The new `voice_length` callable is injected into the headless core
    (`core.gd:68`), so `src/core` still does not depend on `src/game`, and headless tests keep the estimate.
  - What could be removed:
    - the `.mp3`/`.wav` runtime branches (ARCH-18)
    - the Python runtime in CI (ARCH-17)
- **Patch blast radius:**
  - A Godot CVE means 1 component (`GODOT_VERSION`, `ci.yml:16`) and 2 runner images (`windows-2025`,
    `ubuntu-24.04`).
  - There is no base image.
  - The 3 actions are pinned by SHA.
  - The path is Renovate PR, then `test`+`scan`, then automerge, then `release`. It needs no manual step after the
    3-day release age, and it is now correctly wired (ARCH-10 resolved).
  - The worst case by timeouts is still 75 min against the 60-min target, and the path has never run (ARCH-4).
- **Dependency budget:** 0 npm packages, 1 runtime component, and a 15-component ceiling (NFR-002). This iteration
  added no runtime dependency. It added one development-time external service (TartuNLP), which the ADRs do not
  record (ARCH-15).
- **Data flow and privacy:**
  - The voice generator sends only `i18n/texts.csv` content. `{horse}` is replaced with a generic word, and other
    placeholders are skipped (`make_voice.py:71-76`).
  - It talks to a fixed HTTPS host.
  - The game itself still makes no network calls (NFR-004).
- **Failure modes:**
  - A missing voice file gives silence plus the text estimate (`main.gd` `_voice_stream` returns null).
  - A longer recording is never cut off (`core.gd:234-238`).
  - A stale recording after a text change is not detected (ARCH-16).
- **Statelessness (RUN-6):** not applicable in the server sense. All state is in the save folder next to the exe.
  This is unchanged.
- **Upgrade path and EOL:** the RUNBOOK plans for Godot and Windows 10 are unchanged and adequate (MNT-6). The
  save-format rollback rule is still missing (ARCH-8).
- **Traceability:**
  - Every change traces to a gate item and a decision ID (F0929E1C, B162D013, 71547941, 7EFABDC3).
  - ADR-002 has not been updated (ARCH-15).

## Strengths worth keeping
- The ARCH-10 fix is minimal: one value changed. It is protected by a static test that checks the *relationship*
  between `renovate.json` and `ci.yml`, not just a string, so a future switch back to `branch` without a matching
  trigger turns red.
- The silent-voice guard is in the `test` job that `release` needs, so a silent game cannot be published.
- The voice length is injected as a `Callable` instead of the core reading audio files, which keeps NFR-013's
  headless core clean.
- The voice generator design:
  - resumable, with atomic `.part` writes
  - only game texts are sent
  - fixed host and verified TLS
  - standard library only

## Summary
I confirm that ARCH-10, the only architecture blocker from iteration 2, is resolved:
- Renovate automerges through PRs.
- The `pull_request` trigger runs `test` and `scan` on them.
- `ignoreTests` is absent.
- A unit test guards the relationship between the Renovate config and the CI triggers.

The real voice lines meet merge condition 2. The architecture is still the simplest fit: one exe, one runtime
dependency and no server.

No critical or high findings, so the verdict is pass. Three medium follow-ups need attention:
- **ARCH-14:** the unconfirmed TartuNLP licence must be settled before the first auto-publishing merge. I recommend
  adding it to merge condition 5.
- **ARCH-15:** ADR-002 is stale about the voice source.
- **ARCH-16:** nothing detects stale voice files after a text edit.

ARCH-4 also stays open:
- Nothing is committed or has run on GitHub.
- Remote `main` (`597a3e4`) is a commit the local repo does not have, which may block the PR.
- The worst case by timeouts is 75 min against NFR-001's 1 h.

New lows: ARCH-17 (Python in CI), ARCH-18 (speculative audio formats), ARCH-19 (repo growth from binaries).
