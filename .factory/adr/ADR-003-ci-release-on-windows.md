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
- `release.yml`: on every push to main, Windows runner, tests, `--export-release`, static checks with
  `MUSTANGIMAA_EXE` (size), SHA-256 via `Get-FileHash`, CycloneDX SBOM (`tools/release/sbom.mjs`, Node standard
  library), `actions/attest-build-provenance` (sigstore, `id-token: write`), `gh release create` with the exe,
  checksum, SBOM, LITSENTSID.txt and JUHEND.md.
- All actions pinned by full commit SHA; every job has `timeout-minutes` ≤ 60.

## Alternatives considered (including "do nothing" and "write it ourselves")
- Keep the Docker jobs: they would build nothing meaningful.
- `anchore/sbom-action` for the SBOM: one more action that cannot see inside a Godot exe; the 60-line script lists
  the real components (engine template + assets register).
- Code-signing certificate: costs money and needs a secret; sigstore provenance plus the checksum is the agreed
  trust path (NFR-012), and JUHEND.md explains the SmartScreen warning.

## Consequences: security & maintenance cost
- New dependencies (direct/transitive): no new actions beyond the template's checkout, setup-node and
  attest-build-provenance.
- Maintainer health: GitHub-maintained actions; Renovate keeps digests current.
- Patch frequency: Renovate PRs; Godot version via the custom manager.
- Exit cost: low; the workflows are short shell steps.
