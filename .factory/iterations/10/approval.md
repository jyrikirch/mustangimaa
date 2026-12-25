# Approval gate: iteration 10 (requirements version 5, small round)
**VERDICT: PASS** · Date: 2026-12-25 · Decision ID: 7A6DEAD5-1E84-480C-A162-A514FF506BDD

It covers commit `7e33bff5af75da91cbcaf416ec80733daedb3b8d` (branch `iteration-10`, draft pull request 5), scan tree `d43b7e846bcb`,
game hash `b7044439ad91da0ac73b59e963699f22849d3e37788d1e75c037904c2ce73d51`.

## Justification
This round fixes the faults that iteration 9 named, above all the message card that covered the picture (UX-39), and new unit tests check
them. Every suite passes in my own run, GitHub CI is green on this commit, both scans agree and are triaged, and no reviewer has a critical
or high finding. No must criterion or MUST baseline item fails.

**PASS does not release the game.** The merge and the release wait for the human's yes to the final pictures, video, sounds and speed, and
for the manual checks (conditions 1 and 2).

**My recommendation: ask the human now.** Nothing still open is worth another change to the game first.

The UI review was skipped (no web interface). I accept the stub under orchestrator decision CED057FE-49EC-4EA6-A766-83BC717D0C1D.

## Verification performed (paste the commands and their summary output)
- **Sign-off.** `signoff-hash.sh --dir` printed `requirements_sha256=704880cb9f48f7c4db00e18d28ce60a1f27bc24c6a180e266eab5e63bc9ac95a`,
  `prototype_sha256=none`. Both equal SIGNOFF.json and human decision FDFAD5F6. REQUIREMENTS.md is `SIGNED_OFF`, version 5.
  `review-edits/` is empty.
- **UI review stub: valid.** `web:false` in `state.json` and SIGNOFF.json, version 5 in both. EAF6F4CD is orchestrator, stage `prototype`,
  06:44:34Z, before `signed_at` 06:45:24Z. CED057FE is orchestrator, stage `review`, iteration 10. Findings reads `None (critical=0, high=0)`.
- **Order (local time).** Dev report 12:12:54; ui 12:15:40; ux 12:22:32; code 12:27:25; architecture 12:27:35; security 12:28:49.
- **Change list.** My own `git diff --name-only 89ab535` equals the list I was given. Outside `.factory/`, 16 files changed; I read the diffs
  of the game code, the picture command and the unit tests.
- **Lock.** `sha256sum -c tests/acceptance/.lock`: 42 of 42 `OK`; git tracks 42 files there. No file in `tests/acceptance/`,
  `.factory/requirements/`, `.github/`, `release/`, `tools/release/` or `tools/ci/` has changed since `2081009`.
- **Lint/typecheck.** `checked 65 scripts, 0 with errors`
- **Unit.** `==== Unit tests: 98 tests, 0 failed checks ====`; release rules and source hashes `tests 4 · pass 4 · fail 0`
- **Acceptance (game, 3D, screens).** `==== Acceptance summary: 239 tests, 239 passed, 0 failed ====`
- **Acceptance (static)**, with the developer's exe, benchmark and pictures: `tests 56 · pass 56 · fail 0 · skipped 0`
- **Voice check.** `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- npm audit: ran. `npm error code ENOLOCK … This command requires an existing lockfile.` The project has no npm manifest, so the audit
  does not apply.
- **GitHub CI, run 51768752749 on `7e33bff`:** `test` pass (4m4s), `scan` pass (1m43s), `plan` and `release` skipped on a pull request. Its log
  has `239 tests, 239 passed`, `98 tests, 0 failed checks`, static `pass 53, skipped 3` (they need outside files), `SCAN COMPLETE: findings=0`.
- **Review scan.** `VERIFIED: complete, pinned, canaries found, outputs intact, code unchanged since the scan`
- **Own scan.** `SCAN COMPLETE: findings=1 blocking=1`. semgrep 1.189.0, gitleaks 8.30.1 and trivy 0.77.0 at their pins, canaries
  detected; 695 rules, 1640 files; config `4be08d7bc10a`.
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
  exe. The exe's SHA-256 is `bfe36d26…eab3c8`, as in the dev report.
- **Benchmark file.** On "madal": pony course 223.3, jump 207.0, meadow course 191.7 frames per second (limit 30). Start screen after 3.95 s
  (limit 15). "keskmine" is at least 93 and "kõrge" at least 66 in every view. Other programs were running, as the dev report says.
- **Pictures.** I looked at pictures 2, 15 and 16 and at two of the UX reviewer's screenshots. The long message is a strip at the top
  (`colic_upper.png`), and the delete question shows the player's face and name (`delete_4_4.png`).
- **Decisions log.** Every decision marked high or critical has a rationale. Mandate 1BD00D6F allows small rounds up to iteration 11.
- **The tree.** Outside `.factory/`, `git status` lists nothing. The branch contains all of `origin/main`.
- **Old pull requests.** 1, 2, 3 and 4 are open. Number 2 is not a draft and is `MERGEABLE`, `CLEAN`. `gh release list` is empty.

**Not checked:**
- I did not play the game, watch the video, run the exe or listen to sound.
- The guard refused me the GitHub API, so I did not see the branch protection. The orchestrator reports that it read it today: strict, `test` and
  `scan` required (condition 7).
- The developer says 14 pictures and the video are the same files as in iteration 9. The old files were replaced and I found no old hashes to
  compare. The human should therefore see the whole set, not only pictures 2 and 16.
- `plan`, `release` and the follow-up issue have never run on GitHub.

## Process checklist
- [x] Requirements signed off · [x] Traceability complete · [x] Lock intact
- [x] Dev report: iteration 9 had no rework list; the report answers every item of the suggested round and names what is left
- [x] 5 reviews for this iteration: four substantive, one valid UI stub. The security review has the full findings table, OWASP A01-A10,
  SMB-AI-1 to 8 and the Cloudflare coverage.
- [x] Tests green · [x] No MUST failures

## Open critical/high findings
None, confirmed or `needs_validation`, and none was open in iteration 9.

Severities I re-checked:
- **ARCH-42 (`needs_validation`) against SMB-DEP-4 (MUST): medium stands, not a failure.** Renovate is configured correctly, with automerge
  behind both checks and a 3-day wait. It cannot act before `renovate.json` is on `main`. An update by hand is documented. Condition 12
  settles whether the app is installed.
- **ARCH-39: medium stands.** It needs a mistaken merge by the owner. Condition 3 removes it.
- **SEC-F-2, SEC-F-9: medium stands.** The first needs a compromised official Godot release, the second write access or an inattentive merge.

## Remediation Checklist (REWORK)
Not applicable.

Coverage: no critical or high finding, no MUST failure, no failing test.

## Merge conditions
Conditions 1 to 7 come before the merge, 8 to 10 before the release, 11 and 12 after it. They replace those of iteration 9.

| # | Condition | How it is checked | Who checks |
|---|---|---|---|
| 1 | The human accepts the final 16 pictures, the video, the sounds and the speed (NFR-015, mandate 1BD00D6F). They are shown the speed on all three quality levels (NFR-008). | A new decision with actor `human` that names game hash `b7044439…3d51` and all four things. Earlier yeses do not count. | needs the human |
| 2 | The human has tried this version, and the manual checks are done. **Sounds:** bird song, stable, hooves in three gaits on three grounds, one gait for more than 10 seconds, neigh, snort, both pieces of music for 3 minutes, voices. **Rest:** a real gamepad; the exe on a screen; nothing left in `%APPDATA%` after it closes; the folder copied to a USB stick or second PC; a read-only stick; Windows 11 and Windows 10. | A decision with actor `human` that lists each check with its result, or says which ones the human leaves out. | needs the human |
| 3 | Old pull requests 1, 2, 3 and 4 are closed without merging (ARCH-39). | `gh pr list --state open` shows only 5; `gh pr view <n> --json state` shows `CLOSED` for 1 to 4. | orchestrator |
| 4 | The game is still the one reviewed. | `git diff --name-only 7e33bff <merge head>` lists only `.factory/` paths, and `plan.mjs --root .` prints the same game hash. | orchestrator |
| 5 | This iteration's `.factory/` files are committed, with the UX screenshots that `ux.md` cites. | `git status --porcelain -uall` lists only paths in `.factory/iterations/*/reviews/ux-screens/`; `git ls-files` shows `colic_upper`, `delete_own_1`, `delete_4_4`, `stall` and `food_upper` (`.png`). | orchestrator |
| 6 | Pull request 5 is ready and CI is green on that last commit. | `gh pr checks 5` shows `test` and `scan` as pass; `gh pr view 5 --json isDraft,headRefOid` shows `false` and that commit. | orchestrator |
| 7 | `main` still requires both checks at the time of the merge. | `gh api repos/jyrikirch/mustangimaa/branches/main/protection` lists `test` and `scan` as required, `strict` true. | orchestrator |
| 8 | Pull request 5 is merged with `release/approvals.json` still empty, and `plan` answers `hold` on GitHub (ARCH-4). | `gh run view <run on main> --log` shows "Release rules: **hold**"; the `release` job is skipped; `gh release list` is empty. | orchestrator |
| 9 | The yes comes in a separate pull request that changes nothing else, with `test` and `scan` green. | `git diff --name-only` against `main` lists only `release/approvals.json` and `.factory/` paths; `gh pr checks`. | orchestrator |
| 10 | The record is true: the decision ID is that of condition 1, and the hashes and speeds are those of the files the human saw. | Compare it with `decisions.jsonl`, with `sha256sum *.png video.avi` in `mustangimaa-valjund/pildid/`, and with `bench.json`; `plan.mjs --root .` answers `release`, `approved`. | orchestrator |
| 11 | The first release is whole. | `gh release view` lists the exe, `.sha256`, SBOM, `LITSENTSID.txt`, `JUHEND.md` and `release.json`; the checksum matches; `gh attestation verify` passes on the downloaded exe. | orchestrator |
| 12 | Automatic updates work (ARCH-42). It does not hold back the merge or the release. | Within a day after the merge, `gh issue list --state all --author app/renovate` or `gh pr list --state all --author app/renovate` shows an entry. If both are empty, ask the owner to install the Renovate app for this repository. | orchestrator |

If the human says no in condition 1 or finds a fault in condition 2, do not merge. 1BD00D6F allows one more small round, iteration 11.
Any change to the game needs new pictures, a new measurement and a new yes.

## Escalation (ESCALATE)
Not applicable.

## Follow-ups accepted (medium/low)
**New in this iteration:**
- Architecture: ARCH-42 (medium, `needs_validation`; condition 12, and the missing setup step in RUNBOOK.md); ARCH-43 (low).
- Code: CODE-42 (low): the video part of the picture command can still end with exit code 0 after a fault. The human watches the video anyway.
- UX: UX-44 (low): Esc and B do not leave the parent gate.

ARCH-39 (medium) is settled by condition 3.

**Carried over:**
- **UX:** UX-21 (medium); UX-7, UX-9, UX-15, UX-22, UX-25 and the rest of UX-35 (low).
- **Architecture:** ARCH-4 (conditions 8 and 11 settle most of it) and ARCH-16 (medium); ARCH-5 to 8, 11 to 13, 15, 17 to 19, 21 to 24, 27, 30,
  36 to 38 and 41 (low).
- **Security:** SEC-F-2, SEC-F-9 (medium); SEC-F-6, SEC-F-8, SEC-F-12, SEC-F-13 (now only 3D models and textures), SEC-F-15 (low);
  SEC-F-18 (low, `needs_validation`): compare the counts on the summary page of CI run 51768752749 with 695 rules and 1640 files.
- **Code:** CODE-1, CODE-8 (medium); CODE-3 to 7, CODE-9 to 12, CODE-35, CODE-41 and the rest of CODE-24 (low).

**Closed:** UX-39 to UX-43, CODE-37 to CODE-40, ARCH-40, SEC-F-11, SEC-F-19.

VERDICT: PASS
