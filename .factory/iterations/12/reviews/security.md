# Security review: iteration 12 (requirements version 6)
Reviewer: security-reviewer · Date: 2026-12-28 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers commit `820c906` (branch `iteration-12`, draft pull request 7), scan tree `816f83b24bef`,
game hash `19137ff66c8cc2fbef49b6083be4ba537b565cb1b082a0b86fe46462f411fade`,
exe SHA-256 `29145af918d2c0342d89d0475a2faf45f299f3f5df4c58af74f63a584a51d81b`.

## Method (what you did, including commands run and tools that were unavailable)
- **Previous gate** (`iterations/11/approval.md`, PASS): no rework for this role. It carries SEC-F-18 on with one comparison to make; see the findings.
- **Read:** the whole diff of the game code, check scripts, guide, unit tests, lock and changed locked tests since iteration 11 (21 files outside `.factory/`).
  Also `ci.yml`, `SCAN-TRIAGE.md`, ADR-004, `game_log.gd`, `profile_store.gd`, `profile_schema.gd`, the new `test_fr032_turning_view.gd`, and parts of `main.gd`,
  `farm_map.gd` and `walker.gd`.
- **Read in part:** `test_fr004_view.gd` and `test_fr020_distance.gd` (their assertions, not every line) and the dev report.
- **Not read again, because git shows no change since iteration 11:** `.github/`, `release/`, `tools/release/plan.mjs`, `renovate.json`, `project.godot`,
  `export_presets.cfg`, `assets/`, `i18n/`, ADRs. For these I rely on my earlier reviews.
- **Searched `src/`** for network, process, deserialiser, rich text and dynamic code calls. The only process call is in `src/tools/pictures.gd`, which is not in the exe.
- **Tests I ran**, in a fresh clone of the commit in the scratch folder unless noted:

  | Suite | Result |
  |---|---|
  | Lock (in the project) | 45 of 45 `OK`; git tracks 46 files there, the lock included |
  | Lint | `checked 70 scripts, 0 with errors` |
  | Unit | `113 tests, 0 failed checks`; node tests 7 of 7 |
  | Acceptance (game, 3D, screens) | `258 tests, 258 passed, 0 failed` |
  | Acceptance (static) with the delivered exe | 54 passed, 0 failed, 2 skipped (benchmark and pictures not passed in) |
  | Delivered exe, `check-export.sh` | `1254 texts, 80 screens looked at, 0 faults`; starts and ends without an error |
  | Delivered exe, `check-no-appdata.sh` | nothing written to `%APPDATA%` or `%LOCALAPPDATA%` |
  | Release rules, `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet" |

- **GitHub CI on this commit** (run 52391068195): `test` and `scan` passed; `plan` and `release` skipped, as they should be on a pull request.
- **Delivered exe:** no hits for `src/tools`, `tests/unit`, `tools/ci`, `approvals.json` or this PC's user folder (control: `src/core/core` is found).
- **Decision log:** hash chain recomputed: 308 records, 0 breaks.
- **gitleaks over `.factory/`**, which the shared scan leaves out: no leaks.
- **Prompt injection:** a keyword search in code, tests, guides and texts for words aimed at a reviewer found only the known scan markers and triage list.
- **Independence:** I opened no other review of this iteration. I read the decision log, including the orchestrator's and developer's records.
- **Not done:**
  - Branch protection: the guard refused the GitHub API.
  - SEC-F-18: the CI log does not hold the rule and file counts.
  - Sign-off hash: left to the gate.
- **Refused commands:** the guard also stopped several combined commands. I repeated the checks as separate read-only commands or in the scratch clone.

## Status of earlier security findings
| ID | Severity | Status now | What I found in iteration 12 |
|---|---|---|---|
| SEC-F-20 | low | **Closed** | One `awk` reads the whole log. I tried the filter: a real error before 200,000 allowed lines gives 1, only allowed lines give 0, a missing file gives 2, which also stops the check. A unit test forbids `\| grep -q` in both scripts. |
| SEC-F-2, SEC-F-9 | medium | Open, unchanged | - |
| SEC-F-18 | low, needs_validation | Open | Same difference again: CI 0 findings, Windows 1. |
| SEC-F-6, 8, 12, 13, 15 | low | Open, unchanged | - |

## Security review only: findings
There is no new finding. All of these are carried over.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh`: the engine is checked against `SHA512-SUMS.txt` from the same GitHub release as the archives. Small engine updates merge and are released by themselves (user decision FAAFEA1A; ADR-004, threat 8). | A compromised Godot patch release with matching sums, unnoticed for 3 days, passes `test` and `scan` and goes out in the attested exe. Medium: it needs a compromise of the official Godot release. | - | Compare the hashes with a second source, or record them in the repository when the update is proposed and compare again at release time. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | `ci.yml`, job `scan`: with findings, `--check-triage` accepts any ID in the project-owned `.github/SCAN-TRIAGE.md`. | A merged change that adds a finding ID to the list together with vulnerable code passes the checks. It needs write access or an inattentive merge. | - | Pin the ID set in a static test and add CODEOWNERS for `.github/` and `release/`. If SEC-F-18 shows that CI never needs the list, remove that branch of the step. |
| SEC-F-18 | low | needs_validation | CWE-1059 | A03 | SMB-SUP-5 | SCAN-133d25ca | CI run 52391068195: `SCAN COMPLETE: findings=0`. The review scan of the same commit finds 1. `SCAN-TRIAGE.md` expects it on Linux as SCAN-20b54c78. | If the Linux run covers fewer files or rules, a flaw could pass CI. The Windows scans would still catch it before a gated merge, but not in a Renovate merge. | Missing fact: how many rules and files the CI run covered. Safe check: open the summary page of run 52391068195 and compare it with 695 rules and 1643 files. | If the numbers match, note the platform difference in `SCAN-TRIAGE.md`. If not, report it to the owner of the factory scan. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml`, job `release`: `contents`, `id-token`, `attestations` and `issues` are writable for the whole job, also while the project is imported and the built exe is started twice. | Needs another flaw first (a parser flaw in Godot plus a crafted file, or SEC-F-2). Code in those steps could then request a signing token. | - | Split it into a read-only `build` job, a `publish` job and a small issue job. |
| SEC-F-13 | low | confirmed | CWE-353 | A08 / A03 | SMB-SUP-4 | - | `assets/ASSETS.csv` has no hash for the 3D models and the two ground textures. | A model altered before the first commit could not be told from the original. Git fixes the content after that. | - | Record the SHA-256 of each downloaded model pack and texture and let `prepare_models.py` check it. |
| SEC-F-15 | low | confirmed | CWE-345 | A08 | SMB-OWASP-5 | - | `plan.mjs`, `missing()`: `by` must be the text "human" and `decision_id` any non-empty text. ADR-004 row 10a accepts this. | A yes with a made-up decision ID is merged, and CI releases it. | - | Require that the ID exists in `.factory/decisions.jsonl` with actor `human`. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | `ci.yml`, job `release`: the `.sha256` file is in the same release as the exe, and `subject-path` covers only the exe, not the SBOM or `release.json`. | Someone who can edit releases swaps exe and checksum together, or changes the `release.json` of a withdrawn release so that the rules no longer recognise it. | - | Turn on immutable releases or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM and `release.json` too. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py`: the answer of the speech service is read without a size limit, and no manifest of the voice files exists (ADR-004 row 7d says so). | Development time only. A swapped voice file cannot be noticed in review. | - | Write a manifest with hashes and test it, and cap the response size. |

## What I checked in the changed parts
| Part | Result |
|---|---|
| Keys, D-pad and stick (`main.gd`, `_farm_walk`) | Input goes through the engine's named actions into a direction only. Walking still needs the farm screen, no trip, no care and no menu focus, and `world.walk` checks screen, riding and trip again. |
| Walking into places | `walker.gd` and the core's `arrive_on_foot` are unchanged, so turning the view gives no new way through a fence or into a locked course. |
| Turning (`view_turn.gd`) | Pure numbers. A frame time of 0 does nothing; the number of small steps follows the frame time. No file, text or outside data. |
| Camera (`follow_camera.gd`, `buildings.gd`) | Loops have a fixed step and a fixed end. The building outlines come from models inside the exe. |
| Chewing (`place_sounds.gd`) | Two more fixed file names from `res://`. Silent players are freed, so they do not pile up. The parent's volume still applies through the bus. |
| Save files | The save, schema and log code is unchanged. The new code stores nothing and logs nothing. |
| `check-export.sh`, `check-no-appdata.sh` | The clean-up removes only the folder that `mktemp` just made: the variable is quoted, and the script stops before the clean-up is set when `mktemp` fails. After both ran, no copy of the exe was left. |
| `check_export.gd` | Stricter: it now always runs the game and fails under 60 screens. |
| Locked tests | Two old tests and the README changed. Human decision DD346052 allows exactly these. The new versions ask for behaviour of version 6 and are not weaker. |

## Security review only: static scan results
Scan directory: `.factory/iterations/12/scans/review/` · `scan.mjs --verify` result: **VERIFIED**
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify .factory/iterations/12/scans/review .
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash 816f83b24bef

Coverage gaps and suppressions judged:
- **29 files listed as not scanned:** acceptable, and the list is partly wrong. `raw/semgrep.json` shows that `ci.yml`, `scan.mjs`, `scanners.json`, `plan.mjs`,
  `approvals.json` and the shell scripts were scanned.
- **Test files that semgrep skips by default:** only `export_check.test.mjs` changed. I scanned it and `release.test.mjs` with `p/default`, `p/javascript`, `p/nodejsscan` and
  `p/secrets`, suppressions off. One hit, the known one in `release.test.mjs:265`: a regular expression built from the project's own `export_presets.cfg`, in a test only.
- **2 semgrep errors:** acceptable. Two "curl into a shell" rules could not run on `ci.yml`. I read that file; no step pipes a download into a shell.
- **trivy found 0 targets:** acceptable. There is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` is unchanged and keeps 3 days.
- **`.factory` excluded from the scan:** acceptable; my own gitleaks run over it found nothing.
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **5 inline markers:** acceptable, none new. Three are the scan script's own code; `plan.mjs:95` compares two public hashes; `make_voice.py:88` uses HTTPS with a TLS context.
- **`ci-scan-*` findings:** none. `scan.mjs` and `scanners.json` have the same SHA-256 as the factory copies. The result in CI differs: SEC-F-18.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive | `spawnSync` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. The file's sha256 `39952487f189…` equals the factory copy's. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage .factory/iterations/12/scans/review .factory/iterations/12/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game without accounts; no network call in `src/`. Parent gate and deletion are unchanged. The new walking code keeps the checks of screen, riding and trip. |
| A02 Security Misconfiguration | pass | `ci.yml` is unchanged: `contents: read` by default, `persist-credentials: false`. The exe holds no tools or tests. Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No package, action, addon or asset added. Actions pinned by commit SHA; SBOM and provenance steps present. Open: SEC-F-2, SEC-F-9 (medium), SEC-F-13, SEC-F-18 (low). |
| A04 Cryptographic Failures | pass | gitleaks: 0 findings in files, history and `.factory/`. The product has no secrets or keys; no cryptographic code changed. |
| A05 Injection | pass | No shell, eval or object deserialiser in the shipped code. The new code takes no text from outside; new file names are fixed. Shell variables are quoted. |
| A06 Insecure Design | pass | ADR-004 is present and still fits: no new outside file, network function or release path. It asks for a look at each new requirements version. I did that here; a line with version 6 in the ADR would record it. |
| A07 Authentication Failures | n/a | The product has no authentication, by design. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | A release needs a yes bound to the game hash, or the small-update rule; the rules answer `hold`. Save files still go through the strict schema. Open: SEC-F-2, 6, 9, 12, 13, 15. |
| A09 Security Logging and Alerting Failures | pass | No log line added or changed; names are still masked. |
| A10 Mishandling of Exceptional Conditions | pass | SEC-F-20 is closed. The export check now also fails when too few screens were seen. No horse in a box, or no open player, gives silence, not an error. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added; node tests import only `node:` modules. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. `approvals.json` is still empty, so nobody wrote a yes for the user. |
| SMB-AI-3 No security control disabled to make things work | pass | No new suppression and no `continue-on-error`. `\|\| true` stands only in the clean-up of temporary folders. |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. The core checks names, deletion and access to places; the release rules run in CI. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO, FIXME or HACK in `src/`, `tools/` or `tests/`. No new `debug_*` function. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | The engine calls exist and work: every suite ran in the clone, on GitHub and in the exe. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | The pipe into `grep -q` and the left-over copy were fixed in both exe scripts, and a test covers both. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | The new tests send real key events and measure camera, path and loudness; several also fail when nothing was tried. The test for SEC-F-20 reads the script text only, so I ran the filter myself. Missing: a made-up decision ID (SEC-F-15), a pin on `SCAN-TRIAGE.md` (SEC-F-9). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check: **OK**. `sha256sum -c SHA256SUMS` (the same check as `shasum -a 256 -c`): all 9 files `OK`.
I read `ATTACK-CLASSES.md`, the supply chain, resource, data and cloud guides in full, and the first 120 lines of the AI guide.

| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | No outside text reaches the new code. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user. The parent gate is a child lock by requirement. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | No new outside file. Temporary folders are fresh and are removed. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. |
| ATTACK-CLASSES.md: Business logic | yes | clean | A key held through pause, parent gate, trip or care moves nobody while the game is stopped and skips no step. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The new code shows, stores and logs no personal data. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2, SEC-F-8) | A bad engine release together with the wide rights of the release job. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, 12, 13, 15); needs_validation (SEC-F-18) | Differences between what is recorded or reported and what is checked. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets, debug routes or dynamic code in the shipped source. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, 6, 8, 9, 13, 15); needs_validation (SEC-F-18) | Release path unchanged. Branch protection was not checked. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment. CI permissions: SEC-F-8. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | New work per frame has fixed bounds and does not depend on save files. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean | Save, backup and deletion code is unchanged. |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12). No model or agent in the product. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (`web=false`). |

## Exploitability (high or critical findings)
There is no high or critical finding.

## Strengths worth keeping
- The view and the sound are plain calculations with no file, text or network access.
- `world.walk` repeats the checks of the caller, so a mistake in the key handling cannot move a character during a trip or a ride.
- The fix of the check scripts was made in both places and has a test.

## Summary
This round changes how the camera turns and how loud the horses chew. It gives outside data no new way into the game and does not touch saving, logging, dependencies or the
release path. There is no new finding, and SEC-F-20 is closed. The review scan is VERIFIED and COMPLETE, and its one finding is the known false positive.

Open: SEC-F-2 and SEC-F-9 (medium); SEC-F-6, 8, 12, 13, 15 and 18 (low). None needs a change before the human is asked.

For the gate:
- Check the branch protection, and the summary page of CI run 52391068195 for SEC-F-18.
- Pull requests 1 to 6 are closed; only number 7 is open, as a draft.
- `plan`, `release` and the issue step have not run on GitHub for this version either; they are skipped on a pull request.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
