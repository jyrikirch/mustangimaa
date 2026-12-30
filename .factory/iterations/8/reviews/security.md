# Security review: iteration 8 (requirements version 4)
Reviewer: security-reviewer · Date: 2026-12-25 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers commit `f72f954` (branch `iteration-8`, draft pull request 3), scan tree `ef6a22f2e0a3`.

## Method (what you did, including commands run and tools that were unavailable)
- **Previous gate** (`iterations/7/approval.md`, ESCALATE): item 5 (SEC-F-14 = ARCH-34) went to the developer. I re-checked it below. No item went to security.
- **Read in full:** `ci.yml`, `plan.mjs`, `install-godot.sh`, `check-no-appdata.sh`, `run-godot-acceptance.sh`, `approvals.json`, `export_presets.cfg`,
  `renovate.json`, `SCAN-TRIAGE.md`, ADR-003, ADR-004, `profile_schema.gd`, `profile_store.gd`, `game_log.gd`, `place_sounds.gd`,
  `closing.gd`, `test_fr021_closing.gd`.
- **Read as diffs against iteration 7:** all changed files in `src/`, `tools/` and `tests/acceptance/static/`, `project.godot`, `RUNBOOK.md`, `JUHEND.md`,
  `runner.gd`, `scene_suite.gd`.
- **Not read line by line:** the new screen, sound and rider tests, `ui_suite.gd`, `followup.mjs` and `sbom.mjs` (both unchanged), and most of the new
  unit tests.
- **Searched in all of `src/`:** process, network, deserialiser, dynamic load, rich text and log calls.
- **Tests I ran on this PC:**

  | Suite | Result |
  |---|---|
  | Lock | 35 of 35 files OK |
  | Lint | `checked 60 scripts, 0 with errors` |
  | Unit | `86 tests, 0 failed checks` |
  | Acceptance (static) with the developer's exe, benchmark and pictures | `tests 53, pass 53, fail 0, skipped 0` |
  | Acceptance (game, 3D, screens), one run | `221 tests, 221 passed, 0 failed` |

- **GitHub CI on this exact commit** (run 51735668908, read with `gh`): `test` and `scan` passed. Game 221 of 221; static 50 passed and 3 skipped (they
  need outside files). `plan` and `release` were skipped, as they should be on a pull request. No job of theirs has ever run.
- **Release rules on the real project:** `hold`, "the user has not said yes to anything yet", game hash `2f00730c…cda46b`, as in the dev report.
- **Decision log:** recomputed the hash chain: 219 records, 0 breaks.
- **Exe** (developer's local build): searched its bytes, did not run it.
- **Prompt injection:** searched code, tools, tests, texts, workflows and root documents for text aimed at a reviewer. Nothing found.
- **Unavailable or not done:**
  - The guard refused my command that wrote test files to the scratch folder (made-up release cases and an `override.cfg` trial). My role may write
    only this report, so I did not move them into the project. SEC-F-17 therefore rests on the code path, and SEC-F-11 stays open.
  - The guard refused the GitHub API, so branch protection is not checked.
  - The guard refused one read-only script because of its wording; I made the same comparison with `jq`.
  - Voice check (`make_voice.py --check`): not run by me; the CI `test` job includes it and passed.
  - Sign-off hash: not recomputed. The gate should run `signoff-hash.sh`.

## Status of earlier security findings
| ID | Severity | Status now | What I found in iteration 8 |
|---|---|---|---|
| SEC-F-14 | medium | **Closed** | `plan` fetches `release.json` of every pre-release and fails if one is missing. `decide()` holds the same game until a yes that knows of the withdrawal, for both kinds of release. Four new behaviour tests pass. The runbook records the no first. A narrower gap is left: SEC-F-17. |
| SEC-F-16 | low | **Closed** | `export/*` is in `exclude_filter`, only `i18n/texts.et.translation` is left out of the hash by name, and a test compares hash and filter. `src/tools/` is now outside the hash, and the exe has 0 hits for it (control: `src/core/core` has 4). |
| SEC-F-2 | medium | Open, unchanged | - |
| SEC-F-9 | medium | Open | The CI scan now reports 0 findings, so the triage list was not even needed there (SEC-F-18). |
| SEC-F-6, 8, 12, 13, 15 | low | Open, unchanged | - |
| SEC-F-11 | low, needs_validation | Open, unchanged | See "Unavailable". |

## Security review only: findings
New: SEC-F-17 (medium) and SEC-F-18 (low). The others are carried over and re-checked.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-17 (new) | medium | confirmed | CWE-841 | A08 / A06 | SMB-OWASP-5 | - | `plan.mjs`, `decide()`: `withdrawn.filter((w) => w.game_hash === hash && …)` looks only at the same game. The `engine_patch` branch never asks whether the new Godot version itself was withdrawn. Confirmed by code trace, not run. The test "a withdrawn release does not hold back another game" covers only a game with its own yes, not the automatic path. | 1. Game A with Godot 4.8.1 goes out by itself and is withdrawn because 4.8.1 is bad. The no is recorded and Godot goes back to 4.8. 2. Game B gets a yes with 4.8 and is released; that yes is now the newest record. 3. A pull request to 4.8.1 is merged again, by Renovate or by hand. Last release is B on 4.8 and no withdrawn entry has B's hash, so the answer is `release engine_patch`: the withdrawn engine reaches players without a yes. Medium: it needs a rollback, a new approved game and another merge of that version. | - | In the `engine_patch` branch, hold when any withdrawn release, of whatever game, has a Godot version above the one in the yes and not above the new one. Add a test. Until then, after withdrawing an engine update, block that version in `renovate.json` and say so in the runbook. |
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh` checks the engine against `SHA512-SUMS.txt` from the same GitHub release as the archives. Small engine updates merge and are released by themselves (user decision FAAFEA1A; ADR-004, threat 8). | A compromised Godot patch release with matching sums, unnoticed for 3 days, passes `test` and `scan` and goes out in the attested exe. | - | Compare the hashes with a second source, or record them in the repository when the update is proposed and compare again at release time. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | `ci.yml`, job `scan`: with findings, `--check-triage` accepts any ID in the project-owned `.github/SCAN-TRIAGE.md`. No test pins its content, and there is no CODEOWNERS file. | A merged change that adds a finding ID to the list together with vulnerable code passes the checks. It needs write access or an inattentive merge. | - | Pin the ID set in a static test and add CODEOWNERS for `.github/` and `release/`. If SEC-F-18 shows that CI never needs the list, remove that branch of the step. |
| SEC-F-18 (new) | low | needs_validation | CWE-1059 | A03 | SMB-SUP-5 | SCAN-133d25ca | The CI scan of this commit says `SCAN COMPLETE: findings=0`; the review scan of the same commit, configuration and scanner versions finds 1. The CI run of iteration 5 also had 0. `SCAN-TRIAGE.md` expects the finding on Linux as SCAN-20b54c78. | If the Linux run covers fewer files or rules, a flaw could pass CI. The review and gate scans on Windows would still catch it before a gated merge, but not in a Renovate merge. | Missing fact: how many rules and files the CI run covered. Safe check: open the summary page of run 51735668908 and compare it with 695 rules and 1628 files. I could not read that page with the allowed commands. | If the numbers match, note the platform difference in `SCAN-TRIAGE.md`. If not, report it to the owner of the factory scan. |
| SEC-F-15 | low | confirmed | CWE-345 | A08 | SMB-OWASP-5 | - | `plan.mjs`, `missing()`: `by` must be the text "human" and `decision_id` any non-empty text. The new `despite_withdrawn` list is trusted in the same way. ADR-004 row 10a accepts this. | A yes with a made-up decision ID is merged, and CI releases it. | - | Require that the ID exists in `.factory/decisions.jsonl` with actor `human`. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | The `.sha256` file is in the same release as the exe, and the provenance covers only the exe, not the SBOM or `release.json`. The rules now also read `release.json` of withdrawn releases. | Someone who can edit releases swaps exe and checksum together, or changes the `release.json` of a withdrawn release so that the rules no longer recognise it. | - | Turn on immutable releases or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM and `release.json` too. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml`, job `release`: `contents`, `id-token`, `attestations` and `issues` are writable for the whole job, including the model import and the run of the built exe. | Needs another flaw first (a parser flaw in Godot plus a crafted model, or SEC-F-2). Code in those steps could then request a signing token. | - | Split it into a read-only `build` job, a `publish` job and a small issue job. The changed locked test now allows a separate issue job. |
| SEC-F-11 | low | needs_validation | CWE-15 | A08 | SMB-AI-8 | - | `test_project_settings.gd` checks only the value of `disable_project_settings_override`. ADR-004 (threat 11) relies on the setting working. | Defence in depth: planting `override.cfg` needs write access to the game folder, which already allows replacing the exe. | Missing fact: whether the exported exe ignores an `override.cfg` beside it. Safe check: copy the exe to an empty folder with an `override.cfg` that names a missing main scene, run it headless and look for an error about that scene. | Add that step next to `check-no-appdata.sh`. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py`, `post()`, reads the response without a size limit, and no manifest of the voice files exists. | Development time only. A swapped voice file cannot be noticed in review. | - | Write a manifest with hashes and test it, cap the response size, and add the speech service to ADR-004. |
| SEC-F-13 | low | confirmed | CWE-353 | A08 / A03 | SMB-SUP-4 | - | `prepare_models.py` opens the downloaded archives without a hash check, and no hash of the packs is recorded. | A pack altered before the first commit could not be told from the original. Git fixes the content after that. | - | Record the SHA-256 of each archive and let `prepare_models.py` check it. |

## What I checked in the new parts
| Part | Result |
|---|---|
| Fetching withdrawn releases (`ci.yml`, `plan`) | Paged list, drafts left out, `set -euo pipefail`. Tag names are quoted and never run as code. A pre-release without `release.json` stops the job. |
| Damaged or missing list | `plan.mjs` exits with an error; tested with six broken inputs and a missing file. |
| Skip key (E, gamepad X) | Only ends an explanation. It opens no menu and does not touch the parent gate. |
| Parent gate and deletion | Unchanged. The first focus now avoids the parents' button. Deletion still needs the settings and a second Yes. |
| "Tagasi" in the new-player form | Allowed only from that form and only when a player exists. The form is emptied on the start screen, so nothing goes along to the next child. |
| Text on the screen | Plain labels only; no rich text. The clock SVG holds only numbers and constant colours. |
| Sounds | File names come from fixed words in the code, not from saved data. |
| Save files | Format and checks unchanged. The new test kills the game six times while saving; the profile stays whole. |
| Log | No new log calls. |
| Test helper `closing.gd` | Lies in `tests/`, which is left out of the exe (0 hits for `tests/acceptance`). |

## Security review only: static scan results
Scan directory: `.factory/iterations/8/scans/review/` · `scan.mjs --verify` result: **VERIFIED** (before and after my tests)
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/8/scans/review C:/Users/jyrik/Claude/projects/mustangimaa
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash ef6a22f2e0a3

Coverage gaps and suppressions judged:
- **24 files listed as not scanned:** acceptable. For 18 of them the list is wrong: semgrep's own output names them as scanned, with Windows
  backslashes that the summary does not match. Only the 6 static test files were really left out (semgrep's default for `tests/`). I read the changed
  ones, `release.test.mjs` and `lib.mjs`.
- **2 semgrep engine warnings** (`curl-eval` and `gha-curl-pipe-shell` on `ci.yml`): acceptable. By hand: no step pipes a download into a shell.
- **trivy found 0 targets:** acceptable. There is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` keeps `minimumReleaseAge: "3 days"`.
- **`.factory` excluded:** acceptable (factory records).
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **5 inline markers:** acceptable, none new. Three are the scanner's own code, `make_voice.py:88` is HTTPS with certificate checks on, and
  `plan.mjs:91` compares two public file hashes.
- **`ci-scan-*` findings:** none. `scan.mjs` and `scanners.json` have the same SHA-256 as the factory copies. The result in CI differs: SEC-F-18.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive | `spawnSync` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. The file's sha256 `39952487f189…` equals the factory copy's. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/8/scans/review C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/8/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game without accounts. The SEC-002 test finds no network code. The parent gate is documented as a child lock (SEC-005 test). |
| A02 Security Misconfiguration | pass | `ci.yml` defaults to `contents: read` with `persist-credentials: false`; `plan` keeps that. Test helpers and `src/tools/` are not in the exe. Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No package, action or addon added. Actions pinned by commit SHA; SBOM and provenance steps present. Open: SEC-F-2, SEC-F-9 (medium), SEC-F-13, SEC-F-18 (low). |
| A04 Cryptographic Failures | pass | gitleaks: 0 findings in 2980 files and 13 commits. SHA-256 from `node:crypto`. TLS verification is on in `make_voice.py`. |
| A05 Injection | pass | No shell, eval or object deserialiser in the shipped code. Labels are plain text. Workflow values reach the shell through `env` or quoted variables. |
| A06 Insecure Design | pass (follow-up) | ADR-004 is current for this iteration (rows 10a and 12). It does not cover a withdrawn engine version with a newer game (SEC-F-17) or the speech service (SEC-F-12). |
| A07 Authentication Failures | n/a | The product has no authentication, by design. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | `profile_schema.gd` checks every field; files are capped at 1 MB, settings at 64 KB. A release needs a yes bound to the game hash, or the small-update rule. Open: SEC-F-2, 6, 9, 11, 12, 13, 15, 17. |
| A09 Security Logging and Alerting Failures | pass | Names are masked in the log and no log call was added. Each automatic engine release opens an issue; the runbook says what to do if that step fails. |
| A10 Mishandling of Exceptional Conditions | pass (follow-up) | Damaged, missing or incomplete release facts hold or stop the job. Broken saves are quarantined. The one automatic path that goes on wrongly is SEC-F-17. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added; the static test finds no addons. `plan.mjs` imports only `node:` modules. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. `approvals.json` is still empty, so nobody wrote a yes for the user. |
| SMB-AI-3 No security control disabled to make things work | pass | No check left CI, no new suppression. The one relaxed locked test (issue step may be a job of its own) still demands the release first and `engine_patch`. |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. Game rules stay in `src/core`, and the release rules run in CI. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO or FIXME in `src/`, `tools/` or `tests/`. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | `createHash`, `parseArgs`, `sha512sum -c` and `attest-build-provenance` are used as documented. The new `gh` calls were read, not run. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | For the SEC-F-14 fix I checked both kinds of release and both reasons for withdrawal (game, engine); that gave SEC-F-17. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | The new release tests run the real script on made-up projects; the closing test uses real processes. Missing: SEC-F-17, a made-up decision ID (SEC-F-15), a pin on `SCAN-TRIAGE.md` (SEC-F-9), `override.cfg` on the exe (SEC-F-11). This covers security tests only. |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check: **OK**. The guard allows only reading there, so I computed the hashes with `sha256sum` and compared them with `SHA256SUMS`: all 9
listed files match. (`PROVENANCE.md` is not in that list.) I read `ATTACK-CLASSES.md` and `SUPPLY-CHAIN-AND-RELEASE.md` in full, and the discipline and
main classes of `DATA-ISOLATION-AND-LIFECYCLE.md`, `RESOURCE-EXHAUSTION-AND-AVAILABILITY.md` and `CLOUD-AND-DEPLOYMENT.md`.

| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | JSON-only saves, plain labels, number-only SVG, quoted workflow values. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user. The parent gate is a child lock by requirement. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | No new file access in the game. CI archives are unpacked only after the hash check. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. |
| ATTACK-CLASSES.md: Business logic | yes | confirmed (SEC-F-17) | "Withdrawn" is tied to the game, not to the engine version. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The new-player form no longer keeps half-typed data. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2, SEC-F-8, SEC-F-17) | Rollback, a new yes and a repeated engine update together. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, 12, 13, 15); needs_validation (SEC-F-11, SEC-F-18) | Differences between what is recorded and what is checked. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets or debug routes. `save/` and logs are ignored by git. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, 6, 8, 9, 13, 15, 17); needs_validation (SEC-F-18) | The release rebuilds from the pushed commit and restores no cache or artifact. Branch protection was not checked. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment. CI permissions: SEC-F-8. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | Saves are capped, the path grid is bounded, and faded sounds are freed. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean | Deletion removes the profile, its backup and temporary file. `.rikutud` files stay by requirement (SEC-006), and the settings say so. |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12). No model or agent in the product; guide not read again. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (`web=false`). |

## Exploitability (high or critical findings)
There is no high or critical finding.

## Strengths worth keeping
- The withdrawal rule fails closed: a missing or damaged fact stops the release instead of being skipped.
- What the user's yes does not cover is now also kept out of the exe, and a test compares the two lists.
- The save test kills real processes instead of simulating it.

## Summary
The game gained no new way for outside data to get in. SEC-F-14 and SEC-F-16 are closed. The withdrawal rule has one narrower gap: it remembers the
withdrawn game but not the withdrawn engine version, so a bad engine update can come back with a newer game (SEC-F-17). The review scan is VERIFIED and
COMPLETE, and its one finding is the known false positive.

Open: SEC-F-2, SEC-F-9 and SEC-F-17 (medium); SEC-F-6, 8, 11, 12, 13, 15 and 18 (low).

For the gate:
- Fix SEC-F-17 before the first engine update is ever withdrawn. It does not block the first release, which always needs its own yes.
- Look at the summary page of CI run 51735668908 to settle SEC-F-18.
- Check the sign-off hash and the branch protection; I could do neither.
- `plan`, `release` and the issue step have still never run on GitHub.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
