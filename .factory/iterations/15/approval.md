# Approval gate: iteration 15 (requirements version 7)
**VERDICT: PASS** · Date: 2026-12-29 · Decision ID: 309EB27E-1810-41AF-A0B4-3FEE46327F25

It covers commit `a9b7c95bbdfc70b70d19951c6d4829810c913079` (branch `iteration-15`, draft pull request 10), scan tree `67393b685351`,
game hash `300098f7b54b1852fc2308b772f21106b83a7be3da1a891b520f18c1da9e0bc9`,
delivered exe SHA-256 `092712ad54df97dab44f9b21d8282d2cc43917fa1ef05c8ee62df2326eb5a9d0`.

## Justification
Both things the human asked for are there. A mouse click of human length now works: in my run every button on every screen acts exactly once when held for
0.05 to 1 second, and the 19 clicks recorded in the delivered exe did what they should. The page of controls and the parent's own graphics choices follow
version 7. Every suite passes in my own run, GitHub CI is green on this commit, and both scans agree and are triaged. There is no critical or high
finding, and no MUST baseline item fails.

**PASS does not release the game.** The human has not tried this exe. The merge and the release wait for their trial and their yes (conditions 1 to 3).

**Must any finding be fixed first?** Before the human tries the exe: none, but they must be told two things (condition 1). Before the merge: none.
Mandate E35CD4B3 still covers two small fix rounds (16 and 17) if the trial shows a fault.

The UI review was skipped (no web interface). I accept the stub under orchestrator decision 2FCF8F4B-DB3B-49AF-B3EE-988A31790709.

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh --dir` printed `requirements_sha256=d1c175fa9ef6cbffd8ccbe2f0913f0fc5738f830e36da173b1e6231079edce3b`,
  `prototype_sha256=none`. Both equal SIGNOFF.json and human decision 48E2A556. REQUIREMENTS.md is `SIGNED_OFF`, version 7. `review-edits/` is empty.
- **UI review stub: valid.** `web:false` in `state.json` and SIGNOFF.json, version 7 in both. 9FDEEB76 is orchestrator, stage `prototype`, 10:46:31Z,
  before `signed_at` 13:40:51Z. 2FCF8F4B is orchestrator, stage `review`, iteration 15. Findings reads `None (critical=0, high=0)`.
- **Order (local time).** Dev report 17:16:57; ui 17:20:45; ux 17:25:39; architecture 17:35:02; code 17:35:48; security 17:37:11.
- **Change list.** I ran `git diff --name-only 21635c4` and read the whole diff of `src/`. CI, `renovate.json`, `release/` and the release rules did not
  change. Nothing outside `.factory/` differs from `a9b7c95`.
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 51 of 51 `OK`. The locked tests changed only in `a002dfa` (human permission 7E810861), not in the
  development commit. I read the changes to the older tests: they click longer or cover more; none is weaker.
- **Lint/typecheck.** `checked 74 scripts, 0 with errors`
- **Unit.** `==== Unit tests: 121 tests, 0 failed checks ====`; node `tests 7 · pass 7 · fail 0`
- **Acceptance (game, 3D, screens).** `==== Acceptance summary: 286 tests, 286 passed, 0 failed ====`
- **Acceptance (static)**, with the delivered exe, benchmark, pictures and clicks: `tests 60 · pass 60 · fail 0 · skipped 0`
- **Delivered exe.** `check-export.sh`: `==== Exported game: 1303 texts, 89 screens looked at, 0 faults ====`, `The exe starts and ends without an error.`
- **Voice check.** `1303 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest, so the audit does not apply.
- **GitHub CI, run 52551255211 (pull request 10, head `a9b7c95`):** `test` pass (4m11s), `scan` pass (2m1s), `plan` and `release` skipped. Its log has
  `286 tests, 286 passed`, `121 tests, 0 failed checks`, static `pass 56, skipped 4`, `1303 texts, 89 screens looked at, 0 faults` and
  `SCAN COMPLETE: findings=0 blocking=0`.
- **Review scan.** `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 at their pins, canaries detected; 695 rules,
  1718 files; config `4be08d7bc10a`.
- **Compare.** `only in …/review: none` · `only in …/gate: none`
- **Triage.** `TRIAGED: every finding ID appears in the report`
- **SCAN-133d25ca (blocking): false positive.** It points at the project's copy of the factory scan script. I compared the SHA-256 of both files: equal
  (`39952487f189…`), and the same as when the call was traced in iteration 12.
- **`ci-scan-*` findings:** 0.
- **Cloudflare guides.** `shasum -a 256 -c SHA256SUMS`: all 9 files `OK`.
- **Release rules.** `plan.mjs --root .` answers `hold`, "the user has not said yes to anything yet", with the game hash above. `approvals.json` is empty.
- **Traceability.** Every FR, NFR and SEC ID in REQUIREMENTS.md appears in TRACEABILITY.md; every criterion of FR-037 to FR-039 has its own row.
- **Outputs belong to this game.** Nothing in `src/`, `assets/`, `i18n/`, `project.godot` or `export_presets.cfg` is newer than the exe.
- **Speed.** `bench.json` passes the static test: on "madal" 138 or more frames per second in every view (limit 30), start screen after 5.0 s (limit 15).
  The lowest average is 70 on "keskmine" and 50 on "kõrge", all at 1920 x 1080.
- **Clicks in the exe.** The developer's `clicks.json` names the delivered exe's hash and 19 clicks in a 1280 x 720 window; those I read were held 139 to
  142 ms. I looked at three of the pictures: the horse is changed, "Madal" is chosen, and "Väljas" for the shadows takes them away and gives "Oma".
  The orchestrator repeated the click that failed in iteration 14 on this exe (363E4D36).
- **New pages.** I looked at the UX pictures of both pages: everything fits, and the graphics page leaves more than half of the width to the game.
- **Pull requests.** 10 is the only open one, a draft and `CLEAN`. `gh release list` is empty. The branch contains all of `origin/main`.
- **Decisions log.** Every decision marked high or critical has a rationale; the latest is from 2026-12-25.

**Not checked:**
- **I did not click in the exe myself.** I started `click-exe.ps1`, but the screen was locked and the script stopped, as it should.
- **Real clicks in full screen, the usual way to play, are not proven.** There is the developer's film with clicks held 4 frames, and an unfinished run of
  `click-exe.ps1 -FullScreen`. The game code is the same in both modes, so I accept this. The human's first click will settle it.
- The display checks of FR-039 AC-3 and AC-5 (real picture and window size) are the developer's statement. Without a display the tests show only the set values.
- I did not play the game, watch the video, listen to the voices or repeat the speed measurement.
- That 15 pictures and the video equal those of iteration 14 bit for bit is the developer's statement.
- Branch protection is the orchestrator's reading; the guard does not let me call the GitHub API. Condition 8 asks for it again.
- I did not verify the whole hash chain of the decision log. `plan`, `release` and the follow-up issue have never run on GitHub.

## Process checklist
- [x] Requirements signed off · [x] Traceability complete · [x] Lock intact
- [x] Dev report: iteration 14 had no rework list; the report answers the human's two wishes (2EC0C0D0)
- [x] 5 reviews for this iteration: four substantive, one valid UI stub. The security review has the full findings table, OWASP A01-A10, SMB-AI-1 to 8
  and the Cloudflare coverage.
- [x] Tests green · [x] No MUST failures (baseline)

## Open critical/high findings
None, confirmed or `needs_validation`, and none was open in iteration 14.

Severities I re-checked:
- **ARCH-53 (`needs_validation`): medium stands.** On the 3840 x 2160 screen the usual level draws about 2.9 times the pixels of "kõrge" in the measurement,
  and nobody has measured that. NFR-008 sets its limit for "madal" at 1920 x 1080 only, and a lower level is one press away.
- **UX-52 against FR-038 AC-3 (must): low stands, not a failure.** The words "üles kiiremini, alla aeglasemalt" are the ones the human signed in AC-2. They
  are true except for ages 3 to 6 on a course, where the horse goes by itself.
- **UX-53 against FR-019 AC-1 and AC-3 (must): low stands.** The names of the actions are read, as FR-038 AC-4 asks; two short notes and the parent's
  advice are not. The settings page has behaved like this since it was accepted.
- **UX-51 and CODE-58 against SMB-UX-1 (MUST): low stands.** The focus is always visible and every control can be reached; only the starting place is awkward.
- **ARCH-42 (`needs_validation`) against SMB-DEP-4 (MUST): medium stands, not a failure.** Renovate cannot act before `renovate.json` is on `main`.
- **SEC-F-2, SEC-F-9, ARCH-16: medium stands.** 49 new voices make ARCH-16 larger, and the human listens to them in the trial.

## Remediation Checklist (REWORK)
Not applicable.

Coverage: no critical or high finding, no MUST failure, no failing test.

## When each open finding must be settled
| When | Findings |
|---|---|
| Before the human tries the exe | None to fix. Tell them about ARCH-53 (large screen) and ARCH-16 (nobody has listened to the new voices). |
| Before the yes is recorded | ARCH-57: measure the speed again on a quiet PC, or tell the human that the numbers are uncertain (condition 4). |
| Before the merge | None to fix. The click proof of ARCH-54 is saved with the iteration files (condition 7). |
| Asked during the trial, else follow-up | ARCH-53, ARCH-16, UX-52, UX-53; still UX-22, UX-48, UX-49 with ARCH-51. |
| At or after the merge | ARCH-4 (conditions 9 and 11), ARCH-42 (condition 12). They can only be settled there. |
| Follow-up | Everything else in the last section. |

## Merge conditions
Conditions 1 to 8 come before the merge, 9 to 11 before or at the release, 12 after the merge. They replace those of iteration 14.

| # | Condition | How it is checked | Who checks |
|---|---|---|---|
| 1 | The human gets the right exe and is told what is uncertain: the speed was measured only at 1920 x 1080, so on a 3840 x 2160 screen "Madal" or a lower resolution helps if the picture stutters; nobody has listened to the 49 new voices. | Before they start, `sha256sum` of `mustangimaa-valjund/Mustangimaa.exe` gives `092712ad…6eb5a9d0`; the message to the human contains both points. | orchestrator |
| 2 | The human has tried this exe, and the manual checks are done or knowingly left out. **First, in full screen with their own mouse:** the buttons of the farm menu, the gear, the pause and the settings, then walking with the arrow keys. **New:** "Juhtimine" from the start screen and the pause, with read-aloud on; "Graafika täpsemalt": resolution, shadows, full screen off and each window size, then close the game and start it again. **Ask:** how does "Keskmine" run on the large screen; does it disturb that the short notes on the new pages are not read aloud, or that for ages 3 to 6 the horse goes by itself on a course although the page says faster and slower. **As before, unless already answered:** turning of the view; stopping before a low conifer; the missing paddock picture; getting off; chewing near and far; music and sounds; a real gamepad; nothing left in `%APPDATA%`; a USB stick or second PC; a read-only stick; Windows 11 and Windows 10. | A decision with actor `human` lists the checks with their results, or says which ones the human leaves out. | needs the human |
| 3 | The human accepts the 16 pictures, the video, the sounds and the speed (NFR-015) after trying this exe (mandate E35CD4B3). Only picture 16 is new. They are shown the speed on all three levels. | A new decision with actor `human`, later than this verdict, that names game hash `300098f7…9e0bc9` and all four things. The sign-off 48E2A556 and older answers do not count. | needs the human |
| 4 | The speed numbers shown are sound (ARCH-57). | Either a newer `bench.json` made with nothing else running, with the game hash unchanged and `MUSTANGIMAA_BENCH=<file> node --test tests/acceptance/static/*.test.mjs` passing, or the decision of condition 3 says that the human knows the numbers for "keskmine" and "kõrge" came out 11 to 25 % lower than before for an unproven reason. | orchestrator |
| 5 | Pull request 10 is the only open one. | `gh pr list --state open` shows only 10. True now. | orchestrator |
| 6 | The game is still the one reviewed. | `git diff --name-only a9b7c95 <merge head>` lists only `.factory/` paths, and `plan.mjs --root .` prints game hash `300098f7…9e0bc9`. | orchestrator |
| 7 | This iteration's `.factory/` files are committed, with the pictures and probes the UX review cites and the click proof. | `git ls-files .factory/iterations/15` shows the four reviews, `approval.md`, `scans/gate/`, `reviews/ux-screens/` with `walk.gd` and `walk2.gd`, and a copy of `clicks.json` (`exe_sha256` = `092712ad…6eb5a9d0`). Copy **only** the JSON file: `git ls-files` must not show the click pictures or `pilt-16.png`, because they show a local path with the Windows account name. | orchestrator |
| 8 | Pull request 10 is ready, CI is green on that last commit, and `main` still requires both checks. | `gh pr checks 10`: `test` and `scan` pass; `gh pr view 10 --json isDraft,headRefOid`: `false` and that commit; `gh api repos/jyrikirch/mustangimaa/branches/main/protection`: `test` and `scan` required, `strict` true. | orchestrator |
| 9 | Pull request 10 is merged with `release/approvals.json` still empty, and `plan` answers `hold` on GitHub (ARCH-4). | `gh run view <run on main> --log` shows "Release rules: **hold**"; the `release` job is skipped; `gh release list` is empty. | orchestrator |
| 10 | The yes comes in a separate pull request that changes nothing else, with `test` and `scan` green, and its record is true. | `git diff --name-only` against `main` lists only `release/approvals.json` and `.factory/` paths; `gh pr checks`. The decision ID is that of condition 3; the hashes equal `sha256sum *.png video.avi` in `mustangimaa-valjund/pildid/`; the speeds equal the `bench.json` the human was shown; `plan.mjs --root .` answers `release`, `approved`. | orchestrator |
| 11 | The first release is whole, and its exe has its texts. | `gh release view` lists the exe, `.sha256`, SBOM, `LITSENTSID.txt`, `JUHEND.md` and `release.json` with this game hash; the checksum matches; `gh attestation verify` passes on the downloaded exe; `check-export.sh` on it reports 0 faults. | orchestrator |
| 12 | Automatic updates work (ARCH-42). It does not hold back the merge or the release. | Within a day after the merge, `gh issue list --state all --author app/renovate` or `gh pr list --state all --author app/renovate` shows an entry. If both are empty, ask the owner to install the Renovate app for this repository. | orchestrator |

If the human finds a fault or wants a small change, do not merge: iteration 16 is covered by the mandate. A change to the requirements needs a new sign-off.
A changed game needs new hashes, a new speed measurement and a new yes. If a round comes anyway, take UX-51 to UX-54 and CODE-57 to CODE-61 along.

## Escalation (ESCALATE)
Not applicable.

## Follow-ups accepted (medium/low)
**New in this iteration:**
- **ARCH-53 (medium, `needs_validation`):** measure or try the speed at 3840 x 2160. If it is poor, offer the human a pixel limit for the levels; that
  changes FR-039 AC-1 and needs a sign-off.
- **ARCH-54 (low):** name the click check in the follow-up issue and in RUNBOOK.md for small engine updates; run `-FullScreen` to the end once, or say that
  the film replaces it.
- **ARCH-55, ARCH-56, ARCH-57 (low):** a smaller click script; one list of rows for the controls page; a second speed measurement.
- **UX-51 with CODE-58 (low):** the focus when a page opens and closes. **UX-52, UX-53, UX-54 (low):** the riding note, the notes that are not read, gamepad B.
- **CODE-57 (low):** a first explanation broken off by the controls page never comes again. **CODE-59, CODE-60, CODE-61 (low).**

**Carried over:**
- **UX:** UX-21 (medium); UX-48 and UX-49 (`needs_validation`), UX-7, UX-9, UX-15, UX-22, UX-25, UX-44 (more visible now, because the new page says that Esc
  leads back), UX-45, UX-46 and the rest of UX-35 (low).
- **Architecture:** ARCH-4, ARCH-16, ARCH-42 (medium; ARCH-42 also needs the missing setup step in RUNBOOK.md); ARCH-5 to 8, 11 to 13, 15, 17 to 19,
  21 to 24, 27, 30, 36 to 38, 41, 43, 45 to 49, 51 and ARCH-52 with CODE-55 (low).
- **Security:** SEC-F-2, SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-12, SEC-F-13, SEC-F-15 (low); SEC-F-18 (low, `needs_validation`): compare the counts
  on the summary page of CI run 52551255211 with 695 rules and 1718 files.
- **Code:** CODE-1, CODE-8 (medium); CODE-3 to 7, CODE-9 to 12, CODE-35, CODE-41, CODE-42, CODE-45, CODE-46, CODE-49, CODE-56 and the rest of CODE-24 (low).

**Closed:** SEC-F-21.

VERDICT: PASS
