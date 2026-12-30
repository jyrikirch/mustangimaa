# Approval gate: iteration 1
**VERDICT: ESCALATE** · Date: 2026-12-20 · Decision ID: C84BEC07-BD95-4436-A7F3-C3494836EF26

## Justification
The game logic is solid, and I reproduced the developer's results myself. Lint, unit, acceptance and static tests are
green. The review scan is VERIFIED, and my own scan is COMPLETE and matches it exactly. The single scan finding is a
confirmed false positive. The verdict rules still require ESCALATE. The security reviewer raised one finding as
critical and flagged ESCALATE_RECOMMENDED (SEC-F-1). The finding is that no STRIDE-lite threat model exists, even
though the game stores children's names (SMB-APP-4 MUST). On the SEV scale I rate it **high** rather than critical:
it is a missing MUST control, not a breach or a remote compromise. But the "any reviewer flagged
ESCALATE_RECOMMENDED" rule applies whatever level I give it. Without that flag the verdict would be REWORK, because
other high findings and MUST failures are open:
- The release workflow publishes on every push to main without waiting for the security scan or the lint step
  (ARCH-1 high, SEC-F-3 medium; same root cause, and I apply high).
- Buttons are not read aloud on focus or hover (UX-1, FR-019 AC-2).
- The profile-creation error text has a contrast of about 1.4:1 (UX-2).
- Button text has a contrast of 3.9:1, below the 4.5:1 that NFR-003 sets (UX-5, which I raise to high).

Two stage outputs are incomplete. The UI review returned "N/A" although the conditions for a UI stub are not met.
The UX review did not run any of the MANUAL playtest checks that TRACEABILITY assigns to it. My recommendation to the
human is to fix everything in iteration 2 (cheap: one ADR, one workflow change, UI fixes).

## Verification performed (paste the commands and their summary output)
- Sign-off: `signoff-hash.sh mustangimaa` printed `requirements_sha256=6968e5338d9759340194cbb0291ba1d1ee38db4386323bbb8967049202cdd04a`
  and `prototype_sha256=none`.
  - The requirements hash matches SIGNOFF.json and human decision 968CBDD7.
  - The prototype field does **not** match: SIGNOFF.json has `"prototype_sha256": null`, while the tool and the human
    decision say `none`. This is a process defect, and it is why the UI stub could not be used (see item 6 and the
    follow-ups).
  - REQUIREMENTS.md `Status: SIGNED_OFF`. The prototype was skipped by orchestrator decision 24E51609 (no web
    interface). `review-edits/` is empty.
- Traceability: every one of the 50 FR/NFR/SEC IDs in REQUIREMENTS.md appears in TRACEABILITY.md. The MANUAL rows
  give reasons (FR-004 AC-3, FR-019 AC-2, FR-020 AC-1..3, NFR-008).
- Lock: `sha256sum -c tests/acceptance/.lock` printed all 17 files OK.
- Godot `4.8.stable.official.6b1d9928d`.
- Lint/typecheck (GDScript parse/compile): `godot --headless --path . -s res://tools/ci/check_scripts.gd` printed
  `checked 21 scripts, 0 with errors` (rc=0).
- Unit: `godot --headless --path . -s res://tests/unit/runner.gd` printed `==== Unit tests: 26 tests, 0 failed checks ====` (rc=0).
- Acceptance (game): `godot --headless --path . -s res://tests/acceptance/game/runner.gd` printed
  `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====` (rc=0).
- Acceptance (static): `node --test tests/acceptance/static/` printed `tests 27 · pass 26 · fail 0 · skipped 1` (rc=0).
  The skipped test is NFR-007 exe size, which runs only in the release job.
- npm audit: ran. `npm audit --omit=dev` printed `npm error code ENOLOCK ... This command requires an existing
  lockfile`. The project has no `package.json` or `package-lock.json`, so the audit is not applicable: there are no
  npm dependencies. The scan also reports `npm-audit not_applicable`.
- Review scan: `scan.mjs --verify .factory/iterations/1/scans/review <project>` printed
  `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`. No Intel Mac
  exception applies (Windows x64).
- Own scan: `scan.mjs <project> --out .factory/iterations/1/scans/gate` printed `SCAN COMPLETE: findings=1 blocking=1`.
  The scanners were semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0, all pinned, all canaries detected.
- Compare: `scan.mjs --compare .../scans/review .../scans/gate` printed `only in review: none` and `only in gate: none`.
- Triage: `scan.mjs --check-triage .../scans/gate .../reviews/security.md` printed `TRIAGED: every finding ID appears in the report`.
- I checked the false positive SCAN-133d25ca myself:
  - `.github/security-scan/scan.mjs` sha256 `39952487…` is identical to the plugin copy, and `scanners.json`
    `4be08d7b…` is identical too.
  - Line 46 is `spawnSync(cmd, args, {...})` with an argument array and no `shell` option.
  - The call is not reachable from project input, so I agree it is a false positive.
- No `ci-scan-*` findings.
- Cloudflare guides: `shasum -a 256 -c SHA256SUMS` returned OK for all 9 files.
- Previous gate: none. This is iteration 1, so no `needs_validation` carry-over applies.
- Decisions log:
  - The only high or critical decision is the security reviewer's (risk critical). It has a rationale and is now
    escalated to the human.
  - The run mandate (1345646B, "run to release") does not cover ESCALATE.

## Process checklist
- [x] Requirements signed off (requirements hash OK; the prototype field is `null` instead of `none`, see follow-up P-1)
- [x] Traceability complete
- [x] Lock intact
- [x] Dev report
- [ ] 5 reviews for this iteration, substantive. All five files are newer than dev-report.md (10:39:52), but the UI
  review is an "N/A" non-review and the UX review skipped its MANUAL playtests. Items 6 and 7.
- [x] Tests green
- [ ] No MUST failures:
  - SMB-APP-4 (item 1).
  - SMB-SUP-5: the scan does not gate the only shipping path (item 2).
  - SMB-UX-1 / SMB-UX-2 (items 3, 4).

Review quality:
- Architecture review: substantive, with commands and file:line evidence.
- Security review: substantive. Every column of the findings table is filled, SEV levels only, the OWASP A01–A10
  matrix is complete, SMB-AI-1..8 are covered, the Cloudflare coverage is there, the scan is VERIFIED and TRIAGED,
  and local validation scripts were run.
- Code review: short, but it gives evidence and file:line findings. Accepted.
- UX review: solid static analysis; I confirmed UX-1, UX-2 and UX-5 in the source. But it did not run the game for
  the MANUAL checks (item 7).
- UI review: not a valid stub. It was written by `ui-reviewer`, not the orchestrator, says "Verdict: N/A", and
  SIGNOFF.json has `prototype_sha256: null`. It reviewed nothing, while TRACEABILITY sends several MANUAL checks to
  the UI review (item 6).

## Open critical/high findings
| Source ID | Reviewer | Status | Filed severity | Gate severity | Summary |
|---|---|---|---|---|---|
| SEC-F-1 | security | confirmed | critical (ESCALATE_RECOMMENDED) | high (a MUST control is missing; no breach path on its own) | No STRIDE-lite threat model in `.factory/adr/` for child personal data (SMB-APP-4) |
| ARCH-1 | architecture | confirmed | high | high | `release.yml` publishes on push to main with no dependency on the scan or lint jobs |
| SEC-F-3 | security | confirmed | medium | high (same issue as ARCH-1; between levels, the higher one) | Release is not gated by the security scan (SMB-SUP-5) |
| UX-1 | ux | confirmed (gate: `grep focus_entered\|mouse_entered src/game` returns nothing) | high | high | No read-aloud on focus or hover; icon-only buttons (FR-019 AC-2, G-1) |
| UX-2 | ux | confirmed (gate: `ui.gd:254` `Color(1,0.8,0.3)` on panel `Color(0.98,0.95,0.88)` gives about 1.4:1) | high | high | Error text unreadable, not spoken for the age group, not tied to the field |
| UX-5 | ux | confirmed (gate: white on `Color(0.36,0.55,0.30)` gives about 3.9:1) | medium | high (fails NFR-003's explicit 4.5:1 text threshold on every button) | Button text contrast below the signed-off requirement |

## Remediation Checklist (REWORK)
This is the work list for iteration 2 if the human chooses "fix" (recommended). One item per root cause. Every source
finding keeps its citation. Raw reviews: `reviews/`.

| # | Target file(s) | Requirement / rule IDs | Source findings (reviewer: ID) | Severity | Assignee | Acceptance criteria for the fix |
|---|---|---|---|---|---|---|
| 1 | `.factory/adr/ADR-004-threat-model.md` (new) | SMB-APP-4, SEC-001..SEC-007, A06 | security: SEC-F-1 | critical (as filed; gate rates it high) | developer | A STRIDE-lite threat model in `.factory/adr/` covering:<br>- assets: the child's name and progress, and release exe integrity<br>- actors: child, parent, the giver of a copied folder or USB stick, upstream Godot, GitHub Actions<br>- trust boundaries: save folder, exe folder incl. `override.cfg`, Documents fallback, `%APPDATA%`/`user://`, CI engine download, release publication<br>- one line per STRIDE letter with its control and the test or check that proves it, linked to SEC-001..007<br>The next security review confirms it is present and current. |
| 2 | `.github/workflows/release.yml`, `.github/workflows/ci.yml` | SMB-SUP-5, NFR-001, SEC-007 | architecture: ARCH-1; security: SEC-F-3 | high | developer | The publish step runs only after these succeed for the same commit in the same run: the lock check, lint (`check_scripts.gd`), unit, acceptance, static tests and the `.github/security-scan` scan reporting COMPLETE with no untriaged blocking finding. Use for example one workflow with `release` `needs: [test, scan]`, or `workflow_run` on `ci` with `conclusion == success`. No path in any workflow reaches `gh release create` without the scan. Both the architecture and security reviews confirm this in iteration 2. |
| 3 | `src/game/ui.gd` (206-211, 346, 362, 381 and every `button()`), `src/game/ui_settings.gd` | FR-019 AC-2, G-1, NFR-003, SMB-UX-1 | ux: UX-1 | high | developer | When read-aloud is on, every button speaks its name key on keyboard or gamepad focus (`focus_entered`) and after 0.5 s of mouse hover. Every icon-only button (care, place, food, coat colour) has a name key that is spoken, and a visible label or another non-tooltip name. The UX review verifies this by keyboard, gamepad and mouse on every menu (FR-019 AC-2 is MANUAL). |
| 4 | `src/game/ui.gd` (251-254, about 295) | NFR-003, SMB-UX-1, SMB-UX-2 | ux: UX-2 | high | developer | Error text contrast is at least 4.5:1 against the actual panel colour (the dev report states the computed ratio). Every profile-creation error, including "choose age group", is spoken. The error is shown next to the field it concerns, and focus moves to that field. |
| 5 | `src/game/ui.gd` (133-148, theme button colours) | NFR-003 | ux: UX-5 | high (gate raised from medium) | developer | Button text is at least 4.5:1 against the normal, hover and pressed colours (computed values in the dev report). The focus ring stays clearly visible. |
| 6 | `.factory/iterations/2/reviews/ui.md` | Gate checklist item 1 (all five reviews); TRACEABILITY MANUAL rows routed to the "UI review" | gate: UI review returned "N/A" without stub conditions (ui-reviewer, iteration 1) | high (stage output missing) | ui-reviewer | Do one of the following:<br>(a) A substantive review of the game's own UI: layout, colour, focus visibility, and the TRACEABILITY checks marked "UI review" (FR-005 AC-3 coat colour on the model, FR-006 AC-1 bar placement, FR-012 AC-1 no red marking, FR-018 AC-2 no red or harsh cues), with evidence such as screenshots from a windowed Godot run or `build/shots.gd`.<br>(b) Only if SIGNOFF.json's `prototype_sha256` reads `"none"` and every stub condition holds: the orchestrator's stub, with those MANUAL UI checks explicitly taken over by the UX review. |
| 7 | `.factory/iterations/2/reviews/ux.md` | TRACEABILITY MANUAL rows routed to the UX review: FR-004 AC-3, FR-019 AC-2, FR-020 AC-1..3, FR-001 AC-4 (spoken hint) | gate: the UX review did not run the game for its MANUAL checks (ux-reviewer, iteration 1) | high (stage output incomplete) | ux-reviewer | Run the game windowed (Godot 4.8 is installed) and record a result for each MANUAL check: the collision walk, focus/hover read-aloud by keyboard, gamepad and mouse, and hoof, music and ambience audio. Where a check truly cannot be done on this machine, say why and name the release check that replaces it. Re-check UX-1, UX-2 and UX-5 on screen. |

Coverage:
- SEC-F-1 and SMB-APP-4: item 1.
- ARCH-1, SEC-F-3 and SMB-SUP-5 (release not gated): item 2.
- UX-1 (SMB-UX-1, FR-019 AC-2): item 3.
- UX-2 (SMB-UX-1, SMB-UX-2): item 4.
- UX-5 (NFR-003): item 5.
- Gate: UI review missing: item 6.
- Gate: UX MANUAL checks missing: item 7.
- Failing tests: none.

## Merge conditions
This verdict does not let the work merge. These conditions apply to any later PASS so that the orchestrator can check
them itself:

| # | Condition | How the orchestrator checks it | Needs the human? |
|---|---|---|---|
| 1 | The human answered this escalation, and the answer is recorded | `decisions.jsonl` has an actor `human` decision after C84BEC07 on this escalation | no (the card asks it) |
| 2 | The implementation is committed and pushed on the iteration branch, and every CI job (`test`, `scan`) is green on the PR head | `gh pr checks <pr>` all pass; `git status --porcelain` is empty for `src/ tools/ .github/ project.godot export_presets.cfg` (ARCH-4) | no (needs `gh` installed and logged in, which the human already agreed to do in decision 5C83F235) |
| 3 | The release cannot publish without the scan | `grep -n "needs:" .github/workflows/*.yml` shows the publish job depending on test and scan (or a `workflow_run` on `ci` success) | no |
| 4 | SIGNOFF.json's prototype field matches the sign-off | `jq -r .prototype_sha256 .factory/requirements/SIGNOFF.json` prints `none` (equals `signoff-hash.sh` output and decision 968CBDD7). If the guard blocks editing SIGNOFF.json, the UI review must take route 6(a). | no |

## Escalation (ESCALATE): a decision card (templates/factory/DECISION-CARD.template.md)
**Decision needed: How to handle the safety gaps**

The first full version of Mustangimaa works and all its automatic tests pass, but the security reviewer stopped the
run. No written safety analysis exists for how the game keeps children's names safe. The release could also be
published without waiting for the security check. A few menu problems for small children remain too: buttons are not
read aloud when selected, and some text is too faint to read.

**Why it needs you:** the security reviewer asked for your decision, and that is outside what you allowed the run to
decide on its own.

| Option | What happens next |
|---|---|
| **Fix all in round two (Recommended)** | The developer writes the safety analysis, makes the release wait for the security check, and fixes the read-aloud and faint text. All reviews run again, and the gate decides again. Nothing is published before then. |
| Accept the missing analysis, fix the rest | The missing safety analysis is recorded as a risk you accept. The other fixes still go through a second round. |
| Stop here for now | The work stays unmerged and unpublished until you restart it. |

**Recommendation:** Fix all in round two, because each fix is small and the safety analysis is required whenever a game
stores children's names.
**If you don't answer:** the run waits. Nothing is merged or published.
<sub>Details: SEC-F-1 (critical as filed, ESCALATE_RECOMMENDED; gate rates it high), ARCH-1 = SEC-F-3 (high), UX-1, UX-2, UX-5 (high); gate decision C84BEC07-BD95-4436-A7F3-C3494836EF26; security decision 1659097E; run mandate 1345646B; scans `.factory/iterations/1/scans/review` and `/gate` (tree 9df307bba6bb, config 4be08d7bc10a).</sub>

## Follow-ups accepted (medium/low)
These are tracked follow-up work, not blocking. Items marked (*) should be done in iteration 2 while the same files are open.

Architecture:
- ARCH-2 (medium, needs_validation) and SEC-F-5 (low, needs_validation): the engine may write `%APPDATA%\Godot\app_userdata` or a shader cache, which NFR-006 forbids. (*) Add an automated release-job check, or set a custom user dir and turn off the shader cache.
- ARCH-3 (medium): Godot minor updates auto-merge into an auto-release. Allow patch-only automerge for `godotengine/godot`, and keep `project.godot` features in step with the version.
- ARCH-4 (medium): the CI and release path has never run. This is covered by merge condition 2.
- ARCH-5 (low): one `GODOT_VERSION`; remove the duplicated install and lock steps.
- ARCH-6 (low): SBOM components for Godot's embedded libraries, or an ADR note.
- ARCH-7 (low) and CODE-1 (medium): split `core.gd` (1222 lines) into modules before stage 2.
- ARCH-8 (low): save-format forward/back rule; an older game skips newer-format files instead of quarantining them.
- ARCH-9 (low): the RUNBOOK Python unittest line is wrong; record the Python and VLC versions.

Security:
- SEC-F-2 (medium): pin the Godot editor and export-template SHA-512 in the repo, updated by Renovate together with the version.
- SEC-F-4 (medium, needs_validation): (*) set `application/config/disable_project_settings_override=true` and add a static test.
- SEC-F-6 (low): turn on immutable releases or soften the JUHEND claim; attest the SBOM too.
- SEC-F-7 (low): exclude `save/*`, `*.bak`, `*.rikutud` and `seaded.json` from the export preset, with a test.
- SEC-F-8 (low): split the release into a build job (read-only) and a publish job (write and id-token).

Code:
- CODE-2 (low): split `ui.gd`.
- CODE-3 (low): note in the RUNBOOK that debug builds never ship.
- CODE-4 (low): unit tests for the facade (travel, colic timing).

UX:
- UX-3 (medium): the selected state is shown only by dimming; add a check mark or border and `button_pressed`.
- UX-4 (medium): keyboard focus is lost on every form rebuild.
- UX-6 (medium): toasts vanish in 4-5 s; give the cabinet a persistent panel (FR-017 AC-4).
- UX-7 (low): a neutral message after a wrong parent-gate answer.
- UX-8 (low): note only.
- UX-9 (low): delete buttons sit beside the overview text.

Process:
- P-1 (process): SIGNOFF.json `prototype_sha256` is `null`, while `signoff-hash.sh` and human decision 968CBDD7 say
  `none`. The orchestrator corrects it if the guard allows (see merge condition 4); otherwise it reports the
  discrepancy to the human.

Known product gaps (dev report; signed-off requirements, release checks):
- The voice files are silent placeholders (FR-018, FR-019 AC-1..3 not audible).
- The sounds are synthesised, not recorded (FR-020).
- NFR-008 fps, kill-during-save, read-only USB and second-PC checks are still manual and not yet done. They must be
  settled before release.

VERDICT: ESCALATE
