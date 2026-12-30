# Security review: iteration 14 (requirements version 6)
Reviewer: security-reviewer · Date: 2026-12-29 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers commit `ea47674` (branch `iteration-14`, draft pull request 9), scan tree `40b18a1c0cec`,
game hash `bf2adabfc2fe1c39e50a5d00e6507885649f6d0e3dfa9e05cf2ccbc6a20eac2b`,
exe SHA-256 `293259c9f706d71a8144318963791aa852afc37fc6136b5dbbe5bbfa7b12390c`.

## Method (what you did, including commands run and tools that were unavailable)
- **Previous gate** (`iterations/13/approval.md`, PASS): no rework for this role. It carries my open findings on.
- **Read:** the whole diff since the commit reviewed in iteration 13 (`9e4c867`): five game files and one unit test. In full: `walker.gd`, `follow_camera.gd`,
  `view_turn.gd`, ADR-004, `ci.yml`, `renovate.json`, `SCAN-TRIAGE.md`, `approvals.json`, `install-godot.sh`, `install-pinned-scanner.sh`, both exe check
  scripts, the dev report. In part: `world.gd`, `farm_map.gd`, `plan.mjs`, `make_voice.py`, `scan.mjs`.
- **Not read again, because git shows no change since `9e4c867`:** the save, log and parent-gate code, the rest of `tools/`, `assets/`, `i18n/`,
  `project.godot`, `export_presets.cfg`, the other ADRs and the locked tests. For these I rely on my earlier reviews. I did not read the requirements again.
- **Searched `src/`** for network, process, deserialiser, rich text, dynamic code and `debug_` calls. The only process call is in `src/tools/pictures.gd`,
  which is not in the exe.
- **Tests I ran**, in the project folder:

  | Suite | Result |
  |---|---|
  | Lock | 45 of 45 `OK` |
  | Lint | `checked 70 scripts, 0 with errors` |
  | Unit | `118 tests, 0 failed checks`; node tests 7 of 7 |
  | Acceptance (game, 3D, screens) | `258 tests, 258 passed, 0 failed` |
  | Acceptance (static) with the delivered exe, benchmark and pictures | 56 passed, 0 failed, 0 skipped |
  | Delivered exe, `check-export.sh` | `1254 texts, 80 screens looked at, 0 faults`; `The exe starts and ends without an error.` |
  | Delivered exe, `check-no-appdata.sh` | nothing written to `%APPDATA%` or `%LOCALAPPDATA%` |
  | Release rules, `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet", with the game hash above |

- **GitHub CI on this commit** (run 52476280131): `test` and `scan` passed; `plan` and `release` skipped, as they should be on a pull request.
- **Delivered exe:** no hits for `src/tools/pictures`, `tests/unit`, `tools/ci/`, `approvals.json` or this PC's user folder (control: `src/core/core` is found).
- **gitleaks over `.factory/`**, which the shared scan leaves out: no leaks.
- **Extra semgrep run** on the six changed files with `p/default` and `p/secrets`, suppressions off: 49 rules, 0 findings. It says little about GDScript
  logic; for the changed code the manual reading is the real evidence.
- **Prompt injection:** a keyword search in code, tests, guides, texts and the dev report found no text that tries to steer a reviewer.
- **Independence:** I opened no other substantive review of this iteration, only the UI stub.
- **Blocked by the guard, three commands:**
  - one that combined the scan verification with other commands; I then ran the prescribed command alone;
  - one that wrote a test log outside my folder; I ran the tests without a log;
  - one that asked the GitHub API for the branch protection. I did not try another way: **branch protection is not checked**, left to the gate.
- **Also not done:** a fresh clone (CI ran on a clean checkout); the whole hash chain of the decision log (I checked only its newest link, which was right);
  the sign-off hash; playing the game.

## Status of earlier security findings
| ID | Severity | Status now | What I found in iteration 14 |
|---|---|---|---|
| SEC-F-2, SEC-F-9 | medium | Open, unchanged | The files concerned did not change. |
| SEC-F-18 | low, needs_validation | Open | Same difference again: CI 0 findings, Windows 1. |
| SEC-F-6, 8, 12, 13, 15 | low | Open, unchanged | The files concerned did not change. |

## Security review only: findings
SEC-F-21 is new. It is about a document and is not caused by this round. The others are carried over.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh`: the engine is checked against `SHA512-SUMS.txt` from the same GitHub release as the archives. Small engine updates merge and are released by themselves (user decision FAAFEA1A; ADR-004, threat 8). | A compromised Godot patch release with matching sums, unnoticed for 3 days, passes `test` and `scan` and goes out in the attested exe. Medium: it needs a compromise of the official Godot release. | - | Compare the hashes with a second source, or record them in the repository when the update is proposed and compare again at release time. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | `ci.yml`, job `scan`: with findings, `--check-triage` accepts any ID in the project-owned `.github/SCAN-TRIAGE.md`. | A merged change that adds a finding ID to the list together with vulnerable code passes the checks. It needs write access or an inattentive merge. | - | Pin the ID set in a static test and add CODEOWNERS for `.github/` and `release/`. If SEC-F-18 shows that CI never needs the list, remove that branch of the step. |
| SEC-F-18 | low | needs_validation | CWE-1059 | A03 | SMB-SUP-5 | SCAN-133d25ca | CI run 52476280131: `SCAN COMPLETE: findings=0 blocking=0`. The review scan of the same code finds 1. `SCAN-TRIAGE.md` expects it on Linux as SCAN-20b54c78. | If the Linux run covers fewer files or rules, a flaw could pass CI. The Windows scans would still catch it before a gated merge, but not in a Renovate merge. | Missing fact: how many rules and files the CI run covered; my search of its log found no counts. Safe check: open the summary page of run 52476280131 and compare it with 695 rules and 1643 files. | If the numbers match, note the platform difference in `SCAN-TRIAGE.md`. If not, report it to the owner of the factory scan. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml`, job `release`: `contents`, `id-token`, `attestations` and `issues` are writable for the whole job, also while the project is imported and the built exe is started twice. | Needs another flaw first (a parser flaw in Godot plus a crafted file, or SEC-F-2). Code in those steps could then request a signing token. | - | Split it into a read-only `build` job, a `publish` job and a small issue job. |
| SEC-F-13 | low | confirmed | CWE-353 | A08 / A03 | SMB-SUP-4 | - | `assets/ASSETS.csv` has no hash for the 3D models and the two ground textures. | A model altered before the first commit could not be told from the original. Git fixes the content after that. | - | Record the SHA-256 of each downloaded model pack and texture and let `prepare_models.py` check it. |
| SEC-F-15 | low | confirmed | CWE-345 | A08 | SMB-OWASP-5 | - | `plan.mjs:89-90`, `missing()`: `by` must be the text "human" and `decision_id` any non-empty text. ADR-004 row 10a accepts this. | A yes with a made-up decision ID is merged, and CI releases it. | - | Require that the ID exists in `.factory/decisions.jsonl` with actor `human`. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | `ci.yml`, job `release`: the `.sha256` file is in the same release as the exe, and `subject-path` covers only the exe, not the SBOM or `release.json`. | Someone who can edit releases swaps exe and checksum together, or changes the `release.json` of a withdrawn release so that the rules no longer recognise it. | - | Turn on immutable releases or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM and `release.json` too. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py`, `post()`: `resp.read()` without a size limit; no manifest of the voice files exists (ADR-004 row 7d). | Development time only. A swapped voice file cannot be noticed in review. | - | Write a manifest with hashes and test it, and cap the response size. |
| SEC-F-21 | low | confirmed | CWE-1059 | A06 | SMB-APP-4 | - | ADR-004 asks for a review "at each new requirements version". Its last amendment names version 5; the signed-off version is 6. | None today: I compared the model with this code and it still fits. If the habit is lost, a later version with a new outside input could go without a threat model. | - | Add one line: reviewed for version 6, no new outside input, network function or release path. |

## What I checked in the changed parts
| Part | Result |
|---|---|
| New search for a start of the way (`walker.gd`, `_free_cells`) | Looks at 81 cells at most, only inside the grid, and only at cells reached in a straight line through nothing solid. It cannot start the way on the other side of a wall. |
| Cost of that search | At most 81 searches on a grid of fixed size, when a trip starts. The usual case ends at the first. Nothing from a file makes it larger, and only the player's own PC does the work. |
| No way found | `way()` still returns an empty list, and the trip then goes straight on. That is a wrong picture at worst, not a way past a check: `core.travel_to` decides who may go where. |
| View after grooming (`world.gd`) | Only the direction of the picture. `world.walk` still checks screen, riding, trip and care itself. |
| Camera (`follow_camera.gd`) | A comparison became a parameter. The loops still have a fixed step and end. |
| Removed height check (`camera_blocked`) | Concerns the camera only. Where the character may stand is decided in `walker.gd`, as before. |
| Eaves in `farm_map.gd`, `buildings.gd` | Fixed numbers inside the exe. |
| Test hook `debug_place_player` | Unchanged; it does nothing in the release exe. |
| Save files, log, deletion, parent gate | Code unchanged. |
| Locked tests | Unchanged. |
| Changed unit tests | One limit is stricter again (1.8 to 1.0 m), and a named place that cannot be stood on now fails the test. The two new tests check real routes and pictures. |

## Security review only: static scan results
Scan directory: `.factory/iterations/14/scans/review/` · `scan.mjs --verify` result: **VERIFIED** (before my tests and again after them)
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify .factory/iterations/14/scans/review .
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash 40b18a1c0cec

The summary names commit `584e786`, because the scan ran before the round was committed. `--verify` confirms that the scanned code is the code of now.

Coverage gaps and suppressions judged:
- **29 files listed as not scanned:** acceptable, and the list is partly wrong. `raw/semgrep.json` shows that `ci.yml`, `scan.mjs`, `plan.mjs`,
  `approvals.json` and the shell scripts were scanned.
- **Test files that semgrep skips by default:** acceptable. None of the `.mjs` tests changed since iteration 13.
- **2 semgrep errors:** acceptable. Two "curl into a shell" rules could not run on `ci.yml`. I read that file: no step pipes a download into a shell.
- **trivy found 0 targets:** acceptable. There is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` keeps 3 days.
- **`.factory` excluded from the scan:** acceptable; my own gitleaks run over it found nothing.
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **5 inline markers:** acceptable, none new. Three are the scan script's own code; `plan.mjs:95` compares two public hashes; `make_voice.py:88` uses HTTPS with a TLS context.
- **`ci-scan-*` findings:** none, so the scan found no difference from the factory copies. The result in CI differs: SEC-F-18.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive | `spawnSync` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. The file's sha256 `39952487f189…` is the one I traced in earlier iterations. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage .factory/iterations/14/scans/review .factory/iterations/14/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game without accounts; no network call in `src/`. Parent gate and deletion are unchanged. The new way search only changes how a permitted trip is walked. |
| A02 Security Misconfiguration | pass | `ci.yml`: `contents: read` by default, `persist-credentials: false`. My search of the exe found no tools or tests. Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No package, action, addon or asset added. Actions pinned by commit SHA; SBOM and provenance steps present. Open: SEC-F-2, SEC-F-9 (medium), SEC-F-13, SEC-F-18 (low). |
| A04 Cryptographic Failures | pass | gitleaks: 0 findings in files, history and `.factory/`. The product has no secrets or keys; no cryptographic code changed. |
| A05 Injection | pass | No shell, eval or object deserialiser in the shipped code. The changed code takes no text from outside. |
| A06 Insecure Design | pass (follow-up) | ADR-004 is present and still fits the code. Its note on the reviewed version is behind: SEC-F-21 (low). |
| A07 Authentication Failures | n/a | The product has no authentication, by design. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | A release needs a yes bound to the game hash, or the small-update rule; the rules answer `hold`. Open: SEC-F-2, 6, 9, 12, 13, 15. |
| A09 Security Logging and Alerting Failures | pass | No log line added or changed. |
| A10 Mishandling of Exceptional Conditions | pass | The new search and the camera loops always end. The exe starts and ends without an unexpected error. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added; the project has no npm manifest. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. `approvals.json` is still empty, so nobody wrote a yes for the user. |
| SMB-AI-3 No security control disabled to make things work | pass | No new suppression; CI, scan and lock are unchanged. |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. The core checks names, deletion and access to places; the release rules run in CI. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO, FIXME, HACK or XXX in `src/`, `tools/` or `tests/`. No new `debug_*` function; both old ones check for a debug build. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | The round uses no security API. The engine calls exist and work: every suite ran here and on GitHub. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | No new code flaw to search for. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | The new trip test fails when 600 or fewer places were tried and checks every stretch. Missing: a made-up decision ID (SEC-F-15), a pin on `SCAN-TRIAGE.md` (SEC-F-9). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check (`shasum -a 256 -c SHA256SUMS`): **OK**, all 9 files.
I read `ATTACK-CLASSES.md`, the supply chain, resource, data and cloud guides in full, and the first 60 lines of the AI guide.

| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | No outside text reaches the changed code. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user. The parent gate is a child lock by requirement. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | No new file access. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. |
| ATTACK-CLASSES.md: Business logic | yes | clean | The new way search opens no closed place and skips no step. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The changed code stores and logs no personal data. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2, SEC-F-8) | A bad engine release together with the wide rights of the release job. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, 12, 13, 15, 21); needs_validation (SEC-F-18) | Differences between what is recorded or reported and what is checked. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets, active debug routes or dynamic code in the shipped source. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, 6, 8, 9, 13, 15); needs_validation (SEC-F-18) | Release path unchanged. Branch protection was not checked. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment. CI permissions: SEC-F-8. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | The new search has a fixed bound and does not depend on save files. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean | Save, backup and deletion code is unchanged. |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12). No model or agent in the product. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (`web=false`). |

## Exploitability (high or critical findings)
There is no high or critical finding.

## Strengths worth keeping
- The way search only uses cells the character can really walk to, so the fix cannot carry it through a thin wall.
- Movement and camera are plain calculation with no file, text or network access.
- The release rules bind a yes to exactly one game; this new game has a new hash and is held back by itself.

## Summary
This round corrects how a trip begins next to something solid and how the view turns after grooming. It gives outside data no new way into the game and does not
touch saving, logging, dependencies or the release path. The review scan is VERIFIED and COMPLETE, and its one finding is the known false positive.

Open: SEC-F-2 and SEC-F-9 (medium); SEC-F-6, 8, 12, 13, 15, 18 and the new SEC-F-21 (low). None needs a change before the human is asked.

For the gate:
- Check the branch protection, the whole hash chain of the decision log, and the summary page of CI run 52476280131 for SEC-F-18.
- Only pull request 9 is open; 1 to 8 are closed.
- `plan`, `release` and the issue step were skipped on this pull request, so this review has no GitHub run of them to show.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
