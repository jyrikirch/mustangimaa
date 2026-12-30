# Approval gate: iteration 3
**VERDICT: ESCALATE** · Date: 2026-12-20 · Decision ID: 51C53A68-E284-4870-9F11-AAE90F810F60

## Justification
This is the third and last iteration and the result is not PASS, so the rules require ESCALATE. Iteration 3 did
everything the iteration-2 gate asked of it, and I checked each item myself:
- ARCH-10 is fixed: Renovate automerges through PRs, and the `pull_request` CI run gates them.
- All 1254 voice lines are real and distinct, none equals the silent placeholder, and a CI step blocks a silent
  release.
- The UX review ran the game and took over the UI-routed MANUAL checks.

Lint, unit, game acceptance and static acceptance are green. The review scan is VERIFIED, my own scan is COMPLETE and
identical to it, and the triage is complete.

The full playtest found two confirmed high defects against must-requirements. I re-checked both in the code:
- **UX-17 (FR-004 AC-1/AC-3): no walkable player character on the farm.**
  - `src/game/world.gd` builds no player node, no collision body and no follow target.
  - `src/game/main.gd:178-192` uses the movement actions only on the ride screen.
  - On the farm, arrows, WASD and the gamepad do nothing. Places can be reached only through the "Kuhu lähme?"
    teleport menu.
  - TRACEABILITY routed this to a manual playtest, which is why no automated test caught it in iterations 1-2.
- **UX-18 (FR-014, FR-013): every jump also opens the pause menu.**
  - In `project.godot`, `ui_accept` (lines 38-40) and `jump` (line 78) both bind Space and gamepad button 0.
  - `ui.gd:_ride()` (line 685) puts a focusable "Paus" button on the ride screen, and `_focus_first` focuses it.
  - So every jump press also activates "Paus". The walk log shows 18 of 18 taps ending in `screen=pause`.
  - This hits both input methods that the requirement names for jumping, keyboard Space and the gamepad A button.

The rework limit has been reached, and UX-17 needs either real work or a change to signed-off requirements. So the
human must decide how to proceed. One more item needs the owner before any release: the licence of the TartuNLP
synthesised voice is unconfirmed (ARCH-14, a legal question).

There is no open critical finding. No reviewer recommended escalation, and no high `needs_validation` item was
carried over. SEC-F-1 (high) stays accepted by the human for version 1 (B962569E).

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh mustangimaa` printed
  `requirements_sha256=6968e5338d9759340194cbb0291ba1d1ee38db4386323bbb8967049202cdd04a` and `prototype_sha256=none`.
  - Both equal SIGNOFF.json (`version 1`, `web:false`, `signed_at 2026-12-20T06:25:02Z`) and human decision 968CBDD7.
  - REQUIREMENTS.md: `Status: SIGNED_OFF · Version: 1`.
  - `review-edits/` is empty, so no `applied/` folder is needed.
  - The prototype was skipped by orchestrator decision 24E51609 at 06:19:55Z, before the sign-off.
- **UI review stub.** I accept it: the UI review was skipped because there is no web interface, under orchestrator
  decision 173C6681-5879-4D90-B2C8-B2204A2ECE13. Every condition holds:
  - `state.json` has `web:false`. SIGNOFF.json has `web:false`, `prototype_sha256:"none"` and version 1, which matches
    the stub.
  - 24E51609 is actor orchestrator, stage prototype, at 06:19:55Z, which is before `signed_at`.
  - 173C6681 is actor orchestrator, stage review, iteration 3.
  - The stub's heading says iteration 3.
  - `ui.md` has mtime 20:20:37 local, after `dev-report.md` at 20:18:02 local.
  - Its Findings section reads exactly `None (critical=0, high=0)`.
- **Reviews.** All five exist for iteration 3, and all are newer than the dev report:
  - code 20:22
  - architecture 20:25
  - security 20:26
  - ux 20:31
- **Lock.** `sha256sum -c tests/acceptance/.lock` printed 17 lines, 0 not OK. `git diff --name-only 3a3fa47 --
  tests/acceptance .factory/requirements` is empty.
- **Change list.** `git diff --name-only 3a3fa47` plus untracked files gives 1320 paths, which matches the
  orchestrator's count.
  - Outside `assets/voice/` and `.factory/`, the only changes are:
    - `.gitattributes`, `.gitignore`
    - `ci.yml`, `renovate.json`
    - `LITSENTSID.txt`, `RUNBOOK.md`, `assets/ASSETS.csv`, `i18n/texts.csv`
    - `core.gd`, `main.gd`
    - `make_voice.py`
    - two new unit tests
- **Godot.** `godot --version` printed `4.8.stable.official.6b1d9928d`.
- **Lint/typecheck.** `godot --headless --path . -s res://tools/ci/check_scripts.gd` printed `checked 25 scripts, 0 with errors` (rc=0).
- **Unit.** `godot --headless --path . -s res://tests/unit/runner.gd` printed `==== Unit tests: 36 tests, 0 failed checks ====`.
- **Acceptance (game).** `godot --headless --path . -s res://tests/acceptance/game/runner.gd` printed `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`.
- **Acceptance (static).** `node --test tests/acceptance/static/` printed `tests 27 · pass 26 · fail 0 · skipped 1`. The
  skipped test is NFR-007, which runs in the release job only.
- **Voice guard.** `python tools/voice/make_voice.py --check` printed `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders` (rc=0).
  - `sha256sum assets/voice/*.ogg | grep -c ceaaf8a1` (the hash of `vaikus.ogg`) printed 0.
  - Duplicate hashes: 0.
- **npm audit.** I ran it; it is not carried over. `npm audit --omit=dev` printed `npm error code ENOLOCK … This
  command requires an existing lockfile`.
  - The project has no npm manifest. The diff and status show 0 package or lock files.
  - So the audit does not apply, and the scan agrees: `npm-audit not_applicable`.
- **Review scan.** `scan.mjs --verify .factory/iterations/3/scans/review .` printed
  `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`. No Intel Mac exception
  applies (Windows x64).
- **Own scan.** `scan.mjs . --out .factory/iterations/3/scans/gate` printed `SCAN COMPLETE: findings=1 blocking=1`.
  - semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0, all pinned, with canaries detected.
  - tree `b9f0b9b002d2`, config `4be08d7bc10a`.
- **Compare.** `scan.mjs --compare …/scans/review …/scans/gate` printed `only in …/review: none` and
  `only in …/gate: none`.
- **Triage.** `scan.mjs --check-triage …/scans/gate …/reviews/security.md` printed `TRIAGED: every finding ID appears in the report`.
- **False positive SCAN-133d25ca (blocking; I checked it myself).**
  - `.github/security-scan/scan.mjs` has sha256 `39952487…`, the same as the factory copy.
  - Line 46 is `spawnSync(cmd, args, {...})` with an argument array and no shell, and `cmd` is never project input.
  - I agree it is a false positive.
- **New suppression.** `tools/voice/make_voice.py:87` has a `nosemgrep` for `httpsconnection-detected`, on a
  connection that passes `context=ssl.create_default_context()` to a constant host. I agree with the security and code
  reviews that it is narrow and justified. The security review's `--disable-nosem` re-run shows it hides only that
  rule.
- **`ci-scan-*` findings.** None (`grep -c ci-scan findings.json` printed 0).
- **Cloudflare guides.** `shasum -a 256 -c SHA256SUMS` printed OK for all 9 files.
- **UX-17 (my own check).**
  - `grep -i 'player|character|collision|StaticBody' src/game/world.gd` finds only the rider mesh (`_rider`), which
    is shown only when mounted.
  - `main.gd` routes `move_*` only when `core.screen() == "ride"`.
  - The FR-004 AC-1 acceptance test checks only the key mapping (TRACEABILITY says "character movement … MANUAL").
  - Confirmed.
- **UX-18 (my own check).**
  - `project.godot:38-40` gives `ui_accept` keycode 32 (Space) and joypad button 0. `jump` (line 78) has the same two
    events.
  - `ui.gd:685` creates the focusable "pause.title" button first on the ride screen.
  - `walk.log` shows `focus=Button 'Paus'`, then `screen_after=pause`, on every tap.
  - Confirmed.
- **Previous gate.** The iteration-2 verdict had no high `needs_validation` item. Iteration 3 has no high
  `needs_validation` item either. ARCH-14 is `needs_validation` but medium.
- **Decisions log.** Every high or critical decision has a rationale:
  - C84BEC07 was answered by the human in B962569E.
  - DE79D366 and EC0F10AF have rationales.

  The run mandate is 1345646B, "run to release" for version 1. It covers merge and release after a PASS, not this
  ESCALATE.
- **Merge condition 4 from iteration 2.** `.factory/iterations/2/reviews/ux-screens/work` still exists on disk (31 MB).
  - It is excluded by `.git/info/exclude`, and `git ls-files .factory | grep -c ux-screens/work` printed 0, so it is
    not committed.
  - The iteration-3 UX review left no work copy.

## Process checklist
- [x] Requirements signed off · [x] Traceability complete (the FR-004 AC-1 row is PARTIAL and was routed to the
  playtest, which found UX-17) · [x] Lock intact · [x] Dev report (addresses items 1 and 2; item 3 belonged to the
  UX reviewer and was done)
- [x] 5 reviews for this iteration, substantive (the UI review is a valid stub) · [x] Tests green · [ ] No MUST
  failures. SMB-APP-4 fails, but the human accepted it for version 1 (B962569E). The must-requirements FR-004 AC-1/AC-3
  and FR-014 are not met (UX-17, UX-18).

Review quality:
- **Architecture:** strong. It confirmed ARCH-10 in config and with the test, and checked the voice timestamps. It
  found ARCH-14/15/16.
- **Security:**
  - Its findings table is complete, with SEV levels only.
  - The OWASP A01-A10 matrix, SMB-AI-1..8 and the Cloudflare coverage are all complete.
  - The scan is VERIFIED and TRIAGED, and it re-checked the suppression with `--disable-nosem`.
  - The Godot suites were not run by this reviewer; the code review and the gate ran them.
- **Code:** short but evidenced. It re-ran every suite and judged the suppression.
- **UX:** substantive. It ran the game windowed with real key events and kept screenshots and the log, and it covered
  iteration-2 item 3.
  - Hover is INCONCLUSIVE because synthetic mouse events did not trigger it. That moves it to a real-mouse release
    check.
  - The collision walk could not be run because there is no character (UX-17).

## Open critical/high findings
| Source ID | Reviewer | Status | Filed severity | Gate severity | Summary |
|---|---|---|---|---|---|
| UX-17 | ux | confirmed (gate checked the code) | high | high | No player character walks on the farm: arrows, WASD and the gamepad do nothing, and there is no collision (FR-004 AC-1, AC-3, must, primary persona 7+) |
| UX-18 | ux | confirmed (gate checked the code and the log) | high | high | Space and gamepad A are both "jump" and "ui_accept". The focused "Paus" button on the ride screen opens the pause menu on every jump (FR-014, FR-013, must) |
| SEC-F-1 | security | confirmed, **risk accepted by the human** (B962569E, version 1 only) | high | high, not blocking | No STRIDE-lite threat model (SMB-APP-4) |

No critical findings. Medium items that bear on a release: ARCH-14 (the voice licence is unconfirmed;
`needs_validation`, legal), SEC-F-2 (Godot patch updates now really auto-merge and then auto-release), and ARCH-4
(CI has never run, and remote `main` `597a3e4` is not in the local history).

## Remediation Checklist (REWORK)
Not applicable: the verdict is ESCALATE. If the human chooses another round, this is the work list:

| # | Target file(s) | Requirement / rule IDs | Source findings (reviewer: ID) | Severity | Assignee | Acceptance criteria for the fix |
|---|---|---|---|---|---|---|
| 1 | `src/game/ui.gd` (`_ride()`, line 685, and the post-ride result focus), `project.godot` (input map) | FR-014, FR-013, NFR-003 | ux: UX-18; ux: UX-19 (low, same root) | high | developer | <ul><li>On the ride screen, Space and gamepad A only jump. The "Paus" button cannot take focus (or the focus is released), and Esc or the gamepad menu button still pauses.</li><li>A scene-level unit test fails if a jump press on the ride screen changes `core.screen()`.</li><li>After a ride, the first focus goes to a result action, not "Paus".</li><li>The next UX review repeats the 18-tap ride and gets 0 pauses.</li></ul> |
| 2 | `src/game/world.gd`, `src/game/main.gd` (farm input), farm scene colliders | FR-004 AC-1, FR-004 AC-3, FR-004 AC-2 (walk, not teleport) | ux: UX-17 | high | developer | <ul><li>On the farm, the arrows, WASD and the gamepad stick move a visible player character, and a third-person camera follows it.</li><li>Buildings, fences and the world edge have colliders: the character cannot pass through them or fall out.</li><li>For ages 3-6, "Kuhu lähme?" walks the character to the place.</li><li>A unit or scene test drives movement keys and asserts that the position changed and that a fence blocks it.</li><li>The next UX review records a collision walk along every fence and building with screenshots.</li><li>Alternative, only by human decision: FR-004 AC-1/AC-3 is amended and re-signed for version 1.</li></ul> |

Coverage:
- UX-17: item 2.
- UX-18 and UX-19: item 1.
- SEC-F-1 and SMB-APP-4: not an item (human-accepted, B962569E).
- Failing tests: none.

## Merge conditions
This verdict does not let the work merge. These conditions apply to any later PASS, or to a human decision to release
anyway:

| # | Condition | How the orchestrator checks it | Needs the human? |
|---|---|---|---|
| 1 | Every CI job is green on the PR head, and the PR base is related: remote `main` `597a3e4` is not in the local history (ARCH-4) | `git fetch origin && git merge-base --is-ancestor origin/main <branch>` (rebase or merge if this fails); `gh pr checks <pr>` all pass | no |
| 2 | No silent voice placeholder ships | `python tools/voice/make_voice.py --check` rc=0; the `No silent voice placeholder` step is in the `test` job of `ci.yml` | no |
| 3 | `main` requires `test` and `scan` before merge | `gh api repos/{owner}/{repo}/branches/main/protection --jq .required_status_checks.contexts` contains `test` and `scan` | no (if `gh` is unavailable, ask with a card) |
| 4 | No UX work copy is committed | `git ls-files .factory \| grep -c ux-screens/work` prints 0. Delete `.factory/iterations/2/reviews/ux-screens/work` (31 MB, still on disk). | no |
| 5 | The licence of the TartuNLP voice is confirmed against the service's terms and fits NFR-011, or the human accepts another licence (ARCH-14) | A human decision in `decisions.jsonl` naming the confirmed licence; `assets/ASSETS.csv` and `LITSENTSID.txt` no longer say "TO BE CONFIRMED" | **needs the human**: only the owner can accept a legal term |
| 6 | Manual release checks done and recorded before the first merge to `main`:<ul><li>NFR-008 frame rate on the reference PC</li><li>a kill during autosave</li><li>a read-only USB stick</li><li>a second PC</li><li>gamepad read-aloud</li><li>real-mouse hover read-aloud after 0.5 s (FR-019 AC-2)</li><li>listening to a voice sample (praise, explanations, each menu)</li><li>hoof, music and ambience sound</li><li>Windows 10/11 smoke</li></ul> | A release-check record (file or decision) lists each check with its result | **needs the human**: hardware, a gamepad and listening |

## Escalation (ESCALATE): a decision card
**Decision needed: How to finish the game's movement controls**

The last review round found two problems in the game. On the farm, children cannot walk their character with the
arrow keys or the gamepad; they can only jump between places through the picture menu. And when riding, every press
of the jump button also opens the pause menu, so a ride keeps stopping.

**Why it needs you:** the factory has used all three of its review rounds, and walking on the farm is a promise in
the signed-off requirements that only you can extend, drop or postpone.

| Option | What happens next |
|---|---|
| **One more round, fix both (Recommended)** | The developer adds a walking character with solid fences and buildings and fixes the jump button; all reviews and the gate run again. Nothing is published until that passes. |
| Postpone walking, fix jump only | The requirements are changed so version 1 travels by picture menu only, and you sign them off again. One short round then fixes the jump button, followed by the reviews and the gate. |
| Stop here | Nothing is merged or published; the work stays on its branch. |

**Recommendation:** one more round to fix both, because older children were promised that they steer their own
character, and the jump bug alone makes riding frustrating for everyone.
**If you don't answer:** the run waits; nothing is merged or published.

Before any release you will also be asked to confirm that the University of Tartu voice may be used under the
licence recorded in the game's licence list.

<sub>Details: UX-17 (FR-004 AC-1/AC-3), UX-18 (FR-014, FR-013), UX-19; release preconditions ARCH-14 (voice licence),
ARCH-4, SEC-F-2; gate decision 51C53A68; iteration 3 of 3; run mandate 1345646B does not cover ESCALATE.</sub>

## Follow-ups accepted (medium/low)
Tracked follow-up work, not blocking on its own:

Architecture:
- ARCH-14 (medium, needs_validation): the voice licence. See merge condition 5.
- ARCH-15 (medium): amend ADR-002 for the TartuNLP voice source, its fallback and the CI guard.
- ARCH-16 (medium): a voice manifest with text hashes, so that changed texts are regenerated (also SEC-F-12 (2)).
- ARCH-4 (medium): see merge condition 1. Lower the `release` timeout so that the worst case is 60 min or less
  (NFR-001).
- ARCH-17 (low): Python in CI.
- ARCH-18 (low): drop the `.mp3`/`.wav` runtime probing.
- ARCH-19 (low): repository growth from voice regenerations.
- ARCH-5, ARCH-6, ARCH-7, ARCH-8, ARCH-11, ARCH-12, ARCH-13 (low).

Security:
- SEC-F-1 (high): accepted by the human for version 1. Write ADR-004 (STRIDE-lite), including the TTS boundary,
  before version 2.
- SEC-F-2 (medium, now live): pin the Godot SHA-512 in the repo. Consider `automerge: false` for Godot patches,
  because the engine goes straight into an auto-published exe.
- SEC-F-9 (medium): a static test pinning the SCAN-TRIAGE.md IDs, and fix the "iteration 1" note. CODEOWNERS.
- SEC-F-12 (low): a voice manifest and a response-size cap in `make_voice.py`.
- SEC-F-6, SEC-F-8, SEC-F-10, SEC-F-11 (low).

Code:
- CODE-8 (medium): a committed stdlib unit test for `make_voice.py` retry, resume and `{horse}` substitution.
- CODE-1 (medium): split `core.gd` (1243 lines) and `ui.gd`.
- CODE-9 to CODE-12, CODE-3 to CODE-7 (low).

UX:
- UX-10 (medium): pictures on the age buttons (FR-002 AC-4).
- UX-11 (medium): the profile form and stall panel overflow, cutting off "Alustame!", "Toit" and "Maiused".
- UX-6 (medium).
- UX-7, UX-9, UX-13, UX-14, UX-15, UX-19 (low).

Process:
- The FR-004 AC-1 row in TRACEABILITY is PARTIAL (only the key mapping is automated). That is how a missing must
  feature passed two gates. The test-designer should add a scene-level movement test in the next test stage.

VERDICT: ESCALATE
