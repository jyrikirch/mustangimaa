# ADR-003: CI tests and release builds on Windows runners; no container image
Date: 2026-12-20 · Author (agent): developer · Status: accepted · Requirement IDs: NFR-001, NFR-012, NFR-013, SEC-007, SMB-SUP-4, SMB-SUP-5

## Context
The factory CI template builds, scans and signs a Docker image on Ubuntu. Mustangimaa ships a Windows exe, not a
service, so there is no image to build or deploy.

## Decision
- `ci.yml`: job `test` on `windows-2025` (test-lock check, hash-checked Godot install from the official release
  and its SHA512-SUMS, import, GDScript parse check, unit tests, headless acceptance tests, static acceptance
  checks) and job `scan` on Ubuntu with the template's unchanged install and scan steps (`.github/security-scan/`
  is an unchanged copy). The template's `image-scan` and `image` jobs are dropped because there is no image;
  trivy still scans the repository through scan.mjs.
- Job `release` in the same `ci.yml` (amended in iteration 2, ARCH-1 / SEC-F-3; the separate `release.yml` is
  gone): `needs: [test, scan]` and runs only on a push to main, so it publishes only after the lock check, lint,
  unit, acceptance and static tests and the scan of the same commit in the same run succeeded. Windows runner,
  `--export-release`, static checks with `MUSTANGIMAA_EXE` (size), the `%APPDATA%` check
  (`tools/release/check-no-appdata.sh`, NFR-006), SHA-256 via `Get-FileHash`, CycloneDX SBOM
  (`tools/release/sbom.mjs`, Node standard library), `actions/attest-build-provenance` (sigstore,
  `id-token: write`), `gh release create` with the exe, checksum, SBOM, LITSENTSID.txt and JUHEND.md.
- The scan step keeps the template's lines. The factory's own `scan.mjs:46` is a confirmed false positive that
  cannot be suppressed in the unchanged copy, so when the scan is COMPLETE with findings the step passes only if
  `scan.mjs --check-triage` finds every finding ID in `.github/SCAN-TRIAGE.md`. INCOMPLETE always fails.
- All actions pinned by full commit SHA; one `GODOT_VERSION`. The time limits along the longest chain of jobs add up to at
  most 25 minutes (amended in iteration 6, human decision 5AA218FF): `test` 12 or `scan` 12, then `release` 12.
- Release rules (amended in iteration 7, requirements version 3, human decision FAAFEA1A): a push to main is released only
  when `tools/release/plan.mjs` says so. The job `plan` (3 minutes, beside `test`, read-only token) fetches `release.json` of
  the latest release and asks it. Yes comes from the user's newest answer in `release/approvals.json`, or, for a small Godot
  update of an approved game, from the rule itself; then `release` also opens an issue asking for the check within 7 days
  (`tools/release/followup.mjs`, `issues: write` for that job only). Both scripts use only Node's standard library.
- Withdrawn releases (amended in iteration 8, ARCH-34 / SEC-F-14): `plan` also fetches `release.json` of every pre-release and
  passes them as `--withdrawn`. A game that was withdrawn is held back, also its small Godot updates, until a newer yes: one to
  a higher Godot version, or one that names the withdrawn versions in `despite_withdrawn`. So forgetting to record a no cannot
  publish it again. If a pre-release has no `release.json`, the job fails. Amended in iteration 9 (SEC-F-17): a small Godot update
  goes out by itself only when no release with an engine version above the one in the yes, up to the new one, was ever withdrawn,
  whatever game it held (`tests/unit/release_rules.test.mjs`).
- The game hash leaves out the benchmark and picture commands (`src/tools/`), which are not in the exe. Every file it leaves out
  is also in `exclude_filter`, so nothing can reach the exe without being covered by the yes. The one exception is
  `i18n/texts.et.translation`, which every import makes from `i18n/texts.csv` (that file is in the hash).

## Alternatives considered (including "do nothing" and "write it ourselves")
- Keep the Docker jobs: they would build nothing meaningful.
- `anchore/sbom-action` for the SBOM: one more action that cannot see inside a Godot exe; the 60-line script lists
  the real components (engine template + assets register).
- A GitHub environment approval for the user's yes: a click in GitHub says nothing about which pictures and speed it was
  for, and it would also stop small engine updates. A record in the repository names the exact game by its hash, is reviewed
  in a pull request and can be checked without GitHub.
- Code-signing certificate: costs money and needs a secret; sigstore provenance plus the checksum is the agreed
  trust path (NFR-012), and JUHEND.md explains the SmartScreen warning.

## Consequences: security & maintenance cost
- New dependencies (direct/transitive): no new actions beyond the template's checkout, setup-node and
  attest-build-provenance.
- Maintainer health: GitHub-maintained actions; Renovate keeps digests current.
- Patch frequency: Renovate PRs; Godot version via the custom manager.
- Exit cost: low; the workflows are short shell steps.
