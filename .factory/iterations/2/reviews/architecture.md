# Architecture review: iteration 2
Reviewer: architecture-reviewer · Date: 2026-12-20 · Verdict: fail · Critical: 0 · High: 1 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- Read REQUIREMENTS.md (NFR-001..014, SEC-001..007, sections 3, 7, 9), SIGNOFF.json (`prototype_sha256` now
  `"none"`, so P-1 / merge condition 4 is met), the iteration-1 approval.md (rework items 1-2, ARCH follow-ups),
  iteration-2 dev-report.md, ADR-001..003 (with `git diff` of ADR-003), RUNBOOK.md, `.github/workflows/ci.yml`,
  `.github/SCAN-TRIAGE.md`, `renovate.json`, `project.godot`, `export_presets.cfg`,
  `tools/release/check-no-appdata.sh`, `tools/ci/install-godot.sh`, `tests/unit/test_project_settings.gd`, and the
  `src/core/core.gd` and `src/game/main.gd` diffs. Also the human decision B962569E (threat model accepted as a risk).
- Baseline: `standards/security-maintainability-baseline.md` sections SEV, DEP, SUP, RUN-6, MNT-3..6.
- Commands:
  - `git status --short`, `git diff --stat`, `git log --oneline --all`, `git remote -v`
  - `git show iteration-1:renovate.json`, `git show iteration-1:.github/workflows/ci.yml`
  - `wc -l src/core/*.gd src/game/*.gd`
  - a grep for preloads of `src/game` from `src/core` (none)
  - a grep for Godot network classes and `OS.execute`/`shell_open` in `src` (none)
  - `grep -n untriaged .github/security-scan/scan.mjs`
- Linux triage ID: I recomputed it with `printf 'semgrep|javascript.lang.security.detect-child-process.detect-child-process|.github/security-scan/scan.mjs|46' | sha256sum`,
  which gives `20b54c78`. That matches `SCAN-TRIAGE.md:10`, and the backslash form gives `133d25ca`.
- Tests: `godot --headless --path . -s res://tests/unit/runner.gd` printed
  `==== Unit tests: 32 tests, 0 failed checks ====`, which reproduces the dev report.
- Dependency budget: `npm ls --omit=dev --all` is not applicable because the project has no `package.json`.
  - Runtime: **1 direct, 0 separately managed transitive**. That is the Godot 4.8 Windows export template, with its
    bundled third-party libraries inside it.
  - CI: 3 SHA-pinned actions (checkout, setup-node, attest-build-provenance), plus the factory's pinned scanners
    (semgrep, gitleaks, trivy).
  - Dev-only: the Python 3.15.2 standard library and VLC 3.0.20.
  - Nothing was added or removed this iteration, which is well inside NFR-002 and SMB-DEP-5.
- Not available:
  - `gh` (`which gh` finds nothing) and any GitHub Actions run. The iteration-2 work is still uncommitted.
  - Godot export templates, so I could not export the exe or run `check-no-appdata.sh` against a real exe.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-10 | high | SMB-DEP-4, NFR-001, SMB-MNT-3 | <ul><li>`renovate.json:9` sets `"automerge": true, "automergeType": "branch"` for patch, minor, digest and pin.</li><li>`ci.yml:8-10` triggers only on `push: { branches: [main] }` and `pull_request`.</li><li>With branch automerge, Renovate pushes a `renovate/*` branch and opens no PR. Neither trigger fires, so no status check ever reports on that branch.</li><li>Renovate automerges only when every status check succeeded (it needs `ignoreTests` to merge with none), and it opens a PR only when the branch status is red.</li><li>The setting was the same in iteration 1 (`git show iteration-1:renovate.json` line 9), and I missed it then.</li><li>`RUNBOOK.md:56` says "Renovate opens a PR", which does not happen with `automergeType: branch`.</li></ul> | <ul><li>The automatic patch path does not work: Godot patch releases and action digest updates sit as untested branches. They are neither merged nor turned into a PR, and nobody is told apart from the Dependency Dashboard.</li><li>NFR-001 ("a release in under 1 h with no manual steps") and SMB-DEP-4 ("patch and minor auto-merge when CI is green") are therefore not met.</li><li>If someone later "fixes" this with `ignoreTests`, updates would reach main and the auto-release without CI.</li></ul> | <ul><li>Simplest fix: in `renovate.json:9` set `"automergeType": "pr"`, or drop the key because `pr` is the default. Renovate PRs then trigger `ci.yml`'s `pull_request` run (`test` and `scan`), and the merge to main triggers the gated `release` job.</li><li>Turn on branch protection for `main` with the required checks `test` and `scan`, so Renovate's platform automerge waits for them.</li><li>Update RUNBOOK "Urgent security patch".</li><li>Alternative: add `push: { branches: [main, "renovate/**"] }`. The `release` job's `if` already limits publishing to main.</li></ul> |
| ARCH-4 | medium | NFR-001, SMB-SUP-1, SMB-MNT-3 | <ul><li>Carried over and still open. `git status --short` shows every iteration-2 change as uncommitted (` M .github/workflows/ci.yml`, `D  .github/workflows/release.yml`, `?? tools/release/check-no-appdata.sh`, `?? .github/SCAN-TRIAGE.md`, …).</li><li>`git log` shows nothing after `94a203a`, and `origin` has only `iteration-1`.</li><li>The dev report's "Known limitations" says the merged workflow, the Linux triage step and `check-no-appdata.sh` have not run on GitHub.</li><li>The worst case by job timeouts is max(30, 30) + 45 = 75 min (`ci.yml:21,53,88`).</li></ul> | <ul><li>The gated release path (`needs: [test, scan]`), the export, the appdata probe, the attestation and `gh release create` have never run once. NFR-001 is still claimed but not shown.</li><li>Branch protection, which the ARCH-10 fix depends on, is not evidenced.</li></ul> | <ul><li>Commit and push `iteration-2` and open the PR. The gate's merge condition 2 is that `gh pr checks` is all green.</li><li>After the first merge, attach the run URL, the job durations (they must sum to under 60 min), the release asset list and the `gh attestation verify` output.</li><li>Lower `release` `timeout-minutes` so that max(test, scan) + release ≤ 60, which makes the NFR-001 bound structural.</li></ul> |
| ARCH-11 | low | SMB-SUP-5 | <ul><li>`ci.yml:72-75`: a COMPLETE scan with findings passes when `scan.mjs --check-triage` succeeds.</li><li>`scan.mjs:436-438`: `untriaged()` only checks that the ID text appears anywhere in `.github/SCAN-TRIAGE.md`.</li><li>There is no `CODEOWNERS` file and no evidence of branch protection (see ARCH-4).</li><li>The mechanism and the IDs are correct: I recomputed the Linux ID `20b54c78`.</li></ul> | <ul><li>A PR that brings in a real finding can add its ID to the triage file in the same PR, and the release gate turns green.</li><li>The factory's own gate scan still catches this, but the GitHub-only path (Renovate, a hand merge) does not.</li><li>The trust level is the same as editing `ci.yml`, so the risk is low.</li></ul> | <ul><li>Add `.github/CODEOWNERS` that covers `.github/SCAN-TRIAGE.md`, `.github/workflows/` and `.github/security-scan/`, with "require review from code owners" in branch protection.</li><li>Or make the triage step fail when an entry's location is outside `.github/security-scan/`. That is a small wrapper in `ci.yml`, not a change to `scan.mjs`.</li></ul> |
| ARCH-12 | low | NFR-006 | <ul><li>`check-no-appdata.sh:14` runs the exe with `--headless`, which uses the dummy renderer, so the shader-cache path that caused ARCH-2 is never exercised by this check. That path is covered only statically, by `test_project_settings.gd:11-13`.</li><li>`main.gd:76-80` removes the engine's empty `%APPDATA%\Godot\app_userdata\Mustangimaa` folders only on a normal `_exit_tree`. The dev report says they stay behind when the process is killed.</li><li>RUNBOOK.md:39-44 keeps a manual windowed check and documents both points.</li></ul> | <ul><li>Residual, documented deviation: empty folders (no files) can stay in `%APPDATA%` after a crash or kill.</li><li>A regression in rendering-time writes would only be caught by the manual check.</li></ul> | <ul><li>Record the empty-folder residue as an accepted deviation in ADR-003 (NFR-006 says "no file", and folders are not files), so it is a decision rather than a footnote.</li><li>Keep the static test as the guard for shader-cache regressions.</li><li>No code change needed.</li></ul> |
| ARCH-13 | low | SMB-MNT-3, SMB-SUP-2 | <ul><li>`ci.yml:97` tags releases `v0.1.${{ github.run_number }}`.</li><li>The exe always carries `config/version="0.1.0"` (`project.godot:8`) and `file_version`/`product_version` `"0.1.0.0"` (`export_presets.cfg:35-36`).</li><li>Only the SBOM gets the real version (`MUSTANGIMAA_VERSION`).</li></ul> | <ul><li>A parent's exe, or the log it writes, cannot be mapped to a release or commit, which weakens rollback and incident triage (RUNBOOK "Roll back", "Logs").</li><li>Every Renovate digest bump adds a new release with identical metadata.</li></ul> | <ul><li>Before export, write `$VERSION` into `project.godot` `config/version` and the preset's `file_version`/`product_version` (one `sed` step).</li><li>Log `ProjectSettings application/config/version` once at start-up. It contains no personal data.</li></ul> |
| ARCH-5 | low | SMB-MNT-6, NFR-005 | <ul><li>Partly fixed: there is now a single `GODOT_VERSION` (`ci.yml:16`) and no duplicate workflow.</li><li>Still missing: a check that `project.godot:10` `config/features` "4.8" equals the major.minor of `GODOT_VERSION`. `grep config/features tests tools` finds nothing.</li></ul> | <ul><li>The risk is lower now that Godot minor updates need review (ARCH-3 fixed).</li><li>A hand bump can still leave the features string stale.</li></ul> | One static test that reads both files and compares major.minor. |
| ARCH-6 | low | SMB-SUP-2, SMB-DEP-3 | Carried over and unchanged. `tools/release/sbom.mjs` lists only `pkg:github/godotengine/godot@<ver>`. | A CVE in a bundled library (FreeType, HarfBuzz, libvorbis, …) cannot be matched against the SBOM by tooling. | Add nested components from Godot's `thirdparty/README.md` at the pinned version, or add an ADR-003 note that triage follows Godot security advisories. |
| ARCH-7 | low | SMB-MNT-5 | <ul><li>Carried over and growing: `wc -l` gives `core.gd` 1237 lines (was 1222) and `ui.gd` 772 lines (+290 this iteration).</li><li>The boundary still holds: `src/core` does not reference `src/game`.</li></ul> | Change hotspot before stage 2 (G-5). | Split navigation and voice state out of `core.gd`, and screens out of `ui.gd` (for example one file per menu), before stage 2 work starts. |
| ARCH-8 | low | SMB-MNT-6 | Carried over and unchanged. `profile_schema.gd` accepts only `format == 1`, and RUNBOOK.md:52-53 rollback does not cover an older exe meeting a newer-format save. | After a future format bump, a rollback would quarantine every profile as `.rikutud`. | Document the rule (older builds skip newer formats and do not rename them), and add one unit test. |

## Rework items assigned to this role (iteration-1 gate)
| Item | Status | Evidence |
|---|---|---|
| #2 ARCH-1 / SEC-F-3: release gated by test and scan | **resolved in code**. Proven on GitHub only once ARCH-4 is closed. | <ul><li>`release.yml` is deleted. `grep -n needs: .github/workflows/*.yml` gives `ci.yml:85: needs: [test, scan]` with `if: push && refs/heads/main` (`ci.yml:86`).</li><li>The `test` job holds the lock check, lint, unit, acceptance and static tests (`ci.yml:29-44`).</li><li>The `scan` step fails on INCOMPLETE (rc 2) and on untriaged findings (`ci.yml:66-76`).</li><li>No other path to `gh release create`.</li><li>Main runs are no longer cancelled half-way (`ci.yml:14`), and the release has its own non-cancelling group (`ci.yml:89`).</li></ul> |
| ARCH-2 (*): nothing in `%APPDATA%` | resolved, with the residue noted in ARCH-12 | <ul><li>`project.godot:99` `shader_cache/enabled=false`</li><li>File logging off (`project.godot:24-25`)</li><li>Release step `check-no-appdata.sh` (`ci.yml:115-116`)</li><li>`main.gd:76-80` cleanup, which removes only empty folders</li></ul> |
| ARCH-3: Godot minor updates do not auto-merge | resolved | `renovate.json:11` is a later rule that overrides rule 9 for `godotengine/godot` minor (`automerge: false`, `needs-review`); patches still auto-merge. This depends on ARCH-10, because no update auto-merges today. |
| ARCH-5: one GODOT_VERSION | partly resolved | See ARCH-5 above. |
| ARCH-9: RUNBOOK test line and tool versions | resolved | RUNBOOK.md:10-11 (lint and unit commands) and :18 (Python 3.15.2, VLC 3.0.20). |
| ARCH-4: CI never ran | open | See ARCH-4 above. |

## Architecture assessment
- **Simplest architecture?** Yes, and simpler than in iteration 1.
  - One workflow with three jobs replaces two workflows that duplicated the Godot install and lock steps.
  - The runtime is still one process, one exe, one engine and local JSON files, with no server, network or database.
  - Nothing more to remove. The `SCAN-TRIAGE.md` mechanism is the least invasive way to live with the factory's
    own false positive without modifying the byte-identical scanner copy, and ADR-003 records it.
- **Patch blast radius:** 1 runtime component (the Godot export template), 0 base images, 1 shipped artefact.
  - CI has 3 SHA-pinned actions, Node 24 LTS (CI only) and 3 pinned scanners.
  - A Godot CVE means one `GODOT_VERSION` line, then one CI run, then one release.
  - The design can reach production in under 1 h, but today the automatic trigger is broken (ARCH-10) and the path
    has never run (ARCH-4).
- **Boundaries and data flow:** `src/game` calls the `src/core` facade one way; core has no reference to game.
  - The new `names_read_aloud()` and `speak_name()` keep the read-aloud policy in core, where it is unit-tested,
    and leave only the signal wiring in UI. That is the right split.
  - No network classes and no `OS.execute` in `src`.
- **Failure modes:**
  - Saves are atomic (tmp/bak), and corrupt files are quarantined.
  - A read-only exe folder falls back to Documents.
  - Engine folders in `%APPDATA%` are removed on a normal exit but stay after a kill (ARCH-12).
  - The CI scan fails closed when it is INCOMPLETE.
- **Statelessness (SMB-RUN-6):** not applicable to an offline desktop game. State is local by requirement
  (NFR-004, SEC-001).
- **One deployable unit (SMB-MNT-4):** yes, one exe with an embedded pck.
- **Upgrade path / EOL (SMB-MNT-6):**
  - RUNBOOK has the Godot 3-month EOL rule and a Windows 10 statement.
  - Godot minor updates now get review (ARCH-3).
  - Open: the save-format rollback rule (ARCH-8) and version identity in the exe (ARCH-13).
- **ADRs:** ADR-001..003 are present and convincing, and ADR-003 is correctly amended for the merged workflow and
  the triage file.
  - The threat model (ADR-004) is deliberately absent under human decision B962569E. That is a recorded risk
    acceptance, not an architecture defect.
- **Traceability:** every architectural change this iteration traces to a requirement or finding ID:
  - NFR-001 and SMB-SUP-5: the release gate.
  - NFR-006: shader cache, cleanup and probe.
  - SEC-F-4: override.cfg.
  - SEC-F-7: export excludes.
  - FR-019 AC-2: read-aloud on focus or hover.

  The one exception is Renovate's `automergeType: branch`, which matches no requirement and contradicts NFR-001
  as wired (ARCH-10).

## Strengths worth keeping
- The release job's `needs: [test, scan]` in one workflow, with no side path to publishing. It is a clean fix of
  ARCH-1.
- The scan fails closed when INCOMPLETE. Its triage file names the computed Linux and Windows IDs, and both are
  verified correct.
- The NFR-006 control is now three things: static settings, a unit test, and a release-time probe that redirects
  `APPDATA`/`LOCALAPPDATA`.
- `disable_project_settings_override=true` removes a whole configuration-injection route from copied folders.
- The dependency budget is unchanged at one runtime dependency, and the core/game boundary is intact. The 32 unit
  tests reproduce green.

## Summary
Iteration 2 closes the architecture item the gate assigned. The release now publishes only from `ci.yml`'s
`release` job after `test` and `scan` pass for the same commit, and the duplicated workflow is gone. The NFR-006
appdata issue is handled with settings, a cleanup and a release-time check.

One new high finding blocks a pass: ARCH-10. Renovate is set to branch automerge, but CI runs only on pushes to
main and on pull requests. Renovate branches therefore never get status checks and never auto-merge. That breaks
the automatic patch path that NFR-001 and SMB-DEP-4 require. The fix is one line (`automergeType: "pr"`) plus
branch protection on `test`/`scan`.

ARCH-4 (nothing committed or run on GitHub yet) remains medium, and the rest are low follow-ups. Fix ARCH-10 and the
verdict becomes pass.

REVIEW_DONE: architecture — verdict=fail, critical=0, high=1
