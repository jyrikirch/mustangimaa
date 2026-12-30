# Security review: iteration 5 (repeat, after the second CI fix)
Reviewer: security-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 open (SEC-F-1 high is a risk the human accepted for version 1, decision B962569E) · ESCALATE_RECOMMENDED: no

This report replaces the one written for commit `ec3ca18`. It covers the current working tree: `ec3ca18` plus the
uncommitted changes to `.github/workflows/ci.yml` and `RUNBOOK.md`.

## Method (what you did, including commands run and tools that were unavailable)
- Read the previous gate verdict (`approval.md`, PASS for `ec3ca18`). It assigns no rework to security. Its follow-ups
  are SEC-F-1, 2, 6, 8, 9, 11 and 12.
- **What changed:** `git diff --stat ec3ca18 -- . ':!.factory'` lists two files, `ci.yml` (+8/-2) and `RUNBOOK.md`
  (+2/-1). `src`, `tools`, `assets`, `i18n`, `project.godot`, `export_presets.cfg`, `renovate.json`,
  `.github/security-scan` and `SCAN-TRIAGE.md` have no diff. In `ci.yml` only the static-check step of the `test` and
  `release` jobs changed. Triggers, permissions, action pins and `needs: [test, scan]` are as before.
- **New CI command, tested here.** I piped the step's script into `bash --noprofile --norc -eo pipefail`, the options
  GitHub uses for `shell: bash`:

  | Case | Result |
  |---|---|
  | `failglob`, no matching file | `no match`, rc=1: fails closed |
  | Same without `failglob` | `tests 0`, rc=0: the developer's reason for `failglob` is correct |
  | `failglob`, one failing test (missing `MUSTANGIMAA_EXE` file) | rc=1: a failing test fails the step |
  | Normal run | 27 tests, 26 pass, 0 fail, 1 skipped, rc=0 |

  The pattern is a constant, so no pull-request text reaches the shell.
- **Tests I ran:**
  - Unit: `==== Unit tests: 46 tests, 0 failed checks ====`
  - Acceptance (game): `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`
  - Lock: `sha256sum -c tests/acceptance/.lock` gives 0 lines not OK, and the tracked files equal the locked set.
  - Voice guard: `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- **Manual trace of the unchanged game code:** save files, machine settings, log, folder choice, every `load()` in `src/`,
  the debug hook, the installer, the SBOM script and the voice tool. Results are in the matrix and tables below.
- **Decision log:** I recomputed the hash chain of `decisions.jsonl`: 129 records, 0 breaks.
- **Prompt injection:** searched tracked files outside `.factory` for reviewer-directed text. Nothing found.
- **Unavailable:**
  - GitHub. CI results and branch protection come from `decisions.jsonl`, `state.json` and the dev report. I did not
    see them myself.
  - Node 24. This PC has Node 26.13.0, so the fix is unproven on the version CI uses.
  - A built exe and a `windows-2025` runner. The `release` job has never run on GitHub.
  - The factory guard refused some of my commands (a scratch-file write, and false matches on read-only commands). I got
    the same facts with read-only commands. No check was dropped for this reason.

## Status of earlier security findings
| ID | Severity | Status now | Evidence |
|---|---|---|---|
| SEC-F-1 | high (risk accepted, B962569E) | Open, accepted for version 1. No new data flow. | `.factory/adr/` has ADR-001..003 only |
| SEC-F-2 | medium | Open, unchanged | `install-godot.sh:17-22` |
| SEC-F-6 | low | Open, unchanged | `ci.yml` release job |
| SEC-F-8 | low | Open, unchanged | `ci.yml` release job permissions |
| SEC-F-9 | medium | Open, partly mitigated by the required checks on `main` (7E203B08) | `.github/SCAN-TRIAGE.md` |
| SEC-F-10 | low | Stays resolved on recorded evidence. The dev log also records `scan` passing on pull request 2. | `state.json`, last release entry |
| SEC-F-11 | low, needs_validation | Open, unchanged | `test_project_settings.gd` |
| SEC-F-12 | low | Open, unchanged | `make_voice.py`, `post()` |

## Security review only: findings
There is no new finding. These are the open findings carried over, re-checked on the current tree.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-1 | high | confirmed | CWE-1059 / CWE-657 | A06 | SMB-APP-4 | - | `.factory/adr/` holds only ADR-001..003, so there is no STRIDE-lite model. The game stores children's names and progress (SEC-001). **The human accepted this risk for version 1 (B962569E)**, so it does not count as open for this verdict. | No direct path. The trust boundaries are not written down: the USB save folder, the exe folder, the CI engine download and the development-time speech service. | - | Write `ADR-004-threat-model.md` before version 2. |
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh:17-22` checks the engine against `SHA512-SUMS.txt` from the same GitHub release as the archives. `renovate.json` auto-merges Godot patch versions, and `ci.yml` releases every push to `main`. The script header (lines 5-6) says "only by a reviewed Renovate pull request", which is wrong for patch versions. Medium, not high: it first needs a compromise of the official Godot release that stays unnoticed for 3 days. | A compromised Godot patch release with matching sums passes `test` and `scan`, auto-merges after 3 days and is published in the attested exe. | - | Pin the editor and template SHA-512 in the repository. Set `automerge: false` for `godotengine/godot`. Correct the header. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | The CI `--check-triage` accepts any ID in the project-owned `.github/SCAN-TRIAGE.md`. No test pins its content, and there is no CODEOWNERS file. | A merged change that adds a finding ID to the allowlist together with the vulnerable code passes the required checks and is released. It needs write access or an inattentive merge. | - | Add a static test that pins the ID set to the two known IDs. Add CODEOWNERS for `.github/`. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | The `.sha256` file is published in the same release as the exe, and the provenance covers only the exe (`ci.yml` release job). | Someone who can edit the release swaps both files, and the checksum check in `JUHEND.md` still passes. Only `gh attestation verify` would show it. | - | Turn on immutable releases, or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM too. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml` release job: `contents: write`, `id-token: write` and `attestations: write` hold for the whole job, including the steps that run Godot, the tests and the built exe. | Needs another flaw first (for example SEC-F-2): code in those steps could request a signing token. | - | Split it into a read-only `build` job and a `publish` job. |
| SEC-F-11 | low | needs_validation | CWE-15 | A08 | SMB-AI-8 | - | `test_project_settings.gd` asserts only the value of `disable_project_settings_override`, not the engine's behaviour. | Defence in depth: planting `override.cfg` needs write access to the game folder, which already allows replacing the exe. | Missing fact: whether the exported exe ignores an `override.cfg` beside it. Safe check: in the release job, run a copy of the exe with a marker `override.cfg` and assert the marker has no effect. I could not run it, because no built exe is present and this role may not make one. | Add that step next to `check-no-appdata.sh`. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py` reads the response without a size cap (`resp.read()` in `post()`) and writes no manifest of the generated files. The listening check is still open (gate condition 4). | Development time only. A swapped voice file cannot be noticed in review. | - | Write a manifest with hashes and test it, cap the response size, record the listening check. |

## Security review only: static scan results
Scan directory: `.factory/iterations/5/scans/review/` · `scan.mjs --verify` result: **VERIFIED**
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/5/scans/review C:/Users/jyrik/Claude/projects/mustangimaa
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash 4e87b8bbecba (commit ec3ca18b2aba plus the working-tree changes, 2777 files).
semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 ran at their pinned versions with canaries detected. npm-audit is not
applicable (no `package-lock.json`).

Coverage gaps and suppressions judged:
- **18 files semgrep did not scan:** acceptable. `ci.yml` is the only one that changed, and I read all of it. I also read
  the installer, voice tool, SBOM header, `security.test.mjs` and `supply-chain.test.mjs`. The others are unchanged
  since the previous review.
- **2 semgrep engine warnings** (`curl-eval`, `gha-curl-pipe-shell` on `ci.yml`): acceptable. By hand: no step in
  `ci.yml` downloads anything into a shell.
- **trivy found 0 targets:** acceptable. There is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` keeps `minimumReleaseAge: "3 days"`.
- **`.factory` excluded:** acceptable (factory records).
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **4 inline markers:** acceptable. Three are the scanner's own code. One is in `make_voice.py:88`, on an HTTPS
  connection to a constant host with `ssl.create_default_context()`, which verifies the certificate.
- **CI allowlist `.github/SCAN-TRIAGE.md`** (not listed by the scan): both entries are the same known false positive. See
  SEC-F-9.
- **`ci-scan-*` findings:** none. The `scan` job is unchanged.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive. Its CI allowlisting is reviewed in SEC-F-9. | `spawnSync` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. I compared the hashes: the file's sha256 `39952487f189…` equals the factory copy's. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/5/scans/review C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/5/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game with no accounts and no network code in `src/` (the SEC-002 test passes). Profile deletion sits behind the parent gate, which is documented as a child lock (SEC-005). |
| A02 Security Misconfiguration | pass | `ci.yml` defaults to `contents: read` with `persist-credentials: false`. The debug hook `debug_set_bar` returns at once in release builds (`core.gd:683`). Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No dependency added. Actions are pinned by commit SHA, and the engine hash is checked before extraction. SBOM and provenance steps are present but have not run yet. Open: SEC-F-2 and SEC-F-9 (medium). |
| A04 Cryptographic Failures | pass | gitleaks: 0 findings in 2777 files and 9 commits. TLS verification is on in `make_voice.py`. The game has no cryptography. |
| A05 Injection | pass | The new CI step uses a constant pattern. No shell, eval or object deserialiser in `src/` (the SEC-003 test passes). `load()` paths come from constants and validated catalogue values. The log strips line breaks. |
| A06 Insecure Design | fail (risk accepted) | No threat model: SEC-F-1, accepted for version 1 (B962569E). |
| A07 Authentication Failures | n/a | The product has no authentication, by design. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | `profile_schema.gd` checks every field, drops unknown ones and caps files at 1 MB. The release needs `test` and `scan` in the same run. Open: SEC-F-2, 6, 9, 11 and 12. |
| A09 Security Logging and Alerting Failures | pass | `game_log.gd` masks profile and horse names and rotates at 1 MB (the SEC-004 test passes). An alert path is n/a for an offline game. |
| A10 Mishandling of Exceptional Conditions | pass | The changed step fails closed on zero matching files and on a failing test. The installer uses `set -euo pipefail`. Broken saves are quarantined and the backup is used. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added, and the project has no package manifest. The three GitHub actions are unchanged. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. No key, credential, save, log or exe file is tracked. |
| SMB-AI-3 No security control disabled to make things work | pass | The CI fix removed no check, added no `continue-on-error` and closed a way to pass with zero tests. |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. The rules are enforced in `src/core`, not in the UI. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO, FIXME, HACK or XXX in `src`, `tools`, `tests` or `.github`. The one debug hook is off in release builds. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | `shopt -s failglob` behaves as claimed (tested). `sha512sum -c`, `ssl.create_default_context()` and `attest-build-provenance` are used as documented. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | Both jobs that used the folder form are fixed. `TRACEABILITY.md:8` still shows it, which is documentation only. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | All suites ran with real assertions. Still missing: a test that pins `SCAN-TRIAGE.md` (SEC-F-9) and an `override.cfg` engine test (SEC-F-11). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check (`shasum -a 256 -c SHA256SUMS`): **OK** (all 9 files)
| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | Constant glob in CI, quoted installer arguments, JSON-only saves, line breaks stripped from the log. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user. The parent gate is a child lock by requirement. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | Save IDs come from file names in the save folder, not from file content, so they cannot traverse. Archives are extracted only after the hash check. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. Randomness is used only for gameplay. |
| ATTACK-CLASSES.md: Business logic | yes | clean | No game code changed. A player editing their own save affects only that player. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The game sends nothing. The voice tool sends only the game's own texts. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2) | Same-origin hash list, then patch automerge, then automatic release. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, SEC-F-12) | The CI allowlist, and voice files without a manifest. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets, debug routes, or tracked saves and logs. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, SEC-F-6, SEC-F-8, SEC-F-9) | Pull-request runs have a read-only token. The release rebuilds from the pushed commit and uses no shared cache or artifact. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment. Only the CI permissions apply (SEC-F-8). |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | Profiles are capped at 1 MB, machine settings at 64 KB and each log at 1 MB. The game is not a shared service. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean (SEC-F-1 accepted) | Deletion removes the main, backup and temporary files. `.rikutud` files are kept by design, and the settings text says so (SEC-006). |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12). No model or agent in the product. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (`web=false`). |

## Exploitability (high or critical findings)
SEC-F-1 is the only high finding, and the human accepted it for version 1. It is a missing design document with no direct
exploit path. There is no critical finding.

## Strengths worth keeping
- The CI fix fails closed: the developer noticed that `node --test` passes with zero tests and guarded against it.
- Save files are treated as untrusted input, with strict field checks and a size limit.
- The release can start only after `test` and `scan` pass for the same commit in the same run.

## Summary
Since the last report only the static-check step in `ci.yml` (two jobs) and one line of `RUNBOOK.md` changed. The change
does not weaken any control. The review scan is VERIFIED and COMPLETE, and its one finding is the known false positive.

There is no new finding. Still open:
- SEC-F-1 (high), risk accepted for version 1
- SEC-F-2 and SEC-F-9 (medium)
- SEC-F-6, SEC-F-8, SEC-F-11 and SEC-F-12 (low)

For the gate:
- The previous PASS does not cover the changed `ci.yml` and `RUNBOOK.md`, so its merge condition 1 (file list and blob IDs)
  needs updating.
- The fix is unproven on Node 24. The merge should wait for green `test` and `scan` checks on the new commit.
- The `release` job has never run on GitHub, so signing and publishing are unproven until the first merge.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
