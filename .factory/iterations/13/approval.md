# Approval gate: iteration 13 (requirements version 6)
**VERDICT: PASS** · Date: 2026-12-29 · Decision ID: 67BA20F3-D836-4118-8151-3B10301D5DDB

It covers commit `9e4c867695fe6ece03afc4e08a46dc482b0fd27f` (branch `iteration-13`, draft pull request 8), scan tree `cb84aee83029`,
game hash `a40f5fb12503f7faf134212424801203bf1f2085bbedd36b86f10fa2066b0b24`,
delivered exe SHA-256 `9c171b152e847e608479eb0f220b830ce5f67c2f8ac431635ad6591b41bedc02`.

## Justification
The round did what it was for: with a tree or a wall behind it, the character is now seen from over the shoulder, with the way ahead and the
horizon (UX-47 closed). Every suite passes in my own run, GitHub CI is green on this commit, and both scans agree and are triaged. There is no
critical or high finding and no MUST baseline item fails. The code review found two medium faults, and I reproduced both.

**PASS does not release the game.** The merge and the release wait for the human's trial and yes (conditions 2 to 4).

**Must anything be fixed before the human tries the exe? No.** The mandate allows one more round, and the human has not yet tried the turning
view at all. Keep that round for their answer and put CODE-50 and CODE-51 into it. Tell them about both faults first:
- **CODE-51:** when the character stands right against a wall, fence or tree and a "Kuhu lähme?" button is pressed, it can walk straight through things.
- **CODE-50:** when walking begins within about 3 seconds after grooming, the view starts behind the new walking direction instead of turning there.

**Before the merge,** CODE-51 must be fixed, unless the human accepts it knowingly (condition 4). It breaks what FR-004 AC-3 and FR-032 AC-5
promise. If the human wants any change at all, one round covers everything.

**One step comes first:** the speed has to be measured with the screen unlocked (condition 1).

The UI review was skipped (no web interface). I accept the stub under orchestrator decision 2ADEA479-8737-4A0D-9630-59C20E4B55DC.

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh --dir` printed `requirements_sha256=e437b3b0d516a7684fe8f442843902e35c01164bc30a4addb0dc3bc3989b9a5e`,
  `prototype_sha256=none`. Both equal SIGNOFF.json and human decision 16298447. REQUIREMENTS.md is `SIGNED_OFF`, version 6. `review-edits/` is empty.
- **UI review stub: valid.** `web:false` in `state.json` and SIGNOFF.json, version 6 in both. AE7CB8D8 is orchestrator, stage `prototype`, 13:44:47Z,
  before `signed_at` 13:54:50Z. 2ADEA479 is orchestrator, stage `review`, iteration 13. Findings reads `None (critical=0, high=0)`.
- **Order (local time).** Dev report 01:38:39; ui 01:45:00; code 01:58:16; security 01:58:57; architecture 01:59:17; ux 02:14:35.
- **Change list.** `git diff --name-only d23df95` outside `.factory/` gives the six files I was told of. I read their whole diff.
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 45 of 45 `OK`. No locked test changed since `820c906`.
- **Lint/typecheck.** `checked 70 scripts, 0 with errors`
- **Unit.** `==== Unit tests: 116 tests, 0 failed checks ====`; node `tests 7 · pass 7 · fail 0`
- **Acceptance (game, 3D, screens).** `==== Acceptance summary: 258 tests, 258 passed, 0 failed ====`
- **Acceptance (static)**, with the delivered exe, benchmark and pictures: `tests 56 · pass 56 · fail 0 · skipped 0`
- **Delivered exe.** `check-export.sh`: `==== Exported game: 1254 texts, 80 screens looked at, 0 faults ====`, `The exe starts and ends without an error.`
- **Voice check.** `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest, so the audit does not apply.
- **GitHub CI, run 52410849819 (pull request 8, head `9e4c867`):** `test` pass (5m54s), `scan` pass (2m28s), `plan` and `release` skipped. Its log has
  `258 tests, 258 passed`, `116 tests, 0 failed checks`, static `pass 53, skipped 3`, `1254 texts, 80 screens looked at, 0 faults` and
  `SCAN COMPLETE: findings=0`.
- **Review scan.** `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 at their pins, canaries detected; 695 rules,
  1643 files; config `4be08d7bc10a`.
- **Compare.** `only in …/review: none` · `only in …/gate: none`
- **Triage.** `TRIAGED: every finding ID appears in the report`
- **SCAN-133d25ca (blocking): false positive.** It points at the project's copy of the factory scan script, which has the same SHA-256 as the factory's
  own (`39952487f189…`) and is unchanged since I traced the call in iteration 12.
- **`ci-scan-*` findings:** 0.
- **Cloudflare guides.** `shasum -a 256 -c SHA256SUMS`: all 9 files `OK`.
- **Release rules.** `plan.mjs --root .` answers `hold`, "the user has not said yes to anything yet", with the game hash above.
- **Traceability.** Every FR, NFR and SEC ID in REQUIREMENTS.md appears in TRACEABILITY.md.
- **Outputs belong to this game.** Nothing in `src/`, `assets/`, `i18n/`, `project.godot` or `export_presets.cfg` is newer than the exe.
- **Benchmark file.** It passes the static test: 188 or more frames per second on "madal" (limit 30), start screen after 5.6 s (limit 15). It was made with
  the screen locked: condition 1.
- **Pictures.** I looked at three UX screenshots. `b_tree.png` and `g_building1.png` show the character from behind with the way ahead and the horizon;
  `i_conifer1.png` shows it stopped in front of a low conifer.
- **Pull requests.** 7 and 8 are open, both drafts and `CLEAN`. `gh release list` is empty. The branch contains all of `origin/main`.
- **Decisions log.** Every decision marked high or critical has a rationale. Mandate 899A638B covers this round and iteration 14.

**The two medium faults, run again by me with the code reviewer's probes:**
- **CODE-50:** the character stood facing north (90°). In the first frame after a step down, right or left, the view heads -90°, 0° and -180°.
- **CODE-51:** `routes to the stable through something: 69 of 233 standing places pressed against a thing`; from random open places 5 of 1500 have no
  way. `way()` finds none when the start lies in a blocked grid cell, and `route()` then goes straight to the point after next. The first 6.5 m of a trip
  are always shown, so the player can see it.

**Not checked:**
- I did not play the game, watch the video or listen to sound. The export check started the exe without a window.
- The guard keeps this role read-only and refused a scratch copy of iteration 12. That CODE-51 is older than this round rests on the diff: `way()` and
  `route()` did not change. Whether the wider distance to walls (35 to 50 cm) makes it more frequent is not measured.
- The guard also refused the GitHub API, so I did not see the branch protection (condition 9).
- I did not verify the hash chain of the decision log, and did not repeat the developer's camera measurements.
- `plan`, `release` and the follow-up issue have never run on GitHub.

## Process checklist
- [x] Requirements signed off · [x] Traceability complete · [x] Lock intact
- [x] Dev report: iteration 12 had no rework list; the report answers the points of decision 7127EDD3
- [x] 5 reviews for this iteration: four substantive, one valid UI stub. The security review has the full findings table, OWASP A01-A10, SMB-AI-1 to 8
  and the Cloudflare coverage.
- [x] Tests green · [x] No MUST failures (baseline)

## Open critical/high findings
None, confirmed or `needs_validation`, and none was open in iteration 12.

Severities I re-checked:
- **CODE-51: medium stands.** It breaks two signed-off criteria on a path small children use, so it is not low. It is not high: it needs a start
  right against something, the character still arrives, and nothing is lost. Because of the criteria I tie it to the merge.
- **CODE-50: medium stands, at the lower edge.** The path is common, because the way out of the stable leads away from the direction the character
  faces. But the picture changes from the grooming view to the walking view there in any case, and walking keeps the right direction. FR-004
  AC-8 speaks of the *standing* character and that case works; whether a step within those 3 seconds breaks it is a matter of reading.
- **UX-49 and ARCH-51 (`needs_validation`): low stands.** The tree is visible and nothing is closed off. If the human feels stopped by nothing, it
  touches FR-032 AC-5 and belongs in the next round.
- **ARCH-42 (`needs_validation`) against SMB-DEP-4 (MUST): medium stands, not a failure.** Renovate cannot act before `renovate.json` is on `main`.
- **SEC-F-2, SEC-F-9: medium stands**, as in iteration 12; the files concerned did not change.

## Remediation Checklist (REWORK)
Not applicable.

Coverage: no critical or high finding, no MUST failure, no failing test.

## When each open finding must be settled
| When | Findings |
|---|---|
| Before the human tries the exe | None to fix. The speed measurement (condition 1) comes first, and the human is told about CODE-50 and CODE-51. |
| Before the merge | **CODE-51**: fixed, or knowingly accepted by the human (condition 4). |
| In iteration 14 if there is one, else follow-up | **CODE-50**; UX-50; CODE-52, CODE-53, CODE-54; ARCH-49, ARCH-50; UX-49 with ARCH-51 if the human is bothered by it. |
| Follow-up | Everything else in the last section. ARCH-4 and ARCH-42 can only be settled at and after the merge (conditions 10, 12 and 13). |

**If there is an iteration 14, it is done when:**
- **CODE-51:** a unit test starts trips to all four places from places pressed against every building, fence and tree, and every stretch from the start on
  is `clear()`. The code reviewer's `probe_way.gd` prints 0.
- **CODE-50:** a unit test grooms, walks down, right and left, and the first walking picture still heads north and then turns within the limits of FR-004
  AC-4. The new test for getting off close by (CODE-47) still passes.

## Merge conditions
Condition 1 comes before the human's yes is asked for, 2 to 9 before the merge, 10 to 12 before or at the release, 13 after the merge. They replace
those of iteration 12. An iteration 14 makes a new game: then the hashes, the measurement and the yes must be new too.

| # | Condition | How it is checked | Who checks |
|---|---|---|---|
| 1 | The speed is measured again as RUNBOOK.md asks: screen unlocked, PC plugged in, nothing else running (NFR-008). The human only has to unlock the PC. | Run `bench.tscn` into `mustangimaa-valjund/bench.json`. Then `graphics.test.mjs` with `MUSTANGIMAA_BENCH` passes: at least 30 frames per second on "madal" on both courses and in the jump, start screen within 15 s. | orchestrator |
| 2 | The human accepts the 16 pictures, the video, the sounds and the speed (NFR-015), after trying this exe (mandate 899A638B). They are shown the new speed on all three quality levels. | A new decision with actor `human` that names game hash `a40f5fb1…0b24` and all four things. Earlier yeses and the sign-off 16298447 do not count. | needs the human |
| 3 | The human has tried this exe, and the manual checks are done. **New:** standing with the back to a tree and a wall and stepping aside; walking into and round a low conifer; getting off near the horse and far from it. **As before:** is the turning pleasant and nobody dizzy; chewing loud at the stable, faint in the paddock, silent at the arena, birds always; pause in the middle of a turn; hooves in three gaits on three grounds, neigh, snort, both pieces of music, voices that say what is written; naming the horses in capitals; a real gamepad; full screen; nothing left in `%APPDATA%` after closing; the folder copied to a USB stick or second PC; a read-only stick; Windows 11 and Windows 10. | Before the human starts, the orchestrator checks that `sha256sum` of the exe gives `9c171b15…1bedc02`. Then a decision with actor `human` lists each check with its result, or says which ones the human leaves out. | needs the human |
| 4 | CODE-51 is fixed, or the human accepts it. They are told in plain words: "If the character stands right against a wall or fence and you press a place button, it can walk through the wall." | Fixed: the test named above passes and a new gate says PASS. Accepted: a decision with actor `human` that names this fault. A general "looks good" does not count. | needs the human, unless it is fixed |
| 5 | Only pull request 8 is open. Close 7 without merging and keep its branch; 8 contains all of it. | `gh pr list --state open` shows only 8. | orchestrator |
| 6 | The game is still the one reviewed. | `git diff --name-only 9e4c867 <merge head>` lists only `.factory/` paths, and `plan.mjs --root .` prints the same game hash. | orchestrator |
| 7 | This iteration's `.factory/` files are committed, with the screenshots and probes the reviews cite. | `git status --porcelain -uall` lists only paths in `.factory/iterations/*/reviews/ux-screens/`; `git ls-files` shows `b_tree.png`, `g_building0.png`, `g_building1.png`, `g_building2_left.png`, `c_fence.png`, `i_conifer1.png`, `i_conifer2.png`, `probe_care.gd` and `probe_way.gd` of iteration 13. | orchestrator |
| 8 | Pull request 8 is ready and CI is green on that last commit. | `gh pr checks 8` shows `test` and `scan` as pass; `gh pr view 8 --json isDraft,headRefOid` shows `false` and that commit. | orchestrator |
| 9 | `main` still requires both checks at the time of the merge. | `gh api repos/jyrikirch/mustangimaa/branches/main/protection` lists `test` and `scan` as required, `strict` true. | orchestrator |
| 10 | Pull request 8 is merged with `release/approvals.json` still empty, and `plan` answers `hold` on GitHub (ARCH-4). | `gh run view <run on main> --log` shows "Release rules: **hold**"; the `release` job is skipped; `gh release list` is empty. | orchestrator |
| 11 | The yes comes in a separate pull request that changes nothing else, with `test` and `scan` green, and its record is true. | `git diff --name-only` against `main` lists only `release/approvals.json` and `.factory/` paths; `gh pr checks`. The decision ID is that of condition 2; the hashes equal `sha256sum *.png video.avi` in `mustangimaa-valjund/pildid/`; the speeds equal the `bench.json` of condition 1; `plan.mjs --root .` answers `release`, `approved`. | orchestrator |
| 12 | The first release is whole, and its exe has its texts. | `gh release view` lists the exe, `.sha256`, SBOM, `LITSENTSID.txt`, `JUHEND.md` and `release.json` with this game hash; the checksum matches; `gh attestation verify` passes on the downloaded exe; `check-export.sh` on it reports 0 faults. | orchestrator |
| 13 | Automatic updates work (ARCH-42). It does not hold back the merge or the release. | Within a day after the merge, `gh issue list --state all --author app/renovate` or `gh pr list --state all --author app/renovate` shows an entry. If both are empty, ask the owner to install the Renovate app for this repository. | orchestrator |

If the human wants any change, do not merge. Mandate 899A638B covers one more round of small fixes (iteration 14). Anything after that needs a new
answer from the human, and a change to the requirements needs a new sign-off.

## Escalation (ESCALATE)
Not applicable.

## Follow-ups accepted (medium/low)
**New in this iteration:**
- **Code:** CODE-50, CODE-51 (medium; see above); CODE-52 (roof overhang set by model name inside the function), CODE-53 (ride or walk told apart by
  comparing data), CODE-54 (looser limit in a camera test, without a reason) (low).
- **UX:** UX-49 (`needs_validation`: stops well before low conifers; same cause as ARCH-51), UX-50 (a new test skips two of its three named places) (low).
- **Architecture:** ARCH-49 (room for the camera spread over tuned numbers; CODE-52 is part of it), ARCH-50 (a height check that can never be true),
  ARCH-51 (low).

**Carried over:**
- **UX:** UX-21 (medium); UX-48 (`needs_validation`), UX-7, UX-9, UX-15, UX-22, UX-25, UX-44, UX-45, UX-46 and the rest of UX-35 (low).
- **Architecture:** ARCH-4 (conditions 10 and 12 settle most of it), ARCH-16, ARCH-42 (condition 13, and the missing setup step in RUNBOOK.md)
  (medium); ARCH-5 to 8, 11 to 13, 15, 17 to 19, 21 to 24, 27, 30, 36 to 38, 41, 43, 45 to 48 (low).
- **Security:** SEC-F-2, SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-12, SEC-F-13, SEC-F-15 (low); SEC-F-18 (low, `needs_validation`): compare the counts
  on the summary page of CI run 52410849819 with 695 rules and 1643 files.
- **Code:** CODE-1, CODE-8 (medium); CODE-3 to 7, CODE-9 to 12, CODE-35, CODE-41, CODE-42, CODE-45, CODE-46, CODE-49 and the rest of CODE-24 (low).

**Closed:** UX-47 with the 3.3 s case; CODE-47 (its fix caused CODE-50); CODE-48.

VERDICT: PASS
