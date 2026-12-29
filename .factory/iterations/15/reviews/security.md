# Security review: iteration 15 (requirements version 7)
Reviewer: security-reviewer · Date: 2026-12-29 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers commit `a9b7c95` (branch `iteration-15`, draft pull request 10), scan tree `67393b685351`,
game hash `300098f7b54b1852fc2308b772f21106b83a7be3da1a891b520f18c1da9e0bc9`,
exe SHA-256 `092712ad54df97dab44f9b21d8282d2cc43917fa1ef05c8ee62df2326eb5a9d0`.

## Method (what you did, including commands run and tools that were unavailable)
- **Previous gate** (`iterations/14/approval.md`, PASS): no rework for this role. It carries my open findings on.
- **Read:** the diff of all game code since the commit reviewed in iteration 14 (`ea47674`); in full `machine_settings.gd`, `ui_graphics.gd`,
  `ui_controls.gd`, `click-exe.ps1`, `game_log.gd`, `ci.yml`, `renovate.json`, ADR-004, `mouse.test.mjs`, `test_machine_settings.gd` and the dev report;
  the new texts and requirements; the pause, parent-gate, settings, reminder and deletion parts of `core.gd`.
- **Not read again, because git shows no change since `9e4c867`:** `.github/`, `renovate.json`, `plan.mjs`, `tools/voice/`, `ASSETS.csv`,
  `release/`, `install-godot.sh`. For what I did not reread there I rely on my earlier reviews. The save-file and schema code has no change since `ea47674`.
- **Read only in part:** the new locked tests (titles, and the lines about the gate and refusals).
- **Searched `src/`** for network, process, deserialiser, rich text, dynamic code and `debug_` calls. The only process call is in
  `src/tools/pictures.gd`, which is not in the exe.
- **Tests I ran:**

  | Suite | Result |
  |---|---|
  | Lock | 51 of 51 `OK`; the development commit `a9b7c95` changed no locked test |
  | Lint | `checked 74 scripts, 0 with errors` |
  | Unit | `121 tests, 0 failed checks`; node tests 7 of 7 |
  | Acceptance (game, 3D, screens) | `286 tests, 286 passed, 0 failed` |
  | Acceptance (static) with the delivered exe | 57 passed, 0 failed, 3 skipped (I did not give it the benchmark, pictures and clicks) |
  | Delivered exe, `check-export.sh` | `1303 texts, 89 screens looked at, 0 faults`; `The exe starts and ends without an error.` |
  | Delivered exe, `check-no-appdata.sh` | nothing written to `%APPDATA%` or `%LOCALAPPDATA%` |
  | Release rules, `plan.mjs --root .` | `hold`, "the user has not said yes to anything yet", with the game hash above |

- **GitHub CI on this commit** (run 52551255211): `test` and `scan` passed; `plan` and `release` skipped, as they should be on a pull request.
- **Delivered exe:** no hits for `click-exe`, `src/tools/pictures`, `tests/unit`, `tools/ci/`, `approvals.json` or this PC's user folder (control:
  `src/core/machine_settings` is found).
- **gitleaks over `.factory/`**, which the shared scan leaves out: no leaks.
- **Extra semgrep run** with `p/default` and `p/secrets`, suppressions off, on 48 files (`core.gd`, `machine_settings.gd`, `src/game`, `tools/ci`,
  `tools/release`, `mouse.test.mjs`): 0 findings. It says little about GDScript logic; there the manual reading is the evidence.
- **Prompt injection:** a keyword search in code, tools, texts, guides, unit tests and the dev report found no text that tries to steer a reviewer.
- **Independence:** I opened no other substantive review, only the UI stub. While reading the newest decisions I did see one line with the UX verdict and
  its finding numbers, without their content. It played no part here.
- **Blocked by the guard:** four commands that combined several things; I ran their permitted parts separately.
- **Not done:** I did not run `click-exe.ps1`, play the game or listen to the new voices. Not checked: branch protection, the hash chain of the decision
  log and the sign-off hash.

## Status of earlier security findings
| ID | Severity | Status now | What I found in iteration 15 |
|---|---|---|---|
| SEC-F-21 | low | **Closed** | ADR-004 now says that it was reviewed for versions 6 and 7. I compared it with the code: it fits. |
| SEC-F-2, SEC-F-9 | medium | Open, unchanged | The files concerned did not change. |
| SEC-F-18 | low, needs_validation | Open | Same difference again: CI 0 findings, Windows 1. |
| SEC-F-12 | low | Open | 49 new voice files came in the same way, also without a list of hashes. |
| SEC-F-6, 8, 13, 15 | low | Open, unchanged | The files concerned did not change. |

## Security review only: findings
There is no new finding. All of these are carried over.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh`: the engine is checked against `SHA512-SUMS.txt` from the same GitHub release as the archives. Small engine updates merge and are released by themselves (user decision FAAFEA1A; ADR-004, threat 8). | A compromised Godot patch release with matching sums, unnoticed for 3 days, passes `test` and `scan` and goes out in the attested exe. Medium: it needs a compromise of the official Godot release. | - | Compare the hashes with a second source, or record them in the repository when the update is proposed and compare again at release time. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | `ci.yml`, job `scan`: with findings, `--check-triage` accepts any ID in the project-owned `.github/SCAN-TRIAGE.md`. | A merged change that adds a finding ID to the list together with vulnerable code passes the checks. It needs write access or an inattentive merge. | - | Pin the ID set in a static test and add CODEOWNERS for `.github/` and `release/`. If SEC-F-18 shows that CI never needs the list, remove that branch of the step. |
| SEC-F-18 | low | needs_validation | CWE-1059 | A03 | SMB-SUP-5 | SCAN-133d25ca | CI run 52551255211: `SCAN COMPLETE: findings=0 blocking=0`. The review scan of the same code finds 1. `SCAN-TRIAGE.md` expects it on Linux as SCAN-20b54c78. | If the Linux run covers fewer files or rules, a flaw could pass CI. The Windows scans would still catch it before a gated merge, but not in a Renovate merge. | Missing fact: how many rules and files the CI run covered; my search of its log found no counts. Safe check: open the summary page of run 52551255211 and compare it with 695 rules and 1718 files. | If the numbers match, note the platform difference in `SCAN-TRIAGE.md`. If not, report it to the owner of the factory scan. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml`, job `release`: `contents`, `id-token`, `attestations` and `issues` are writable for the whole job, also while the project is imported and the built exe is started. | Needs another flaw first (a parser flaw in Godot plus a crafted file, or SEC-F-2). Code in those steps could then request a signing token. | - | Split it into a read-only `build` job, a `publish` job and a small issue job. |
| SEC-F-13 | low | confirmed | CWE-353 | A08 / A03 | SMB-SUP-4 | - | `assets/ASSETS.csv` has no hash for the 3D models and the two ground textures. | A model altered before the first commit could not be told from the original. Git fixes the content after that. | - | Record the SHA-256 of each downloaded model pack and texture and let `prepare_models.py` check it. |
| SEC-F-15 | low | confirmed | CWE-345 | A08 | SMB-OWASP-5 | - | `plan.mjs`, `missing()`: `by` must be the text "human" and `decision_id` any non-empty text. ADR-004 row 10a accepts this. | A yes with a made-up decision ID is merged, and CI releases it. | - | Require that the ID exists in `.factory/decisions.jsonl` with actor `human`. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | `ci.yml`, job `release`: the `.sha256` file is in the same release as the exe, and `subject-path` covers only the exe, not the SBOM or `release.json`. | Someone who can edit releases swaps exe and checksum together, or changes the `release.json` of a withdrawn release so that the rules no longer recognise it. | - | Turn on immutable releases or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM and `release.json` too. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py:93`, `post()`: `resp.read()` without a size limit; no manifest of the voice files exists (ADR-004 row 7d). This round added 49 files. | Development time only. A swapped voice file cannot be noticed in review. | - | Write a manifest with hashes and test it, and cap the response size. |

## What I checked in the changed parts
| Part | Result |
|---|---|
| `seaded.json` (`machine_settings.gd`), the only outside input that changed | At most 64 KB, plain JSON. Every value is checked for its type and against a fixed list or 0 to 100; unknown keys are dropped. Too large, deeply nested, infinite and wrongly typed values give the usual settings; a unit test proves it. No value from the file becomes a path, a command or shown text. |
| Load on the graphics card | Resolutions over 100 % are offered only up to a width of 3840, and a stored value is cut to what suits the screen. It can only slow the player's own PC. `JUHEND.md` tells how to reset it. |
| `seaded.json` is written straight to the file, not through a temporary one | As before. A power cut can lose the computer's settings, never a player. The game then starts with the usual ones. |
| Parent gate and the graphics page | `open_graphics` works only from `settings`, and `settings` is reached only through the gate. `set_setting` is refused on every other screen; the locked test `t_refused` checks it. |
| Deletion | `request_delete_profile` still demands the screen `settings`, so not even the graphics page can start it. |
| Controls page without a gate | By requirement (FR-038). It opens only from the start screen or the pause, changes nothing and leads back only there. The gate cannot be opened from it. |
| Clicks and the screen that waits while a button is held (`ui.gd`) | An old button may stay visible for a moment, but the core checks the screen again at every action. Losing the window's focus ends the waiting. |
| Pictures and sounds of the new pages | All paths come from constants in the code. |
| Log | One message, "machine settings could not be written", as before. No names. |
| New SVG pictures | Only shapes; a search of all 11 files found no script, link or event handler. The exe holds their imported form. |
| `click-exe.ps1` (new, developer's PC only) | Not in the exe and not run in CI. It works in a new folder with a random name and deletes only that one, uses a made-up player and sends messages only to the window of the process it started. `-ExecutionPolicy Bypass` holds for that one call. |
| Its pictures with `-FullScreen` | Taken from the screen only while the game is in front. Another window could slip in between check and picture for an instant; the pictures stay in a local folder. No finding, but look at them before sharing. |
| It opens the parent gate by trying one answer until it fits | Shows again that the gate is a child lock, not a security control. Accepted (SEC-005, ADR-004 threat 4). |
| Changed locked tests | They belong to version 7 (human decision on the run's tests). The SEC-005 test itself is unchanged. |

## Security review only: static scan results
Scan directory: `.factory/iterations/15/scans/review/` · `scan.mjs --verify` result: **VERIFIED** (before my tests and again after them)
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify .factory/iterations/15/scans/review <project>
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash 67393b685351

The summary names commit `a002dfa`, because the scan ran before the round was committed. `--verify` confirms that the scanned code is the code of now.

Coverage gaps and suppressions judged:
- **30 files listed as not scanned:** acceptable, and the list is partly wrong. `raw/semgrep.json` shows that `ci.yml`, `scan.mjs`, `plan.mjs` and the
  new `click-exe.ps1` were scanned.
- **Test files that semgrep skips by default:** acceptable. I read the new `mouse.test.mjs` and scanned it separately: 0 findings.
- **2 semgrep errors:** acceptable. Two "curl into a shell" rules could not run on `ci.yml`. I read that file: no step pipes a download into a shell.
- **trivy found 0 targets:** acceptable. There is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` keeps 3 days.
- **`.factory` excluded from the scan:** acceptable; my own gitleaks run over it found nothing.
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **5 inline markers:** acceptable, none new. Three are in the scan script itself; `plan.mjs:95` compares two public hashes; `make_voice.py:88` uses HTTPS with a TLS context.
- **`ci-scan-*` findings:** none, so the scan found no difference from the factory copies. The result in CI differs: SEC-F-18.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive | `spawnSync` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. The file is identical to the factory's own (sha256 `39952487f189…` for both) and to the one I traced earlier. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage .factory/iterations/15/scans/review .factory/iterations/15/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game without accounts; no network call in `src/`. The graphics page is behind the parent gate (`core.gd:1247`), and settings are refused elsewhere (`core.gd:1200`). |
| A02 Security Misconfiguration | pass | `ci.yml`: `contents: read` by default, `persist-credentials: false`. My search of the exe found no tools or tests. Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No package, action or addon added. Actions pinned by commit SHA; SBOM and provenance steps present. Open: SEC-F-2, SEC-F-9 (medium), SEC-F-13, SEC-F-18 (low). |
| A04 Cryptographic Failures | pass | gitleaks: 0 findings in files, history and `.factory/`. The product has no secrets or keys; no cryptographic code changed. |
| A05 Injection | pass | No shell, eval or object deserialiser in the shipped code. Values from `seaded.json` are taken only from fixed lists. |
| A06 Insecure Design | pass | ADR-004 was reviewed for version 7 and fits the code. SEC-F-21 is closed. |
| A07 Authentication Failures | n/a | The product has no authentication, by design. The parent gate is a child lock (SEC-005). |
| A08 Software or Data Integrity Failures | pass (follow-ups) | A release needs a yes bound to the game hash, or the small-update rule; the rules answer `hold`. Open: SEC-F-2, 6, 9, 12, 13, 15. |
| A09 Security Logging and Alerting Failures | pass | A failed write of the settings is logged. No names in the log. |
| A10 Mishandling of Exceptional Conditions | pass | A missing, broken, too large or strange settings file gives the usual values and the game starts (unit and locked tests). |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added; the project has no npm manifest. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. The player in `click-exe.ps1` is made up. `approvals.json` is still empty, so nobody wrote a yes for the user. |
| SMB-AI-3 No security control disabled to make things work | pass | No new suppression; CI and scan are unchanged. The lock was renewed with the version 7 tests, before development. |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. The core, not the page, decides which settings are taken and from which screen. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO, FIXME, HACK or XXX in `src/`, `tools/` or `tests/`. No new `debug_*` function; both old ones check for a debug build. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | The round uses no security API. The engine and Windows calls exist; the suites ran here and on GitHub. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | No new flaw to search for. I checked every place in `src/` that lists the screen names: the new pages are handled where it matters. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | The new tests check refused values, damaged files and the gate. Missing: a made-up decision ID (SEC-F-15), a pin on `SCAN-TRIAGE.md` (SEC-F-9). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check (`shasum -a 256 -c SHA256SUMS`): **OK**, all 9 files.
I read `ATTACK-CLASSES.md`, the supply chain, resource, data and cloud guides in full, and the first 60 lines of the AI guide.

| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | Values from `seaded.json` reach only fixed lists. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user. Both ways to a setting (settings and graphics page) are behind the same gate. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | Same file and size limit as before; no path comes from data. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. |
| ATTACK-CLASSES.md: Business logic | yes | clean | The new screens lead back only to where they were opened; infinite and wrongly typed numbers are refused. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The new settings hold no personal data. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2, SEC-F-8) | A bad engine release together with the wide rights of the release job. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, 12, 13, 15); needs_validation (SEC-F-18) | Differences between what is recorded or reported and what is checked. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets, active debug routes or dynamic code in the shipped source. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, 6, 8, 9, 13, 15); needs_validation (SEC-F-18) | Release path unchanged. Branch protection was not checked. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment. CI permissions: SEC-F-8. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | The size of the 3D picture is limited; only the player's own PC does the work. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean | Save, backup and deletion code is unchanged. Computer settings stay apart from the players. |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12). No model or agent in the product. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (`web=false`). |

## Exploitability (high or critical findings)
There is no high or critical finding.

## Strengths worth keeping
- Every value from the settings file is checked by itself against a fixed list, and the same check guards file and page.
- The core decides on which screen a setting or a deletion is allowed; the pages only ask.
- The click tool works on a throw-away copy with a made-up player and refuses to take a picture when another window is in front.

## Summary
This round repairs mouse clicks and adds a page of controls and a page of graphics choices. The only outside input that changed is `seaded.json`, and it is
checked strictly. Saving, deletion, dependencies and the release path are untouched. The review scan is VERIFIED and COMPLETE, and its one finding is the
known false positive.

Open: SEC-F-2 and SEC-F-9 (medium); SEC-F-6, 8, 12, 13, 15 and 18 (low). Closed: SEC-F-21. None needs a change before the human is asked.

For the gate:
- Check the branch protection, the hash chain of the decision log, the sign-off hash, and the summary page of CI run 52551255211 for SEC-F-18.
- Run the static tests with the benchmark, pictures and clicks as well; I left those three out.
- `plan`, `release` and the issue step were skipped on this pull request, so this review has no GitHub run of them to show.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
