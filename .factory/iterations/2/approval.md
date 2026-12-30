# Approval gate: iteration 2
**VERDICT: REWORK** · Date: 2026-12-20 · Decision ID: F974ED96-3BF5-4453-84BF-1B3B99CC6FE4

## Justification
Iteration 2 fixed what it was asked to fix, and I reproduced the evidence myself:
- The release job now needs `test` and `scan` in one workflow, and `release.yml` is gone.
- Button and error contrast, inline spoken errors and focus handling are fixed. I confirmed this in the code, the
  ratios and the UX screenshots.
- The NFR-006 and `override.cfg` items are done.
- Lint, unit, acceptance and static tests are green. The review scan is VERIFIED, my own scan is COMPLETE and identical
  to it, and the triage is complete.
- SEC-F-1 (no threat model) stays a high risk that the human accepted for version 1 (B962569E). It does not block
  this verdict.

Three things still block, so the verdict is REWORK:
- **ARCH-10 (high, SMB-DEP-4 MUST, NFR-001).** I confirmed it at `renovate.json:9` and `ci.yml:8-10`. Renovate is
  set to branch automerge, but CI runs only on pushes to `main` and on pull requests, so Renovate branches never get a
  status check. Without passing checks Renovate never automerges a branch (unless `ignoreTests` is set). As a result,
  the automatic patch path that NFR-001 and SMB-DEP-4 require does not work.
- **The read-aloud voice is silent, so FR-018 and FR-019 (must) are not met.** The UX review filed this as UX-12
  (medium). I raised it to high, based on what I found myself:
  - All 1254 files in `assets/voice/*.ogg` have the same sha256, `ceaaf8a1…`, which is `assets/audio/vaikus.ogg`
    (silence).
  - The locked tests pass because they check only that the files exist.
  - The game's main users are children who cannot read. With the "run to release" mandate, a PASS would merge and
    auto-publish a game in which no praise, explanation, task or button name can be heard.
  - The iteration-1 gate already said this must be settled before release.
- **The UX review is still incomplete (iteration-1 rework item 7).** I accepted the UI review stub (see below), so the
  MANUAL checks routed to the UI review had to be taken over by the UX review. It did not do that. It also left some
  runnable checks undone for reasons that do not show they were impossible:
  - the 4-profile hint
  - the collision walk
  - the ride screens ("my script was still on the gate screen")
  - mouse hover

There is no open critical finding and no high `needs_validation` finding that was repeated from iteration 1. My scan is
COMPLETE, and no reviewer recommended escalation. None of the ESCALATE rules applies.

The architecture and security reviews disagree on one point. SEC-F-2 assumes that Godot patch updates already
auto-merge to `main`; ARCH-10 shows that they cannot today. I side with ARCH-10, which matches Renovate's documented
behaviour. SEC-F-2's attack path becomes live once ARCH-10 is fixed, which is by design under SMB-DEP-4, so SEC-F-2
stays medium. The disagreement does not change the verdict.

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh mustangimaa` printed `requirements_sha256=6968e5338d9759340194cbb0291ba1d1ee38db4386323bbb8967049202cdd04a`
  and `prototype_sha256=none`.
  - Both values equal SIGNOFF.json and human decision 968CBDD7. P-1 is fixed: SIGNOFF.json was changed from `null` to
    `"none"` by decision 537D559B, and no other field changed.
  - REQUIREMENTS.md: `Status: SIGNED_OFF · Version: 1`.
  - `review-edits/` is empty, and no `applied/` folder is needed.
  - The prototype was skipped by orchestrator decision 24E51609, which predates the sign-off.
- **UI review stub.** I accept it: the UI review was skipped because there is no web interface, under orchestrator
  decision FEAB5591-7AE2-4A0F-841B-78A2C8D1E770. Every condition holds:
  - `state.json` has `web:false`. SIGNOFF.json has `web:false`, `prototype_sha256:"none"` and version 1, the same
    version the stub states.
  - Decision 24E51609 is actor orchestrator, stage prototype, at 06:19:55Z, which is before `signed_at` (06:25:02Z).
  - Decision FEAB5591 is actor orchestrator, stage review, iteration 2.
  - The stub's heading says iteration 2.
  - `ui.md` has mtime 13:45 local (11:45Z), which is after `dev-report.md` at 11:19 local (09:19Z).
  - Its Findings section reads exactly `None (critical=0, high=0)`.
- **Traceability.** It was unchanged this iteration (iteration 1 confirmed all 50 IDs), and the MANUAL rows give
  reasons.
- **Lock.** Run from the project root, `sha256sum -c tests/acceptance/.lock` printed all 17 files `OK` (rc=0).
- **Godot.** `godot --version` printed `4.8.stable.official.6b1d9928d`.
- **Lint/typecheck.** `godot --headless --path . -s res://tools/ci/check_scripts.gd` printed `checked 23 scripts, 0 with errors` (rc=0).
- **Unit.** `godot --headless --path . -s res://tests/unit/runner.gd` printed `==== Unit tests: 32 tests, 0 failed checks ====` (rc=0).
- **Acceptance (game).** `godot --headless --path . -s res://tests/acceptance/game/runner.gd` printed
  `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====` (rc=0).
- **Acceptance (static).** `node --test tests/acceptance/static/` printed `tests 27 · pass 26 · fail 0 · skipped 1`.
  The skipped test is NFR-007 (exe size), which runs in the release job only.
- **npm audit.** I ran it this iteration; it is not carried over. `npm audit --omit=dev` printed
  `npm error code ENOLOCK … This command requires an existing lockfile`.
  - The project has no npm manifest. `git diff --name-only 94a203a` and `git status --porcelain` show no package or
    lock files.
  - So the audit does not apply (no npm dependencies). The scan also reports `npm-audit not_applicable`.
- **Review scan.** `scan.mjs --verify .factory/iterations/2/scans/review .` printed
  `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`. No Intel Mac exception
  applies (Windows x64).
- **Own scan.** `scan.mjs . --out .factory/iterations/2/scans/gate` printed `SCAN COMPLETE: findings=1 blocking=1`.
  - semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0, all pinned with canaries detected.
  - tree `9a4cb237a54d`, config `4be08d7bc10a`.
- **Compare.** `scan.mjs --compare …/scans/review …/scans/gate` printed `only in …/review: none` and `only in …/gate: none`.
- **Triage.** `scan.mjs --check-triage …/scans/gate …/reviews/security.md` printed `TRIAGED: every finding ID appears in the report`.
- **False positive SCAN-133d25ca (blocking, checked myself).**
  - `.github/security-scan/scan.mjs` has sha256 `39952487…`, the same as the plugin copy. `scanners.json` has
    `4be08d7b…`, also the same as the plugin copy.
  - `scan.mjs:46` is `spawnSync(cmd, args, {...})` with an argument array and no shell, and `cmd` is never project
    input. I agree it is a false positive.
- **Linux CI triage ID.** `printf 'semgrep|javascript.lang.security.detect-child-process.detect-child-process|.github/security-scan/scan.mjs|46' | sha256sum`
  gives `20b54c78`. That equals `findingId()` (`scan.mjs:288`) and the `SCAN-TRIAGE.md` entry.
- **`ci-scan-*` findings.** None.
- **Cloudflare guides.** `shasum -a 256 -c SHA256SUMS` printed OK for all 9 files.
- **Voice files (my own check).**
  - `sha256sum assets/voice/*.ogg | sort | uniq -c` printed `1254 ceaaf8a1…`.
  - `sha256sum assets/audio/vaikus.ogg` printed `ceaaf8a1…`.
  - So every voice line is the silent placeholder.
- **ARCH-10 (my own check).** `renovate.json:9` has `"automerge": true, "automergeType": "branch"`. `ci.yml:8-10` has
  `on: push: {branches:[main]}, pull_request:`, so no trigger fires on `renovate/*` branches.
- **UX screenshots.** I viewed `07_error_name.png` and `18_farm_small.png`.
  - Dark-blue boxed error text under the field, a navy focus ring, and white-on-dark-green buttons: confirmed.
  - The care buttons "Toit" and "Maiused" are cut off at the bottom of the panel (UX-11): confirmed.
  - A duplicate toast overlaps "Loe ette" (UX-13): confirmed.
- **Previous gate.** The iteration-1 verdict had no high `needs_validation` item, so there is nothing to carry over.
- **Decisions log.** Three decisions have high or critical risk, and each has a rationale:
  - C84BEC07 (gate, high), answered by the human in B962569E (high, human).
  - DE79D366 (architecture review, high).
  - The run mandate is 1345646B, "run to release". It covers merging and release after a gate PASS, not ESCALATE.

## Process checklist
- [x] Requirements signed off (P-1 fixed) · [x] Traceability complete · [x] Lock intact · [x] Dev report (addresses rework items 1-5; item 1 is not done, as the human decided in B962569E)
- [ ] 5 reviews for this iteration, substantive. All are newer than dev-report.md, and the UI stub is valid. The
  architecture, security and code reviews are substantive. The UX review is incomplete (item 3).
- [x] Tests green
- [ ] No MUST failures. SMB-DEP-4 fails (item 1). SMB-APP-4 fails but is human-accepted for version 1 (B962569E).

Review quality:
- **Architecture:** strong. It shows commands, recomputed the triage ID, and found ARCH-10, which was missed in
  iteration 1.
- **Security:** substantive.
  - The findings table is complete, with SEV levels only. The OWASP A01–A10 matrix, SMB-AI-1..8 and the Cloudflare
    coverage are all present.
  - The scan is VERIFIED and TRIAGED, and it found the unreported CI allowlist (SEC-F-9).
  - The reviewer did not run the Godot tests. That is acceptable because the gate and the code review did.
- **Code:** short but evidenced. It re-ran lint, unit, acceptance and the lock check.
- **UX:**
  - It ran the game this time, and its screenshots back the fixes.
  - The remaining MANUAL coverage is incomplete (item 3).
  - It left a full project copy in `reviews/ux-screens/work/`, which includes a test profile save (merge condition 4).

## Open critical/high findings
| Source ID | Reviewer | Status | Filed severity | Gate severity | Summary |
|---|---|---|---|---|---|
| ARCH-10 | architecture | confirmed (checked by the gate) | high | high | Renovate branch automerge, but CI never runs on Renovate branches, so no update ever auto-merges (SMB-DEP-4 MUST, NFR-001) |
| UX-12 | ux | confirmed (gate: 1254/1254 voice files equal `vaikus.ogg`) | medium | **high**: must-requirements FR-018 AC-1/AC-3 and FR-019 AC-1..3 are not met for the primary persona, and a PASS would auto-publish the game | All read-aloud, praise and explanation voice lines are silent placeholders |
| GATE-UX-2 | gate (about the ux review) | confirmed | - | high (stage output incomplete) | The UX review did not take over the UI-routed MANUAL checks, and it skipped runnable ones (iteration-1 item 7 is still partly open) |
| SEC-F-1 | security | confirmed, **risk accepted by the human** (B962569E, version 1 only) | high | high, not blocking | No STRIDE-lite threat model (SMB-APP-4) |

## Remediation Checklist (REWORK)
One item per root cause. Every source finding keeps its citation. Raw reviews: `reviews/`.

| # | Target file(s) | Requirement / rule IDs | Source findings (reviewer: ID) | Severity | Assignee | Acceptance criteria for the fix |
|---|---|---|---|---|---|---|
| 1 | `renovate.json` (line 9), `RUNBOOK.md` ("Urgent security patch", line 56), optionally `.github/workflows/ci.yml` (lines 8-10) | SMB-DEP-4, NFR-001, SMB-MNT-3 | architecture: ARCH-10 | high | developer | <ul><li>Renovate updates get CI. Either `automergeType` is `"pr"` (or the key is removed), so Renovate PRs trigger the `pull_request` run of `test` and `scan`; or `ci.yml` also runs on `push` to `renovate/**`, and `release` stays limited to `main`.</li><li>`ignoreTests` is not used anywhere.</li><li>A static unit test (not a change to the locked acceptance tests) fails if `automergeType` is `"branch"` while `ci.yml` has no trigger for Renovate branches.</li><li>RUNBOOK describes the real path (Renovate PR, then CI, then automerge, then release) and asks for branch protection on `main` with required checks `test` and `scan` (see merge condition 3).</li><li>The next architecture review confirms it.</li></ul> |
| 2 | `assets/voice/*.ogg`, `tools/voice/make_voice.py`, `.github/workflows/ci.yml` (`test` or `release` job) | FR-018 AC-1, FR-018 AC-3, FR-019 AC-1..3, FR-001 AC-4, NFR-003 ("read-aloud covers all texts"), decision 5F35E071 | ux: UX-12 (medium, gate raises to high) | high | developer | <ul><li>Real Estonian voice lines (pre-generated speech synthesis, per 5F35E071, or recordings) replace the placeholders. `python tools/voice/make_voice.py --report` reports `0 still silent placeholders`, and no file in `assets/voice/` has the sha256 of `assets/audio/vaikus.ogg`.</li><li>A CI step fails the build if any voice file is identical to the silent placeholder, so a silent game can never be published.</li><li>Licences or provenance of the voice are recorded in `assets/ASSETS.csv` and `LITSENTSID.txt`.</li><li>If no Estonian speech synthesiser or recordings can be obtained on this PC within the guard, the developer adds the CI check, states the blocker in the dev report, and asks the orchestrator for a setup decision. The orchestrator then asks the human with a card (provide a TTS or recordings, or descope audible voice for version 1) before the next gate.</li></ul> |
| 3 | `.factory/iterations/3/reviews/ux.md` | TRACEABILITY MANUAL rows: FR-001 AC-4, FR-004 AC-1/AC-3, FR-019 AC-2 (mouse hover), riding screens (FR-013, FR-014 AC-4, FR-017 AC-4); UI-routed rows FR-005 AC-3, FR-006 AC-1, FR-012 AC-1, FR-018 AC-2, FR-026 AC-3; NFR-003 checklist | gate: GATE-UX-2 (UX review incomplete; iteration-1 item 7 partly open, and the UI-stub route 6(b) handover was not done) | high | ux-reviewer | <ul><li>Run the game windowed and record a pass or fail with a screenshot for each of these:<ul><li>the spoken hint with 4 profiles</li><li>a scripted collision walk along fences and buildings (synthesised input events are enough)</li><li>mounting and one full ride on course 1</li><li>mouse hover over at least one button per menu using `InputEventMouseMotion` plus a 0.5 s wait, checking `core.speaking()`</li><li>the coat colour on the 3D model, bar placement, and no red marking after a wrong answer or a mistake</li><li>graphics-quality change visible</li></ul></li><li>Say explicitly that these UI-routed checks are taken over from the UI review.</li><li>Only gamepad (no device) and audio listening may stay as named release checks.</li><li>Delete `reviews/ux-screens/work/` after the run.</li></ul> |

Coverage:
- ARCH-10 and the SMB-DEP-4 MUST failure: item 1.
- UX-12 (FR-018 and FR-019 voice not met): item 2.
- GATE-UX-2 (UX MANUAL coverage incomplete): item 3.
- SEC-F-1 and SMB-APP-4: not a rework item, because the human accepted it for version 1 (B962569E). It is tracked
  below.
- Failing tests: none.

## Merge conditions
This verdict does not let the work merge. These conditions apply to the later PASS, so the orchestrator can check them
itself:

| # | Condition | How the orchestrator checks it | Needs the human? |
|---|---|---|---|
| 1 | The iteration work is committed and pushed, and every CI job (`test`, `scan`) is green on the PR head. The Linux triage ID `SCAN-20b54c78` works in CI (settles SEC-F-10 and CODE-2). | `gh pr checks <pr>` all pass; `git status --porcelain` is empty for `src/ tools/ tests/ .github/ project.godot export_presets.cfg renovate.json` | no |
| 2 | No silent voice placeholder ships | `sha256sum assets/voice/*.ogg` shows no line equal to `sha256sum assets/audio/vaikus.ogg`; the CI step from item 2 is present in `ci.yml` | no (if item 2 is blocked, the human decides by a card) |
| 3 | `main` requires `test` and `scan` before merge, so automerge cannot bypass CI | `gh api repos/{owner}/{repo}/branches/main/protection --jq .required_status_checks.contexts` contains `test` and `scan` | no (needs `gh` set up as agreed in 5C83F235; if the API is blocked, ask with a card) |
| 4 | The UX review's work copy (a full project copy with a test save) is not committed | `test ! -e .factory/iterations/*/reviews/ux-screens/work` and `git ls-files .factory \| grep -c ux-screens/work` prints 0 | no |
| 5 | Before the first merge to `main` (which publishes automatically), these manual release checks are done and recorded:<ul><li>NFR-008 frame rate on the reference PC</li><li>a kill during autosave</li><li>a read-only USB stick</li><li>a second PC</li><li>gamepad read-aloud</li><li>hoof, music and ambience sound</li><li>Windows 10/11 smoke</li></ul> | A release-check record (file or decision) lists each check with its result | **needs the human**: the reference hardware, a gamepad and listening cannot be checked by the orchestrator |

## Follow-ups accepted (medium/low)
Tracked follow-up work, not blocking:

Security:
- SEC-F-1 (high): accepted by the human for version 1 only. Write ADR-004 (STRIDE-lite) before version 2 or before any
  feature that widens data handling.
- SEC-F-2 (medium): pin the Godot SHA-512 in the repo. Reconsider Godot patch automerge into the auto-release once
  item 1 makes automerge actually work.
- SEC-F-9 (medium): a static test that pins the SCAN-TRIAGE.md IDs to exactly the two known ones, plus CODEOWNERS (see
  also ARCH-11). Also correct the triage file's "Confirmed by … iteration 1" for the Linux ID: it was confirmed in
  iteration 2.
- SEC-F-6, SEC-F-8, SEC-F-10, SEC-F-11 (low).

Architecture:
- ARCH-4 (medium): CI and the release have never run. Covered by merge condition 1; record job durations against NFR-001.
- ARCH-11 (low): CODEOWNERS for the triage file and workflows.
- ARCH-12 (low): record the empty-folder residue under `%APPDATA%` as an accepted deviation.
- ARCH-13 (low): put the real version into the exe.
- ARCH-5 (low): features and version consistency test.
- ARCH-6, ARCH-7, ARCH-8 (low).

Code:
- CODE-1 (medium): split `core.gd` and `ui.gd`.
- CODE-2 (medium): covered by merge condition 1.
- CODE-3 (low): add an editor guard to `_exit_tree`.
- CODE-4 (low): a scene test for `voice()`.
- CODE-5, CODE-6, CODE-7 (low).

UX:
- UX-10 (medium): pictures on the age buttons (FR-002 AC-4).
- UX-11 (medium): the form and stall panel overflow; "Alustame!" and the care buttons are cut off. Confirmed on screen.
- UX-6 (medium): persistent cabinet panel.
- UX-13 to UX-16, UX-7, UX-9 (low).

Process:
- The locked FR-019 AC-4 tests accept a silent placeholder as an "Estonian voice file". The item 2 CI check closes the
  gap. The test-designer may tighten the locked test in a later test stage.

VERDICT: REWORK
