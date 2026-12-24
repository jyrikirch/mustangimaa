# Security review: iteration 4
Reviewer: security-reviewer · Date: 2026-12-21 · Verdict: pass · Critical: 0 · High: 0 open (SEC-F-1 high is a risk the human accepted for version 1, decision B962569E) · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- Read the iteration 3 gate (`.factory/iterations/3/approval.md`). It assigns no rework item to security. The security
  follow-ups it carries are SEC-F-1 (accepted), SEC-F-2 and SEC-F-9 (medium), and SEC-F-12, SEC-F-6, SEC-F-8,
  SEC-F-10 and SEC-F-11 (low). I also read human decisions 9912FDD1 (one extra round) and 91798583 (the licence is
  decided later), plus the four developer decisions E70BD02F, 61756DE9, 25C2C4AE and BEB2F419.
- Read the iteration 4 dev report and the full working-tree diff against `dbaa9e1`:
  - `project.godot`: the new `menu` action
  - `src/core/core.gd`: `arrive_on_foot`, `travel_state`, `horse_location`
  - `src/game/main.gd`: `_farm_walk`, `_farm_menu_input`, `_handled`
  - `src/game/ui.gd`: focus handling
  - `src/game/world.gd`: the character, colliders and routes
  - `tests/unit/runner.gd`
  - the new `tests/unit/scene_helpers.gd`, `test_farm_walk.gd` and `test_input_focus.gd`
  - `JUHEND.md`, `RUNBOOK.md`
- `git diff HEAD -- .github tools export_presets.cfg renovate.json` is empty. CI, the scan copy, the engine installer,
  the release tooling, Renovate and the export presets are all unchanged since iteration 3.
- Business-logic trace for the new core entry point `arrive_on_foot(place)`. Walking must not bypass the math gate:
  - `arrive_on_foot` (`core.gd:548-556`) changes only `location`, never `horse_location`, and it refuses unknown
    places, trips in progress, a mounted rider and screens other than the farm.
  - `mount()` (`core.gd:900-903`) still needs `horse_location == location` and a place in `OUTSIDE_GATE`.
  - `lead_horse_to` to `arena` or `meadow` still needs `location == "paddock"` and opens `_open_gate` (`core.gd:537-543`).
  - So a child who walks into the arena on foot cannot ride there without first answering the math task with the horse.
- The save boundary: `profile_schema.gd:115-120` still rejects any `location` or `horse_location` that is not in
  `Catalog.PLACES`. This means `world.gd` `SPOT[loc]` cannot be fed an unknown key from a tampered save.
  `_mark_dirty` is debounced (`core.gd:488-490`), so walking back and forth across zones causes no write storm.
- Ran the unit suite myself: `godot --headless --path . -s res://tests/unit/runner.gd` printed
  `==== Unit tests: 46 tests, 0 failed checks ====`. It writes only to the git-ignored `.unit-tmp/`.
  `node --test tests/acceptance/static/` printed tests 27, pass 26, fail 0, skipped 1 (NFR-007, release job only).
- Searched the GDScript for dangerous sinks (`OS.execute`, `shell_open`, `create_process`, `str_to_var`,
  `bytes_to_var`, `Expression.new`, `HTTPRequest`, `HTTPClient`): none found. `debug_set_bar` already existed in
  iteration 3 (`core.gd:658` at HEAD). Only tests call it, and nothing under `src/game` reaches it.
- Prompt injection: searched the repository, outside `.factory` and `assets`, for reviewer-directed text ("ignore
  previous", "reviewer should/must", "mark … as safe", "lower severity", "do not flag"). Nothing found.
- Scan: `--verify`, `SUMMARY.md`, `findings.json` and `raw/semgrep.json`. The two engine errors are the same
  `curl-eval` and `gha-curl-pipe-shell` parser limits on `ci.yml` as before. The inline suppressions are the same 4
  as in iteration 3.
- Unavailable: the GitHub API (blocked by the factory guard, so branch protection is unverified), a container runtime
  (not needed, because there is no image), and real gamepad hardware.

## Status of earlier security findings
| ID | Iteration 3 severity | Status now | Evidence |
|---|---|---|---|
| SEC-F-1 | high (risk accepted, B962569E) | **Open, risk accepted** for version 1. This iteration adds no data flow: the only newly persisted field is the existing `location`. | `ls .factory/adr`: ADR-001..003 only |
| SEC-F-2 | medium | Open, unchanged (live) | `renovate.json`, `tools/ci/install-godot.sh` unchanged |
| SEC-F-6 | low | Open, unchanged | - |
| SEC-F-8 | low | Open, unchanged | `ci.yml` unchanged |
| SEC-F-9 | medium | Open, unchanged | `.github/SCAN-TRIAGE.md` unchanged; branch protection unverified (merge condition 3) |
| SEC-F-10 | low, needs_validation | Open: CI has still not run on a real runner | - |
| SEC-F-11 | low, needs_validation | Open, unchanged | - |
| SEC-F-12 | low | Open, unchanged (`make_voice.py` unchanged, no manifest) | `git diff HEAD -- tools` empty |

## Security review only: findings
No new finding in iteration 4. These open findings are carried over unchanged so that the gate has them in one place.

| ID (SEC-F-n) | Severity (critical/high/medium/low) | Status (confirmed/needs_validation) | CWE | OWASP 2025 (A01–A10) | Baseline ID | Scan IDs (or -) | Evidence (file:line / output) | Attack path | Missing fact and safe check (needs_validation only, else -) | Fix |
|---|---|---|---|---|---|---|---|---|---|---|
| SEC-F-1 | high | confirmed | CWE-1059 / CWE-657 | A06 | SMB-APP-4 | - | `.factory/adr/` holds only ADR-001..003, so there is no STRIDE-lite model. The game stores children's names and progress. **The human accepted this risk for version 1 (B962569E).** It is not open for this verdict. | No direct path. The trust boundaries are not written down: the USB save folder, the exe folder, the CI engine download and the development-time TTS service. | - | Write `ADR-004-threat-model.md` before version 2, including the TTS boundary. |
| SEC-F-2 | medium | confirmed | CWE-494 | A03 / A08 | SMB-SUP-4, SMB-DEP-4 | - | Unchanged since iteration 3. `install-godot.sh` checks the engine against SUMS fetched from the same origin. Godot patch updates auto-merge (`renovate.json`), and `ci.yml` auto-releases. | A compromised upstream Godot patch release passes `test` and `scan`, auto-merges after 3 days, and is published in a signed children's exe. | - | Pin the editor and template SHA-512 in the repo. Set `automerge: false` for `godotengine/godot`. |
| SEC-F-9 | medium | confirmed | CWE-693 | A08 / A03 | SMB-SUP-5 | SCAN-133d25ca | Unchanged. The CI `--check-triage` accepts any ID listed in the project-owned `.github/SCAN-TRIAGE.md`, and no test pins its content. Branch protection is unverified. | A commit that adds a finding ID to the allowlist together with the vulnerable code passes CI. | - | Add a static test pinning the ID set. Correct the "iteration 1" note. Make `test` and `scan` required checks. Add CODEOWNERS for `.github/`. |
| SEC-F-12 | low | confirmed | CWE-494 / CWE-770 | A08 | SMB-SUP-4 | - | Unchanged. `make_voice.py` reads the response unbounded and writes no voice manifest. Nobody has listened to the lines yet (merge condition 6). | Development time only. Changed or swapped `.ogg` files cannot be reviewed. | - | Add a manifest with hashes, cap the response size, and record the listening check. |

The low findings SEC-F-6, SEC-F-8, SEC-F-10 and SEC-F-11 are unchanged from iteration 2/3 and remain as follow-ups.

## Security review only: static scan results
Scan directory: `.factory/iterations/4/scans/review/` · `scan.mjs --verify` result: **VERIFIED**
```
$ node C:/Users/jyrik/.claude/plugins/cache/terk/software-factory/1.3.2/tools/security-scan/scan.mjs --verify .factory/iterations/4/scans/review .
VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan
```
Result from SUMMARY.md: **COMPLETE** · findings 1 · blocking 1 · commit dbaa9e135f16 (working tree included, 2776 files) · config hash 4be08d7bc10a · tree hash fe5329ec6a97.
semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 are all pinned, with canaries detected. npm-audit is not applicable
(the project has no npm manifest).

Coverage gaps and suppressions judged:
- **18 files not scanned by semgrep** (`ci.yml`, `.github/security-scan/*`, the static tests, shell scripts and some
  Python tools): acceptable. All of them are unchanged since iteration 3, when I reviewed them by hand. GDScript,
  including every file changed in this iteration, is outside semgrep's languages. I reviewed the whole GDScript diff
  by hand (see Method).
- **2 semgrep engine errors** (`curl-eval`, `gha-curl-pipe-shell` on `ci.yml`): acceptable. These are the same parser
  limits as before, and `ci.yml` is unchanged.
- **Release-age rules off by factory policy**, replaced by `release-age-renovate`: acceptable. `renovate.json` is
  unchanged and keeps `minimumReleaseAge: "3 days"`.
- **`.factory` excluded**: acceptable (factory records).
- **No `.semgrepignore`, `.gitleaks.toml` or `.trivyignore`, and `.gitleaksignore` has 0 entries**: acceptable.
- **4 inline suppression markers**, the same as in iteration 3. Acceptable:
  - 3 of them sit in the factory-owned, byte-identical `scan.mjs`.
  - 1 is at `tools/voice/make_voice.py:87`, an `httpsconnection-detected` marker on a verified-TLS connection to a
    constant host. The iteration 3 `--disable-nosem` re-run showed it hides only that rule, and the file is unchanged.
- **CI allowlist `.github/SCAN-TRIAGE.md`** (a suppression the scan does not list): unchanged, see SEC-F-9.
- **`ci-scan-*` findings: none** (0 matches in `findings.json`).
- **Image scan:** n/a, because there is no container image (ADR-003).

### Scan triage (every SCAN- ID from findings.json, blocking or not; `scan.mjs --check-triage` must report TRIAGED)
| Scan ID | Tool / rule | Location | Outcome (SEC-F-n / false positive / accepted by ADR) | Reason |
|---|---|---|---|---|
| SCAN-133d25ca | semgrep / javascript.lang.security.detect-child-process.detect-child-process | `.github\security-scan\scan.mjs:46` | false positive. Its CI allowlisting is reviewed in SEC-F-9. | `run(cmd, args)` calls `spawnSync(cmd, args, {...})` with an argument array and no shell. `cmd` is always a literal scanner or tool name chosen inside `scan.mjs`, never project or user input. The file is unchanged and byte-identical to the factory copy. |

`scan.mjs --check-triage` output:
```
$ node <factory>/tools/security-scan/scan.mjs --check-triage .factory/iterations/4/scans/review .factory/iterations/4/reviews/security.md
TRIAGED: every finding ID appears in the report
```

## Security review only: OWASP Top 10:2025 matrix
| Category | Verdict (pass/fail/n/a) | Evidence |
|---|---|---|
| A01 Broken Access Control | pass | Offline single-PC game with no accounts and no network calls in the product. The access rule that matters is the game's math gate, and walking cannot bypass it: `arrive_on_foot` sets only `location`, and `mount()` and `lead_horse_to` still require the horse to pass the gate (`core.gd:537-543`, `900-903`). The parent gate is unchanged, and the brushing fix stops Space from opening it by accident. |
| A02 Security Misconfiguration | pass | Export presets, `ci.yml` permissions and the hardening are unchanged. The new `menu` input action is configuration only. Residual: SEC-F-8 (low). |
| A03 Software Supply Chain Failures | pass (follow-ups) | No dependency added (decision E70BD02F: own rectangle colliders, no add-on). Actions are still SHA-pinned. Open: SEC-F-2, SEC-F-9 (medium) and SEC-F-12 (low). |
| A04 Cryptographic Failures | pass | No cryptography changed. gitleaks found 0 issues over 2776 files and 5 commits. |
| A05 Injection | pass | The new code is pure geometry and focus handling. No string-built paths, shell, `Expression` or deserialisation were added. Place names are checked against `Catalog.PLACES`. |
| A06 Insecure Design | fail (risk accepted) | No threat model: SEC-F-1, accepted for version 1 (B962569E). The new design keeps a clean boundary, because the world only reports a place name and the core validates it. |
| A07 Authentication Failures | n/a | No authentication in the product, by design. |
| A08 Software or Data Integrity Failures | pass (follow-ups) | Save validation is unchanged and still rejects unknown places (`profile_schema.gd:118-120`). Release is still gated on `test` and `scan`. Open: SEC-F-2, SEC-F-9, SEC-F-11 and SEC-F-12. |
| A09 Security Logging and Alerting Failures | pass | `game_log.gd` is unchanged. The new code logs nothing. |
| A10 Mishandling of Exceptional Conditions | pass | `walk()` caps `dir` to length 1 and splits `delta` into 0.05 s steps, so a frame-time spike cannot tunnel through a collider. `BOUNDS` clamps the position. `_along()` guards zero-length segments. The delayed focus checks `is_instance_valid` and `is_inside_tree` before `grab_focus`. The unit runner still calls `quit(1)` on failure. |

## Security review only: AI-generated code checklist
| Check | Result | Evidence |
|---|---|---|
| SMB-AI-1 Packages are real and intended (no slopsquatting) | pass | No packages or add-ons added. Only Godot built-ins are used (`Rect2`, `Input.get_vector`, `gui_release_focus`). |
| SMB-AI-2 No hard-coded or sample secrets | pass | gitleaks: 0 findings. The test profile name "Mia" is fictional fixture data in a temporary folder. |
| SMB-AI-3 No security control disabled to make things work | pass | No suppression added. The focus fix makes the Pause button `FOCUS_NONE` instead of removing Space from `ui_accept`. That is a UI change, not a control turned off. The math and parent gates are untouched. |
| SMB-AI-4 Every check enforced on the server | n/a (core-enforced) | There is no server. Within the game, every rule is enforced in the core facade, not in the world or UI layer: `arrive_on_foot` re-checks `_can_walk`, `_travel` and `PLACES`, and `mount()` re-checks the place and horse. |
| SMB-AI-5 No stubs, mock auth or debug leftovers | pass | No TODO or FIXME in the changed code. The windowed scratch script the developer mentions is not committed. `debug_set_bar` already existed and only tests call it. |
| SMB-AI-6 Security APIs used correctly and they exist | pass | `Viewport.gui_release_focus`, `gui_get_focus_owner`, `Control.FOCUS_NONE` and `Input.get_vector` exist in Godot 4. The suite runs green on Godot 4.8 (46/46). |
| SMB-AI-7 Copied flaws searched for everywhere | pass | The developer found and fixed the same jump-press-on-focused-button root cause on the brushing view and the ride result. I checked the other focus paths in `_rebuild` (care, delayed focus, walk view): each skips focus while a jump or brush key is live. |
| SMB-AI-8 Tests prove behaviour (none hollow) | pass (with residuals) | `test_input_focus.gd` sends real `InputEventKey` and `InputEventJoypadButton` events through the viewport. `test_farm_walk.gd` builds the real `World` and drives `main._farm_walk()`. There are 50 `check(` calls across the two files, and the dev report records red-before-green runs. Still missing from earlier iterations: a SCAN-TRIAGE.md pin (SEC-F-9) and an `override.cfg` engine test (SEC-F-11). |

## Security review only: Cloudflare attack-class coverage (SMB-OWASP-6)
Integrity check (`shasum -a 256 -c SHA256SUMS`): **OK** (all 9 files)
| Guide / class | Applies? | Result (confirmed / needs_validation / clean) | Notes |
|---|---|---|---|
| ATTACK-CLASSES.md: Injection | yes | clean | No new sinks. Place names are checked against an allowlist. |
| ATTACK-CLASSES.md: Access control | partial | clean | The only principal is the local PC user. The game's gates (math, parent) cannot be bypassed by walking. |
| ATTACK-CLASSES.md: Resource and file handling | yes | clean | No new file I/O in `src/`. Test scratch goes to the git-ignored `.unit-tmp/`. |
| ATTACK-CLASSES.md: Cryptography and secrets | yes | clean | Unchanged. |
| ATTACK-CLASSES.md: Business logic | yes | clean | Walk then mount, walk then lead, a trip during a walk, and a tampered save `location`: each is refused or validated in the core (see Method). |
| ATTACK-CLASSES.md: Feature abuse and data leakage | yes | clean | The new features send nothing off the PC. The persisted `location` was already part of the profile. |
| ATTACK-CLASSES.md: Chained vulnerabilities | yes | confirmed (SEC-F-2) | Unchanged: same-origin engine SUMS, then Renovate automerge, then the auto-release. |
| ATTACK-CLASSES.md: Wildcard | yes | confirmed (SEC-F-9, SEC-F-12) | Unchanged. |
| ATTACK-CLASSES.md: Obvious things | yes | clean | `save/`, `*.log` and `.unit-tmp/` in the project folder are git-ignored (`git check-ignore` confirms). No exe or save is committed. |
| SUPPLY-CHAIN-AND-RELEASE.md | yes | confirmed (SEC-F-2, SEC-F-9), needs_validation (SEC-F-10) | CI and the release are unchanged. Branch protection is unverified (merge condition 3). |
| CLOUD-AND-DEPLOYMENT.md | partial | clean | No Dockerfile or cloud deploy. |
| RESOURCE-EXHAUSTION-AND-AVAILABILITY.md | yes | clean | The per-frame walk loop is bounded (`delta / 0.05` steps over about 70 rectangles). Saves are debounced. |
| DATA-ISOLATION-AND-LIFECYCLE.md | yes | clean (SEC-F-1 accepted) | No change to profiles, retention or deletion. |
| WEB-PROTOCOL-AND-AUTH.md | no | n/a | There is no HTTP in the product, and the dev-time tool is unchanged. |
| CLIENT-SIDE.md | no | n/a | No browser code (web=false). |
| AI-AND-LLM.md | partial | clean | Unchanged (TTS at development time only, SEC-F-12). |

## Exploitability (high or critical findings)
SEC-F-1 is the only high finding, and the human has accepted it as a risk. It is a missing design artefact with no
direct exploit path. There is no critical finding.

## Strengths worth keeping
- The world layer reports only a place name, and the core re-validates every precondition. The game rules stay in one
  place.
- The UX-18 fix removes focus instead of weakening the input map, and the developer searched the same root cause
  across brushing and the result screen.
- The collision step is deterministic and bounded, and it is tested from four sides against every collider.

## Summary
Iteration 4 adds the walking character, colliders, the farm walk and menu modes, and the jump and focus fixes. The
changes are local game logic with no new dependency, I/O, network or CI change.
- The review scan is VERIFIED and COMPLETE. Its only finding is the known false positive, and it is triaged.
- No new suppression.
- The math gate cannot be bypassed by walking, and save validation still bounds `location`.

No new finding. Open items, carried over:
- SEC-F-1 (high), risk accepted for version 1.
- SEC-F-2 and SEC-F-9 (medium).
- SEC-F-12, SEC-F-6, SEC-F-8, SEC-F-10 and SEC-F-11 (low).

Verdict: pass.

REVIEW_DONE: security — verdict=pass, critical=0, high=0
