# Security review: iteration 9 (requirements version 5)
Reviewer: security-reviewer · Date: 2026-12-25 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers commit `2081009` (branch `iteration-9`, draft pull request 4), scan tree `46d59d721afa`,
game hash `f3b6ec30f48d753932dbfaa434c546abfeeec1cf04e59032abf27220c3fcbf28`.

## Method (what you did, including commands run and tools that were unavailable)
- **Previous gate** (`iterations/8/approval.md`, PASS): no item was assigned to security. It put SEC-F-17 and SEC-F-18 first in line; both are below.
- **Read in full:** `ui.gd`, `ui_focus.gd`, `ui_settings.gd`, `ui_overlay.gd`, `ui_gate.gd`, `place_sounds.gd`, `profile_schema.gd`, `game_log.gd`,
  `cut_recordings.mjs`, `ogg_cut.mjs`, `plan.mjs`, `release_rules.test.mjs`, `recordings.test.mjs`, `ci.yml`, `renovate.json`, `export_presets.cfg`,
  `SCAN-TRIAGE.md`, ADR-002 and ADR-003. ADR-004: all but part of its first two threat rows.
- **Read as diffs against iteration 8:** `core.gd`, `math_progress.gd`, `texts.gd`, `tack.gd`, `src/tools/`, `RUNBOOK.md`, `make_voice.py`, `followup.mjs`,
  the unit-test runner, the changed older locked tests.
- **Read in part:** `ui_style.gd`, `ui_task_pictures.gd` (the functions that draw SVG), `scan.mjs`.
- **Not read:** the new locked screen, look and sound tests (`test_fr036_*`, `test_fr020_recordings.gd`, `test_fr026_settings_focus.gd`, `look.gd`,
  `sound.gd`), and most of `test_place_sounds.gd` and `test_models.gd`.
- **Searched in all of `src/`:** process, network, deserialiser, dynamic load, rich text, file and log calls. All 93 SVG files: scripts, links,
  embedded images, styles, entities.
- **Tests I ran on this PC:**

  | Suite | Result |
  |---|---|
  | Lock | 42 of 42 files OK |
  | Lint | `checked 64 scripts, 0 with errors` |
  | Unit | `89 tests, 0 failed checks`; release rules 2 of 2 |
  | Acceptance (static) with the developer's exe, benchmark and pictures | 56 of 56, 0 skipped |
  | Acceptance (game, 3D, screens), one run | `239 tests, 239 passed, 0 failed` |

- **GitHub CI on this exact commit** (run 51759260366, read with `gh`): `test` and `scan` passed. Game 239 of 239; static 53 passed and 3 skipped (they
  need outside files). `plan` and `release` were skipped, as they should be on a pull request.
- **Release rules on the real project:** `hold`, "the user has not said yes to anything yet". `approvals.json` has no records.
- **Decision log:** recomputed the hash chain: 251 records, 0 breaks.
- **Exe** (developer's local build, sha256 `35d179312aac…`): searched its bytes, did not run it. No hits for `src/tools`, `tests/`, `approvals.json` or
  this PC's user folder (control: `src/core/core` has 4).
- **Prompt injection:** searched code, tools, tests, texts, workflows and root documents for text aimed at a reviewer. Nothing found.
- **Independence:** I read no other review. While checking the decision log I saw the UX reviewer's one-paragraph decision record; nothing here is based on it.
- **Unavailable or not done:**
  - The guard forbids downloads, so I could not compare `Nunito.ttf` with the original (SEC-F-13).
  - `override.cfg` trial (SEC-F-11): it needs files to be written, and my role may write only this report.
  - Branch protection: not checked. The guard refused the GitHub API last time, and I did not try again.
  - Sign-off hash: not settled. The plain SHA-256 of `REQUIREMENTS.md` differs from `SIGNOFF.json`, which may only mean that the factory's script hashes
    it in another way. The guard refused my command to read that script. The gate must run `signoff-hash.sh`.

## Status of earlier security findings
| ID | Severity | Status now | What I found in iteration 9 |
|---|---|---|---|
| SEC-F-17 | medium | **Closed** | The `engine_patch` branch of `decide()` now holds when any withdrawn release, of whatever game, has a Godot version above the one in the yes and not above the new one. The tests run the real script: the withdrawn version, the next small version, a new yes, and nothing withdrawn. They also run in CI. |
| SEC-F-13 | low | Open, wider | The new recordings and the new font have no recorded hash either. |
| SEC-F-18 | low, needs_validation | Open | The same difference again: CI 0 findings, Windows 1. The CI log does not show the counts. |
| SEC-F-2, SEC-F-9 | medium | Open, unchanged | - |
| SEC-F-6, 8, 12, 15 | low | Open, unchanged | - |
| SEC-F-11 | low, needs_validation | Open, unchanged | - |

## Security review only: findings
New: SEC-F-19 (low). The others are carried over and re-checked.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh:24-25` checks the engine against `SHA512-SUMS.txt` from the same GitHub release as the archives. Small engine updates merge and are released by themselves (user decision FAAFEA1A; ADR-004, threat 8). | A compromised Godot patch release with matching sums, unnoticed for 3 days, passes `test` and `scan` and goes out in the attested exe. Medium: it needs a compromise of the official Godot release. | - | Compare the hashes with a second source, or record them in the repository when the update is proposed and compare again at release time. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | `ci.yml`, job `scan`: with findings, `--check-triage` accepts any ID in the project-owned `.github/SCAN-TRIAGE.md`. There is no CODEOWNERS file. | A merged change that adds a finding ID to the list together with vulnerable code passes the checks. It needs write access or an inattentive merge. | - | Pin the ID set in a static test and add CODEOWNERS for `.github/` and `release/`. If SEC-F-18 shows that CI never needs the list, remove that branch of the step. |
| SEC-F-19 (new) | low | confirmed | CWE-1059 | A06 | SMB-APP-4 | - | ADR-004 says "review this model when a new kind of outside file … is added". This iteration adds a downloaded font and nine recordings, but only row 10a changed; the ADR has no mention of fonts, recordings, VLC or the speech service. Row 5 says that downloaded files are read "never on a player's PC". That holds for models, but `Nunito.ttf` is in the exe and is read there each time the game draws text. | No direct attack: the font is fixed in git and comes from Google Fonts. The risk is that the next font or sound is swapped in without anybody asking who made it. | - | Add one row: font and recordings (source, who reads them and where, hash), the MP3 decoding in VLC on the developer's PC, and the speech service. |
| SEC-F-13 | low | confirmed | CWE-353 | A08 / A03 | SMB-SUP-4 | - | `prepare_models.py` and `cut_recordings.mjs` read downloaded files without a hash check. `assets/ASSETS.csv` holds no hash, also not for `Nunito.ttf` ("file unchanged"; I measured sha256 `bb55a5ca5c2042335b3991af27c4d0705d0ef41cac6164ac737fd8f2a1e85207`). | A file altered before the first commit could not be told from the original. Git fixes the content after that. | - | Record the SHA-256 of each downloaded file and let the two scripts check it. Compare the font once with the file at the address in `ASSETS.csv`. |
| SEC-F-18 | low | needs_validation | CWE-1059 | A03 | SMB-SUP-5 | SCAN-133d25ca | CI run 51759260366: `SCAN COMPLETE: findings=0`. The review scan of the same commit, configuration and scanner versions finds 1. `SCAN-TRIAGE.md` expects the finding on Linux as SCAN-20b54c78. | If the Linux run covers fewer files or rules, a flaw could pass CI. The Windows scans would still catch it before a gated merge, but not in a Renovate merge. | Missing fact: how many rules and files the CI run covered. Safe check: open the summary page of run 51759260366 and compare it with 695 rules and 1640 files. The log I can read does not hold these numbers. | If the numbers match, note the platform difference in `SCAN-TRIAGE.md`. If not, report it to the owner of the factory scan. |
| SEC-F-15 | low | confirmed | CWE-345 | A08 | SMB-OWASP-5 | - | `plan.mjs`, `missing()`: `by` must be the text "human" and `decision_id` any non-empty text. ADR-004 row 10a accepts this. | A yes with a made-up decision ID is merged, and CI releases it. | - | Require that the ID exists in `.factory/decisions.jsonl` with actor `human`. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | `ci.yml`, job `release`: the `.sha256` file is in the same release as the exe, and `subject-path` covers only the exe, not the SBOM or `release.json`. | Someone who can edit releases swaps exe and checksum together, or changes the `release.json` of a withdrawn release so that the rules no longer recognise it. | - | Turn on immutable releases or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM and `release.json` too. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml`, job `release`: `contents`, `id-token`, `attestations` and `issues` are writable for the whole job, including the import and the run of the built exe. | Needs another flaw first (a parser flaw in Godot plus a crafted file, or SEC-F-2). Code in those steps could then request a signing token. | - | Split it into a read-only `build` job, a `publish` job and a small issue job. |
| SEC-F-11 | low | needs_validation | CWE-15 | A08 | SMB-AI-8 | - | `project.godot:16` sets `disable_project_settings_override=true`. ADR-004 (threat 11) relies on it, but no test shows that the exe obeys it. | Defence in depth: planting `override.cfg` needs write access to the game folder, which already allows replacing the exe. | Missing fact: whether the exported exe ignores an `override.cfg` beside it. Safe check: copy the exe to an empty folder with an `override.cfg` that names a missing main scene, run it headless and look for an error about that scene. | Add that step next to `check-no-appdata.sh`. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py` is unchanged apart from two comments: `post()` reads the response without a size limit, and no manifest of the voice files exists. | Development time only. A swapped voice file cannot be noticed in review. | - | Write a manifest with hashes and test it, and cap the response size. |

## What I checked in the new parts
| Part | Result |
|---|---|
| New screens (`ui*.gd`) | Names go into plain labels, buttons and tooltips; no rich text. Picture paths from a profile use only values the schema has checked against fixed lists. |
| SVG drawn at run time | Built from numbers and constant colours only. |
| 93 SVG files, edited by hand | No script, link, embedded image, style or entity in any of them. |
| Parent gate and deletion | Still behind the gate. Deleting asks again, and "no" is the first button. |
| Settings focus (FR-026 AC-6) | Starts on the choice that already holds, so one Enter too many changes nothing. |
| Change of player | The voice queue is cleared and the message removed, so nothing said to one child goes on for the next. |
| Clock answer "345" | The pattern has fixed lengths and cannot be made slow. |
| Sounds | File names come from fixed words in the code. |
| `cut_recordings.mjs` | Starts VLC with an argument array, without a shell. File names are fixed; only the folder comes from the command line. Developer tool, not in the exe. |
| Picture command | It now deletes made-up players, but only in its own throw-away folder (`stage.gd`). |
| Save files, schema, log | No change in `profile_store.gd`, `profile_schema.gd` or `game_log.gd`. |
| CI step for `tests/unit/*.test.mjs` | Runs in the `test` job with a read-only token. `failglob` stops it when no file matches. |
| Public factory records | The repository is public and `.factory` is outside the file scan. My own gitleaks runs over `.factory` and the whole git history found nothing; the shared scan covers the history too. |

## Security review only: static scan results
Scan directory: `.factory/iterations/9/scans/review/` · `scan.mjs --verify` result: **VERIFIED**
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify .factory/iterations/9/scans/review .
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash 46d59d721afa

Coverage gaps and suppressions judged:
- **26 files listed as not scanned:** acceptable. The list is partly wrong: semgrep's own output names `cut_recordings.mjs`, `ogg_cut.mjs`,
  `prepare_models.py`, `ci.yml`, `scan.mjs` and others as scanned, with Windows backslashes that the summary does not match. The files under `tests/` were
  really left out. Of those I read `recordings.test.mjs`, `release_rules.test.mjs` and the changes in the others.
- **2 semgrep engine warnings** (`curl-eval` and `gha-curl-pipe-shell` on `ci.yml`): acceptable. By hand: no step pipes a download into a shell.
- **trivy found 0 targets:** acceptable. There is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` keeps `minimumReleaseAge: "3 days"`.
- **`.factory` excluded:** acceptable; see "Public factory records" above.
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **5 inline markers:** acceptable, none new. Three are the scanner's own code, `make_voice.py:88` is HTTPS with certificate checks on, and
  `plan.mjs:95` compares two public file hashes.
- **`ci-scan-*` findings:** none. `scan.mjs` and `scanners.json` have the same SHA-256 as the factory copies. The result in CI differs: SEC-F-18.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive | `spawnSync` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. The file's sha256 `39952487f189…` equals the factory copy's. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage .factory/iterations/9/scans/review .factory/iterations/9/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game without accounts. No network call in `src/`. The parent gate is documented as a child lock (SEC-005), and deletion stays behind it. |
| A02 Security Misconfiguration | pass | `ci.yml` defaults to `contents: read` with `persist-credentials: false`. Test helpers and `src/tools/` are not in the exe. Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No package, action or addon added. Actions pinned by commit SHA; SBOM and provenance steps present. Open: SEC-F-2, SEC-F-9 (medium), SEC-F-13, SEC-F-18 (low). |
| A04 Cryptographic Failures | pass | gitleaks: 0 findings in files, `.factory` and history. SHA-256 from `node:crypto`. The CRC in `ogg_cut.mjs` is part of the Ogg format, not a security check. |
| A05 Injection | pass | No shell, eval or object deserialiser in the shipped code. Labels are plain text; run-time SVG holds only numbers and constants. Workflow values reach the shell through `env` or quoted variables. |
| A06 Insecure Design | pass (follow-up) | A threat model exists and covers the release rules of this iteration. It does not yet cover the new font and recordings: SEC-F-19 (low). |
| A07 Authentication Failures | n/a | The product has no authentication, by design. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | `profile_schema.gd` checks every field; files are capped at 1 MB. A release needs a yes bound to the game hash, or the small-update rule, now without the gap of SEC-F-17. Open: SEC-F-2, 6, 9, 11, 12, 13, 15. |
| A09 Security Logging and Alerting Failures | pass | Names are masked in the log and no log call was added. Each automatic engine release opens an issue. |
| A10 Mishandling of Exceptional Conditions | pass | Damaged, missing or incomplete release facts hold or stop the job. Broken saves are set aside. A script error now fails a unit test instead of being counted as passed. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added. The new tools import only `node:` modules and each other. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. `approvals.json` is still empty, so nobody wrote a yes for the user. |
| SMB-AI-3 No security control disabled to make things work | pass | No check left CI and no new suppression. The human approved the changed locked tests beforehand; the contrast limit is the same. |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. Game rules stay in `src/core`, and the release rules run in CI. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO or FIXME in `src/`, `tools/` or `tests/`. The old sound and icon scripts are removed. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | `createHash`, `parseArgs`, `sha512sum -c` and `attest-build-provenance` are used as documented. The `gh` calls in `plan` and `release` were read, not run. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | For SEC-F-17 I checked both ways to a release (own yes, small update). For missing hashes I checked models, font, recordings and voice (SEC-F-12, SEC-F-13). |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | The release tests run the real script on a made-up project. Missing: a made-up decision ID (SEC-F-15), a pin on `SCAN-TRIAGE.md` (SEC-F-9), `override.cfg` on the exe (SEC-F-11). This covers security tests only. |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check (`shasum -a 256 -c SHA256SUMS`): **OK**, all 9 listed files (`PROVENANCE.md` is not in that list). I read the five guides marked "yes" or
"partial" with a result below in full, except `AI-AND-LLM.md`.

| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | JSON-only saves, plain labels, number-only SVG, quoted workflow values. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user. The parent gate is a child lock by requirement. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | No new file access in the game. CI archives are unpacked only after the hash check. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. |
| ATTACK-CLASSES.md: Business logic | yes | clean | SEC-F-17 is closed. I looked for further ways around a withdrawal and found none. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | Nothing of one player stays on the screen or in the voice queue for the next. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2, SEC-F-8) | A bad engine release together with the wide rights of the release job. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, 12, 13, 15, 19); needs_validation (SEC-F-11, SEC-F-18) | Differences between what is recorded and what is checked. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets or debug routes. `save/`, `build/` and logs are ignored by git. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, 6, 8, 9, 13, 15); needs_validation (SEC-F-18) | The release rebuilds from the pushed commit and restores no cache or artifact. Branch protection was not checked. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment. CI permissions: SEC-F-8. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | Saves are capped, and faded sounds and old stars are freed. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean | The storage and deletion code is unchanged. `.rikutud` files stay by requirement (SEC-006), and the settings say so. |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12). No model or agent in the product; guide not read. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (`web=false`). |

## Exploitability (high or critical findings)
There is no high or critical finding.

## Strengths worth keeping
- The fix for SEC-F-17 also holds the next small engine version, which may have the same fault, and its test runs in CI.
- `cut_recordings.mjs` writes down every cut and change, so a sound can be made again from its source.
- The unit-test runner now counts script errors as failures.

## Summary
The new interface and sounds give outside data no new way into the game. SEC-F-17 is closed. The one new finding is low: the threat model does not mention
the downloaded font and recordings (SEC-F-19). The review scan is VERIFIED and COMPLETE, and its one finding is the known false positive.

Open: SEC-F-2 and SEC-F-9 (medium); SEC-F-6, 8, 11, 12, 13, 15, 18 and 19 (low).

For the gate:
- Run `signoff-hash.sh` for version 5 and check the branch protection; I could settle neither.
- Look at the summary page of CI run 51759260366 to settle SEC-F-18.
- `plan`, `release` and the issue step have still never run on GitHub.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
