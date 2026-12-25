# Security review: iteration 7 (requirements version 3)
Reviewer: security-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers the uncommitted working tree on top of `b1e2441`, scan tree `1050fdfcd9bd`.

## Method (what you did, including commands run and tools that were unavailable)
- **Previous gate** (`iterations/6/approval.md`, ESCALATE): no item is assigned to security. The open follow-ups are SEC-F-2, 6, 8, 9, 11, 12 and 13.
- **Read in full:** `ci.yml`, `plan.mjs`, `followup.mjs`, `approvals.json`, `release.test.mjs`, `security.test.mjs`, `install-godot.sh`,
  `check-no-appdata.sh`, `renovate.json`, `export_presets.cfg`, `project.godot`, `RUNBOOK.md`, ADR-003, ADR-004, `profile_schema.gd`,
  `profile_store.gd`, `game_log.gd`, `ui_gate.gd`, `ui_overlay.gd`, `ui_task_pictures.gd`.
- **Read as diffs:** `src/core`, `main.gd`, `ui.gd`, `world.gd`, `walker.gd`, `horse.gd`, `person.gd`, `src/tools`.
- **Searched only:** the rest of `src/` (process, network, deserialiser, dynamic load and log calls). The changes in `ride_view.gd`,
  `horse_clips.gd`, `tack.gd`, `plants.gd` and the unit tests were not read line by line.
- **Tests I ran:**

  | Suite | Result |
  |---|---|
  | Lock | 29 of 29 files OK |
  | Lint | `checked 58 scripts, 0 with errors` |
  | Unit | `76 tests, 0 failed checks` |
  | Acceptance (static) with the developer's exe, benchmark and pictures | `tests 48, pass 48, fail 0, skipped 0` |
  | Acceptance (game, 3D, screens) | first run `190 tests, 189 passed, 1 failed`; three later runs `190 passed, 0 failed` |
  | Voice guard | `0 still silent placeholders` |

- **The one failed run:** I had kept only the last lines of output, so I do not know which test failed. Unit and static suites ran at the same
  time, but one later run under the same load passed. Other processes may also have used the shared `.acceptance-tmp/` folder.
  The cause is unproven. A failure like this stops a release and never lets one through, so it is not a security finding. The code review or the
  gate should watch for it.
- **Release rules on the real project:** `plan.mjs --root .` answers `hold`, "the user has not said yes to anything yet", with game hash
  `ca97ea2a…52ff49d6`, the hash named in the dev report.
- **Decision log:** recomputed the hash chain: 191 records, 0 breaks.
- **Exe** (developer's local build): searched its bytes, did not run it.
- **Prompt injection:** searched source, tools, tests, texts, workflows and guides for reviewer-directed text. Nothing found.
- **Unavailable or not done:**
  - The factory guard refused two scripts: one that wrote made-up release cases to the scratch folder, and one that kept them in memory. I did not
    work around it. SEC-F-14 to 16 rest on the code and on the project's own passing tests.
  - GitHub: CI results, branch protection, and the new `plan` job and issue step, which have never run.
  - The sign-off hash: the raw SHA-256 of `REQUIREMENTS.md` differs from `SIGNOFF.json`. It differed in the same way for version 2, which the gate
    accepted with `signoff-hash.sh`. I could not run that script, so the gate must check it.
  - The `override.cfg` check (SEC-F-11) needs files written to a test folder.

## Status of earlier security findings
| ID | Severity | Status now | Change in iteration 7 |
|---|---|---|---|
| SEC-F-2 | medium | Open | The user chose automatic small engine updates (FAAFEA1A), so the earlier advice to turn automerge off no longer applies. |
| SEC-F-6 | low | Open | `release.json` is one more file outside the provenance. |
| SEC-F-8 | low | Open, slightly wider | The release job also got `issues: write`. |
| SEC-F-9 | medium | Open, unchanged | - |
| SEC-F-11 | low, needs_validation | Open, unchanged | - |
| SEC-F-12 | low | Open, unchanged | - |
| SEC-F-13 | low | Open, unchanged | The developer reports not having the archives. |

## Security review only: findings
New: SEC-F-14 (medium), SEC-F-15 and SEC-F-16 (low). The others are carried over and re-checked.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-14 (new) | medium | confirmed | CWE-841 | A08 / A06 | SMB-OWASP-5 | - | `ci.yml`, job `plan`, leaves pre-releases out, so `plan.mjs` never learns that a version was withdrawn. `decide()` then sees last release 4.8, now 4.8.1, newest record yes, and answers `release engine_patch`. The passing test "a small Godot update of an approved game is released without asking" uses exactly these inputs. A withdrawn `approved` release behaves the same way. `RUNBOOK.md`, "Roll back", withdraws first (step 1) and asks for a recorded no only "if the user said no" (step 2). | A release is withdrawn, for example for a security flaw. Before a no or a revert is merged, any other merge to `main` (Renovate merges action updates by itself) publishes the same game and engine again as the newest release. Medium: it needs a rollback and another merge in between. | - | Let the `plan` job pass the facts of withdrawn releases to `plan.mjs`, and hold when the same game hash and Godot version is among them, until a newer yes. At once: make the runbook record a no before every withdrawal, whatever the reason. |
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | `install-godot.sh` checks the engine against `SHA512-SUMS.txt` from the same GitHub release as the archives. Small engine updates merge and are released by themselves. ADR-004 (threat 8) records it as open, and the user chose the automatic path (FAAFEA1A). | A compromised Godot patch release with matching sums, unnoticed for 3 days, passes `test` and `scan` and goes out in the attested exe. The look-and-speed check within 7 days would not reveal it. | - | Keep the automatic path, but compare the hashes with a second source, or record them in the repository when the update is proposed and compare again at release time. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | The CI `--check-triage` accepts any ID in the project-owned `.github/SCAN-TRIAGE.md`. No test pins its content, and there is no CODEOWNERS file. | A merged change that adds a finding ID to the list together with vulnerable code passes the checks. It needs write access or an inattentive merge. | - | Add a static test that pins the ID set to the two known IDs. Add CODEOWNERS for `.github/` and `release/`. |
| SEC-F-15 (new) | low | confirmed | CWE-345 | A08 | SMB-OWASP-5 | - | `plan.mjs`, `missing()`: `by` must be the text "human" and `decision_id` any non-empty text. The ID is not looked up in `.factory/decisions.jsonl`, which is in the same repository. ADR-004 row 10a accepts that the script cannot tell who wrote a record. | An AI developer or a hurried merge writes a yes with a made-up decision ID, and CI releases it. It needs a merge to `main`. | - | Require that the ID exists in `.factory/decisions.jsonl` with actor `human`. That does not stop a determined writer, but it catches made-up IDs. |
| SEC-F-16 (new) | low | confirmed | CWE-354 | A08 | SMB-SUP-1 | - | `plan.mjs` leaves the top folder `export/` and all `*.log`, `*.uid` and `*.translation` files out of the game hash. `export_presets.cfg` exports all resources and does not exclude `export/` or `*.translation`. | A merged file in `export/` would go into the exe without changing the hash the user approved. The game does not refer to such a file, so it would not run, and a test forbids native libraries. | - | Add `export/*` to `exclude_filter`, leave out only `i18n/texts.et.translation` by name, and add a test that every folder left out of the hash is also left out of the exe. |
| SEC-F-6 | low | confirmed | CWE-345 | A08 | SMB-SUP-3 | - | The `.sha256` file is in the same release as the exe, and the provenance covers only the exe, not the SBOM or `release.json`. | Someone who can edit the release swaps both files and the checksum still matches. A changed `release.json` alone cannot free an unapproved game, because the yes is checked against the repository. | - | Turn on immutable releases, or say in `JUHEND.md` that the checksum only protects the download. Attest the SBOM and `release.json` too. |
| SEC-F-8 | low | confirmed | CWE-250 | A02 | SMB-SUP-5 | - | `ci.yml` release job: `contents`, `id-token`, `attestations` and now `issues` are writable for the whole job, including the model import and the run of the built exe. | Needs another flaw first (a parser flaw in Godot plus a crafted model, or SEC-F-2). Code in those steps could then request a signing token. | - | Split it into a read-only `build` job, a `publish` job and a small job for the issue. |
| SEC-F-11 | low | needs_validation | CWE-15 | A08 | SMB-AI-8 | - | `test_project_settings.gd` checks only the value of `disable_project_settings_override`. ADR-004 (threat 11) relies on the setting working. | Defence in depth: planting `override.cfg` needs write access to the game folder, which already allows replacing the exe. | Missing fact: whether the exported exe ignores an `override.cfg` beside it. Safe check: put a copy of the exe in an empty folder with an `override.cfg` that sets a marker, run it headless and assert the marker has no effect. | Add that step next to `check-no-appdata.sh`. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | `make_voice.py`, `post()`, reads the response without a size limit, and no manifest of the voice files exists. | Development time only. A swapped voice file cannot be noticed in review. | - | Write a manifest with hashes and test it, cap the response size, and add the speech service to ADR-004. |
| SEC-F-13 | low | confirmed | CWE-353 | A08 / A03 | SMB-SUP-4 | - | `ASSETS.csv` calls the downloaded files "unchanged", but no hash of the packs is recorded. | A pack altered before the first commit could not be told from the original. Git fixes the content after that. | - | Record the SHA-256 of each archive, and let `prepare_models.py` check it. |

## What I checked in the new parts
| Part | Result |
|---|---|
| Release gate | `release` needs `test`, `scan` and `plan` for the same commit, and only runs on a push to `main`. An unreachable GitHub or a missing or damaged `release.json` fails the `plan` job. A damaged record file, a no, or an incomplete yes gives `hold`. |
| Workflow injection | Job outputs reach the shell only through `env`. The Godot version and hashes are pattern-checked. The free-text reason goes to the summary page, not to `$GITHUB_OUTPUT`. |
| Pull requests | Read-only token. `plan` and `release` do not run there. |
| Task pictures (`load_svg_from_string`) | The SVG holds only numbers and constant colours. Task text goes into plain labels, never into the SVG. |
| Save file values | No new field. Asset paths use values checked by `profile_schema.gd`. An odd but allowed award (a medal without a tier) only points to a missing picture inside the game. |
| Path finder | The grid is limited to the farm, and saved places come from a fixed list. |
| Parent gate and deletion | Behaviour unchanged. Deletion still needs the gate and a second Yes; the on-screen test passes. |
| Exe contents | 0 hits for `src/tools/`, `release/approvals`, `plan.mjs`, `renovate.json`, `tests/acceptance`, `model_import` and the local profile's file name. |
| Test hooks | `debug_set_bar` and `debug_place_player` do nothing in a release build. |

## Security review only: static scan results
Scan directory: `.factory/iterations/7/scans/review/` · `scan.mjs --verify` result: **VERIFIED** (before and after my tests)
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/7/scans/review C:/Users/jyrik/Claude/projects/mustangimaa
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · config hash 4be08d7bc10a · tree hash 1050fdfcd9bd

Coverage gaps and suppressions judged:
- **24 files semgrep did not scan:** acceptable. I read the security-relevant changed ones the summary names (`ci.yml`, `approvals.json`,
  `release.test.mjs`). The list in SUMMARY.md is cut off after 15 names. The new `plan.mjs` and `followup.mjs` were scanned.
- **2 semgrep engine warnings** (`curl-eval` and `gha-curl-pipe-shell` on `ci.yml`): acceptable. By hand: no step pipes a download into a shell.
- **trivy found 0 targets:** acceptable. There is no lockfile, Dockerfile or infrastructure code.
- **Two release-age rules off by factory policy:** acceptable. `renovate.json` keeps `minimumReleaseAge: "3 days"`.
- **`.factory` excluded:** acceptable (factory records).
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`; `.gitleaksignore` has 0 entries:** acceptable.
- **5 inline markers:** acceptable. Three are the scanner's own code. `make_voice.py:88` is an HTTPS connection with certificate checks on. New:
  `plan.mjs:87` compares two public file hashes, so timing reveals nothing secret.
- **`ci-scan-*` findings:** none. `scan.mjs` and `scanners.json` in the project have the same SHA-256 as the factory copies.
- **Image scan:** n/a, no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive. Its CI allowlisting is reviewed in SEC-F-9. | `spawnSync` runs with an argument array and no shell, and `cmd` is a tool name chosen inside `scan.mjs`, never project or user input. The file's sha256 `39952487f189…` equals the factory copy's. |

`scan.mjs --check-triage` output:
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --check-triage C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/7/scans/review C:/Users/jyrik/Claude/projects/mustangimaa/.factory/iterations/7/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game without accounts. No network code (SEC-002 test passes). The parent gate is documented as a child lock (SEC-005). |
| A02 Security Misconfiguration | pass | `ci.yml` defaults to `contents: read` with `persist-credentials: false`, and `plan` keeps that. Test hooks are off in release builds. Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No new package, action or addon. Actions pinned by commit SHA; SBOM and provenance steps present. Open: SEC-F-2, SEC-F-9 (medium), SEC-F-13 (low). |
| A04 Cryptographic Failures | pass | gitleaks: 0 findings in 2972 files and 11 commits. SHA-256 from `node:crypto` for the game hash. TLS verification is on in `make_voice.py`. |
| A05 Injection | pass | No shell, eval or object deserialiser in the shipped code. Generated SVG has no text input. Workflow values reach the shell through `env`. |
| A06 Insecure Design | pass (follow-up) | ADR-004 is updated for the new release path (rows 7 to 10a). It does not cover a withdrawn release (SEC-F-14) or the speech service (SEC-F-12). |
| A07 Authentication Failures | n/a | The product has no authentication, by design. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | `profile_schema.gd` checks every field and caps files at 1 MB. A release needs a recorded yes bound to the game hash, or the small-update rule. Open: SEC-F-2, 6, 9, 11 to 16. |
| A09 Security Logging and Alerting Failures | pass | The new code writes nothing to the log, and the SEC-004 test passes. Each automatic engine release opens an issue; the runbook says what to do if that step fails. |
| A10 Mishandling of Exceptional Conditions | pass (follow-up) | Unknown, damaged or incomplete release facts hold or fail. The one case that goes on is a withdrawn release (SEC-F-14). Broken saves are quarantined. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No package added. Both new scripts import only `node:` modules. |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. `approvals.json` has no records, so no sample yes was left in it. |
| SMB-AI-3 No security control disabled to make things work | pass | No check was removed from CI. The one new `nosemgrep` is justified (see above). |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. Game rules stay in `src/core`, and the release rules run in CI. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO or FIXME in `src/`, `tools/` or `tests/unit/`. Debug hooks are off in release builds. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | `createHash`, `parseArgs`, `sha512sum -c` and `attest-build-provenance` are used as documented. `gh` options were read, not run. |
| SMB-AI-7 Copied flaws searched for everywhere | pass | For SEC-F-14 I checked both release kinds, and both are affected. For SEC-F-16 I compared every folder left out of the hash with the export filter. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | `release.test.mjs` runs the real script on made-up projects, including no, damaged and incomplete records. Missing: a withdrawn release (SEC-F-14), a made-up decision ID (SEC-F-15), hash against export filter (SEC-F-16), a pin on `SCAN-TRIAGE.md` (SEC-F-9), `override.cfg` (SEC-F-11). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check: **OK**. The guard allows only reading there, so I computed the hashes with `sha256sum` and compared them with `SHA256SUMS`: all 9
listed files match. (`PROVENANCE.md` is not in that list.) I read `ATTACK-CLASSES.md`, `SUPPLY-CHAIN-AND-RELEASE.md`, `CLOUD-AND-DEPLOYMENT.md`,
`RESOURCE-EXHAUSTION-AND-AVAILABILITY.md` and `DATA-ISOLATION-AND-LIFECYCLE.md`.

| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | JSON-only saves, plain-text labels, number-only SVG, workflow values through `env`. |
| ATTACK-CLASSES.md: Access control | partial | clean | One local user. The parent gate is a child lock by requirement. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | No new file access in the game. CI archives are unpacked only after the hash check. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | No secrets. |
| ATTACK-CLASSES.md: Business logic | yes | confirmed (SEC-F-14) | The release rules do not know the state "withdrawn". |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The issue text holds only versions and dates. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2, SEC-F-8, SEC-F-14) | Rollback plus an automatic merge publishes the withdrawn version again. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, 12, 13, 15, 16); needs_validation (SEC-F-11) | The approval record and what the hash leaves out. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | No secrets or debug routes. `save/` and logs are ignored by git. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, 6, 8, 9, 13 to 16) | The release rebuilds from the pushed commit and restores no cache or artifact. Branch protection was not checked. |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deployment. CI permissions are covered by SEC-F-8. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | Saves capped at 1 MB. The new pictures and the path grid are bounded. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean | Save format, deletion and retention are unchanged. |
| AI-AND-LLM.md | partial | clean | Text-to-speech at development time only (SEC-F-12). No model or agent in the product; the guide was not read again. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | No HTTP service or login. |
| CLIENT-SIDE.md | no | n/a | No browser code (`web=false`). |

## Exploitability (high or critical findings)
There is no high or critical finding.

## Strengths worth keeping
- The user's yes is bound to a hash of the whole game, so any later change to code, assets or settings needs a new one.
- The release rules are a small script without network access, tested on made-up projects, and almost every doubt means "hold".
- `approvals.json` was left empty: the developer did not write a yes for the user.

## Summary
The game itself gained no new way for outside data to get in. The new risk is in the release rules. They hold back every unapproved change I tried
to trace, except one: a withdrawn version can come back by itself (SEC-F-14). The review scan is VERIFIED and COMPLETE, and its one finding is
the known false positive.

Open: SEC-F-2, SEC-F-9 and SEC-F-14 (medium); SEC-F-6, 8, 11, 12, 13, 15 and 16 (low).

For the gate:
- Fix SEC-F-14 before the first rollback is ever needed. Until then, record a no before withdrawing any release.
- One of my four game test runs had one failed test that I could not name. Watch for it.
- Check the sign-off hash with `signoff-hash.sh`; I could not.
- The `plan` job, the release job and the issue step have never run on GitHub. The new files are still untracked and must be in the commit.

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
