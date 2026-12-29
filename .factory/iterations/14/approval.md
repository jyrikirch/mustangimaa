# Approval gate: iteration 14 (requirements version 6)
**VERDICT: PASS** · Date: 2026-12-29 · Decision ID: 9D007BA3-82EE-40DC-8E64-1305D2DABE64

It covers commit `ea47674dd90c04d0eab1faf9b593bf8156cfc9ee` (branch `iteration-14`, draft pull request 9), scan tree `40b18a1c0cec`,
game hash `bf2adabfc2fe1c39e50a5d00e6507885649f6d0e3dfa9e05cf2ccbc6a20eac2b`,
delivered exe SHA-256 `293259c9f706d71a8144318963791aa852afc37fc6136b5dbbe5bbfa7b12390c`.

## Justification
Both faults the human asked to have fixed are gone. I repeated the two probes that showed them to me in iteration 13: 0 of 233 routes to the stable now
go through something (before: 69), and the first picture after grooming looks north whichever way the character walks. Every suite passes in my own run,
GitHub CI is green on this commit, and both scans agree and are triaged. There is no critical or high finding, and no MUST baseline item fails.

**PASS does not release the game.** The human's answer 34783584 was about the iteration 13 exe and says itself that it is not the yes to the release.
The merge and the release wait for the human's trial of this exe and their yes (conditions 1 and 2).

**Must any finding be fixed first?** Before the human tries the exe: none. Before the merge: none. All open findings can be follow-ups.

This was the last fix round of mandate 899A638B. If the human wants another change, they must allow a new round first.

The UI review was skipped (no web interface). I accept the stub under orchestrator decision 2875F1CC-AA89-4CF4-9290-83A5D337CF86.

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh --dir` printed `requirements_sha256=e437b3b0d516a7684fe8f442843902e35c01164bc30a4addb0dc3bc3989b9a5e`,
  `prototype_sha256=none`. Both equal SIGNOFF.json and human decision 16298447. REQUIREMENTS.md is `SIGNED_OFF`, version 6. `review-edits/` is empty.
- **UI review stub: valid.** `web:false` in `state.json` and SIGNOFF.json, version 6 in both. AE7CB8D8 is orchestrator, stage `prototype`, 13:44:47Z,
  before `signed_at` 13:54:50Z. 2875F1CC is orchestrator, stage `review`, iteration 14. Findings reads `None (critical=0, high=0)`.
- **Order (local time).** Dev report 09:46:01; ui 09:50:32; ux 10:02:38; security 10:09:55; architecture 10:11:19; code 10:21:29.
- **Change list.** `git diff --name-only 584e786` outside `.factory/` gives the six files I was told of. I read their whole diff. Nothing outside
  `.factory/` differs from `ea47674`.
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 45 of 45 `OK`. No locked test changed since `820c906`.
- **Lint/typecheck.** `checked 70 scripts, 0 with errors`
- **Unit.** `==== Unit tests: 118 tests, 0 failed checks ====`; node `tests 7 · pass 7 · fail 0`
- **Acceptance (game, 3D, screens).** `==== Acceptance summary: 258 tests, 258 passed, 0 failed ====`
- **Acceptance (static)**, with the delivered exe, benchmark and pictures: `tests 56 · pass 56 · fail 0 · skipped 0`
- **Delivered exe.** `check-export.sh`: `==== Exported game: 1254 texts, 80 screens looked at, 0 faults ====`, `The exe starts and ends without an error.`
- **Voice check.** `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest, so the audit does not apply.
- **GitHub CI, run 52476280131 (pull request 9, head `ea47674`):** `test` pass (4m14s), `scan` pass (1m35s), `plan` and `release` skipped. Its log has
  `258 tests, 258 passed`, `118 tests, 0 failed checks`, static `pass 53, skipped 3`, `1254 texts, 80 screens looked at, 0 faults` and
  `SCAN COMPLETE: findings=0 blocking=0`.
- **Review scan.** `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 at their pins, canaries detected; 695 rules,
  1643 files; config `4be08d7bc10a`.
- **Compare.** `only in …/review: none` · `only in …/gate: none`
- **Triage.** `TRIAGED: every finding ID appears in the report`
- **SCAN-133d25ca (blocking): false positive.** It points at the project's copy of the factory scan script. I compared the SHA-256 of both files: equal
  (`39952487f189…`). The call was traced in iteration 12 and the file has not changed since.
- **`ci-scan-*` findings:** 0.
- **Cloudflare guides.** `shasum -a 256 -c SHA256SUMS`: all 9 files `OK`.
- **Release rules.** `plan.mjs --root .` answers `hold`, "the user has not said yes to anything yet", with the game hash above.
- **Traceability.** Every FR, NFR and SEC ID in REQUIREMENTS.md appears in TRACEABILITY.md.
- **Outputs belong to this game.** Nothing in `src/`, `assets/`, `i18n/`, `project.godot` or `export_presets.cfg` is newer than the exe.
- **Speed.** `bench.json` passes the static test: 158 or more frames per second in every view on "madal" (limit 30), start screen after 6.6 s
  (limit 15). The lowest average on "kõrge" is 64. The developer (no lock screen before or after) and the orchestrator (FE078FE3) both say that the
  screen was unlocked. That settles condition 1 of iteration 13.
- **The two faults, with the probes of iteration 13:**
  - CODE-51: `routes to the stable through something: 0 of 233 standing places pressed against a thing`
  - CODE-50: walking down, right and left: `stood facing 90, view in the first frame after care heads 90`
- **Pictures.** I looked at four UX screenshots. `care_right_00.png` shows the character from behind in front of the stable; `held_up_stable_back_01.png`
  the back of the head, large, with the way ahead; `held_barn_24.png` the character running past the silo; `held_left_paddock_west.png` the character
  at the paddock fence, with no paddock picture in the panel (UX-22).
- **Pull requests.** 9 is the only open one, a draft and `CLEAN`; 7 and 8 are closed and not merged, and their branches remain. `gh release list` is
  empty. The branch contains all of `origin/main`.
- **Decisions log.** Every decision marked high or critical has a rationale; the latest is from 2026-12-25.

**Not checked:**
- I did not play the game, watch the video or listen to sound. The export check started the exe without a window.
- That the new unit tests fail on the old game, and that 15 pictures and the video equal those of iteration 13 bit for bit, are the developer's statements.
- The branch protection is the orchestrator's reading from iteration 13. Condition 7 asks for it again.
- I did not verify the whole hash chain of the decision log and did not repeat the speed measurement.
- `plan`, `release` and the follow-up issue have never run on GitHub.

## Process checklist
- [x] Requirements signed off · [x] Traceability complete · [x] Lock intact
- [x] Dev report: iteration 13 had no rework list; the report answers CODE-50, CODE-51 and the five small findings
- [x] 5 reviews for this iteration: four substantive, one valid UI stub. The security review has the full findings table, OWASP A01-A10, SMB-AI-1 to 8
  and the Cloudflare coverage.
- [x] Tests green · [x] No MUST failures (baseline)

## Open critical/high findings
None, confirmed or `needs_validation`, and none was open in iteration 13.

Severities I re-checked:
- **ARCH-52 with CODE-55: low stands.** It is one cause found by two reviewers: when no way is found, the trip goes straight on without a message. About
  15 000 routes from edges, 4000 random ones and the new unit test found no place that reaches it.
- **SEC-F-21 against SMB-APP-4 (MUST): low stands, not a failure.** The threat model exists and still fits the code; only the note on the reviewed
  version is behind.
- **ARCH-42 (`needs_validation`) against SMB-DEP-4 (MUST): medium stands, not a failure.** Renovate cannot act before `renovate.json` is on `main`.
- **UX-22: low stands.** The new detail is real: outside the paddock its own picture is not offered until another place has been entered. The child can
  still walk there or choose another place first. Tell the human about it (condition 2).
- **SEC-F-2, SEC-F-9: medium stands.** The files concerned did not change.

## Remediation Checklist (REWORK)
Not applicable.

Coverage: no critical or high finding, no MUST failure, no failing test.

## When each open finding must be settled
| When | Findings |
|---|---|
| Before the human tries the exe | None. |
| Before the merge | None. |
| At or after the merge | ARCH-4 (conditions 8 and 10), ARCH-42 (condition 11). They can only be settled there. |
| Asked during the trial, else follow-up | UX-49 with ARCH-51 (low conifers), UX-22 (missing paddock picture), UX-48 (camera movement cannot be switched off). |
| Follow-up | Everything else in the last section. |

## Merge conditions
Conditions 1 to 7 come before the merge, 8 to 10 before or at the release, 11 after the merge. They replace those of iteration 13.

| # | Condition | How it is checked | Who checks |
|---|---|---|---|
| 1 | The human accepts the 16 pictures, the video, the sounds and the speed (NFR-015), after trying this exe (mandate 899A638B). They are shown the new speed on all three quality levels; it is 6 to 18 % lower than the numbers of iteration 13. | A new decision with actor `human` that names game hash `bf2adabf…0eac2b` and all four things. 34783584 and the sign-off 16298447 do not count. | needs the human |
| 2 | The human has tried this exe, and the manual checks are done or knowingly left out. **New:** press a place button right against a wall, a fence and a tree; brush the horse and walk off at once in different directions. **Ask:** does stopping before a low conifer feel like being stuck; does it disturb that outside the paddock its own picture is missing. **As before:** is the turning pleasant and nobody dizzy; getting off near the horse and far from it; chewing loud at the stable, faint in the paddock, silent at the arena; pause in the middle of a turn; hooves, neigh, snort, music, and voices that say what is written; naming the horses in capitals; a real gamepad; full screen; nothing left in `%APPDATA%`; the folder copied to a USB stick or second PC; a read-only stick; Windows 11 and Windows 10. | Before the human starts, the orchestrator checks that `sha256sum` of the exe gives `293259c9…7b12390c`. Then a decision with actor `human` lists the checks with their results, or says which ones the human leaves out. | needs the human |
| 3 | Pull request 9 is the only open one. | `gh pr list --state open` shows only 9. True now. | orchestrator |
| 4 | The game is still the one reviewed. | `git diff --name-only ea47674 <merge head>` lists only `.factory/` paths, and `plan.mjs --root .` prints game hash `bf2adabf…0eac2b`. | orchestrator |
| 5 | This iteration's `.factory/` files are committed, with the screenshots and probes the reviews cite. | `git status --porcelain -uall` lists only paths in `.factory/iterations/*/reviews/ux-screens/`. `git ls-files .factory/iterations/14` shows the four reviews, `approval.md`, `scans/gate/`, `probe_way_dense.gd`, `walk.gd`, `one.gd`, `care.gd`, `held_left_paddock_west.png`, `held_up_stable_back_01.png`, `held_barn_24.png` and `care_right_00.png`. | orchestrator |
| 6 | Pull request 9 is ready and CI is green on that last commit. | `gh pr checks 9` shows `test` and `scan` as pass; `gh pr view 9 --json isDraft,headRefOid` shows `false` and that commit. | orchestrator |
| 7 | `main` still requires both checks at the time of the merge. | `gh api repos/jyrikirch/mustangimaa/branches/main/protection` lists `test` and `scan` as required, `strict` true. | orchestrator |
| 8 | Pull request 9 is merged with `release/approvals.json` still empty, and `plan` answers `hold` on GitHub (ARCH-4). | `gh run view <run on main> --log` shows "Release rules: **hold**"; the `release` job is skipped; `gh release list` is empty. | orchestrator |
| 9 | The yes comes in a separate pull request that changes nothing else, with `test` and `scan` green, and its record is true. | `git diff --name-only` against `main` lists only `release/approvals.json` and `.factory/` paths; `gh pr checks`. The decision ID is that of condition 1; the hashes equal `sha256sum *.png video.avi` in `mustangimaa-valjund/pildid/`; the speeds equal `mustangimaa-valjund/bench.json`; `plan.mjs --root .` answers `release`, `approved`. | orchestrator |
| 10 | The first release is whole, and its exe has its texts. | `gh release view` lists the exe, `.sha256`, SBOM, `LITSENTSID.txt`, `JUHEND.md` and `release.json` with this game hash; the checksum matches; `gh attestation verify` passes on the downloaded exe; `check-export.sh` on it reports 0 faults. | orchestrator |
| 11 | Automatic updates work (ARCH-42). It does not hold back the merge or the release. | Within a day after the merge, `gh issue list --state all --author app/renovate` or `gh pr list --state all --author app/renovate` shows an entry. If both are empty, ask the owner to install the Renovate app for this repository. | orchestrator |

If the human wants any change, do not merge. The mandate has no fix round left: ask the human to allow one. A change to the requirements needs a new
sign-off. A changed game needs new hashes, a new speed measurement and a new yes.

## Escalation (ESCALATE)
Not applicable.

## Follow-ups accepted (medium/low)
**New in this iteration (all low):**
- **ARCH-52 with CODE-55:** the trip goes straight on, without a message, when no way is found. At the next change to the game: log it, keep the skipped
  point, and let the unit test fail on an empty way.
- **CODE-56:** the conditions for the walking view stand twice in `world.gd`.
- **SEC-F-21:** add to ADR-004 that it was reviewed for version 6.

**Carried over:**
- **UX:** UX-21 (medium); UX-48 and UX-49 (`needs_validation`), UX-7, UX-9, UX-15, UX-22, UX-25, UX-44, UX-45, UX-46 and the rest of UX-35 (low).
- **Architecture:** ARCH-4, ARCH-16, ARCH-42 (medium; ARCH-42 also needs the missing setup step in RUNBOOK.md); ARCH-5 to 8, 11 to 13, 15, 17 to 19,
  21 to 24, 27, 30, 36 to 38, 41, 43, 45 to 48, ARCH-49 (partly done), ARCH-51 (low).
- **Security:** SEC-F-2, SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-12, SEC-F-13, SEC-F-15 (low); SEC-F-18 (low, `needs_validation`): compare the counts
  on the summary page of CI run 52476280131 with 695 rules and 1643 files.
- **Code:** CODE-1, CODE-8 (medium); CODE-3 to 7, CODE-9 to 12, CODE-35, CODE-41, CODE-42, CODE-45, CODE-46, CODE-49 and the rest of CODE-24 (low).

**Closed:** CODE-50, CODE-51, CODE-52, CODE-53, CODE-54, UX-50, ARCH-50.

VERDICT: PASS
