# Security review: iteration 13 (requirements version 6)
Reviewer: security-reviewer · Date: 2026-12-29 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers commit `9e4c867` (branch `iteration-13`, draft pull request 8), scan tree `cb84aee83029`,
game hash `a40f5fb12503f7faf134212424801203bf1f2085bbedd36b86f10fa2066b0b24`,
exe SHA-256 `9c171b152e847e608479eb0f220b830ce5f67c2f8ac431635ad6591b41bedc02`.

## Method (what you did, including commands run and tools that were unavailable)
- **Previous gate** (`iterations/12/approval.md`, PASS): no rework for this role. It carries my open findings on and asks for the SEC-F-18 comparison.
- **Read:** the whole diff since the reviewed commit of iteration 12 (`820c906`): five game files and one unit test. Also `walker.gd`, `view_turn.gd`, parts of
  `world.gd`, `profile_schema.gd`, the start of `game_log.gd`, `ci.yml` (all but its first install step), `renovate.json`, `SCAN-TRIAGE.md`,
  `install-pinned-scanner.sh`, both exe check scripts, the dev report, and most of ADR-004.
- **Not read again, because git shows no change since `820c906`:** `release/`, `tools/`, `assets/`, `i18n/`, `project.godot`, `export_presets.cfg`,
  the other ADRs, the requirements and the locked tests. For these I rely on my earlier reviews.
- **Searched `src/`** for network, process, deserialiser, rich text and dynamic code calls. The only process call is in `src/tools/pictures.gd`, which is not in the exe.
- **Tests I ran**, in the project folder:

  | Suite | Result |
  |---|---|
  | Lock | 45 of 45 `OK` |
  | Lint | `checked 70 scripts, 0 with errors` |
  | Unit | `116 tests, 0 failed checks`; node tests 7 of 7 |
  | Acceptance (game, 3D, screens) | `258 tests, 258 passed, 0 failed` |
  | Acceptance (static) with the delivered exe | 54 passed, 0 failed, 2 skipped (benchmark and pictures not passed in) |
  | Delivered exe, `check-export.sh` | `The exe starts and ends without an error.` I kept only the end of the output, so I did not see its line with the text and screen counts |
  | Delivered exe, `check-no-appdata.sh` | nothing written to `%APPDATA%` or `%LOCALAPPDATA%` |
  | Release rules, `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet" |

- **GitHub CI on this commit** (run 52410849819): `test` and `scan` passed; `plan` and `release` skipped, as they should be on a pull request.
- **Delivered exe:** no hits for `src/tools/pictures`, `tests/unit`, `tools/ci/`, `approvals.json` or this PC's user folder (control: `src/core/core` is found).
- **gitleaks over `.factory/`**, which the shared scan leaves out: no leaks.
- **Extra semgrep run** on the six changed files with `p/default` and `p/secrets`, suppressions off: 0 findings.
- **Prompt injection:** a keyword search in code, tests, guides and texts found no text that tries to steer a reviewer.
- **Independence:** I opened no other review of this iteration.
- **Not done:**
  - Fresh clone: the guard refused it, so the tests ran in the project folder. CI ran them on a clean checkout.
  - Decision log: the guard refused my script for the whole hash chain. I checked only the newest link, which is right.
  - Branch protection and the sign-off hash: not checked, left to the gate.
  - SEC-F-18: the CI log does not hold the rule and file counts.

## Status of earlier security findings
| ID | Severity | Status now | What I found in iteration 13 |
|---|---|---|---|
| SEC-F-2, SEC-F-9 | medium | Open, unchanged | The files concerned did not change. |
| SEC-F-18 | low, needs_validation | Open | Same difference again: CI 0 findings, Windows 1. |
| SEC-F-6, 8, 12, 13, 15 | low | Open, unchanged | The files concerned did not change. |

## Security review only: findings
There is no new finding. All of these are carried over.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh`: the engine is checked against `SHA512-SUMS.txt` from the same GitHub release as the archives. Small engine updates merge and are released by themselves (user decision FAAFEA1A; ADR-004, threat 8). | A compromised Godot patch release with matching sums, unnoticed for 3 days, passes `test` and `scan` and goes out in the attested exe. Medium: it needs a compromise of the official Godot release. | - | Compare the hashes with a second source, or record them in the repository when the update is proposed and compare again at release time. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | `ci.yml`, job `scan`: with findings, `--check-triage` accepts any ID in the project-owned `.github/SCAN-TRIAGE.md`. | A merged change that adds a finding ID to the list together with vulnerable code passes the checks. It needs write access or an inattentive merge. | - | Pin the ID set in a static test and add CODEOWNERS for `.github/` and `release/`. If SEC-F-18 shows that CI never needs the list, remove that branch of the step. |
| SEC-F-18 | low | needs_validation | CWE-1059 | A03 | SMB-SUP-5 | SCAN-133d25ca | CI run 52410849819: `SCAN COMPLETE: findings=0 blocking=0`. The review scan of the same code finds 1. `SCAN-TRIAGE.md` expects it on Linux as SCAN-20b54c78. | If the Linux run covers fewer files or rules, a flaw could pass CI. The Windows scans would still catch it before a gated merge, but not in a Renovate merge. | Missing fact: how many rules and files the CI run covered. Safe check: open the summary page of run 52410849819 and compare it with 695 rules and 1643 files. | If the numbers match, note the platform difference in `SCAN-TRIAGE.md`. If not, report it to the owner of the factory scan. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml`, job `release`: `contents`, `id-token`, `attestations` and `issues` are writable for the whole job, also while the project is imported and the built exe is started twice. | Needs another flaw first (a parser flaw in Godot plus a crafted file, or SEC-F-2). Code in those steps could then request a signing token. | - | Split it into a read-only `build` job, a `publish` job and a small issue job. |
| SEC-F-13 | low | confirmed | CWE-353 | A08 / A03 | SMB-SUP-4 | - | `assets/ASSETS.csv` has no hash for the 3D models and the two ground textures. | A model altered before the first commit could not be told from the original. Git fixes the content after that. | - | Record the SHA-256 of each downloaded model pack and texture and let `prepare_models.py` check it. |
| SEC-F-15 | low | confirmed | CWE-345 | A08 | SMB-OWASP-5 | - | `plan.mjs`, `missing()`: `by` must be the text "human" and `decision_id` any non-empty text. ADR-004 row 10a accepts this. | A yes with a made-up decision ID is merged, and CI releases it. | - | Require that the ID exists in `.factory/decisions.jsonl` with actor `human`. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | `ci.yml`, job `release`: the `.sha256` file is in the same release as the exe, and `subject-path` covers only the exe, not the SBOM or `release.json`. | Someone who can edit releases swaps exe and checksum together, or changes the `release.json` of a withdrawn release so that the rules no longer recognise it. | - | Turn on immutable releases or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM and `release.json` too. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py`: the answer of the speech service is read without a size limit, and no manifest of the voice files exists (ADR-004 row 7d). | Development time only. A swapped voice file cannot be noticed in review. | - | Write a manifest with hashes and test it, and cap the response size. |

## What I checked in the changed parts
| Part | Result |
|---|---|
| Camera (`follow_camera.gd`) | Only numbers; no file, text or outside data. Each search for a free place has a fixed step and end (about 25 checks), done at most five times a frame. The distances it divides by are fixed and not zero. |
| When the camera finds no free place | It stands right behind the character without a further check. The worst result is a wrong picture. |
| Walking (`walker.gd`) | The character keeps more distance, so no fence or gate became easier to pass. The rule that a step may always lead away from a horse is unchanged. |
| Stops of buildings and trees (`buildings.gd`, `plants.gd`) | Fixed numbers for models inside the exe. |
| State of the view (`world.gd`) | `world.walk` still checks screen, riding, trip and care itself. The new flag `_on_foot` only decides whether the view begins at once. |
| Test hook `debug_place_player` | Unchanged; it does nothing in the release exe. |
| Save files, log, deletion, parent gate | Code unchanged. No position is stored in a save file, so an old save cannot put the character inside a larger stop. |
| Locked tests | Unchanged since iteration 12. |
| Changed unit test | One limit is looser (camera movement per frame 1.0 to 1.8 m) and one check is stricter (in the picture after 15 frames instead of 25). It concerns the picture only, not security. |

## Security review only: static scan results
Scan directory: `.factory/iterations/13/scans/review/` · `scan.mjs --verify` result: **VERIFIED**
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify .factory/iterations/13/scans/review .
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash cb84aee83029

The summary names commit `d23df95`, because the scan ran before the round was committed. `--verify` confirms that the scanned code is the code of now.

Coverage gaps and suppressions judged:
- **29 files listed as not scanned:** acceptable, and the list is partly wrong. `raw/semgrep.json` shows that `ci.yml`, `scan.mjs`, `plan.mjs`,
  `approvals.json` and the shell scripts were scanned.
- **Test files that semgrep skips by default:** acceptable. None of the `.mjs` tests changed since my scan of iteration 12.
- **2 semgrep errors:** acceptable. Two "curl into a shell" rules could not run on `ci.yml`, which is unchanged; no step I read pipes a download into a shell.
- **trivy found 0 targets:** acceptable. There is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` keeps 3 days.
- **`.factory` excluded from the scan:** acceptable; my own gitleaks run over it found nothing.
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **5 inline markers:** acceptable, none new. Three are the scan script's own code; `plan.mjs:95` compares two public hashes; `make_voice.py:88` uses HTTPS with a TLS context.
- **`ci-scan-*` findings:** none. `scan.mjs` and `scanners.json` have the same SHA-256 as the factory copies. The result in CI differs: SEC-F-18.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive | `spawnSync` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. The file's sha256 `39952487f189…` equals the factory copy's, and it is unchanged since I traced it. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage .factory/iterations/13/scans/review .factory/iterations/13/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game without accounts; no network call in `src/`. Parent gate and deletion are unchanged. `world.walk` keeps its checks of screen, riding, trip and care. |
| A02 Security Misconfiguration | pass | `ci.yml` is unchanged: `contents: read` by default, `persist-credentials: false`. My search of the exe found no tools or tests. Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No package, action, addon or asset added. Actions pinned by commit SHA; SBOM and provenance steps present. Open: SEC-F-2, SEC-F-9 (medium), SEC-F-13, SEC-F-18 (low). |
| A04 Cryptographic Failures | pass | gitleaks: 0 findings in files, history and `.factory/`. The product has no secrets or keys; no cryptographic code changed. |
| A05 Injection | pass | No shell, eval or object deserialiser in the shipped code. The changed code takes no text from outside. |
| A06 Insecure Design | pass | ADR-004 is present and still fits: no new outside file, network function or release path. A line that names requirements version 6 would record this; it names version 5. |
| A07 Authentication Failures | n/a | The product has no authentication, by design. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | A release needs a yes bound to the game hash, or the small-update rule; the rules answer `hold`. Save files still go through the strict schema. Open: SEC-F-2, 6, 9, 12, 13, 15. |
| A09 Security Logging and Alerting Failures | pass | No log line added or changed; names are still masked. |
| A10 Mishandling of Exceptional Conditions | pass | The camera and walking loops always end. The exe starts and ends without an unexpected error. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added; the project has no npm manifest. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. `approvals.json` is still empty, so nobody wrote a yes for the user. |
| SMB-AI-3 No security control disabled to make things work | pass | No new suppression; CI, scan and lock are unchanged. |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. The core checks names, deletion and access to places; the release rules run in CI. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO, FIXME, HACK or XXX in `src/`, `tools/` or `tests/`. No new `debug_*` function; both old ones check for a debug build. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | The round uses no security API. The engine calls exist and work: every suite ran here and on GitHub. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | No new flaw to search for. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | The new tests build the real world, measure camera and picture, and two of them fail when too few places were tried. Missing: a made-up decision ID (SEC-F-15), a pin on `SCAN-TRIAGE.md` (SEC-F-9). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check (`shasum -a 256 -c SHA256SUMS`): **OK**, all 9 files.
I read `ATTACK-CLASSES.md`, the supply chain, resource, data and cloud guides in full, and the first 60 lines of the AI guide.

| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | No outside text reaches the changed code. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user. The parent gate is a child lock by requirement. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | No new file access. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. |
| ATTACK-CLASSES.md: Business logic | yes | clean | The changed walking code opens no new way into a place and skips no step. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The changed code stores and logs no personal data. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2, SEC-F-8) | A bad engine release together with the wide rights of the release job. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, 12, 13, 15); needs_validation (SEC-F-18) | Differences between what is recorded or reported and what is checked. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets, active debug routes or dynamic code in the shipped source. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, 6, 8, 9, 13, 15); needs_validation (SEC-F-18) | Release path unchanged. Branch protection was not checked. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment. CI permissions: SEC-F-8. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | The work per frame has fixed bounds and does not depend on save files. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean | Save, backup and deletion code is unchanged. |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12). No model or agent in the product. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (`web=false`). |

## Exploitability (high or critical findings)
There is no high or critical finding.

## Strengths worth keeping
- The camera is plain calculation with no file, text or network access.
- `world.walk` repeats the checks of the caller, so a mistake in the key handling cannot move a character during a trip or a ride.
- Save files hold no position, so changes to the map cannot clash with old saves.

## Summary
This round changes where the camera stands and how much distance the character keeps from solid things. It gives outside data no new way into the game and does not touch
saving, logging, dependencies or the release path. There is no new finding. The review scan is VERIFIED and COMPLETE, and its one finding is the known false positive.

Open: SEC-F-2 and SEC-F-9 (medium); SEC-F-6, 8, 12, 13, 15 and 18 (low). None needs a change before the human is asked.

For the gate:
- Two pull requests are open as drafts, 7 (iteration 12) and 8 (iteration 13). Close number 7, so that the older game cannot be merged by mistake.
- Check the branch protection, the whole hash chain of the decision log, and the summary page of CI run 52410849819 for SEC-F-18.
- `plan`, `release` and the issue step were skipped on this pull request, so this review has no GitHub run of them to show.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
