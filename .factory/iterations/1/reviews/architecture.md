# Architecture review: iteration 1
Reviewer: architecture-reviewer · Date: 2026-12-20 · Verdict: fail · Critical: 0 · High: 1 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- Read REQUIREMENTS.md (NFR-001..014, SEC-001..007, sections 3, 7, 9), SIGNOFF.json, ADR-001..003, RUNBOOK.md,
  dev-report.md, scan SUMMARY.md/manifest.json, `.github/workflows/ci.yml`, `.github/workflows/release.yml`,
  `renovate.json`, `tools/ci/install-godot.sh`, `tools/release/sbom.mjs`, `project.godot`, `export_presets.cfg`,
  `.gitignore`, and the structure of `src/core/*` and `src/game/*` (imports/preloads, function lists, sizes).
- Baseline: `standards/security-maintainability-baseline.md` sections SEV, DEP, SUP, RUN-6, MNT-4/5/6.
- Commands: `find`, `wc -l`, `grep` for preloads/`user://`/folder logic, `git status --short`, `git log`,
  `git ls-files`, `git remote -v`.
- Dependency budget: `npm ls --omit=dev --all` is not applicable (no `package.json`; `ls package.json` -> not found).
  Runtime dependency count: **1 direct, 0 separately managed transitive** (Godot 4.8 Windows export template; its
  bundled third-party libraries ship inside it). CI: 3 SHA-pinned actions (checkout, setup-node,
  attest-build-provenance) plus the factory's pinned scanners. Dev-only: Python 3 stdlib, VLC (asset encoding).
  This is well inside NFR-002 / SMB-DEP-5.
- Not available: GitHub CLI and Actions history (the implementation is not committed, see ARCH-4), Godot export
  templates (could not export or run the exe), so the CI/release path and %APPDATA% behaviour could not be
  executed by me.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-1 | high | SMB-SUP-5, NFR-001, SEC-007 | `release.yml:73-74` triggers on `push: main` on its own; it has no `needs:` on, or dependency to, the `scan` job (`ci.yml:48-66`) or the lint step (`ci.yml:34-35`). `release.yml:106-117` runs only unit/acceptance/static tests. No branch protection is evidenced (repo not pushed, `gh` unavailable). | Every push to main publishes a signed exe to parents even when the mandatory semgrep/gitleaks/trivy scan is blocking or the GDScript parse check fails; the provenance then attests a build that never passed the required gate. The scan control exists but does not gate the only path to production. | Make one workflow: keep `test` and `scan` jobs, add `release` with `needs: [test, scan]` and `if: github.event_name == 'push' && github.ref == 'refs/heads/main'`; delete the separate `release.yml`. This also removes the duplicated lock check / Godot install / `GODOT_VERSION` (ARCH-5). Additionally enable branch protection requiring `test` and `scan`. |
| ARCH-2 | medium | NFR-006, SMB-MNT-2 | `project.godot` has no `application/config/use_custom_user_dir` and the game never uses `user://` (`grep user:// src` -> no hits), but a Godot export creates its user-data folder (`%APPDATA%\Godot\app_userdata\Mustangimaa`) on start by engine default. RUNBOOK.md:33 and dev-report list "nothing in %APPDATA%" as a MANUAL check that has not been run. Status: needs_validation (missing fact: does the 4.8 export create the folder? Safe check: run the exported exe once with `--headless --quit-after 60` on the Windows runner and list `%APPDATA%\Godot`). | If the engine creates the folder, NFR-006 ("mujale ei teki ühtegi faili") fails on every PC, found only after release by hand. | Add an automated step in the release job after export: snapshot `%APPDATA%`, run the exe headless for a few frames from a temp copy, assert no new `app_userdata/Mustangimaa` (and no other new path). If it appears, set `application/config/use_custom_user_dir` plus override `OS` user dir handling or document an accepted deviation in an ADR. |
| ARCH-3 | medium | SMB-DEP-4, NFR-005, NFR-013 | `renovate.json:145` auto-merges `minor` updates; the Godot custom manager (`renovate.json:148-157`) classes 4.8 -> 4.9 as minor. Godot minor releases are feature releases with documented compatibility breaks; CI covers only headless logic (NFR-013), not scenes, rendering or the 30 fps budget (NFR-008 is manual). The custom manager also does not update `project.godot` `config/features "4.8"`. | An unreviewed engine feature upgrade can merge and auto-publish a release (no manual step, ARCH-1) whose 3D scenes/import are broken, with `project.godot` still declaring 4.8. | Add a packageRule for `depName: godotengine/godot`: automerge only `patch`; `minor` and `major` get `needs-review` and the manual release checks. Extend the custom manager (or a CI assertion) so `config/features` matches `GODOT_VERSION`. Patch updates stay automatic, so the <1 h patch path is kept. |
| ARCH-4 | medium | NFR-001, SMB-SUP-1, SMB-MNT-3 | `git status --short`: `?? src/ ?? tools/ ?? project.godot ?? export_presets.cfg ?? .github/workflows/release.yml ?? .factory/adr/ ...`; `git log` has one commit (`cebcf2d`, requirements and locked tests only). dev-report "Known limitations": export, size check, CI and release workflows not verified. | The patch path (Renovate PR -> CI -> release < 1 h, no manual steps) has never run once; `install-godot.sh` (zip/template layout, SHA512-SUMS presence), the Windows export and `gh release create` are untested. NFR-001 is asserted, not shown. | Commit and push the implementation, run `ci` and the release once, and attach to the next iteration: the run URLs, job durations (must sum < 60 min), the published release asset list and `gh attestation verify` output. |
| ARCH-5 | low | SMB-MNT-6, NFR-005 | `GODOT_VERSION: 4.8-stable` appears in `ci.yml:13` and `release.yml:79`; RUNBOOK.md:42 tells the human to "bump `GODOT_VERSION` in both workflows by hand"; `project.godot` features "4.8" is a third copy. The acceptance-lock check and Godot install are duplicated between `ci.yml:26-31` and `release.yml:98-103`. | Three places to change per engine patch; a partial manual bump in an urgent patch tests one version and ships another. | Single workflow (ARCH-1 fix) with one `GODOT_VERSION`; CI check that `project.godot` features equal its major.minor. |
| ARCH-6 | low | SMB-SUP-2, SMB-DEP-3 | `tools/release/sbom.mjs:56-61` lists one component `pkg:github/godotengine/godot@<ver>`; the engine's embedded libraries (FreeType, HarfBuzz, libogg/libvorbis, libpng, zlib, mbedTLS, etc.) are not enumerated (ADR-001 only points to COPYRIGHT.txt). | A CVE in a bundled library cannot be matched against the release SBOM by trivy/grype, so "does this CVE affect Mustangimaa?" needs manual research; patch blast radius itself is still one component. | Generate nested `components` for Godot's `thirdparty/` libraries from the release's `COPYRIGHT.txt`/`thirdparty/README.md` at the pinned version (with versions and purls), or record in ADR-003 that CVE triage for embedded libs follows Godot security advisories. |
| ARCH-7 | low | SMB-MNT-5, SMB-MNT-4 | `wc -l src/core/core.gd` -> 1222 lines, 125 functions and ~35 mutable state fields (`core.gd:26-60`) covering screens/navigation, voice queue, saves, travel, gate tasks, parent gate, settings and reminders. Module boundaries otherwise good: core never preloads `src/game/*`; game only calls the facade. | The single facade will grow with every stage (G-5: taming, market, world) and becomes the change hotspot; navigation state and domain state are mixed. | Keep the facade as the API but move screen/navigation state and the voice queue into their own modules (like `riding.gd`, `bars.gd`) before stage 2. Not blocking for v1. |
| ARCH-8 | low | SMB-MNT-6, SMB-MNT-3 | `profile_schema.gd:96` accepts only `format == FORMAT` (1); unreadable files are quarantined (`profile_store.gd:78-79`). RUNBOOK.md:35-39 rollback says "a newer game never deletes an older file" but does not cover an older exe meeting a newer-format save. | After a future save-format bump, rolling back the exe (the documented rollback) would quarantine every profile as `.rikutud`; the child sees profiles vanish. No data loss, but a confusing upgrade/rollback path. | Document the forward/backward rule now: newer games migrate older formats; older games skip (not quarantine) files with a higher `format` and log it. Add one unit test for "format > FORMAT is skipped, not renamed". |
| ARCH-9 | low | SMB-MNT-3 | RUNBOOK.md:10 says `python -m unittest discover tests/unit`; `tests/unit/` contains only GDScript suites. RUNBOOK lists no Python/VLC versions for regenerating assets (ADR-002). | Misleading local build steps; asset regeneration not reproducible across machines (committed outputs keep the release build itself reproducible). | Remove the Python unittest line; note the tested Python and VLC versions in RUNBOOK and ADR-002. |

## Architecture assessment
- **Simplest architecture?** Yes, essentially. One process, one exe, one runtime dependency, no server, no
  network, no database, local JSON files. Headless logic facade (`src/core`) separated from scenes (`src/game`)
  is exactly what NFR-013 needs. Nothing obvious to remove from the runtime. In CI, the separate `release.yml`
  should be folded into `ci.yml` (removes duplication and closes ARCH-1). Dropping the Docker/cosign/syft jobs
  is correct and explained in ADR-003.
- **Patch blast radius:** 1 runtime component (Godot export template), 1 language runtime embedded in it, 0 base
  images. CI tooling: 3 actions, Node 24 LTS (CI only), pinned scanners. Godot patches are proposed by Renovate's
  custom manager after 3 days, auto-merged when green, and released by CI with no manual step, so the <1 h
  target is architecturally reachable, but unproven (ARCH-4) and ungated by the scan (ARCH-1).
- **Statelessness (SMB-RUN-6):** not applicable to a desktop game; state is local by requirement (NFR-004,
  SEC-001). Saves are atomic (.tmp/.bak), versioned (`format: 1`) and schema-checked; resources are never loaded
  from the save folder (SEC-003).
- **One deployable unit (SMB-MNT-4):** yes, a single exe with embedded pck.
- **Failure modes:** read-only exe folder falls back to Documents (`core.gd:100-108`, decided-for-you), broken
  files are quarantined, log is capped and name-free. Engine user-dir side effect unverified (ARCH-2).
- **Upgrade path / EOL (SMB-MNT-6):** RUNBOOK has a Godot 3-month EOL rule and a Windows 10 statement; Node 24
  is LTS and CI-only. Gaps: minor-upgrade review (ARCH-3), save-format rollback rule (ARCH-8).
- **ADRs:** three ADRs cover the engine/language, asset sourcing and the CI/release shape; each traces to NFR
  IDs and lists alternatives and exit cost. Convincing. ADR-002 openly records the voice/sound gap (FR-019
  AC-1..3, FR-020), which is a product limitation for the requirements reviewer, not an architecture defect.
- **Traceability:** every architectural decision found traces to an NFR/SEC ID or ADR, except the choice to run
  release independently of CI (no ADR or requirement supports skipping the scan gate).

## Strengths worth keeping
- Single runtime dependency, no addons/GDExtension, no npm/pip packages; dependency budget far below 15.
- Clean one-way boundary: `src/game` -> `src/core`; core is engine-light RefCounted code, testable headless.
- Godot download verified against the release's SHA512-SUMS; all actions pinned by commit SHA; least-privilege
  `permissions` at workflow level; `persist-credentials: false`.
- Keyless sigstore provenance + SHA-256 instead of a paid certificate, as signed off (NFR-012).
- RUNBOOK covers release, rollback, urgent patch and EOL in a few lines.

## Summary
The runtime architecture is the simplest one that meets the requirements and has a very small patch blast
radius (one engine). The weak point is the delivery pipeline: the release workflow publishes on every push to
main without depending on the mandatory security scan or lint (ARCH-1, high), and the whole CI/release path has
never run because the implementation is not committed (ARCH-4). Godot minor upgrades should not auto-merge into
an auto-release (ARCH-3), and the NFR-006 "nothing in %APPDATA%" property should be checked by CI, not by hand
(ARCH-2). Fix ARCH-1 (merge the workflows with `needs: [test, scan]`) and the verdict becomes pass.
