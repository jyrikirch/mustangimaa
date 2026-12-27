# Approval gate: iteration 11 (requirements version 5, three faults)
**VERDICT: PASS** · Date: 2026-12-27 · Decision ID: 85E0341A-47E7-4334-9363-2760678D7D58

It covers commit `83859e2499a436148adfd490345439934a6b92a3` (branch `iteration-11`, draft pull request 6), scan tree `5a1fe8013d32`,
game hash `16a6b6244f01e6b68fc36630d8f53834d66283a258284c769c4de0b7950ed5ec`,
delivered exe SHA-256 `f25e90a5332f7517b1d287fdb4a898047461bf736f77000704de531cad1a242d`.

## Justification
The human rejected iteration 10 because the exe showed text keys. The cause is fixed: the game now reads the same imported text file in the
project and in the exe. A new check looks at the exported game itself, in CI and again before a release. I ran it on the delivered exe: all
1254 texts are right and 80 screens show no key. Every suite passes in my own run, GitHub CI is green on this commit, both scans agree and are
triaged, and no reviewer has a critical or high finding. No MUST baseline item fails.

**PASS does not release the game.** The merge and the release wait for the human's yes to the final pictures, video, sounds and speed, and for
the manual checks (conditions 2 and 3).

**My recommendation:** repeat the speed measurement with the screen unlocked (condition 1), then ask the human. No open finding is worth
another change to the game first.

**This is the last round that mandate 1BD00D6F covers.** If the human finds another fault, they must first allow a further round.

The UI review was skipped (no web interface). I accept the stub under orchestrator decision 7E7771B6-F166-4F02-9FB6-040AE9F61BE1.

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh --dir .` printed `requirements_sha256=704880cb9f48f7c4db00e18d28ce60a1f27bc24c6a180e266eab5e63bc9ac95a`,
  `prototype_sha256=none`. Both equal SIGNOFF.json and human decision FDFAD5F6. REQUIREMENTS.md is `SIGNED_OFF`, version 5.
  `review-edits/` is empty.
- **UI review stub: valid.** `web:false` in `state.json` and SIGNOFF.json, version 5 in both. EAF6F4CD is orchestrator, stage `prototype`,
  06:44:34Z, before `signed_at` 06:45:24Z. 7E7771B6 is orchestrator, stage `review`, iteration 11. Findings reads `None (critical=0, high=0)`.
- **Order (local time).** Dev report 19:19:22; ui 19:23:29; ux 19:31:36; code 19:41:11; architecture 19:41:12; security 19:41:14.
- **Change list.** My own `git diff --name-only a2138cc` equals the list I was given. Outside `.factory/`, 14 files changed. I read the diffs of
  the game code and settings, both check scripts, the workflow and `test_first_look.gd`.
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 42 of 42 `OK`; git tracks those 42 files and the lock. No file in `tests/acceptance/`,
  `.factory/requirements/`, `release/` or `tools/release/` changed since iteration 10.
- **Lint/typecheck.** `checked 68 scripts, 0 with errors`
- **Unit.** `==== Unit tests: 104 tests, 0 failed checks ====`; node `tests 6 · pass 6 · fail 0`. The three ERROR lines come from the test that
  loads a missing text file on purpose.
- **Acceptance (game, 3D, screens).** `==== Acceptance summary: 239 tests, 239 passed, 0 failed ====`
- **Acceptance (static)**, with the delivered exe, benchmark and pictures: `tests 56 · pass 56 · fail 0 · skipped 0`
- **Delivered exe.** `check-export.sh`: `==== Exported game: 1254 texts, 80 screens looked at, 0 faults ====`,
  `The exe starts and ends without an error.`, exit code 0. The engine's "resources still in use at exit" line is the one the script expects.
- **Voice check.** `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest, so the audit
  does not apply.
- **GitHub CI, run 52144256987 on `83859e2`:** `test` pass (4m32s), `scan` pass (1m18s), `plan` and `release` skipped on a pull request. Its log
  has `239 tests, 239 passed`, `104 tests, 0 failed checks`, static `pass 53, skipped 3` (they need outside files), the new step with
  `1254 texts, 80 screens looked at, 0 faults`, and `SCAN COMPLETE: findings=0`.
- **Review scan.** `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 at their pins, canaries
  detected; 695 rules, 1642 files; config `4be08d7bc10a`.
- **Compare.** `only in …/review: none` · `only in …/gate: none`
- **Triage.** `TRIAGED: every finding ID appears in the report`
- **SCAN-133d25ca (blocking), checked by me: false positive.** `run()` in `.github/security-scan/scan.mjs` calls `spawnSync` with an argument
  array and no shell. That file and `scanners.json` have the same SHA-256 as the factory's copies.
- **`ci-scan-*` findings:** 0.
- **Cloudflare guides.** `sha256sum -c SHA256SUMS`: all 9 files `OK`.
- **Release rules.** `plan.mjs --root .` answers `hold`, "the user has not said yes to anything yet", with the game hash above.
  `approvals.json` has no records.
- **Traceability.** Every FR, NFR and SEC ID in REQUIREMENTS.md appears in TRACEABILITY.md. This round added no requirement.
- **Outputs belong to this game.** By file time, nothing in `src/`, `assets/`, `i18n/`, `project.godot` or `export_presets.cfg` changed after the
  exe. The exe has the SHA-256 above.
- **Benchmark file.** On "madal": pony course 216.5, jump 196.9, meadow course 189.2 frames per second (limit 30). Start screen after 4.95 s
  (limit 15). "keskmine" is at least 91 and "kõrge" at least 66 in every view. The dev report says the screen was locked, which RUNBOOK.md does
  not allow for the measurement before a yes: condition 1.
- **Pictures.** I looked at pictures 14 and 16 and two UX screenshots. The naming screen in capitals, where the human saw the fault, shows
  "PANE HOBUSELE NIMI (PONI)" and Estonian coat names (`u_naming1.png`). In `hover_u_stall_2.png` the name "TREENINGVÄLJAK" covers most of the
  button below it (UX-45); it goes away when the mouse moves.
- **Decisions log.** Every decision marked high or critical has a rationale. Mandate 1BD00D6F covers this round.
- **The tree.** Outside `.factory/`, `git status` lists nothing. The branch contains all of `origin/main`.
- **Old pull requests.** 1 to 5 are open. Numbers 1 and 2 are not drafts; number 2 can be merged (`CLEAN`). `gh release list` is empty.

**Not checked:**
- I did not play the game, watch the video or listen to sound. The export check started the exe without a window.
- The guard refused me the GitHub API, so I did not see the branch protection. The orchestrator reports that it read it today: strict, `test` and
  `scan` required (condition 8).
- I did not repeat the developer's runs on the old and the deliberately broken exe.
- `plan`, `release` and the follow-up issue have never run on GitHub. The check of the real exe in `release` has run only on this PC.

## Process checklist
- [x] Requirements signed off · [x] Traceability complete · [x] Lock intact
- [x] Dev report: iteration 10 had no rework list; the report answers the human's fault and the two faults of decision 766349B2
- [x] 5 reviews for this iteration: four substantive, one valid UI stub. The security review has the full findings table, OWASP A01-A10,
  SMB-AI-1 to 8 and the Cloudflare coverage.
- [x] Tests green · [x] No MUST failures

## Open critical/high findings
None, confirmed or `needs_validation`, and none was open in iteration 10.

Severities I re-checked:
- **UX-46 (`needs_validation`) against SMB-UX-1 (MUST): low stands, not a failure.** The buttons have a visible name and the game reads it aloud.
  NFR-003 limits WCAG to what fits a game and names no screen reader.
- **ARCH-42 (`needs_validation`) against SMB-DEP-4 (MUST): medium stands, not a failure.** Renovate is configured and cannot act before
  `renovate.json` is on `main`. Condition 13 settles whether the app is installed.
- **ARCH-39: medium stands.** It needs a mistaken merge by the owner. Condition 4 removes it.
- **SEC-F-2, SEC-F-9: medium stands.** The first needs a compromised official Godot release, the second write access or an inattentive merge.
- **SEC-F-20: low stands.** It is in the check script only, and the content check and the exit code still apply.

## Remediation Checklist (REWORK)
Not applicable.

Coverage: no critical or high finding, no MUST failure, no failing test.

## Merge conditions
Condition 1 comes before the human is asked, 2 to 8 before the merge, 9 to 11 before the release, 12 and 13 after it. They replace those of
iteration 10.

| # | Condition | How it is checked | Who checks |
|---|---|---|---|
| 1 | The speed is measured again as RUNBOOK.md asks: screen unlocked, PC plugged in, nothing else running (NFR-008). | Run `bench.tscn` into `mustangimaa-valjund/bench.json` while the PC is unlocked. Then `graphics.test.mjs` with `MUSTANGIMAA_BENCH` passes: at least 30 frames per second on "madal" on both courses and in the jump, start screen within 15 s. | orchestrator |
| 2 | The human accepts the final 16 pictures, the video, the sounds and the speed (NFR-015, mandate 1BD00D6F). They are shown the new speed on all three quality levels. | A new decision with actor `human` that names game hash `16a6b624…0ed5ec` and all four things. Earlier yeses do not count. | needs the human |
| 3 | The human has tried this exe, and the manual checks are done. **Texts:** naming the horses in capitals, and the names under the mouse. **Sounds:** bird song, stable, hooves in three gaits on three grounds, one gait for more than 10 seconds, neigh, snort, both pieces of music for 3 minutes, voices that say what is written. **Rest:** a real gamepad; full screen; nothing left in `%APPDATA%` after it closes; the folder copied to a USB stick or second PC; a read-only stick; Windows 11 and Windows 10. | Before the human starts, the orchestrator checks that `sha256sum` of the exe gives `f25e90a5…1a242d`. Then a decision with actor `human` lists each check with its result, or says which ones the human leaves out. | needs the human |
| 4 | Old pull requests 1, 2, 3, 4 and 5 are closed without merging (ARCH-39). | `gh pr list --state open` shows only 6; `gh pr view <n> --json state` shows `CLOSED` for 1 to 5. | orchestrator |
| 5 | The game is still the one reviewed. | `git diff --name-only 83859e2 <merge head>` lists only `.factory/` paths, and `plan.mjs --root .` prints the same game hash. | orchestrator |
| 6 | This iteration's `.factory/` files are committed, with the UX screenshots that `ux.md` cites. | `git status --porcelain -uall` lists only paths in `.factory/iterations/*/reviews/ux-screens/`; `git ls-files` shows all nine `.png` files of the iteration 11 folder (`ux.md` cites each one). | orchestrator |
| 7 | Pull request 6 is ready and CI is green on that last commit. | `gh pr checks 6` shows `test` and `scan` as pass; `gh pr view 6 --json isDraft,headRefOid` shows `false` and that commit. | orchestrator |
| 8 | `main` still requires both checks at the time of the merge. | `gh api repos/jyrikirch/mustangimaa/branches/main/protection` lists `test` and `scan` as required, `strict` true. | orchestrator |
| 9 | Pull request 6 is merged with `release/approvals.json` still empty, and `plan` answers `hold` on GitHub (ARCH-4). | `gh run view <run on main> --log` shows "Release rules: **hold**"; the `release` job is skipped; `gh release list` is empty. | orchestrator |
| 10 | The yes comes in a separate pull request that changes nothing else, with `test` and `scan` green. | `git diff --name-only` against `main` lists only `release/approvals.json` and `.factory/` paths; `gh pr checks`. | orchestrator |
| 11 | The record is true: the decision ID is that of condition 2, and the hashes and speeds are those of the files the human saw. | Compare it with `decisions.jsonl`, with `sha256sum *.png video.avi` in `mustangimaa-valjund/pildid/`, and with the `bench.json` of condition 1; `plan.mjs --root .` answers `release`, `approved`. | orchestrator |
| 12 | The first release is whole, and its exe has its texts. | `gh release view` lists the exe, `.sha256`, SBOM, `LITSENTSID.txt`, `JUHEND.md` and `release.json`; the checksum matches; `gh attestation verify` passes on the downloaded exe; `check-export.sh` on it reports 0 faults. | orchestrator |
| 13 | Automatic updates work (ARCH-42). It does not hold back the merge or the release. | Within a day after the merge, `gh issue list --state all --author app/renovate` or `gh pr list --state all --author app/renovate` shows an entry. If both are empty, ask the owner to install the Renovate app for this repository. | orchestrator |

If the human says no in condition 2 or finds a fault in condition 3, do not merge. A further round needs the human's leave first. Any change to
the game needs new pictures, a new measurement and a new yes.

## Escalation (ESCALATE)
Not applicable.

## Follow-ups accepted (medium/low)
**New in this iteration, all low:**
- UX: UX-45 (the name under the mouse can cover a neighbouring button); UX-46 (`needs_validation`: set `accessibility_name` in `tile()`).
- ARCH-44 and CODE-43, the same fault: `check-export.sh` leaves a 173 MB copy of the exe in the temporary folder on every run (ARCH-44 names
  `check-no-appdata.sh` too). My own run left one more. The old copies can be deleted.
- Architecture: ARCH-45 (the export check uses private parts of the game), ARCH-46 (two sentences missing in ADR-003).
- Code: CODE-44 (the check could pass with 0 screens if a file moves), CODE-45 (no test of the stop without texts), CODE-46 (the export check is
  missing in TRACEABILITY.md).
- Security: SEC-F-20 (`grep -q` in `check-export.sh` can miss an error in very long output).

ARCH-39 (medium) is settled by condition 4.

**Carried over:**
- **UX:** UX-21 (medium); UX-7, UX-9, UX-15, UX-22, UX-25, UX-44 and the rest of UX-35 (low).
- **Architecture:** ARCH-4 (conditions 9 and 12 settle most of it), ARCH-16 and ARCH-42 (condition 13, and the missing setup step in RUNBOOK.md)
  (medium); ARCH-5 to 8, 11 to 13, 15, 17 to 19, 21 to 24, 27, 30, 36 to 38, 41 and 43 (low).
- **Security:** SEC-F-2, SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-12, SEC-F-13, SEC-F-15 (low); SEC-F-18 (low, `needs_validation`):
  compare the counts on the summary page of CI run 52144256987 with 695 rules and 1642 files.
- **Code:** CODE-1, CODE-8 (medium); CODE-3 to 7, CODE-9 to 12, CODE-35, CODE-41, CODE-42 and the rest of CODE-24 (low).

**Closed:** the human's fault of decision FA759DAF (text keys in the exe), and both faults of decision 766349B2 (dark names under the mouse, cards
too high at first).

VERDICT: PASS
