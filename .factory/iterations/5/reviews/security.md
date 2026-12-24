# Security review: iteration 5
Reviewer: security-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 open (SEC-F-1 high is a risk the human accepted for version 1, decision B962569E) · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- Read the iteration 4 gate (`.factory/iterations/4/approval.md`, PASS). It assigns no rework item to security, only
  follow-ups: SEC-F-1 (accepted), SEC-F-2, SEC-F-9, SEC-F-12, SEC-F-6, SEC-F-8, SEC-F-10 and SEC-F-11.
- Read the iteration 5 dev report and the full working-tree diff against `e6a3832`, and the merge commit itself (it
  adds only `LICENSE`). Outside `.factory/` the changes are:
  - `tools/ci/install-godot.sh`
  - `tools/release/sbom.mjs`
  - `tools/voice/make_voice.py` (one docstring line)
  - `assets/ASSETS.csv`, `LITSENTSID.txt`, `JUHEND.md`, `RUNBOOK.md`
  - `tests/acceptance/static/content.test.mjs` and `tests/acceptance/.lock`
- `git diff --name-only HEAD -- .factory/requirements src project.godot export_presets.cfg .github renovate.json` is
  empty. The game code, CI workflow, scan copy, Renovate and export presets are unchanged.
- **Installer trace** (`tools/ci/install-godot.sh`):
  - Both archives are still checked with `sha512sum -c` (lines 18-22) before the first extraction (line 28). Under
    `set -euo pipefail`, a missing SUMS line or a wrong hash stops the script. The fix did not weaken this.
  - `tar.exe` is called by its path under `$SYSTEMROOT/System32`, not looked up on `PATH`, so a file in the download
    folder cannot replace it.
  - The `godot` launcher uses `exec` and quotes `"$@"`. `$ver` comes only from the pinned `GODOT_VERSION`; Renovate's
    pattern allows only digits and dots before `-stable`.
  - With `exec`, the exit status is that of the console build, so a failing test still fails CI. I checked the same
    pattern with this PC's own bash launcher for Godot: a missing script gave rc=1 and the green unit suite rc=0.
- **Locked test change** (`content.test.mjs:59-61`): the exception needs both `path === 'voice/'` and
  `license === 'CC-BY-NC-SA-4.0'` exactly, so no other asset can use it. It matches human decision 776DBE82.
- **SBOM:** `node tools/release/sbom.mjs project.godot 4.8-stable` (a stand-in file for the exe) lists every asset
  licence as an SPDX `id`, including `CC-BY-NC-SA-4.0` for `assets/voice/`.
- **Unchanged product code, sampled again:** save files are untrusted input. `profile_store.gd` caps them at 1 MB, and
  `profile_schema.gd` parses plain JSON, checks every field and drops unknown ones. `game_log.gd` masks names, strips
  CR/LF and rotates at 1 MB. A search of `src/` for `OS.execute`, `shell_open`, `create_process`, `str_to_var`,
  `bytes_to_var`, `Expression.new`, `HTTPRequest` and `HTTPClient` found nothing.
- **Tests I ran:**
  - unit: `==== Unit tests: 46 tests, 0 failed checks ====`, rc=0
  - `node --test tests/acceptance/static/`: tests 27, pass 26, fail 0, skipped 1 (NFR-007, release job only)
  - `sha256sum -c tests/acceptance/.lock`: 0 lines not OK
  - I did not run the game acceptance suite; no game code changed.
- `decisions.jsonl`: I recomputed the hash chain: 117 records, 0 breaks.
- **Prompt injection:** searched tracked files outside `.factory` for reviewer-directed text. Nothing found.
- **Unavailable:**
  - The GitHub API: my `gh` command was refused by the factory guard, and I did not retry it. CI results and branch
    protection below come from `decisions.jsonl` and `state.json`, not from my own observation.
  - A GitHub `windows-2025` runner. The fixed installer has not run on one yet.
  - A container runtime (not needed, there is no image).

## Status of earlier security findings
| ID | Iteration 4 | Status now | Evidence |
|---|---|---|---|
| SEC-F-1 | high (risk accepted, B962569E) | **Open, risk accepted** for version 1. No new data flow. | `.factory/adr/` has ADR-001..003 only |
| SEC-F-2 | medium | Open. The installer changed, but the trust root did not. | `install-godot.sh:17-22` |
| SEC-F-6 | low | Open, unchanged | - |
| SEC-F-8 | low | Open, unchanged | `ci.yml` unchanged |
| SEC-F-9 | medium | Open, partly mitigated: `test` and `scan` are recorded as required checks on `main` (7E203B08). The allowlist is still not pinned by a test and there is no CODEOWNERS. | `.github/SCAN-TRIAGE.md` unchanged |
| SEC-F-10 | low, needs_validation | **Resolved** on recorded evidence: the `scan` job passed on the real Linux runner in run 51534752718 (1697D304). With the known finding present, a pass needs the Linux ID to match the triage file. I did not see the run myself. | `decisions.jsonl` 1697D304, `ci.yml` scan job |
| SEC-F-11 | low, needs_validation | Open, unchanged | - |
| SEC-F-12 | low | Open, unchanged (only a docstring line changed) | `git diff HEAD -- tools/voice` |

## Security review only: findings
There is no new finding in iteration 5. These are the open findings carried over.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-1 | high | confirmed | CWE-1059 / CWE-657 | A06 | SMB-APP-4 | - | `.factory/adr/` holds only ADR-001..003, so there is no STRIDE-lite model. The game stores children's names and progress. **The human accepted this risk for version 1 (B962569E)**, so it does not count as open for this verdict. | No direct path. The trust boundaries are not written down: the USB save folder, the exe folder, the CI engine download and the development-time TTS service. | - | Write `ADR-004-threat-model.md` before version 2. |
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh:17-22` checks the engine against `SHA512-SUMS.txt` fetched from the same GitHub release as the archives. `renovate.json` auto-merges Godot patch versions, and `ci.yml` releases every push to `main`. The script's header (lines 5-6) says the version is moved "only by a reviewed Renovate pull request", which is not true for patch versions. | A compromised upstream Godot patch release with matching SUMS passes `test` and `scan`, auto-merges after 3 days and is published in the attested children's exe. | - | Pin the editor and template SHA-512 in the repository. Set `automerge: false` for `godotengine/godot`. Correct the header. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | The CI `--check-triage` accepts any ID listed in the project-owned `.github/SCAN-TRIAGE.md`. No static test pins its content, and there is no CODEOWNERS file. Its "Confirmed by" text still says iteration 1 for the Linux ID. | A merged change that adds a finding ID to the allowlist together with the vulnerable code passes the required checks and is released. It needs write access or an inattentive merge. | - | Add a static test that pins the ID set to the two known IDs. Correct the note. Add CODEOWNERS for `.github/`. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py` reads the response without a size cap (`resp.read()` in `post()`) and writes no manifest of the generated files. The listening check is still open (iteration 4 merge condition 6). | Development time only. A swapped `.ogg` cannot be noticed in review. | - | Write a manifest with hashes and test it, cap the response size, record the listening check. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | The `.sha256` file is published in the same release as the exe, and the provenance covers only the exe (`ci.yml` release job). | Someone who can edit the release swaps both files, and the checksum check in `JUHEND.md` still passes. Only `gh attestation verify` would show it. | - | Turn on immutable releases, or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM too. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml` release job: `contents: write`, `id-token: write` and `attestations: write` hold for the whole job, including the steps that run Godot and the built exe. | Needs another flaw first (for example SEC-F-2): code in those steps could request a signing token. | - | Split it into a read-only `build` job and a `publish` job. |
| SEC-F-11 | low | needs_validation | CWE-15 | A08 | SMB-AI-8 | - | The unit test asserts only the value of `disable_project_settings_override`, not the engine's behaviour. | Defence in depth: planting `override.cfg` needs write access to the game folder, which already allows replacing the exe. | Missing fact: whether the exported exe ignores an `override.cfg` beside it. Safe check: in the release job, run a copy of the exe with a marker `override.cfg` and assert the marker has no effect. I could not run it: no built exe is present, and this role may not write one. | Add that step next to `check-no-appdata.sh`. |

## Security review only: static scan results
Scan directory: `.factory/iterations/5/scans/review/` · `scan.mjs --verify` result: **VERIFIED**
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify .factory/iterations/5/scans/review .
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash 45c1be125a1a (commit e6a38325d82c, 2777 files).
semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 all ran at their pinned versions with canaries detected. npm-audit
is not applicable (no `package-lock.json`).

Coverage gaps and suppressions judged:
- **18 files semgrep did not scan:** acceptable. Four of them changed in this iteration (`install-godot.sh`, `sbom.mjs`,
  `make_voice.py`, `content.test.mjs`), and I read those changes by hand. The other files are unchanged. GDScript is
  outside semgrep's languages, and none changed.
- **2 semgrep engine errors** (`curl-eval` and `gha-curl-pipe-shell` on `ci.yml`): acceptable. Semgrep tries to parse the
  PowerShell checksum step as Bash. I read `ci.yml` by hand: no step pipes a download into a shell.
- **trivy found 0 targets:** acceptable, because there is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` keeps `minimumReleaseAge: "3 days"`.
- **`.factory` excluded:** acceptable (factory records).
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **4 inline markers:** acceptable. 3 are in the factory's `scan.mjs`. 1 is in `make_voice.py`, on an HTTPS connection to
  a constant host with `ssl.create_default_context()`, which verifies the certificate.
- **CI allowlist `.github/SCAN-TRIAGE.md`** (the scan does not list it as a suppression): both entries are the same known
  false positive, see SEC-F-9.
- **`ci-scan-*` findings:** none.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive. Its CI allowlisting is reviewed in SEC-F-9. | `spawnSync(cmd, args, {...})` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. The file is unchanged in git, and its sha256 `39952487f189…` is the value the iteration 4 gate recorded as identical to the factory copy. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage .factory/iterations/5/scans/review .factory/iterations/5/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game with no accounts and no network code in `src/`. The math and parent gates are unchanged since iteration 4. |
| A02 Security Misconfiguration | pass | `ci.yml` is unchanged: `contents: read` by default and `persist-credentials: false`. Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No dependency added. `tar.exe` is part of Windows and is called by its System32 path. Actions are pinned by commit SHA. The hash check still comes before extraction. Open: SEC-F-2 and SEC-F-9 (medium). |
| A04 Cryptographic Failures | pass | No cryptography changed. gitleaks: 0 findings in 2777 files and 8 commits. TLS verification is on in `make_voice.py`. |
| A05 Injection | pass | The launcher quotes its arguments, and `$ver` is a pinned value. No shell, eval or object deserialisation in `src/`. |
| A06 Insecure Design | fail (risk accepted) | No threat model: SEC-F-1, accepted for version 1 (B962569E). |
| A07 Authentication Failures | n/a | The product has no authentication, by design. The parent gate is documented as a child lock. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | Save files are validated field by field. The release needs `test` and `scan` in the same run and attests the exe. Open: SEC-F-2, SEC-F-6, SEC-F-9, SEC-F-11, SEC-F-12. |
| A09 Security Logging and Alerting Failures | pass | `game_log.gd` masks names, strips line breaks and caps the size. An alert path is n/a for an offline game. |
| A10 Mishandling of Exceptional Conditions | pass | The installer fails closed (`set -euo pipefail`), and the launcher passes on the exit status. Broken saves are quarantined and the backup is used. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added; the project has no package manifest. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. No `.env`, key, credential or exe file is tracked. |
| SMB-AI-3 No security control disabled to make things work | pass | The CI fix kept both hash checks and added no suppression. The licence test was narrowed for one exact entry with human permission (776DBE82). |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. The game's rules are enforced in `src/core`, which is unchanged. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO, FIXME or HACK in `src`, `tools`, `tests` or `.github`. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | `sha512sum -c`, `ssl.create_default_context()` and `attest-build-provenance` are used as documented. `CC-BY-NC-SA-4.0` is a valid SPDX ID. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | No other project script uses `unzip` without a fallback (the factory's scanner installer has one), and nothing still calls `godot.exe`. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | The changed licence test still rejects every other licence and path. Still missing: a test that pins `SCAN-TRIAGE.md` (SEC-F-9) and an `override.cfg` engine test (SEC-F-11). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check (`shasum -a 256 -c SHA256SUMS`): **OK** (all 9 files)
| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | Installer arguments are quoted; no new sink in the game. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user; gates unchanged. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | Archives are extracted only after the hash check. Save IDs come from file names in the save folder, not from file content. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | Unchanged. |
| ATTACK-CLASSES.md: Business logic | yes | clean | No game code changed; iteration 4 traced the walk, mount and gate rules. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The product sends nothing. The voice tool sends only the game's own texts. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2) | Same-origin hash list, then patch automerge, then automatic release. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, SEC-F-12) | The CI allowlist and the voice files without a manifest. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets, debug routes or tracked saves and logs. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, SEC-F-6, SEC-F-8, SEC-F-9) | Pull-request runs have a read-only token and no secrets. The release rebuilds from the pushed commit and uses no shared cache. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment; only the CI permissions apply (SEC-F-8). |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | Save files and logs are capped at 1 MB. The game is not a shared service. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean (SEC-F-1 accepted) | Profile deletion removes the main, backup and temporary files. `.rikutud` files are kept by design, and the settings text says so (SEC-006). |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12); no model or agent in the product. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (web=false). |

## Exploitability (high or critical findings)
SEC-F-1 is the only high finding, and the human accepted it for version 1. It is a missing design document with no direct
exploit path. There is no critical finding.

## Strengths worth keeping
- The CI fix kept the hash check in front of extraction and used a tool already in Windows instead of a new download.
- The licence exception in the locked test is limited to one exact path and licence, and it names the human decision.
- Save files are treated as untrusted input, with strict field checks and a size limit.

## Summary
Iteration 5 repairs the CI installer and corrects the voice licence records. No game code, workflow or dependency
changed. The review scan is VERIFIED and COMPLETE, and its one finding is the known false positive.

There is no new finding. SEC-F-10 is resolved on recorded evidence. Still open:
- SEC-F-1 (high), risk accepted for version 1
- SEC-F-2 and SEC-F-9 (medium)
- SEC-F-6, SEC-F-8, SEC-F-11 and SEC-F-12 (low)

For the gate:
- The fixed installer has not run on GitHub yet, so the merge should wait for green `test` and `scan` checks on this
  iteration's commit.
- The voice licence is a legal risk the human accepted (389EC9B3), not a security finding.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
