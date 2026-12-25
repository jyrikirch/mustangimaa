# Security review: iteration 10 (requirements version 5, small round)
Reviewer: security-reviewer · Date: 2026-12-25 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers commit `7e33bff` (branch `iteration-10`, draft pull request 5), scan tree `d43b7e846bcb`,
game hash `b7044439ad91da0ac73b59e963699f22849d3e37788d1e75c037904c2ce73d51`.

## Method (what you did, including commands run and tools that were unavailable)
- **Previous gate** (`iterations/9/approval.md`, PASS): it lists SEC-F-19 as new and the older security items as follow-ups. All are re-checked below.
- **Read in full:** every change since iteration 9 (`git diff 2081009 HEAD`: 16 files outside `.factory/`), ADR-004, `ci.yml`, `SCAN-TRIAGE.md`,
  `plan.mjs`, `install-godot.sh`, `check-no-appdata.sh`, `renovate.json`, `profile_store.gd`, `game_log.gd`, `ui_settings.gd`, `source_hashes.test.mjs`.
- **Read in part:** `cut_recordings.mjs`, `profile_schema.gd`, `core.gd`, `main.gd`, `ui.gd`, `scan.mjs`, `release_rules.test.mjs`, `export_presets.cfg`.
- **Unchanged since iteration 9** (`git diff`, 0 files): `.github/`, locked tests, `tools/release/`, `tools/ci/`, `release/`, save and log code,
  `project.godot`, `export_presets.cfg`, `renovate.json`.
- **Searched in `src/` outside `src/tools`:** network, process, deserialiser, rich text and dynamic code calls: none. All SVG files under `assets/`: no script,
  link, embedded image, style or entity.
- **Tests I ran on this PC:**

  | Suite | Result |
  |---|---|
  | Lock | every line `OK` |
  | Lint | `checked 65 scripts, 0 with errors` |
  | Unit | `98 tests, 0 failed checks`; release rules and source hashes 4 of 4 |
  | Acceptance (game, 3D, screens) | `239 tests, 239 passed, 0 failed` |
  | Acceptance (static) with the developer's exe, benchmark and pictures | 56 of 56, 0 skipped |

- **`override.cfg` trial** (settles SEC-F-11). I used copies in a scratch folder under `reviews/security-screens/` and deleted them afterwards. Both the exe
  and a small control project got an `override.cfg` that names a missing main scene. The control failed with `Cannot open file 'res://planted_missing.tscn'`,
  so the file format works. The exe printed the same output with and without the file, and its log says `game started` for both runs.
- **GitHub CI on this exact commit** (run 51768752749): `test` and `scan` passed; `plan` and `release` were skipped, as they should be on a pull request.
  Unit 98, game 239 of 239, static 53 passed and 3 skipped (they need outside files), `SCAN COMPLETE: findings=0`.
- **Release rules on the real project:** `hold`, "the user has not said yes to anything yet". `approvals.json` has no records.
- **Decision log:** hash chain recomputed before I added my own record: 263 records, 0 breaks.
- **Exe** (sha256 `bfe36d26…eab3c8`): no hits for `src/tools`, `tests/unit`, `approvals.json` or this PC's user folder (control: `src/core/core` has 3).
- **Prompt injection:** searched code, tools, tests, workflows and root documents for text aimed at a reviewer. Nothing found. `i18n/` was not in this search;
  it has not changed since iteration 9.
- **Independence:** I read no other review of this iteration.
- **Not done:**
  - Branch protection: the guard refused the GitHub API in an earlier iteration, and I did not try again.
  - SEC-F-18: the CI log does not hold the scan's rule and file counts.
  - Sign-off hash: not checked; the gate does this.
  - The font was not compared with the file at its source address. I only checked it against the recorded hash.

## Status of earlier security findings
| ID | Severity | Status now | What I found in iteration 10 |
|---|---|---|---|
| SEC-F-19 | low | **Closed** | ADR-004 has rows 7a to 7d: font, recordings and VLC, their licences, the speech service. I compared them with the code; they also say what is left. |
| SEC-F-11 | low | **Closed** | The exe ignores a planted `override.cfg` (trial above). |
| SEC-F-13 | low | Open, smaller | Font and nine recordings now have a SHA-256. The script checks it before VLC opens a file and stops on a difference or a missing entry. 3D models and textures still have none. |
| SEC-F-18 | low, needs_validation | Open | The same difference again: CI 0 findings, Windows 1. |
| SEC-F-2, SEC-F-9 | medium | Open, unchanged | - |
| SEC-F-6, 8, 12, 15 | low | Open, unchanged | - |

## Security review only: findings
No new finding. These are carried over and re-checked.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh`: the engine is checked against `SHA512-SUMS.txt` from the same GitHub release as the archives. Small engine updates merge and are released by themselves (user decision FAAFEA1A; ADR-004, threat 8). | A compromised Godot patch release with matching sums, unnoticed for 3 days, passes `test` and `scan` and goes out in the attested exe. Medium: it needs a compromise of the official Godot release. | - | Compare the hashes with a second source, or record them in the repository when the update is proposed and compare again at release time. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | `ci.yml`, job `scan`: with findings, `--check-triage` accepts any ID in the project-owned `.github/SCAN-TRIAGE.md`. | A merged change that adds a finding ID to the list together with vulnerable code passes the checks. It needs write access or an inattentive merge. | - | Pin the ID set in a static test and add CODEOWNERS for `.github/` and `release/`. If SEC-F-18 shows that CI never needs the list, remove that branch of the step. |
| SEC-F-13 | low | confirmed | CWE-353 | A08 / A03 | SMB-SUP-4 | - | `assets/ASSETS.csv` has no hash for the 3D models and the two ground textures. Fixed for `Nunito.ttf` and the recordings (`cut_recordings.mjs`, `recording()`; `source_hashes.test.mjs`). | A model altered before the first commit could not be told from the original. Git fixes the content after that. | - | Record the SHA-256 of each downloaded model pack and texture and let `prepare_models.py` check it. |
| SEC-F-18 | low | needs_validation | CWE-1059 | A03 | SMB-SUP-5 | SCAN-133d25ca | CI run 51768752749: `SCAN COMPLETE: findings=0`. The review scan of the same commit finds 1. `SCAN-TRIAGE.md` expects the finding on Linux as SCAN-20b54c78. | If the Linux run covers fewer files or rules, a flaw could pass CI. The Windows scans would still catch it before a gated merge, but not in a Renovate merge. | Missing fact: how many rules and files the CI run covered. Safe check: open the summary page of run 51768752749 and compare it with 695 rules and 1640 files. | If the numbers match, note the platform difference in `SCAN-TRIAGE.md`. If not, report it to the owner of the factory scan. |
| SEC-F-15 | low | confirmed | CWE-345 | A08 | SMB-OWASP-5 | - | `plan.mjs`, `missing()`: `by` must be the text "human" and `decision_id` any non-empty text. ADR-004 row 10a accepts this. | A yes with a made-up decision ID is merged, and CI releases it. | - | Require that the ID exists in `.factory/decisions.jsonl` with actor `human`. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | `ci.yml`, job `release`: the `.sha256` file is in the same release as the exe, and `subject-path` covers only the exe, not the SBOM or `release.json`. | Someone who can edit releases swaps exe and checksum together, or changes the `release.json` of a withdrawn release so that the rules no longer recognise it. | - | Turn on immutable releases or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM and `release.json` too. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml`, job `release`: `contents`, `id-token`, `attestations` and `issues` are writable for the whole job, including the import and the run of the built exe. | Needs another flaw first (a parser flaw in Godot plus a crafted file, or SEC-F-2). Code in those steps could then request a signing token. | - | Split it into a read-only `build` job, a `publish` job and a small issue job. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py:93`: `resp.read()` has no size limit, and no manifest of the voice files exists (ADR-004 row 7d says so). | Development time only. A swapped voice file cannot be noticed in review. | - | Write a manifest with hashes and test it, and cap the response size. |

## What I checked in the changed parts
| Part | Result |
|---|---|
| Player on the delete question | `player_to_delete()` answers only on that screen and returns copies. The name goes into a plain label; the picture path uses only gender and face values that the schema has checked against fixed lists. |
| Esc and gamepad B | They close the settings or answer "no". They cannot open the settings, pass the parent gate or confirm a deletion. |
| Long message, tiles, task sentences, focus links | Layout and fixed text keys only; no outside data reaches a new place. |
| `place_in()` | Pure arithmetic on fixed part lengths; the result always lies inside the part. |
| Hash check in `cut_recordings.mjs` | Fails closed: an unknown name has no hash and stops the script. VLC is started with an argument array, without a shell. |
| Picture command | Developer tool, not in the exe. It now ends with exit code 1 on a fault. |
| Unit-test runner | `await` lets a test wait for frames; script errors still count as failures. |

## Security review only: static scan results
Scan directory: `.factory/iterations/10/scans/review/` · `scan.mjs --verify` result: **VERIFIED**
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/10/scans/review C:/Users/jyrik/Claude/projects/mustangimaa
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash d43b7e846bcb

Coverage gaps and suppressions judged:
- **27 files listed as not scanned:** acceptable. One more than in iteration 9. The visible part of the list names tests, CI files, scanner files and tools.
  I read the changed ones by hand, including the new `source_hashes.test.mjs`.
- **2 semgrep errors:** acceptable. The counts are the same as in iteration 9, where they were two rule warnings on `ci.yml`, and that file has not changed. No step
  pipes a download into a shell.
- **trivy found 0 targets:** acceptable. There is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` keeps `minimumReleaseAge: "3 days"`.
- **`.factory` excluded from the scan:** acceptable; it holds records, not shipped code. I did not run gitleaks over it separately this time.
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **5 inline markers:** acceptable, none new. Three are the scanner's own code, `make_voice.py:88` is HTTPS with certificate checks on, and
  `plan.mjs:95` compares two public file hashes.
- **The developer renamed two variables** in `cut_recordings.mjs` after a timing-attack warning. That is not a hidden flaw: the line compares public checksums.
- **`ci-scan-*` findings:** none. `scan.mjs` and `scanners.json` have the same SHA-256 as the factory copies. The result in CI differs: SEC-F-18.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive | `spawnSync` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. The file's sha256 `39952487f189…` equals the factory copy's. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/10/scans/review C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/10/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game without accounts; no network call in the shipped `src/`. The new Esc and B handling only leaves the settings or says "no" (`main.gd`, `_unhandled_input`). The parent gate is documented as a child lock (SEC-005). |
| A02 Security Misconfiguration | pass | `ci.yml` defaults to `contents: read` with `persist-credentials: false`. `override.cfg` is ignored by the exe (tried). Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No package, action or addon added. Actions pinned by commit SHA; SBOM and provenance steps present. Open: SEC-F-2, SEC-F-9 (medium), SEC-F-13, SEC-F-18 (low). |
| A04 Cryptographic Failures | pass | gitleaks: 0 findings in files and history. SHA-256 from `node:crypto`. No secrets or keys in the product. |
| A05 Injection | pass | No shell, eval or object deserialiser in the shipped code. The player's name on the delete question is a plain label. Workflow values reach the shell through `env` or quoted variables. |
| A06 Insecure Design | pass | ADR-004 is current: it now covers the font, the recordings, VLC and the speech service (SEC-F-19 closed). |
| A07 Authentication Failures | n/a | The product has no authentication, by design. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | Save files are checked field by field and capped at 1 MB. A release needs a yes bound to the game hash, or the small-update rule. Font and recordings are bound to a hash. Open: SEC-F-2, 6, 9, 12, 13, 15. |
| A09 Security Logging and Alerting Failures | pass | Names are masked in the log and no log call was added. Each automatic engine release opens an issue. |
| A10 Mishandling of Exceptional Conditions | pass | A wrong or unknown recording stops the script. Damaged release facts hold or stop the job. Broken saves are set aside. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added. The new test and the sound script import only `node:` modules and one local file. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. `approvals.json` is still empty, so nobody wrote a yes for the user. |
| SMB-AI-3 No security control disabled to make things work | pass | No change in `.github/` or the locked tests, and no new suppression. |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. Deletion is checked in `core.gd`, not only in the screen; the release rules run in CI. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO, FIXME or HACK in `src/`, `tools/` or `tests/`. Developer tools are not in the exe. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | `createHash` is used as documented. Godot's setting against `override.cfg` works in the real exe. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | Missing hashes: checked font, recordings, models, textures and voice files (SEC-F-12, SEC-F-13). |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | The font test hashes the real file. The recordings are not in the repository, so their test checks names and hash format; the script does the real check. Missing: a made-up decision ID (SEC-F-15), a pin on `SCAN-TRIAGE.md` (SEC-F-9). This covers security tests only. |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check (`shasum -a 256 -c SHA256SUMS`): **OK**, all 9 listed files. I read all guides marked "yes" or "partial" below.

| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | JSON-only saves, plain labels, quoted workflow values. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user. The parent gate is a child lock by requirement. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | No new file access in the game. CI archives are unpacked only after the hash check. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. |
| ATTACK-CLASSES.md: Business logic | yes | clean | The delete question, its safe answer and the way back were followed through every state. |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The delete question shows a name only behind the parent gate, where the list already shows it. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2, SEC-F-8) | A bad engine release together with the wide rights of the release job. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, 12, 13, 15); needs_validation (SEC-F-18) | Differences between what is recorded and what is checked. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets or debug routes. `save/`, `build/` and logs are ignored by git. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, 6, 8, 9, 13, 15); needs_validation (SEC-F-18) | The release rebuilds from the pushed commit and restores no cache or artifact. Branch protection was not checked. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment. CI permissions: SEC-F-8. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | Saves and settings are capped. The new code has no loop over outside data. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean | Deletion removes the save, its backup and the temporary file. `.rikutud` files stay by requirement (SEC-006), and the settings say so. |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12). No model or agent in the product. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (`web=false`). |

## Exploitability (high or critical findings)
There is no high or critical finding.

## Strengths worth keeping
- The sound script checks a recording before the decoder opens it, not after.
- ADR-004 says for each new row what is not covered, for example that the first download had no hash to compare with.
- The delete question now names the player, so a wrong row is noticed before data is lost.

## Summary
This small round gives outside data no new way into the game. SEC-F-19 is closed by the new threat model rows and SEC-F-11 by my trial with the real exe. SEC-F-13
is smaller. There is no new finding. The review scan is VERIFIED and COMPLETE, and its one finding is the known false positive.

Open: SEC-F-2 and SEC-F-9 (medium); SEC-F-6, 8, 12, 13, 15 and 18 (low).

For the gate:
- Old pull requests 1, 2 and 3 are still open (`gh pr list`), and 1 and 2 are not drafts. Condition 3 of the last verdict still stands. Pull request 4 is open too.
- Check the branch protection, and the summary page of CI run 51768752749 for SEC-F-18.
- `plan`, `release` and the issue step have still never run on GitHub.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
