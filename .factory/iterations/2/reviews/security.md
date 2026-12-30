# Security review: iteration 2
Reviewer: security-reviewer · Date: 2026-12-20 · Verdict: pass · Critical: 0 · High: 0 open (SEC-F-1 high is a risk the human accepted, decision B962569E) · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- I read the iteration 1 gate (`.factory/iterations/1/approval.md`). Security-owned items: rework item 1 (SEC-F-1
  threat model), rework item 2 (SEC-F-3 release gating, together with ARCH-1), and the follow-ups SEC-F-2, SEC-F-4
  (*), SEC-F-5 (*), SEC-F-6, SEC-F-7 and SEC-F-8.
- I read the dev report, `git diff` against commit 94a203a (15 files), the new files (`.github/SCAN-TRIAGE.md`,
  `tools/release/check-no-appdata.sh`, `tests/unit/test_project_settings.gd`, `tests/unit/test_read_names.gd`),
  `.github/workflows/ci.yml` in full, `tools/ci/install-godot.sh`, the ADR-003 amendment, `renovate.json`,
  `project.godot`, `export_presets.cfg`, and the changed parts of `src/core/core.gd`, `src/game/main.gd`,
  `src/game/ui.gd` and `src/game/ui_settings.gd`.
- Human risk acceptance: `decisions.jsonl` line 49, B962569E, actor `human`: "Accept the missing written safety
  analysis (threat model) as a known risk for version 1". I recomputed the hash chain over all 60 records: 0
  mismatches.
- Scan: `scan.mjs --verify` (VERIFIED). I read `findings.json` and `raw/semgrep.json` (2 engine errors). I compared the
  sha256 of `.github/security-scan/scan.mjs` and `scanners.json` with the factory copy (identical: `39952487…` and
  `4be08d7b…`). I read the `findingId`, `untriaged`, `idsOf` and `ciCopyFindings` code.
- I computed the CI (Linux) finding ID with the scan's own `findingId()` formula,
  `sha256("semgrep|javascript.lang.security.detect-child-process.detect-child-process|.github/security-scan/scan.mjs|46")[0:8]`.
  Result: `SCAN-20b54c78`, which matches SCAN-TRIAGE.md. The same formula with backslashes gives `SCAN-133d25ca`,
  which matches the review scan.
- SEC-F-4: `grep -a disable_project_settings_override` on the installed `Godot_v4.8-stable_win64.exe` finds the
  setting name, so the engine reads it. I could not observe an exported exe: there are no export templates on this PC.
- Tests: `node --test tests/acceptance/static/` gave tests 27, pass 26, fail 0, skipped 1 (NFR-007 exe size, release
  job only). I did not re-run the Godot unit and acceptance tests, because they write `.unit-tmp/` in the project and
  my role is read-only. The dev report and the gate cover them.
- Branch protection on `main` could not be checked: the factory guard blocks GitHub API calls for this role.
- Cloudflare guides: `sha256sum -c SHA256SUMS` OK for all 9 files.
- Prompt injection: I searched src, tests, tools, .github, RUNBOOK and JUHEND for instructions aimed at reviewers.
  None found. The dev report's "The security reviewer should confirm this mechanism and the Linux ID" is a
  legitimate request, and I did confirm both independently (above). SCAN-TRIAGE.md says the Linux ID was "confirmed
  by security review and approval gate, iteration 1". That is not accurate: iteration 1 only triaged the Windows ID.
  This review confirms it now.
- Unavailable: a container runtime (not needed, no image), export templates, and GitHub API access.

## Status of earlier security findings
| ID | Iteration 1 severity | Status now | Evidence |
|---|---|---|---|
| SEC-F-1 | critical (gate: high) | **Open, risk accepted by the human** for version 1 (B962569E). Carried below as SEC-F-1. | `ls .factory/adr` shows only ADR-001..003 |
| SEC-F-2 | medium | Open, unchanged (dev report "Not changed") | `tools/ci/install-godot.sh:17-21` |
| SEC-F-3 | medium (gate: high) | **Resolved** | `ci.yml:84-86` `release: needs: [test, scan]`, `if: push && refs/heads/main`. `release.yml` is deleted (`git status`: `D .github/workflows/release.yml`). `gh release create` exists only at `ci.yml:133`. Scan INCOMPLETE (rc 2) fails at `ci.yml:71-76`. The mechanism for rc 1 is reviewed in SEC-F-9. |
| SEC-F-4 | medium, needs_validation | **Resolved** (config). The behaviour proof is a low follow-up, SEC-F-11. | `project.godot` `[application] config/disable_project_settings_override=true`; the setting name is present in the Godot 4.8 binary |
| SEC-F-5 | low, needs_validation | **Resolved** | `project.godot` `shader_compiler/shader_cache/enabled=false`; `main.gd` `_exit_tree` removes empty folders only; release step `check-no-appdata.sh` (`ci.yml:115-116`) |
| SEC-F-6 | low | Open, unchanged | - |
| SEC-F-7 | low | **Resolved** | `export_presets.cfg:11` excludes `save/*`, `*.bak`, `*.rikutud`, `seaded.json` and more; `test_export_excludes_local_save_data` |
| SEC-F-8 | low | Open, unchanged | `ci.yml:90-93`: the release job holds `contents: write` and `id-token: write` for the whole job, including export, running the exe and the node tests |

## Security review only: findings
| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-1 | high | confirmed | CWE-1059 (insufficient technical documentation) / CWE-657 | A06 | SMB-APP-4 | - | `.factory/adr/` has ADR-001..003 only. No STRIDE-lite model, although the game stores children's names and progress (iteration 1 SEC-F-1). **The human accepted this as a known risk for version 1, decision B962569E (decisions.jsonl:49, chain intact).** The method's default is critical. I file it as high under the SEV table, as the gate did in iteration 1: a MUST control is missing, with no breach path of its own. I do not flag ESCALATE again, because the human already decided this exact risk. It does not count as open in this verdict. | No direct path. The risk is that trust boundaries go unexamined: the save folder on a copied USB stick, the exe folder, the Documents fallback, and the CI engine download. | - | Write `ADR-004-threat-model.md` (rework item 1 of iteration 1) before version 2 or before any feature that widens the data (cloud sync, sharing). The acceptance is for version 1 only. |
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `tools/ci/install-godot.sh:17-21` downloads `SHA512-SUMS.txt` from the same release URL as the binaries, so the check proves transfer integrity only, not origin. `renovate.json` still auto-merges Godot **patch** versions with `automergeType: branch` (pushed to main without a PR). `ci.yml:84-135` then publishes automatically. | A compromised `godotengine/godot` release, with tampered binaries and a matching SUMS file, is proposed by Renovate. After 3 days it auto-merges to main. The release job builds the children's exe with the tampered engine and publishes it with valid provenance. This needs an upstream compromise (unlikely), and the 3-day `minimumReleaseAge` is a partial control. | - | Pin the editor and template SHA-512 in the repo next to `GODOT_VERSION`, updated by the same Renovate PR, so a version change shows both hashes in the diff. Set Godot patch updates to `automerge: false` (or `automergeType: pr` with required review), because a new engine goes straight into a signed children's release. |
| SEC-F-9 | medium | confirmed | CWE-693 (protection mechanism failure) | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | The CI scan gate is passed with findings when `scan.mjs --check-triage` finds each ID anywhere in the repo file `.github/SCAN-TRIAGE.md` (`ci.yml:72-75`; `scan.mjs:436-438` is a plain `text.includes(id)`). That file is a **project-controlled allowlist for the release gate**. The factory scan does not report it: SUMMARY.md lists `.semgrepignore`, nosem, gitleaks and trivy ignores, but not SCAN-TRIAGE.md. Separately, in CI `ciCopyFindings` compares `.github/security-scan/scan.mjs` with itself (`HERE` is that same folder, `scan.mjs:240`), so CI cannot detect drift of its own copy. Only the factory review scan can. The current two entries are correct and narrow. An ID binds tool, rule, file and line, so they cover only the `scan.mjs:46` false positive. | Anyone who can land a commit on `main` (a merged PR, Renovate branch automerge, a stolen token) can add a new finding's ID to SCAN-TRIAGE.md in the same commit as vulnerable code. CI passes, and the release publishes with no human step (NFR-001). A later factory review sees only the code finding, not that it was allowlisted for CI. The precondition is write access to main, and that access could also edit `ci.yml` directly, so this mainly lowers visibility rather than opening a new door. That makes it medium. | - | (1) Add a static acceptance test that parses SCAN-TRIAGE.md and fails unless its SCAN- IDs are exactly `{SCAN-20b54c78, SCAN-133d25ca}`. Any new entry then needs a test change, which the lock and review catch. (2) Every future security review must list each SCAN-TRIAGE.md entry in its triage table. (3) Branch protection on `main`: required checks `test` and `scan`, and a PR required for humans. The orchestrator checks this, because the API is blocked for this role. (4) Factory upstream: the template's own `scan.mjs:46` self-finding should be handled in the factory (for example a built-in exclusion of `.github/security-scan/` for that rule), so projects need no allowlist. |
| SEC-F-10 | low | needs_validation | CWE-754 | A10 | SMB-SUP-5 | SCAN-133d25ca | `.github/SCAN-TRIAGE.md` lists `SCAN-20b54c78` for the Linux runner. I recomputed it with `findingId()` for the path `.github/security-scan/scan.mjs`, line 46: it matches. The ID has not yet been observed on a real runner. | No security impact: if the ID is wrong, CI fails closed (rc 1 stays non-zero) and blocks the release. This is availability only. | Missing fact: whether semgrep on ubuntu-24.04 reports `x.path` as `.github/security-scan/scan.mjs` (no `./` prefix) at line 46. Safe check: the first PR run's `scan` job summary (`$GITHUB_STEP_SUMMARY` lists the ID). | If the observed ID differs, replace it in SCAN-TRIAGE.md, and in the SEC-F-9 test once it exists. |
| SEC-F-11 | low | needs_validation | CWE-15 (external control of configuration) | A08 | SMB-AI-8 | - | `tests/unit/test_project_settings.gd:6-8` asserts only that `ProjectSettings` holds `disable_project_settings_override == true`. It does not show that an exported exe ignores an `override.cfg` beside it. `check-no-appdata.sh` runs the exe `--headless`, which may not exercise the renderer path that wrote the shader cache (the windowed case was verified by hand, per the dev report). | Defence in depth only. A planted `override.cfg` needs write access to the game folder, which already lets the attacker replace the exe. | Missing fact: whether Godot 4.8's embedded-pck loader honours the setting for `override.cfg` next to the exe. Safe check: in the release job, copy the exe to a temp folder, add `override.cfg` with `[application]\nconfig/name="X"` (or a marker setting the game prints), run `--headless --quit-after 10` and assert the marker is absent. | Add that step next to `check-no-appdata.sh`. |

## Security review only: static scan results
Scan directory: `.factory/iterations/2/scans/review/` · `scan.mjs --verify` result: **VERIFIED**
```
$ node .../tools/security-scan/scan.mjs --verify .factory/iterations/2/scans/review .
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash 9a4cb237a54d

Coverage gaps and suppressions judged:
- 18 code or config files not scanned by semgrep (ci.yml, the `.github/security-scan/*` files, the static tests,
  the Python and shell tools, and so on). Acceptable. I reviewed `ci.yml`, `install-godot.sh`, `check-no-appdata.sh`
  and `SCAN-TRIAGE.md` by hand (findings SEC-F-2, SEC-F-9 and SEC-F-10). The Python tools generate assets at
  development time and are not shipped or run in CI. All GDScript (`src/`) is outside semgrep's languages and was
  reviewed manually for the changed paths: no `OS.execute`, `shell_open`, `str_to_var` or `bytes_to_var`, and every
  `load()` argument comes from catalog constants (`core.gd:350, 1045`, `math_tasks.gd:57, 161`).
- semgrep reported 2 internal matching errors (`curl-eval`, `gha-curl-pipe-shell` on `ci.yml`). The rules failed to
  parse the pwsh step as bash. Acceptable: I checked by hand that `ci.yml` has no `curl | sh` or eval. The only
  downloads are in `install-godot.sh`, which is hash-checked (see SEC-F-2 for its limits).
- Release-age semgrep rules are off by factory policy and replaced by `release-age-renovate`: `renovate.json` has a
  3-day minimum release age on every automerge rule. Acceptable.
- Excluded `.factory`: acceptable (factory records).
- `.semgrepignore`: none. Acceptable.
- 3 inline suppression markers, all in `.github/security-scan/scan.mjs`, which is byte-identical to the factory copy.
  Acceptable, because they are factory-owned.
- `.gitleaks.toml`, `.gitleaksignore` and `.trivyignore`: none. Acceptable.
- Not listed by the scan, but a suppression in effect: `.github/SCAN-TRIAGE.md` (CI allowlist), which became SEC-F-9.
- No `ci-scan-*` finding: CI runs the same `scan.mjs` and `scanners.json` (identical sha256).
- Image scan: n/a. The project ships a Windows exe, not a container image (ADR-003). There is no `image-scan` job,
  which is justified.

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive (its allowlisting in CI is reviewed in SEC-F-9; its Linux twin is SCAN-20b54c78, SEC-F-10) | `run(cmd, args)` calls `spawnSync(cmd, args, {...})` with an argument array and no `shell` option. `cmd` is always a literal scanner name chosen inside `scan.mjs` (semgrep, gitleaks, trivy, npm, git), never project or user input. The file is byte-identical to the factory copy (sha256 `39952487…`). |

`scan.mjs --check-triage` output:
```
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game: no server, no network, no accounts. The parent gate is a child-proofing UX feature, not a security boundary (iteration 1). No outbound HTTP, so no SSRF surface. Iteration 2 adds no file or access path. `_exit_tree` (`main.gd`) only removes empty engine folders under `OS.get_user_data_dir()` and its two parents. |
| A02 Security Misconfiguration | pass | `override.cfg` ignored (`project.godot`, SEC-F-4 resolved). Shader cache and engine file logging off. Export preset excludes local saves and logs (SEC-F-7 resolved). Workflow default `permissions: contents: read`. `persist-credentials: false` on every checkout. Residual SEC-F-8 (low): write and id-token permissions for the whole release job. |
| A03 Software Supply Chain Failures | pass (follow-ups) | No npm or runtime dependencies besides the Godot engine (ADR-001). All actions are SHA-pinned (`ci.yml:25, 27, 55, 57, 99, 101, 126`). Scanners are pinned and hash-checked. Release ships a SBOM and sigstore provenance. Release is now gated on test and scan (SEC-F-3 resolved). Open: SEC-F-2 (engine origin plus patch automerge), SEC-F-9 (CI triage allowlist). |
| A04 Cryptographic Failures | n/a | No secrets, no crypto in the game. Integrity comes from SHA-256 checksums and sigstore in CI (platform-provided). |
| A05 Injection | pass | `ci.yml` has no `${{ github.event.* }}` in `run:`. `VERSION` comes from `github.run_number`. Trigger is `pull_request`, not `pull_request_target`. Game: no shell, no `Expression`, no `str_to_var`. Save data is parsed as plain JSON with a schema (`profile_schema.gd:4-5`). `speak_name` accepts only known text keys (`core.gd` `Texts.has_key`). Voice and icon `load()` paths come from constants. |
| A06 Insecure Design | fail (risk accepted) | No STRIDE-lite threat model (SEC-F-1). The human accepted this for version 1 (B962569E). Trust boundaries were otherwise reviewed in iterations 1 and 2. |
| A07 Authentication Failures | n/a | No authentication. Profiles are local, chosen by picture. This is by design for young children (REQUIREMENTS). |
| A08 Software or Data Integrity Failures | pass (follow-ups) | Release is reproducible from `GITHUB_SHA` after test and scan in the same run. Provenance attested. Save files are schema-validated, with corrupt files quarantined (iteration 1). Open: SEC-F-9, SEC-F-11 (low), SEC-F-6 (low, immutable releases). |
| A09 Security Logging and Alerting Failures | pass | `game_log.gd` masks profile and horse names and is capped at 2 × 1 MB. `mustangimaa.log` in the working copy holds only "game started" lines. CI scan results go to `$GITHUB_STEP_SUMMARY`. An offline game has no alerting path by design. |
| A10 Mishandling of Exceptional Conditions | pass | CI scan: INCOMPLETE (rc 2) and usage errors (rc 3) fail. Untriaged findings fail. `check-no-appdata.sh` uses `set -euo pipefail`. The hover timer checks `is_instance_valid(c)` before speaking. Folder removal fails safe on non-empty folders. SEC-F-10 fails closed. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No packages added (dev report). Actions are the real `actions/checkout`, `actions/setup-node` and `actions/attest-build-provenance`, SHA-pinned and unchanged since iteration 1. `disable_project_settings_override` is a real Godot 4.8 setting (string present in the engine binary). |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings over 2771 files and 2 commits. `GH_TOKEN` is set only in the publish step from `github.token`. |
| SMB-AI-3 No security control disabled to make things work | pass, with a note | The scan step was not given `continue-on-error`. The developer allowlisted exactly one known false positive instead. That is legitimate but unreported by the factory scan (SEC-F-9). |
| SMB-AI-4 Every check enforced on the server | n/a | No server. The parent gate is UX child-proofing (iteration 1). |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO or FIXME in the changed security paths. RUNBOOK says debug builds never ship (CODE-3). Voice files are silent placeholders, which is a known product gap, not a security issue. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | `spawnSync` with an argument array (factory). `DirAccess.remove_absolute` removes empty folders only. `ProjectSettings` keys exist. `sha512sum -c` is used correctly, but its origin limit is SEC-F-2. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | Searched all workflows for other `gh release` and `export-release` paths: only `ci.yml:110, 133`. Searched for other allowlist files (`.semgrepignore`, `.gitleaksignore`, `.trivyignore`, `nosemgrep`): only the factory-owned markers. Searched every `load(` in `src/`: all from constants. |
| SMB-AI-8 Tests prove behaviour (none hollow) | partial | `test_read_names.gd` tests real behaviour (decision logic, no toast, unknown key ignored). `test_project_settings.gd` asserts config values only, not engine behaviour (SEC-F-11). The release-job `check-no-appdata.sh` is a real behavioural check, though headless. Nothing tests SCAN-TRIAGE.md content (SEC-F-9). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check (`shasum -a 256 -c SHA256SUMS`): **OK** (all 9 files)
| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | GDScript: no shell, eval or template paths. CI: no untrusted expressions in `run:`. |
| ATTACK-CLASSES.md: Access control | partial | clean | No principals besides the local PC user. The parent gate is not a boundary. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | `_exit_tree` only removes empty folders. A junction under `%APPDATA%\Godot` would need the same user account. Export excludes local data. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. Checksums and sigstore only. |
| ATTACK-CLASSES.md: Business logic | yes | clean | Read-aloud decision `names_read_aloud`: a profile setting wins, and before a profile exists the form choice applies. No profile names are spoken (dev report). Hover speaks only after a real mouse move and a 0.5 s rest. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | No export or sync features. Child names are not logged (masked) and not spoken by name buttons. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2) | Same-origin engine SUMS, then Renovate patch branch automerge, then the auto-release publishes a signed exe. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9) | A self-attested allowlist inside the release gate, invisible to the factory's suppression report. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No committed save, log or exe (`git ls-files`). `.unit-tmp/` is now ignored and excluded from export. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, SEC-F-9), needs_validation (SEC-F-10) | Untrusted code in a privileged workflow: `pull_request` only, read token, no secrets. Clean. Cache and artifact mixing: no caches or artifacts are passed between jobs, because release rebuilds from `GITHUB_SHA`. Clean. Automation identity overreach: SEC-F-8 (low, open). Build-to-promotion: the exe is hashed, attested and uploaded in one job. Clean. Signing policy: provenance exists, and JUHEND explains the checksum. Consumer-side attestation verification is not required for a children's download (SEC-F-6 low). |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deploy. The only deploy is a GitHub release (covered above). |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | partial | clean | Local untrusted input is save files: size-capped at 1 MB (iteration 1). New: one hover timer per `mouse_entered`, short-lived and token-checked, so no accumulation. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean (SEC-F-1 accepted) | Profiles are isolated per file (iteration 1). Deletion and quarantine are unchanged. Retention and threat analysis are part of the accepted SEC-F-1 risk. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP and no login. |
| CLIENT-SIDE.md | no | n/a | No browser code (web=false). |
| AI-AND-LLM.md | no | n/a | No model or agent feature in the product. |

## Exploitability (high or critical findings)
SEC-F-1 is the only high, and the human accepted it as a risk. It has no direct exploit path: it is a missing design
artefact, not a reachable bug. None of the open findings is high or critical.

## Strengths worth keeping
- The release is gated in the same run and on the same commit (`needs: [test, scan]`), with a single workflow and a
  single `gh release` path.
- The developer did not edit the factory scan copy or add `continue-on-error`. The workaround fails closed on
  INCOMPLETE and on any new finding.
- `override.cfg` is ignored, the shader cache is off, an `%APPDATA%` behavioural check runs in the release job, and
  local data is kept out of the export.
- Read-aloud never speaks child profile names, and logs mask names.

## Summary
Iteration 2 closes the release-gating gap (SEC-F-3/ARCH-1), and fixes SEC-F-4, SEC-F-5 and SEC-F-7. The scan is
VERIFIED and COMPLETE. Its only finding is the known factory false positive, and the CI Linux ID for it is correct by
computation. SEC-F-1 (no threat model) stays open as a high finding the human accepted for version 1 (B962569E), so I
do not escalate it again. Open follow-ups:
- medium: SEC-F-2 (engine origin plus patch automerge into the auto-release) and SEC-F-9 (CI triage allowlist not
  visible to the factory scan, and branch protection unverified)
- low: SEC-F-6, SEC-F-8, SEC-F-10 and SEC-F-11

No open critical or high finding. Verdict: pass.
