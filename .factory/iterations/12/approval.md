# Approval gate: iteration 12 (requirements version 6)
**VERDICT: PASS** · Date: 2026-12-29 · Decision ID: 9BAC65C9-7695-4EDE-9BDE-D1A7651AAB09

It covers commit `820c906739fb82e7ecb86ef80d8ef435e610ee6b` (branch `iteration-12`, draft pull request 7), scan tree `816f83b24bef`,
game hash `19137ff66c8cc2fbef49b6083be4ba537b565cb1b082a0b86fe46462f411fade`,
delivered exe SHA-256 `29145af918d2c0342d89d0475a2faf45f299f3f5df4c58af74f63a584a51d81b`.

## Justification
Both things the human asked for in decision 15D43604 are built: the view turns behind the walking character, and the chewing gets quieter with
distance until it is silent. Every suite passes in my own run, GitHub CI is green on this commit, and both scans agree and are triaged. No
reviewer has a critical or high finding and no MUST baseline item fails.

**PASS does not release the game.** The merge and the release wait for the human's trial and yes (conditions 2 and 3).

**Should anything be fixed before the human is asked? No.** The two findings a player could notice are low:
- **UX-47:** with a tree or wall right behind the character, the camera looks steeply down on its head. I looked at the picture
  (`l_stand_field.png`): it is ugly, but any step or place button ends it. It was seen in 0.3 % of the standing places tried.
- **CODE-47:** after getting off the horse close to where the character stands, the camera glides for about half a second.

The human's own trial of the turning view may ask for other camera changes, and one round can then cover everything. Tell the human about UX-47
beforehand. If they dislike it, mandate 899A638B covers iterations 13 and 14 for small fixes.

**One step comes first:** the speed has to be measured with the screen unlocked (condition 1).

The UI review was skipped (no web interface). I accept the stub under orchestrator decision 0BADCA34-2BEE-4DA2-A47F-440E741CC80F.

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh --dir .` printed `requirements_sha256=e437b3b0d516a7684fe8f442843902e35c01164bc30a4addb0dc3bc3989b9a5e`,
  `prototype_sha256=none`. Both equal SIGNOFF.json and human decision 16298447. REQUIREMENTS.md is `SIGNED_OFF`, version 6. `review-edits/` is empty.
- **UI review stub: valid.** `web:false` in `state.json` and SIGNOFF.json, version 6 in both. AE7CB8D8 is orchestrator, stage `prototype`,
  13:44:47Z, before `signed_at` 13:54:50Z. 0BADCA34 is orchestrator, stage `review`, iteration 12. Findings reads `None (critical=0, high=0)`.
- **Order (local time).** Dev report 23:37:03; ui 23:40:26; architecture 23:54:57; code 23:59:15; security 23:59:42; ux 00:05:50.
- **Change list.** My own `git diff --name-only c91819f` equals the list I was given. `.github/`, `release/`, `plan.mjs`, `renovate.json`, `assets/`,
  `i18n/`, `project.godot` and `export_presets.cfg` are unchanged. I read the diffs of the game code, both check scripts and the two changed old tests.
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 45 of 45 `OK`; git tracks those 45 files and the lock. The two old tests and the README that
  changed are the ones human decision DD346052 allows. The new versions follow version 6 and are not weaker.
- **Lint/typecheck.** `checked 70 scripts, 0 with errors`
- **Unit.** `==== Unit tests: 113 tests, 0 failed checks ====`; node `tests 7 · pass 7 · fail 0`. The three ERROR lines come from the test that loads a
  missing text file on purpose.
- **Acceptance (game, 3D, screens).** `==== Acceptance summary: 258 tests, 258 passed, 0 failed ====`
- **Acceptance (static)**, with the delivered exe, benchmark and pictures: `tests 56 · pass 56 · fail 0 · skipped 0`
- **Delivered exe.** `check-export.sh`: `==== Exported game: 1254 texts, 80 screens looked at, 0 faults ====`,
  `The exe starts and ends without an error.`, exit code 0
- **Voice check.** `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest, so the audit does not apply.
- **GitHub CI, run 52391068195 on `820c906`:** `test` pass (3m42s), `scan` pass (2m2s), `plan` and `release` skipped on a pull request. Its log has
  `258 tests, 258 passed`, `113 tests, 0 failed checks`, static `pass 53, skipped 3` (they need outside files), `1254 texts, 80 screens looked at,
  0 faults` and `SCAN COMPLETE: findings=0`.
- **Review scan.** `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 at their pins, canaries detected; 695 rules,
  1643 files; config `4be08d7bc10a`.
- **Compare.** `only in …/review: none` · `only in …/gate: none`
- **Triage.** `TRIAGED: every finding ID appears in the report`
- **SCAN-133d25ca (blocking), checked by me: false positive.** `run()` in `.github/security-scan/scan.mjs` calls `spawnSync` with an argument array and
  no shell. That file and `scanners.json` have the same SHA-256 as the factory's copies.
- **`ci-scan-*` findings:** 0.
- **Cloudflare guides.** `shasum -a 256 -c SHA256SUMS`: all 9 files `OK`.
- **Release rules.** `plan.mjs --root .` answers `hold`, "the user has not said yes to anything yet", with the game hash above. `approvals.json` has no
  records.
- **Traceability.** Every FR, NFR and SEC ID in REQUIREMENTS.md appears in TRACEABILITY.md, with rows for the new criteria.
- **Outputs belong to this game.** By file time, nothing in `src/`, `assets/`, `i18n/`, `project.godot` or `export_presets.cfg` changed after the exe.
- **Benchmark file.** On "madal": pony course 222.4, jump 200.4, meadow course 191.8 frames per second (limit 30). Start screen after 4.63 s (limit
  15). The other levels stay at 67 or more in every view. It was made with the screen locked: condition 1.
- **Pictures.** I looked at picture 16 and three UX screenshots. In two of them the character is seen from behind with a level horizon; the third is UX-47.
- **Pull requests.** Only 7 is open, as a draft, `CLEAN`. Numbers 1 to 6 are closed, not merged. `gh release list` is empty. The branch contains all of
  `origin/main`.
- **Decisions log.** Every decision marked high or critical has a rationale. Mandate 899A638B covers this round and the next steps.

**Corrections to the reports:**
- **CODE-47 is rarer than the code review says.** Without a course the horse is shown at the start of the track (`ride_view.gd`, `farm_map.gd`), not at
  its resting spot. That is 13.7 m (arena) and about 54 m (meadow) from where the character arrives by button, over the 8 m limit, so the
  camera cuts as it should. The glide needs a character who has walked to within 8 m of the horse. This is from the code; I did not run it.
- **The benchmark does walk.** The dev report says it does not. Its farm view walks in a circle (`bench.gd`, `_move_farm`), so the turning view is
  in the numbers (205 on "madal").
- **How long the character can be out of the picture is not settled:** the developer measured at most 1.1 s, the UX reviewer 3.3 s once in a random
  walk, at a place that was not found. It belongs to UX-47.

**Not checked:**
- I did not play the game, watch the video or listen to sound. The export check started the exe without a window.
- The guard refused me the GitHub API, so I did not see the branch protection. The orchestrator reports that it read it today: strict, `test` and `scan`
  required (condition 8).
- I may write only this file, so I ran no camera measurement of my own.
- `plan`, `release` and the follow-up issue have never run on GitHub.

## Process checklist
- [x] Requirements signed off · [x] Traceability complete · [x] Lock intact
- [x] Dev report: iteration 11 had no rework list; the report answers both wishes of decision 15D43604
- [x] 5 reviews for this iteration: four substantive, one valid UI stub. The security review has the full findings table, OWASP A01-A10, SMB-AI-1 to 8
  and the Cloudflare coverage.
- [x] Tests green · [x] No MUST failures

## Open critical/high findings
None, confirmed or `needs_validation`, and none was open in iteration 11.

Severities I re-checked:
- **UX-47: low stands.** It is rare, nothing is lost, and one step ends it. No acceptance criterion says that the character is always in the picture.
- **CODE-47: low stands**, although it departs from FR-004 AC-8 ("without a flight") on one narrow path. The locked test covers the usual one.
- **UX-48 (`needs_validation`): low stands.** The human asked for the turning; whether it is pleasant is part of condition 3.
- **ARCH-42 (`needs_validation`) against SMB-DEP-4 (MUST): medium stands, not a failure.** Renovate is configured and cannot act before
  `renovate.json` is on `main`. Condition 12 settles whether the app is installed.
- **SEC-F-2, SEC-F-9: medium stands.** The first needs a compromised official Godot release, the second write access or an inattentive merge.

## Remediation Checklist (REWORK)
Not applicable.

Coverage: no critical or high finding, no MUST failure, no failing test.

## Merge conditions
Condition 1 comes before the human's yes is asked for, 2 to 8 before the merge, 9 to 11 before or at the release, 12 after the merge. They replace
those of iteration 11.

| # | Condition | How it is checked | Who checks |
|---|---|---|---|
| 1 | The speed is measured again as RUNBOOK.md asks: screen unlocked, PC plugged in, nothing else running (NFR-008). The human only has to unlock the PC. | Run `bench.tscn` into `mustangimaa-valjund/bench.json`. Then `graphics.test.mjs` with `MUSTANGIMAA_BENCH` passes: at least 30 frames per second on "madal" on both courses and in the jump, start screen within 15 s. | orchestrator |
| 2 | The human accepts the 16 pictures, the video, the sounds and the speed (NFR-015), after trying this exe (mandate 899A638B). They are shown the new speed on all three quality levels. | A new decision with actor `human` that names game hash `19137ff6…1fade` and all four things. Earlier yeses and the sign-off 16298447 do not count. | needs the human |
| 3 | The human has tried this exe, and the manual checks are done. **New:** is the turning pleasant and nobody dizzy; walking along and away from barn, silo, windmill and a tree, also with the back against them; chewing loud at the stable, faint in the paddock, silent at the arena, birds always; pause in the middle of a turn. **As before:** hooves in three gaits on three grounds, neigh, snort, both pieces of music, voices that say what is written; naming the horses in capitals; a real gamepad; full screen; nothing left in `%APPDATA%` after closing; the folder copied to a USB stick or second PC; a read-only stick; Windows 11 and Windows 10. | Before the human starts, the orchestrator checks that `sha256sum` of the exe gives `29145af9…a51d81b`. Then a decision with actor `human` lists each check with its result, or says which ones the human leaves out. | needs the human |
| 4 | Only pull request 7 is open. | `gh pr list --state open` shows only 7. | orchestrator |
| 5 | The game is still the one reviewed. | `git diff --name-only 820c906 <merge head>` lists only `.factory/` paths, and `plan.mjs --root .` prints the same game hash. | orchestrator |
| 6 | This iteration's `.factory/` files are committed, with the UX screenshots that `ux.md` cites. | `git status --porcelain -uall` lists only paths in `.factory/iterations/*/reviews/ux-screens/`; `git ls-files` shows `b_down_4.png`, `c_left_3.png`, `h_wall_13_3.png` and `l_stand_field.png` of iteration 12. | orchestrator |
| 7 | Pull request 7 is ready and CI is green on that last commit. | `gh pr checks 7` shows `test` and `scan` as pass; `gh pr view 7 --json isDraft,headRefOid` shows `false` and that commit. | orchestrator |
| 8 | `main` still requires both checks at the time of the merge. | `gh api repos/jyrikirch/mustangimaa/branches/main/protection` lists `test` and `scan` as required, `strict` true. | orchestrator |
| 9 | Pull request 7 is merged with `release/approvals.json` still empty, and `plan` answers `hold` on GitHub (ARCH-4). | `gh run view <run on main> --log` shows "Release rules: **hold**"; the `release` job is skipped; `gh release list` is empty. | orchestrator |
| 10 | The yes comes in a separate pull request that changes nothing else, with `test` and `scan` green, and its record is true. | `git diff --name-only` against `main` lists only `release/approvals.json` and `.factory/` paths; `gh pr checks`. The decision ID is that of condition 2; the hashes equal `sha256sum *.png video.avi` in `mustangimaa-valjund/pildid/`; the speeds equal the `bench.json` of condition 1; `plan.mjs --root .` answers `release`, `approved`. | orchestrator |
| 11 | The first release is whole, and its exe has its texts. | `gh release view` lists the exe, `.sha256`, SBOM, `LITSENTSID.txt`, `JUHEND.md` and `release.json` with this game hash; the checksum matches; `gh attestation verify` passes on the downloaded exe; `check-export.sh` on it reports 0 faults. | orchestrator |
| 12 | Automatic updates work (ARCH-42). It does not hold back the merge or the release. | Within a day after the merge, `gh issue list --state all --author app/renovate` or `gh pr list --state all --author app/renovate` shows an entry. If both are empty, ask the owner to install the Renovate app for this repository. | orchestrator |

If the human says no in condition 2 or finds a fault in condition 3, do not merge. Mandate 899A638B covers small fixes in iterations 13 and 14; a
change to the requirements needs a new sign-off. Any change to the game needs new outputs, a new measurement and a new yes.

## Escalation (ESCALATE)
Not applicable.

## Follow-ups accepted (medium/low)
**If there is another round for any reason, take these along:** UX-47 with the unexplained 3.3 s, and CODE-47.

**New in this iteration, all low:**
- UX: UX-47 (steep view with the back against something); UX-48 (`needs_validation`: no setting to switch the turning off).
- Code: CODE-47 (glide after getting off close by), CODE-48 (`follow()` holds two behaviours), CODE-49 (building numbers in a camera test).
- Architecture: ARCH-47 (own camera and loudness code not explained in an ADR), ARCH-48 (view state spread over `world.gd`). CODE-48 and ARCH-48 both
  name the `lag` key.

**Carried over:**
- **UX:** UX-21 (medium); UX-7, UX-9, UX-15, UX-22, UX-25, UX-44, UX-45, UX-46 and the rest of UX-35 (low).
- **Architecture:** ARCH-4 (conditions 9 and 11 settle most of it), ARCH-16, ARCH-42 (condition 12, and the missing setup step in RUNBOOK.md)
  (medium); ARCH-5 to 8, 11 to 13, 15, 17 to 19, 21 to 24, 27, 30, 36 to 38, 41, 43, 45 and 46 (low).
- **Security:** SEC-F-2, SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-12, SEC-F-13, SEC-F-15 (low); SEC-F-18 (low, `needs_validation`): compare the counts
  on the summary page of CI run 52391068195 with 695 rules and 1643 files.
- **Code:** CODE-1, CODE-8 (medium); CODE-3 to 7, CODE-9 to 12, CODE-35, CODE-41, CODE-42, CODE-45, CODE-46 and the rest of CODE-24 (low).

**Closed:** both faults of decision 15D43604 as far as tests and measurements can show (the human judges them in condition 3); ARCH-39, ARCH-44,
CODE-43, CODE-44, SEC-F-20.

VERDICT: PASS
