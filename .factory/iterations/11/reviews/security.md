# Security review: iteration 11 (requirements version 5, three faults)
Reviewer: security-reviewer · Date: 2026-12-27 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers commit `83859e2` (branch `iteration-11`, draft pull request 6), scan tree `5a1fe8013d32`,
game hash `16a6b6244f01e6b68fc36630d8f53834d66283a258284c769c4de0b7950ed5ec`,
exe SHA-256 `f25e90a5332f7517b1d287fdb4a898047461bf736f77000704de531cad1a242d`.

## Method (what you did, including commands run and tools that were unavailable)
- **Previous gate** (`iterations/10/approval.md`, PASS): it gives this role no rework. It asks for one comparison, SEC-F-18; see below.
- **Read in full:** every change outside `.factory/` since iteration 10 (14 files), `ci.yml`, `SCAN-TRIAGE.md`, ADR-004, `install-godot.sh`,
  `check-no-appdata.sh`, `renovate.json`, `export_presets.cfg`, the dev report.
- **Read in part:** `main.gd`, `scan.mjs`, `release.test.mjs`.
- **Not read again, because `git diff 7e33bff HEAD` shows no change:** locked tests, `release/`, `tools/release/`, requirements,
  `.github/security-scan/`, `SCAN-TRIAGE.md`, `project.godot`, `renovate.json`, `profile_store.gd`, `game_log.gd`, ADRs, `assets/`.
  For these I rely on my review of iteration 10.
- **Searched in `src/` outside `src/tools`:** network, process, deserialiser, rich text and dynamic code calls. The only new hit is `OS.alert` with a fixed text.
- **Tests I ran**, in a fresh clone of the commit in the scratch folder:

  | Suite | Result |
  |---|---|
  | Lock (in the project) | every line `OK` |
  | Lint | `checked 68 scripts, 0 with errors` |
  | Unit | `104 tests, 0 failed checks`; node tests 6 of 6 |
  | Acceptance (game, 3D, screens) | `239 tests, 239 passed, 0 failed` |
  | Acceptance (static) with the delivered exe | 54 passed, 0 failed, 2 skipped (benchmark and pictures not passed in) |
  | Pack that I exported myself, `check-export.sh` | `1254 texts, 80 screens looked at, 0 faults` |
  | Delivered exe, `check-export.sh` and `check-no-appdata.sh` | passed; nothing written to `%APPDATA%` |
  | Release rules | `hold`, "the user has not said yes to anything yet" |

- **GitHub CI on this commit** (run 52144256987): `test` and `scan` passed; `plan` and `release` skipped. The new export check ran there: 80 screens, 0 faults.
- **Delivered exe:** no hits for `src/tools`, `tests/unit`, `tools/ci`, `approvals.json` or this PC's user folder (control: `src/core/core` has 4).
- **Decision log:** hash chain recomputed before I added my record: 279 records, 0 breaks.
- **Extra scans:** gitleaks over `.factory/`, which the shared scan leaves out: no leaks. semgrep with four rulesets over the test files it skips by default: see coverage gaps.
- **Prompt injection:** a keyword search outside `.factory/` for text aimed at a reviewer found nothing.
- **Independence:** I opened no other review of this iteration. While I read the end of `decisions.jsonl` I saw the UX reviewer's one-line verdict record. It had no
  influence on this review.
- **Not done:**
  - Branch protection: the guard refused the GitHub API.
  - SEC-F-18: the CI log does not hold the rule and file counts.
  - Sign-off hash: left to the gate.
  - I did not build an exe without its texts. The stop with exit code 1 is read in the code and reported by the developer; the unit test covers only the loader.

## Status of earlier security findings
| ID | Severity | Status now | What I found in iteration 11 |
|---|---|---|---|
| SEC-F-2, SEC-F-9 | medium | Open, unchanged | - |
| SEC-F-8 | low | Open, slightly larger | The release job now also runs the check script and starts the exe once more with the same wide rights. |
| SEC-F-18 | low, needs_validation | Open | Same difference again: CI 0 findings, Windows 1. |
| SEC-F-6, 12, 13, 15 | low | Open, unchanged | - |

## Security review only: findings
SEC-F-20 is new. The others are carried over.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-20 | low | confirmed | CWE-754 | A10 | SMB-OWASP-5 | - | `tools/ci/check-export.sh`, the `if` after the exe has run: `grep 'ERROR' … \| grep -qv …` under `pipefail`. `grep -q` stops at the first real error; if much output is still to come, the first `grep` dies of SIGPIPE, the pipeline counts as failed and the `if` is false. I tried the same pipeline on 200,000 made-up error lines with a real one first: `MISSED` three times of three. With one line it was caught. | No attacker gains anything. An exe that floods its output with errors and still ends with code 0 would pass this one step. The check of the exe's contents just before it, and the exit code, still apply. | - | Drop `-q`: `grep 'ERROR' file \| grep -v '…' > /dev/null`, or use one `awk`. |
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh`: the engine is checked against `SHA512-SUMS.txt` from the same GitHub release as the archives. Small engine updates merge and are released by themselves (user decision FAAFEA1A; ADR-004, threat 8). | A compromised Godot patch release with matching sums, unnoticed for 3 days, passes `test` and `scan` and goes out in the attested exe. Medium: it needs a compromise of the official Godot release. | - | Compare the hashes with a second source, or record them in the repository when the update is proposed and compare again at release time. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | `ci.yml`, job `scan`: with findings, `--check-triage` accepts any ID in the project-owned `.github/SCAN-TRIAGE.md`. | A merged change that adds a finding ID to the list together with vulnerable code passes the checks. It needs write access or an inattentive merge. | - | Pin the ID set in a static test and add CODEOWNERS for `.github/` and `release/`. If SEC-F-18 shows that CI never needs the list, remove that branch of the step. |
| SEC-F-18 | low | needs_validation | CWE-1059 | A03 | SMB-SUP-5 | SCAN-133d25ca | CI run 52144256987: `SCAN COMPLETE: findings=0`. The review scan of the same commit finds 1. `SCAN-TRIAGE.md` expects it on Linux as SCAN-20b54c78. | If the Linux run covers fewer files or rules, a flaw could pass CI. The Windows scans would still catch it before a gated merge, but not in a Renovate merge. | Missing fact: how many rules and files the CI run covered. Safe check: open the summary page of run 52144256987 and compare it with 695 rules and 1642 files. | If the numbers match, note the platform difference in `SCAN-TRIAGE.md`. If not, report it to the owner of the factory scan. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml`, job `release`: `contents`, `id-token`, `attestations` and `issues` are writable for the whole job. That includes the import, the new `check-export.sh` step and two starts of the built exe. | Needs another flaw first (a parser flaw in Godot plus a crafted file, or SEC-F-2). Code in those steps could then request a signing token. | - | Split it into a read-only `build` job, a `publish` job and a small issue job. |
| SEC-F-13 | low | confirmed | CWE-353 | A08 / A03 | SMB-SUP-4 | - | `assets/ASSETS.csv` has no hash for the 3D models and the two ground textures. | A model altered before the first commit could not be told from the original. Git fixes the content after that. | - | Record the SHA-256 of each downloaded model pack and texture and let `prepare_models.py` check it. |
| SEC-F-15 | low | confirmed | CWE-345 | A08 | SMB-OWASP-5 | - | `plan.mjs`, `missing()`: `by` must be the text "human" and `decision_id` any non-empty text. ADR-004 row 10a accepts this. | A yes with a made-up decision ID is merged, and CI releases it. | - | Require that the ID exists in `.factory/decisions.jsonl` with actor `human`. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | `ci.yml`, job `release`: the `.sha256` file is in the same release as the exe, and `subject-path` covers only the exe, not the SBOM or `release.json`. | Someone who can edit releases swaps exe and checksum together, or changes the `release.json` of a withdrawn release so that the rules no longer recognise it. | - | Turn on immutable releases or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM and `release.json` too. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py`: the answer of the speech service is read without a size limit, and no manifest of the voice files exists (ADR-004 row 7d says so). | Development time only. A swapped voice file cannot be noticed in review. | - | Write a manifest with hashes and test it, and cap the response size. |

## What I checked in the changed parts
| Part | Result |
|---|---|
| Texts from `texts.et.translation` | A fixed `res://` path inside the exe, never a file from the player's folder. The file is made by the import and ignored by git, so it is not in the game hash; its source and import settings are. The unit test and the export check compare every text with the CSV, and the release job does so on the real exe. |
| Stop without texts | Fails closed: no world or menu is built, input and processing are off, a line goes to the log, exit code 1. The message is fixed text without paths. |
| Name under the mouse | `tooltip_text` is set in two places in `ui.gd`, both from the game's own texts. It goes into a plain label. No player name reaches it. |
| Text fields | The engine's right-click menu and dragging are off. The checks of names in the core are unchanged. |
| Card layout (`settle`) | Walks the game's own controls a fixed number of times. No outside data. |
| `export_presets.cfg` | Only the `include_filter` that did nothing is gone. The exclude filter is unchanged, and the exe holds no tools or tests. |
| `check_export.gd`, `check-export.sh` | Paths are quoted and passed as arguments. The exe is read or copied, never changed, so what is checked is what is signed. Not in the exe. One weak spot: SEC-F-20. |
| `ci.yml` | Two steps added: no new action, permission, secret or outside value in a shell line. The check runs before checksum, signing and publishing. |

## Security review only: static scan results
Scan directory: `.factory/iterations/11/scans/review/` · `scan.mjs --verify` result: **VERIFIED**
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify .factory/iterations/11/scans/review .
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash 5a1fe8013d32

Coverage gaps and suppressions judged:
- **29 files listed as not scanned:** acceptable, and the list is partly wrong. `raw/semgrep.json` shows that 19 of them were scanned, among them `ci.yml`, `plan.mjs`,
  `scan.mjs` and `check-export.sh`; they are listed with backslashes there. That looks like a path comparison fault of the factory script on Windows.
- **The other 10 are test files** under `tests/`, which semgrep skips by default. I scanned them with `p/default`, `p/javascript`, `p/nodejsscan` and `p/secrets`, suppressions
  off: one hit, a regular expression built in `release.test.mjs:265`. It is not exploitable: the pattern comes from the project's own `export_presets.cfg` and runs only in the test.
- **2 semgrep errors:** acceptable. Two "curl into a shell" rules could not parse a part of `ci.yml`. I read that file; no step pipes a download into a shell.
- **trivy found 0 targets:** acceptable. There is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` keeps `minimumReleaseAge: "3 days"`.
- **`.factory` excluded from the scan:** acceptable; my own gitleaks run over it found nothing.
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **5 inline markers:** acceptable, none new, in the same three files as in iteration 10.
- **`ci-scan-*` findings:** none. `scan.mjs` and `scanners.json` have the same SHA-256 as the factory copies. The result in CI differs: SEC-F-18.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive | `spawnSync` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. The file's sha256 `39952487f189…` equals the factory copy's. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage .factory/iterations/11/scans/review .factory/iterations/11/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game without accounts; no network call in the shipped `src/`. Parent gate and deletion are unchanged; the gate is documented as a child lock (SEC-005). |
| A02 Security Misconfiguration | pass | `ci.yml` defaults to `contents: read` with `persist-credentials: false`. The exe holds no tools or tests. Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No package, action or addon added. Actions pinned by commit SHA; SBOM and provenance steps present. Open: SEC-F-2, SEC-F-9 (medium), SEC-F-13, SEC-F-18 (low). |
| A04 Cryptographic Failures | pass | gitleaks: 0 findings in files, history and `.factory/`. No secrets or keys in the product; no cryptographic code changed. |
| A05 Injection | pass | No shell, eval or object deserialiser in the shipped code. Names under the mouse come from the game's own texts and go into a plain label. New shell lines quote their variables. |
| A06 Insecure Design | pass | ADR-004 is present and still fits: this round adds no new kind of outside file, network function or release path. |
| A07 Authentication Failures | n/a | The product has no authentication, by design. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | The real exe is now compared with the source texts before it is signed. A release needs a yes bound to the game hash, or the small-update rule. Open: SEC-F-2, 6, 9, 12, 13, 15. |
| A09 Security Logging and Alerting Failures | pass | One log line added, with fixed text. The log code that masks names is unchanged. RUNBOOK says what to do when the new message appears. |
| A10 Mishandling of Exceptional Conditions | pass (follow-up) | Missing texts were silent before; now the game stops with a message and exit code 1. Open: SEC-F-20 (low), in the check script only. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added. The new node test imports only `node:` modules. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. `approvals.json` is still empty, so nobody wrote a yes for the user. |
| SMB-AI-3 No security control disabled to make things work | pass | No locked test changed, no new suppression, no `continue-on-error`. |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. Names and deletion are checked in the core, not only on the screen; the release rules run in CI. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO, FIXME or HACK in `src/`, `tools/` or `tests/`. The check scripts are not in the exe. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | The Godot calls used exist and work: the check ran in the clone, on the exe and on GitHub. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | `FileAccess` on an imported file: the developer listed every place, and the export check loads every whole path in the scripts. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | The new tests compare real contents, sizes and a real mouse movement. `export_check.test.mjs` checks only the order of the steps. Missing: a made-up decision ID (SEC-F-15), a pin on `SCAN-TRIAGE.md` (SEC-F-9), a test of the check script's error filter (SEC-F-20). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check: **OK**. I ran `sha256sum` and compared the output with `SHA256SUMS` by eye, because the guard refused `shasum -c` in the plugin folder: all 9 listed files are equal.
In this round I read `ATTACK-CLASSES.md`, the supply chain, resource, data and cloud guides, and the first part of the AI guide.

| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | Fixed resource paths, plain labels, quoted shell values. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user. The parent gate is a child lock by requirement. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | The game opens no new outside file. The check works in fresh `mktemp` folders. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. |
| ATTACK-CLASSES.md: Business logic | yes | clean | The new stop comes before any screen exists, so no state can be skipped. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The name under the mouse shows only the game's own texts. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2, SEC-F-8) | A bad engine release together with the wide rights of the release job. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, 12, 13, 15, 20); needs_validation (SEC-F-18) | Differences between what is recorded or reported and what is checked. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets or debug routes. `save/`, `build/` and logs are ignored by git. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, 6, 8, 9, 13, 15); needs_validation (SEC-F-18) | The checked exe is the file that is signed and published. No cache or artifact passes between jobs. Branch protection was not checked. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment. CI permissions: SEC-F-8. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | No new loop over outside data. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean | Save, backup and deletion code is unchanged. |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12). No model or agent in the product. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (`web=false`). |

## Exploitability (high or critical findings)
There is no high or critical finding.

## Strengths worth keeping
- The release job checks the very file it signs, against the source texts.
- A broken exe now says so and stops, where it used to run on in silence.
- The fix reads one fixed file inside the exe. It did not add a second copy of the texts or a file beside the exe.

## Summary
This round gives outside data no new way into the game. The new check of the exported game closes a real gap: until now nothing compared the exe with its sources before
signing. There is one new finding, SEC-F-20 (low), in the check script. The review scan is VERIFIED and COMPLETE, and its one finding is the known false positive.

Open: SEC-F-2 and SEC-F-9 (medium); SEC-F-6, 8, 12, 13, 15, 18 and 20 (low). None needs a change before the human is asked.

For the gate:
- Pull requests 1 to 5 are all still open, and 1 and 2 are not drafts. Condition 3 of the last verdict now has to include number 5.
- Check the branch protection, and the summary page of CI run 52144256987 for SEC-F-18.
- `plan`, `release` and the issue step have still never run on GitHub. The new release step is therefore tried only on this PC.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
