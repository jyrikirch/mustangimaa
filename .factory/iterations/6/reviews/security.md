# Security review: iteration 6 (requirements version 2, the new graphics)
Reviewer: security-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers the working tree on top of commit `a2bfc04` (nothing of iteration 6 is committed yet).

## Method (what you did, including commands run and tools that were unavailable)
- **Previous gate** (`iterations/5/approval.md`, PASS): no rework for security. Its follow-ups are SEC-F-1, 2, 6, 8, 9, 11 and 12.
- **Read in full:** ADR-004, ADR-005, the diffs of `ci.yml`, `install-godot.sh`, `sbom.mjs`, `export_presets.cfg`,
  `project.godot`, `src/core`, `main.gd`, `ui.gd`, `ASSETS.csv`, `LITSENTSID.txt`, `RUNBOOK.md` and `JUHEND.md`; also
  `profile_schema.gd`, `model_import.gd`, `prepare_models.py`, `stage.gd`, `bench.gd` and most of `pictures.gd`.
- **Searched, not read line by line:** the other new files under `src/game/` and `tools/art/`. I searched all of `src/` and the
  import and art scripts for file, process, network, deserialiser, dynamic-load and logging calls, and read the hits that
  could take outside input.
- **Downloaded model files:** checked file types, every glTF `uri`, embedded paths in the 16 FBX files, and the import settings.
- **Built exe** (the developer's local build, 165.9 MB): searched its bytes. I did not run it.
- **Tests I ran:**

  | Suite | Result |
  |---|---|
  | Lock | 26 of 26 files OK |
  | Unit | `63 tests, 0 failed checks` |
  | Acceptance (game and 3D) | `158 tests, 158 passed, 0 failed` |
  | Acceptance (static), with `MUSTANGIMAA_EXE` set | 34 tests, 32 pass, 0 fail, 2 skipped (NFR-008 and NFR-015, which need the display-run files) |
  | Lint | `checked 53 scripts, 0 with errors` |
  | Voice guard | `0 still silent placeholders` |

- **Decision log:** recomputed the hash chain: 162 records, 0 breaks.
- **Prompt injection:** searched source, tools, tests, texts, licence files, workflows and top-level documents for
  reviewer-directed text. Nothing found.
- **Unavailable or not done:**
  - GitHub: I did not check CI results or branch protection. The changed `ci.yml` has not run there.
  - The `override.cfg` check (SEC-F-11): the factory guard refused writing the test files to a scratch folder, and my role may
    write only this report. The finding stays open.

## Status of earlier security findings
| ID | Severity | Status now | Evidence |
|---|---|---|---|
| SEC-F-1 | was high | **Resolved** | `ADR-004-threat-model.md` covers saves, downloaded models and textures, build, signing and release page. I checked its main claims against the code (see A06). |
| SEC-F-2 | medium | Open; only the wrong script header is fixed | `install-godot.sh:18-26`, `renovate.json` |
| SEC-F-6 | low | Open, unchanged | `ci.yml` release job, `JUHEND.md:22-27` |
| SEC-F-8 | low | Open; the job now also parses the downloaded models | `ci.yml` release job |
| SEC-F-9 | medium | Open, unchanged | `.github/SCAN-TRIAGE.md` |
| SEC-F-11 | low, needs_validation | Open, unchanged | `test_project_settings.gd:7` |
| SEC-F-12 | low | Open, unchanged | `make_voice.py`, `post()` |

## Security review only: findings
One new finding (SEC-F-13, low). The others are carried over and re-checked.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh` checks the engine against `SHA512-SUMS.txt` from the same GitHub release as the archives. `renovate.json` auto-merges Godot patch versions, and every push to `main` is released. Medium, not high: it first needs a compromise of the official Godot release that stays unnoticed for 3 days. ADR-004 (threat 8) records it as open. | A compromised Godot patch release with matching sums passes `test` and `scan`, merges by itself after 3 days and is published in the attested exe. | - | Pin the SHA-512 of the editor and templates in the repository. Set `automerge: false` for `godotengine/godot`. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | The CI `--check-triage` accepts any ID in the project-owned `.github/SCAN-TRIAGE.md`. No test pins its content. | A merged change that adds a finding ID to the list together with vulnerable code passes the checks and is released. It needs write access or an inattentive merge. | - | Add a static test that pins the ID set to the two known IDs. Add CODEOWNERS for `.github/`. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | The `.sha256` file is published in the same release as the exe, and the provenance covers only the exe. `JUHEND.md` offers `gh attestation verify` as a second check. | Someone who can edit the release swaps both files, and the checksum still matches. Only the provenance check shows it. | - | Turn on immutable releases, or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM too. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml` release job: `contents: write`, `id-token: write` and `attestations: write` hold for the whole job, including the import of 30 downloaded model files and the run of the built exe. | Needs another flaw first (a parser flaw in Godot plus a crafted model merged to `main`, or SEC-F-2). Code in those steps could then request a signing token. | - | Split it into a read-only `build` job and a `publish` job. This matters more now that foreign model files are parsed there. |
| SEC-F-11 | low | needs_validation | CWE-15 | A08 | SMB-AI-8 | - | `test_project_settings.gd:7` checks only the value of `disable_project_settings_override`. ADR-004 (threat 11) relies on the setting working. | Defence in depth: planting `override.cfg` needs write access to the game folder, which already allows replacing the exe. | Missing fact: whether the exported exe ignores an `override.cfg` beside it. Safe check: put a copy of the exe in an empty folder with an `override.cfg` that sets a marker, run it headless and assert the marker has no effect. | Add that step next to `check-no-appdata.sh`. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py`, `post()` reads the response without a size limit, and no manifest of the generated voice files exists. ADR-004 does not mention the speech service or the voice files. | Development time only. A swapped voice file cannot be noticed in review. | - | Write a manifest with hashes and test it, cap the response size, and add one row on the speech service to ADR-004. |
| SEC-F-13 (new) | low | confirmed | CWE-353 | A08 / A03 | SMB-SUP-4 | - | `ASSETS.csv` says the Quaternius and ambientCG files are "unchanged", but no hash of the downloaded packs is recorded. `prepare_models.py --copy` takes whatever folder it is given. | A pack altered before the first commit could not be told from the original. My checks below found nothing suspicious, and git fixes the content once it is committed. | - | Record the SHA-256 of each downloaded archive in `ASSETS.csv` or ADR-004, and let `prepare_models.py` check it. |

## What I checked in the new parts
| Part | Result |
|---|---|
| glTF files | Every `uri` is a plain file name in the same folder or embedded data. No absolute path, `..` or web address. |
| FBX files | All 16 have the FBX signature. No embedded paths, web addresses or script names. |
| Import settings | All 30 models use only `res://tools/import/model_import.gd`, and `nodes/root_script=null`. That script opens no file or process and drops unlisted animations. |
| Exe contents | `src/tools/`, `tools/import`, `tests/acceptance` and `model_import`: 0 hits. The `glTF` and FBX sources are not inside in raw form, which supports ADR-004 threat 5. |
| Test hooks | `debug_set_bar` (`core.gd:683`) and `debug_place_player` (`world.gd:179`) do nothing outside debug builds. |
| `core_config` in `main.gd` | Can be set only by a script before the scene starts. No file, argument or environment variable reaches it. |
| Names from save files | The new stall signs and panels show them through `Label3D` and `Label`, which do not interpret markup. `profile_schema.gd` limits length and characters. |
| `load()` paths | Built from constants and values checked against the catalogue. |
| `OS.execute` | One call, `src/tools/pictures.gd:239`, with an argument array. It starts the same Godot program and is not in the exe. |
| CI change | Shorter time limits and a smaller download. Triggers, permissions, action pins and `needs: [test, scan]` are unchanged. A timeout fails the run. |

## Security review only: static scan results
Scan directory: `.factory/iterations/6/scans/review/` · `scan.mjs --verify` result: **VERIFIED** (run before and after my tests)
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/6/scans/review C:/Users/jyrik/Claude/projects/mustangimaa
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash 5cfc16fc6631 (2955 files).
semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 ran at their pinned versions with canaries detected. npm-audit is not
applicable (no `package-lock.json`).

Coverage gaps and suppressions judged:
- **20 files semgrep did not scan:** acceptable. I read the changed security-relevant ones (`ci.yml`, `install-godot.sh`,
  `prepare_models.py`, `graphics.test.mjs`, `supply-chain.test.mjs`).
- **GDScript:** semgrep opened 37 `.gd` files and reported nothing. I did not rely on that and searched the dangerous calls by hand.
- **2 semgrep engine warnings** (`curl-eval`, `gha-curl-pipe-shell` on `ci.yml`): acceptable. By hand: no step pipes a download into a shell.
- **trivy found 0 targets:** acceptable. There is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` keeps `minimumReleaseAge: "3 days"`.
- **`.factory` excluded:** acceptable (factory records).
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **4 inline markers:** acceptable. Three are the scanner's own code. `make_voice.py:88` is an HTTPS connection to a constant host
  with certificate checks on.
- **`ci-scan-*` findings:** none. `scan.mjs` and `scanners.json` in the project have the same SHA-256 as the factory copies.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive. Its CI allowlisting is reviewed in SEC-F-9. | `spawnSync` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. The file's sha256 `39952487f189…` equals the factory copy's. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/6/scans/review C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/6/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game without accounts. No network code (the SEC-002 test passes on the new files too). The parent gate is documented as a child lock (SEC-005). |
| A02 Security Misconfiguration | pass | `ci.yml` defaults to `contents: read` with `persist-credentials: false`. Test hooks are off in release builds and the new tools are not in the exe. Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No new package or addon. Actions pinned by commit SHA; SBOM and provenance steps present. Open: SEC-F-2 and SEC-F-9 (medium), SEC-F-13 (low). |
| A04 Cryptographic Failures | pass | gitleaks: 0 findings in 2955 files and 10 commits. TLS verification is on in `make_voice.py`. The game has no cryptography. |
| A05 Injection | pass | No shell, eval or object deserialiser in the shipped code. `load()` paths come from constants and checked values. |
| A06 Insecure Design | pass | ADR-004 is a current STRIDE-style model with trust boundaries and residual risks. I confirmed its claims on save parsing, network code, test hooks, exe contents and import scripts. One gap, the speech service (SEC-F-12); one claim unproven, `override.cfg` (SEC-F-11). |
| A07 Authentication Failures | n/a | The product has no authentication, by design. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | `profile_schema.gd` checks every field, drops unknown ones and caps files at 1 MB. The release needs `test` and `scan` in the same run. Open: SEC-F-2, 6, 9, 11, 12 and 13. |
| A09 Security Logging and Alerting Failures | pass | The new code writes nothing to the log. Existing messages hold no names (the SEC-004 test passes). An alert path is n/a for an offline game. |
| A10 Mishandling of Exceptional Conditions | pass | The installer uses `set -euo pipefail` and stops on a missing or wrong hash. Broken saves are quarantined. The picture command stops on a half-built world and after a frame limit. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added. The model tool uses only the Python standard library. The GitHub actions are unchanged. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. The benchmark's player "Mari" is made up. |
| SMB-AI-3 No security control disabled to make things work | pass | No check was removed from CI. Shorter time limits fail closed. |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. The rules stay in `src/core`; the 3D view only shows them. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO or FIXME in `src/`. Both debug hooks are off in release builds, and the tools are left out of the exe. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | `sha512sum -c`, `ssl.create_default_context()` and `attest-build-provenance` are used as documented. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | Both `debug_*` functions, all `load()` calls and all process calls were checked. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | All suites ran with real assertions. The SEC-008 test only looks for keywords and length, so I judged ADR-004 by reading it. Still missing: a test that pins `SCAN-TRIAGE.md` (SEC-F-9) and an `override.cfg` engine test (SEC-F-11). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check: **OK** (all 9 files). I ran `sha256sum -c SHA256SUMS`, which does the same check as `shasum -a 256 -c`.
| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | JSON-only saves, plain-text labels, argument arrays. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user. The parent gate is a child lock by requirement. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | Model references stay in their folder. The CI archives are unpacked only after the hash check. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. |
| ATTACK-CLASSES.md: Business logic | yes | clean | The core changes only add a `cause` field and the read-only `care_action()`. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The benchmark and picture commands use a made-up player in a temporary folder. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2, SEC-F-8) | Same-origin hash list, then patch automerge, then automatic release. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, SEC-F-12, SEC-F-13); needs_validation (SEC-F-11) | The CI allowlist, voice files and packs without hashes, and the unproven `override.cfg` setting. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets, debug routes, or tracked saves and logs. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, SEC-F-6, SEC-F-8, SEC-F-9, SEC-F-13) | Pull-request runs have a read-only token. The release rebuilds from the pushed commit and restores no cache or artifact. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment. Only the CI permissions apply (SEC-F-8). |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | Save files are capped at 1 MB. Models are fixed in the repository and never read from the player's folder. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean | Save format, deletion and retention are unchanged. |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12). No model or agent in the product. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (`web=false`). |

## Exploitability (high or critical findings)
There is no high or critical finding.

## Strengths worth keeping
- Foreign model files are parsed only on the developer's PC and in CI, never on a player's PC.
- The threat model names what is left over for each threat instead of claiming everything is solved.
- The new tools are excluded from the exe, and the exe confirms it.

## Summary
The new graphics add about 18 MB of downloaded files and much new view code, but no new way for outside data to reach the game.
The missing threat model (SEC-F-1), accepted only for version 1, is now written, so no high finding is left. The review scan is
VERIFIED and COMPLETE, and its one finding is the known false positive.

Open: SEC-F-2 and SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-11, SEC-F-12 and SEC-F-13 (low).

For the gate:
- The changed `ci.yml` and `install-godot.sh` have not run on GitHub, and the `release` job never has. The merge should wait for
  green `test` and `scan` checks, and signing and publishing stay unproven until the first merge.
- Most of iteration 6 is still untracked. The commit must include the new files, or CI builds something else than what was reviewed.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
