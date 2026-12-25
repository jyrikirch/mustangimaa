# Approval gate: iteration 9 (requirements version 5)
**VERDICT: PASS** · Date: 2026-12-25 · Decision ID: 18C0241D-FD8E-4457-9B18-D0984AFF379F

It covers commit `2081009f712bfdb1e21ce69bdb29e36885b3e17d` (branch `iteration-9`, draft pull request 4), scan tree `46d59d721afa`,
game hash `f3b6ec30f48d753932dbfaa434c546abfeeec1cf04e59032abf27220c3fcbf28`.

## Justification
The new interface look and the real recordings are in, and new locked tests check them. Every suite passes in my own run, GitHub CI is green on
this commit, both scans agree and are triaged, and no reviewer has a critical or high finding. No must criterion or MUST baseline item fails.
The medium and low findings are listed as follow-ups.

**PASS does not release the game.** The merge and the release wait for the human's yes to the final pictures, video, sounds and speed, and for
the manual checks (conditions 1 and 2).

**My recommendation: do one small round before asking the human.** The first time a child gives a fourth treat, the message card covers
almost the whole picture in white for about 4 seconds (UX-39, medium). It blocks nothing, so it does not stop the gate. But a fix after the
human's yes changes the game, and then the pictures, the measurement and the yes must all be repeated. Decision 1BD00D6F allows such rounds
up to iteration 11. "Suggested small round" below lists what to take in. If the orchestrator asks the human now instead, condition 1 requires
telling them about this fault.

The UI review was skipped (no web interface). I accept the stub under orchestrator decision DD47E3C0-7CFD-453F-AB8F-3A545988546E.

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh --dir` printed `requirements_sha256=704880cb9f48f7c4db00e18d28ce60a1f27bc24c6a180e266eab5e63bc9ac95a`,
  `prototype_sha256=none`. Both equal SIGNOFF.json and human decision FDFAD5F6. REQUIREMENTS.md is `SIGNED_OFF`, version 5.
  `review-edits/` is empty. This settles the point the security review left open.
- **UI review stub: valid.** `web:false` in `state.json` and SIGNOFF.json, version 5 in both. EAF6F4CD is orchestrator, stage `prototype`,
  06:44:34Z, before `signed_at` 06:45:24Z. DD47E3C0 is orchestrator, stage `review`, iteration 9. Findings reads `None (critical=0, high=0)`.
- **Order (local time).** Dev report 10:57:25; ui 11:01:31; ux 11:09:11; architecture 11:14:06; code 11:15:49; security 11:15:58.
- **Change list.** My own `git diff --name-only 02ce2a5` equals the list I was given (172 paths).
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 42 of 42 `OK`, and 42 files are present. I read the diffs of the four changed existing
  test files: the picture count goes from 13 to 16, and a chosen button is measured with its own text colour. The limit is still 4.5:1.
  Human decision F551A051 approved this.
- **Lint/typecheck.** `checked 64 scripts, 0 with errors`
- **Unit.** `==== Unit tests: 89 tests, 0 failed checks ====`; release rules `tests 2 · pass 2 · fail 0`
- **Acceptance (game, 3D, screens), one run.** `==== Acceptance summary: 239 tests, 239 passed, 0 failed ====`
- **Acceptance (static)**, with the developer's exe, benchmark and pictures: `tests 56 · pass 56 · fail 0 · skipped 0`
- **Voice check.** `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest, so the audit
  does not apply.
- **GitHub CI, run 51759260366 on `2081009`:** `test` pass (4m11s), `scan` pass (1m27s), `plan` and `release` skipped on a pull request. Its log
  has `239 tests, 239 passed`, `89 tests, 0 failed checks`, static `pass 53, skipped 3` (they need outside files), `SCAN COMPLETE: findings=0`.
- **Review scan.** `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 at their pins, canaries
  detected; 695 rules, 1640 files; config `4be08d7bc10a`.
- **Compare.** `only in …/review: none` · `only in …/gate: none`
- **Triage.** `TRIAGED: every finding ID appears in the report`
- **SCAN-133d25ca (blocking), checked by me: false positive.** `run()` in `.github/security-scan/scan.mjs` calls `spawnSync` with an argument
  array and no shell. That file and `scanners.json` have the same SHA-256 as the factory's copies.
- **`ci-scan-*` findings:** 0.
- **Cloudflare guides.** I computed the hashes with `sha256sum` and compared them with `SHA256SUMS`: all 9 listed files match.
- **Release rules.** `plan.mjs --root .` answers `hold`, "the user has not said yes to anything yet". `approvals.json` has no records.
- **Traceability.** Every FR, NFR and SEC ID in REQUIREMENTS.md appears in TRACEABILITY.md. The new criteria name tests that exist and pass.
- **Outputs belong to this game.** By file time, `assets/ASSETS.csv` is the only tracked file outside `.factory/` that changed after the
  pictures, video and benchmark, and none changed after the exe. This fits the developer's statement that only wording changed.
- **Benchmark file.** On "madal": pony course 220.8, jump 206.5, meadow course 191.1 frames per second (limit 30). Start screen after 3.65 s
  (limit 15). "keskmine" is at least 92 in every view. Nobody recorded which other programs were running.
- **Pictures.** I looked at pictures 2, 7, 10, 14, 15 and 16. They show the approved light style, the lying horse and whole reins.
- **Decisions log.** Every decision marked high or critical has a rationale.
- **The tree.** Outside `.factory/`, `git status` lists nothing. The branch contains all of `origin/main`.
- **Old pull requests.** 1, 2 and 3 are open. Pull request 2 is not a draft and is `MERGEABLE`, `CLEAN`. Its `release` job needs only
  `test` and `scan`, so merging it would publish the old version without the release rules. ARCH-39 is right.

**Not checked:** I did not play the game, watch the video, run the exe or listen to sound. The guard refused a small measuring script of mine, so
UX-39 rests on the UX reviewer's screenshot, which I looked at, and on the code. It also refused the GitHub API, so branch protection is
unchecked (condition 7). `plan`, `release` and the follow-up issue have never run on GitHub.

## Process checklist
- [x] Requirements signed off · [x] Traceability complete · [x] Lock intact
- [x] Dev report: iteration 8 had no rework list; the report answers its first follow-ups (UX-37, SEC-F-17) and names what is left
- [x] 5 reviews for this iteration: four substantive, one valid UI stub. The security review has the full findings table, OWASP A01-A10,
  SMB-AI-1 to 8 and the Cloudflare coverage.
- [x] Tests green · [x] No MUST failures

## Open critical/high findings
None, confirmed or `needs_validation`, and none was open in iteration 8.

Severities I re-checked:
- **UX-39: medium stands.** It will happen to almost every child once per game session, and it hides the horse lying down, which is the
  point of that moment. But the message is readable, clicks pass through, it clears after 4 seconds and nothing is lost. FR-008 AC-3 is
  met: the horse lies down and the game says why. FR-035 AC-2 is about the menu panel and is a "should".
- **CODE-38 against SMB-MNT-2 (MUST): not a failure.** The logic that repeats the right gait is correct as I read it, and FR-020 AC-1 has a
  passing test for the file and pitch. What is missing is a unit test of the repeat after about 10 seconds. Medium stands.
- **UX-40 against SMB-UX-2 (MUST): not a failure.** The question is understandable and the safe button has the focus. It should name the player.
- **ARCH-39: medium stands.** It needs a mistaken merge by the owner. Condition 3 removes it.
- **SEC-F-2, SEC-F-9: medium stands**, for the reasons given in iteration 8.

## Remediation Checklist (REWORK)
Not applicable.

Coverage: no critical or high finding, no MUST failure, no failing test.

## Suggested small round (iteration 10, not required by this verdict)
| Finding | What to do |
|---|---|
| UX-39 | Give the message its width before its height is computed. Test that the colic message, shown first on the farm, is under 200 pixels high. |
| UX-40 | Show the player's name on the delete question. |
| CODE-37, CODE-38 | Put the "where to jump" calculation into a function that also handles a wrapped file, and unit-test it. |
| CODE-39 | Make the picture command fail loudly when a set-up fails. |

New tests go into `tests/unit/`: decision 1BD00D6F does not cover further changes to locked tests. This round needs new pictures, video and
measurement, all reviews and a new gate verdict. The conditions below would then carry the new commit and game hash.

## Merge conditions
Conditions 1 to 7 come before the merge, 8 to 10 before the release, 11 right after it.

| # | Condition | How it is checked | Who checks |
|---|---|---|---|
| 1 | The human accepts the final 16 pictures, the video, the sounds and the speed (NFR-015, mandate 1BD00D6F). Before answering, they are told about UX-39 in plain words, because no picture shows it. | A new decision with actor `human` that names game hash `f3b6ec30…bf28` and all four things. Earlier yeses do not count. | needs the human |
| 2 | The human has tried the game, and the manual checks are done: voices; a real gamepad; the exe on a screen; the folder copied to a USB stick or second PC; Windows 11 and Windows 10. For the sounds: bird song, stable, hooves in three gaits on three grounds, neigh, snort, and both pieces of music for 3 minutes. | A decision with actor `human` that lists each check with its result, or says which ones the human leaves out. | needs the human |
| 3 | Old pull requests 1, 2 and 3 are closed without merging (ARCH-39). | `gh pr list --state open` shows only 4; `gh pr view <n> --json state` shows `CLOSED` for 1, 2 and 3. | orchestrator |
| 4 | The game is still the one reviewed. | `git diff --name-only 2081009 <merge head>` lists only `.factory/` paths, and `plan.mjs --root .` prints the same game hash. | orchestrator |
| 5 | This iteration's `.factory/` files are committed. | `git status --porcelain -uall` is empty. | orchestrator |
| 6 | Pull request 4 is ready and CI is green on that last commit. | `gh pr checks 4` shows `test` and `scan` as pass; `gh pr view 4 --json isDraft,headRefOid` shows `false` and that commit. | orchestrator |
| 7 | `main` requires both checks. | `gh api repos/jyrikirch/mustangimaa/branches/main/protection` lists `test` and `scan` as required. | orchestrator |
| 8 | Pull request 4 is merged with `release/approvals.json` still empty, and `plan` answers `hold` on GitHub (ARCH-4). | `gh run view <run on main> --log` shows "Release rules: **hold**"; the `release` job is skipped; `gh release list` is empty. | orchestrator |
| 9 | The yes comes in a separate pull request that changes nothing else, with `test` and `scan` green. | `git diff --name-only` against `main` lists only `release/approvals.json` and `.factory/` paths; `gh pr checks`. | orchestrator |
| 10 | The record is true: the decision ID is that of condition 1, and the hashes and speeds are those of the files the human saw. | Compare it with `decisions.jsonl`, with `sha256sum *.png video.avi` in `mustangimaa-valjund/pildid/`, and with `bench.json`; `plan.mjs --root .` answers `release`, `approved`. | orchestrator |
| 11 | The first release is whole. | `gh release view` lists the exe, `.sha256`, SBOM, `LITSENTSID.txt`, `JUHEND.md` and `release.json`; the checksum matches; `gh attestation verify` passes on the downloaded exe. | orchestrator |

If the human says no in condition 1 or finds a fault in condition 2, do not merge. Start the next round, which 1BD00D6F allows up to
iteration 11 for small fixes. Any change to the game needs new pictures, a new measurement and a new yes.

## Escalation (ESCALATE)
Not applicable.

## Follow-ups accepted (medium/low)
**First in line:** the five findings of the suggested round: UX-39, UX-40, CODE-38 (medium); CODE-37, CODE-39 (low).

**New in this iteration, low:**
- UX: UX-41, UX-42, UX-43.
- Code: CODE-40, CODE-41. CODE-40 and ARCH-40 are the same gap: the names and hashes of the source recordings.
- Architecture: ARCH-40, ARCH-41.
- Security: SEC-F-19.

ARCH-39 (medium) is settled by condition 3.

**Carried over:**
- **UX:** UX-21 (medium); UX-7, UX-9, UX-15, UX-22, UX-25 and the rest of UX-35 (low).
- **Architecture:** ARCH-4 (conditions 8 and 11 settle most of it) and ARCH-16 (medium); ARCH-5 to 8, 11 to 13, 15, 17 to 19, 21 to 24, 27, 30
  and 36 to 38 (low).
- **Security:** SEC-F-2, SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-11 (`needs_validation`), SEC-F-12, SEC-F-13, SEC-F-15 (low);
  SEC-F-18 (low, `needs_validation`): compare the counts on the summary page of CI run 51759260366 with 695 rules and 1640 files.
- **Code:** CODE-1, CODE-8 (medium); CODE-3 to 7, CODE-9 to 12, CODE-35 and the rest of CODE-24 (low).

**Closed:** UX-13, UX-14, UX-36, UX-37, UX-38, CODE-32, CODE-33, CODE-34, SEC-F-17. CODE-36 is closed in part; the rest is CODE-41.

VERDICT: PASS
