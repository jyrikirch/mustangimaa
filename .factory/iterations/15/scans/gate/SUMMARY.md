# Static security scan: mustangimaa

Result: **COMPLETE** · findings 1 · blocking 1 · commit a9b7c95bbdfc · scanned files 3145 · tree 67393b685351 · config 4be08d7bc10a · 2026-12-29T15:41:23Z

## Scanners
| Scanner | Status | Version (pinned) | Canary | Coverage | Findings | Blocking |
|---|---|---|---|---|---|---|
| semgrep | ran | 1.189.0 (1.189.0) | detected | rules 695, files 1718, errors 2 | 1 | 1 |
| gitleaks | ran | 8.30.1 (8.30.1) | detected | files 3145, commits 28 | 0 | 0 |
| trivy | ran | 0.77.0 (0.77.0) | detected | targets 0 | 0 | 0 |
| npm-audit | not_applicable (no package-lock.json) | - (any) | skipped | - | 0 | 0 |

## Coverage gaps and suppressions (the reviewer judges each one)
- Code or config files semgrep did not scan: 30: .github/security-scan/install-pinned-scanner.sh, .github/security-scan/scan.mjs, .github/security-scan/scanners.json, .github/workflows/ci.yml, release/approvals.json, tests/acceptance/static/content.test.mjs, tests/acceptance/static/graphics.test.mjs, tests/acceptance/static/lib.mjs, tests/acceptance/static/mouse.test.mjs, tests/acceptance/static/recordings.test.mjs, tests/acceptance/static/release.test.mjs, tests/acceptance/static/security.test.mjs, tests/acceptance/static/supply-chain.test.mjs, tests/unit/export_check.test.mjs, tests/unit/release_rules.test.mjs, …
- Excluded from every scan: .factory; links skipped: 0
- semgrep rule off by factory policy: package_managers.npm.npm-missing-minimum-release-age.npm-missing-minimum-release-age (Demands 7 days; the factory policy is 3 days (SMB-DEP-8, human decision 2026-12-13). Replaced by the scan's own check release-age-npm, which enforces at least 3.)
- semgrep rule off by factory policy: package_managers.renovate.renovate-missing-minimum-release-age.renovate-missing-minimum-release-age (Demands 7 days; the factory policy is 3 days (SMB-DEP-8, human decision 2026-12-13). Replaced by the scan's own check release-age-renovate, which enforces at least 3.)
- .semgrepignore: none (semgrep defaults)
- Inline suppression markers (semgrep, gitleaks): 5 in .github/security-scan/scan.mjs (3), tools/release/plan.mjs (1), tools/voice/make_voice.py (1)
- .gitleaks.toml: none; .gitleaksignore: 0 entries; .trivyignore: none

## Findings (each ID must appear in the security review: as a SEC-F finding or in the scan triage table)
| ID | Blocking | Tool | Rule | Scanner severity | Location | Title |
|---|---|---|---|---|---|---|
| SCAN-133d25ca | yes | semgrep | javascript.lang.security.detect-child-process.detect-child-process | ERROR | .github\security-scan\scan.mjs:46 | Detected calls to child_process from a function argument `cmd`. This could lead to a command injection if the input is user controllable. Try to avoid calls to  |
