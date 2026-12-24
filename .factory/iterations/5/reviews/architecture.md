# Architecture review: iteration 5 (second CI fix, working tree on top of ec3ca18)
Reviewer: architecture-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

This replaces my report on the tree of commit `ec3ca18`.

## Method (what you did, including commands run and tools that were unavailable)
- **Read:** REQUIREMENTS.md (section headings and all NFRs), the three ADRs, `approval.md` of this iteration, the dev report, the
  scan summary, `ci.yml`, `renovate.json`, `install-godot.sh`, `sbom.mjs`, `RUNBOOK.md`, `project.godot`,
  `export_presets.cfg`, the baseline, and my own reviews of iterations 1 to 5.
- **Independence:** I opened no other iteration-5 review. `approval.md` and `decisions.jsonl` do show the other reviewers'
  verdicts and finding titles. ARCH-26 started from the orchestrator's record 3BC2E1B1; I checked it myself.
- **Change list:** `git diff --name-only ec3ca18` shows only `.github/workflows/ci.yml` and `RUNBOOK.md` outside
  `.factory/`. I read both diffs in full.
- **Ran:**
  - Static acceptance with the new CI command: `tests 27, pass 26, fail 0, skipped 1` (Node 26.13.0).
  - The same command with a pattern that matches nothing: `no match`, rc=1.
  - Unit tests: `46 tests, 0 failed checks`. Lock check: 0 lines not OK.
  - `npm ls --omit=dev --all`: `(empty)`. `git merge-base --is-ancestor origin/main HEAD`: rc 0.
  - `gh run view` for both CI runs, and the log of the second.
- **Not done:** I did not rerun the game acceptance suite or the export; no game code changed, and CI passed 114 of 114 on
  `ec3ca18`. The static command has not run on Node 24, which is not installed here. Branch protection is taken from
  decision 7E203B08.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-26 | medium | NFR-008, SMB-MNT-2 | New to the reviews, not caused by this iteration; my earlier reviews missed it. NFR-008 says performance is measured with an automatic benchmark scene that writes frame times to a file. A search of `src`, `tests`, `tools`, `project.godot` and `RUNBOOK.md` for benchmark, frame-time and FPS code finds nothing. `TRACEABILITY.md:139` lists NFR-008 as MANUAL and refers to "the benchmark scene" as if it existed. No ADR or human decision drops it. | Part of a signed-off requirement is not built. The 30 fps target can be checked by eye or with an external tool, but the result is not repeatable, and a Godot patch that automerges can slow the game unnoticed. | Either add a small ride benchmark (fixed route, quality "low", 1080p, frame times to a file beside the exe) and a RUNBOOK step, or have the human decide that version 1 uses a manual measurement and amend NFR-008. The gate should not pass over it silently. |
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over, narrower. Run 51540135065 on `ec3ca18`: `scan` passed in 54 s; in `test`, the Godot install, import, lint, unit and 114 game tests passed; the static step failed on Node 24. The fix (`ci.yml:43-48,119-124`) is uncommitted. Not yet run on GitHub: that step, the voice check and the whole `release` job. | The patch path is unproven from the static step onwards. A failure in `release` would leave `main` without a release. | Commit, push, and require green `test` and `scan` on PR 2 before the merge. After the merge, check that all five release files exist and record the real job times in RUNBOOK.md. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over. `make_voice.py --check` detects only placeholder bytes; nothing links a voice file to the text it speaks. | An edited text ships with its old audio while CI stays green. Children who cannot read will not notice. | Commit a manifest of `key -> SHA-256 of the spoken text`, written by `--generate`, and let `--check` compare it with `i18n/texts.csv`. |
| ARCH-27 | low | SMB-SUP-1, SMB-MNT-6 | New. CI uses Node 24 (`ci.yml:28,66,110`); the development PC has 26.13.0. `RUNBOOK.md:8` asks only for "Node.js LTS". This difference caused the second CI failure. | Local green runs do not predict CI. Each such gap costs a CI round, also during an urgent patch. | Use one Node major in both places, name it in RUNBOOK.md, and move CI and the PC together. |
| ARCH-28 | low | SMB-MNT-3 | New. `tests/acceptance/README.md:12,18` and `TRACEABILITY.md:8,166` still show `node --test tests/acceptance/static/`, which fails on CI's Node 24. RUNBOOK.md has the working command. | Someone following those files on Node 24 gets `Cannot find module`. | The test-designer updates both files. The README is locked, so this needs the locked-test procedure. |
| ARCH-23 | low | SMB-SUP-2, NFR-012 | Carried over. `sbom.mjs:36` no longer lists `CC-BY-4.0`, which NFR-011 allows. The main component (`sbom.mjs:49-54`) has no `licenses` field, although the code is GPL-3.0. | None for today's assets. A later CC-BY-4.0 asset would get a free-text licence name, and the SBOM omits the game's own licence. | Use `CC-BY(-NC-SA)?-4\.0` in the pattern, and add the GPL-3.0 SPDX ID to `metadata.component.licenses`. |
| ARCH-24 | low | SMB-MNT-4 (decision traceability), NFR-011 | Carried over. No ADR covers one exe holding GPL-3.0 code and CC-BY-NC-SA-4.0 voices. The release step (`ci.yml:142-145`) does not publish `LICENSE`. | Recipients cannot tell from the release files what they may pass on. Whether others may redistribute the combined exe is a legal question I have not settled. | Add a short licensing ADR, attach `LICENSE` to the release, and put the repository URL in `LITSENTSID.txt`. |
| ARCH-25 | low | SMB-SUP-1, NFR-001 | Carried over, now measured. `install-godot.sh:18-22,34-38` fetches and unpacks the export templates in the `test` job, which never exports. In run 51540135065 this took up to about 17 s of the 19 s install. The header (`:5-6`) says versions move "only by a reviewed Renovate pull request", but `renovate.json` automerges Godot patches. | One unneeded way for `test` to fail, and a comment that misstates the patch path. | Make the templates an optional argument that only `release` passes, and correct the comment. |
| ARCH-15 | low | SMB-MNT-4 | Carried over. ADR-002's amendment records the real voices, but its original text still says "blocked here" and "voice lines are silent". The unpinned speech service is not mentioned. | Small: the amendment corrects the main contradiction. | Mark the old lines as superseded and add one line on the unpinned service. |
| ARCH-5 | low | SMB-MNT-6, NFR-005 | Carried over. No check compares `config/features` "4.8" (`project.godot:10`) with `GODOT_VERSION`. | A manual version bump can leave the project file stale. | Add one static test that compares major.minor. |
| ARCH-6 | low | SMB-SUP-2, SMB-DEP-3 | Carried over. The SBOM lists Godot as one component, without its bundled libraries. | Tools cannot match a CVE in, for example, FreeType to a release. | List Godot's `thirdparty/` components, or state in ADR-003 that triage follows Godot's advisories. |
| ARCH-7 | low | SMB-MNT-5 | Carried over. `core.gd` has 1267 lines and `ui.gd` 822. | These files will be change hotspots in stage 2 (G-5). | Split out navigation, voice state and the menu screens before stage 2. |
| ARCH-8 | low | SMB-MNT-6, SMB-MNT-3 | Carried over. The profile reader accepts only format 1 (`profile_schema.gd:11,96`), and the RUNBOOK rollback section does not cover an older exe meeting a newer save. | After a future format change, a rollback would rename every profile to `.rikutud`. | Let older builds skip newer formats without renaming them; document and test this. |
| ARCH-11 | low | SMB-SUP-5 | Carried over. A pull request can add its own finding ID to `.github/SCAN-TRIAGE.md`; there is no `CODEOWNERS`. | A real finding could be waved through on the GitHub-only path. | Add `CODEOWNERS` for the triage file, the workflows and the scan folder. |
| ARCH-12 | low | NFR-006 | Carried over. The `%APPDATA%` check runs headless, and empty engine folders can remain after a kill. | A write caused by real rendering is caught only by the manual check. | Keep the manual check and record the empty-folder residue in ADR-003. |
| ARCH-13 | low | SMB-MNT-3 | Carried over. Releases are tagged `v0.1.<run>`, but the exe always says 0.1.0 (`project.godot:8`, `export_presets.cfg`). | A player's exe or log cannot be matched to a release. | Write `$VERSION` into both files before export and log it at start-up. |
| ARCH-17 | low | SMB-SUP-4, SMB-MNT-6 | Carried over. `ci.yml:52` runs the runner image's unpinned Python; ADR-003 does not mention it. | One more CI runtime that can change without notice. | Move the placeholder check into the existing Node tests. |
| ARCH-18 | low | SMB-MNT-5 | Carried over. `main.gd:9` looks for ogg, wav and mp3 voices. Nothing produces mp3, and wav appears only when VLC is missing. | Unused code paths. | Support only ogg. |
| ARCH-19 | low | SMB-SUP-1 | Carried over from iteration 3, not measured again. About 32 MB of voice files are in git without LFS. | Each full regeneration adds about that much to the history. | Record in ADR-002 that full regenerations need a decision. |
| ARCH-20 | low | SMB-MNT-4, SMB-MNT-2, FR-004 AC-3 | Carried over. Only objects built with `_solid()` block the character; no ADR says so, and the tests see only registered colliders. | A new building could be walked through while the tests stay green. | Document the rule and test that tall world objects have a collider. |
| ARCH-21 | low | SMB-MNT-5 | Carried over. The farm layout is spread over several constant tables in `world.gd`, with repeated values. | Moving a building or fence needs several matching edits. | Derive `ZONES` from the fence constants and test that places lie inside their zones. |
| ARCH-22 | low | FR-004, NFR-013 | Carried over. The world reports entering a place but not leaving it. | A place's actions stay on offer after the character has walked away. | Hide the place panel outside every zone, and record the choice. |

**Closed:** ARCH-14 (voice licence), by human decision 389EC9B3. TartuNLP still states no terms for generated audio; that is
an accepted risk, not a resolved fact.

## Items assigned to this role by the previous gate
The gate's follow-ups list the ARCH items above, apart from the new ARCH-26 to ARCH-28; all remain open except ARCH-14. Its
merge condition 2 (green CI) was not met on `ec3ca18`, which is why this fix exists. Condition 1 lists blob IDs that no
longer cover the tree: `RUNBOOK.md` has changed and `ci.yml` is not on the list. The next gate must renew it.

## Review of the second CI fix
- **Correct and minimal.** Bash expands the pattern, so Node receives file names instead of a folder. No action, dependency
  or permission changed.
- **Fails closed.** `node --test` can pass with zero tests; `failglob` turns an empty match into rc=1, which I confirmed.
- **New test files are included** without a workflow edit, as long as they end in `.test.mjs` in that folder.
- **Both jobs changed.** The locked NFR-013 check on the command text still passes.

## Architecture assessment
- **Simplest architecture:** yes. One portable exe and one runtime component; no server, database or container.
- **What could be removed:** the templates download in `test` (ARCH-25), Python in CI (ARCH-17), and the unused audio
  formats (ARCH-18).
- **Patch blast radius:** one engine version, three SHA-pinned actions and two runner images; no base images. Godot patch
  releases at least 3 days old need no manual step. Godot minor versions and urgent fixes inside the 3 days need a manual
  merge.
- **Patch time:** under 1 hour looks likely but is not shown. `test` reached its second-to-last step in 1 min 6 s and `scan`
  took about 1 min; `release` is unmeasured. The 75-minute worst case comes from the timeouts (30 + 45) and is accepted for
  version 1 (C2A2D14E). Once `release` has been measured, lower timeouts should fit the 60-minute target.
- **Dependency budget:** 0 npm packages and 1 runtime dependency (Godot), against a ceiling of 15. ADR-001 justifies it.
- **Boundaries, data flow and state:** unchanged. Saves are local files, so SMB-RUN-6 (managed Postgres) does not apply to an
  offline desktop game.
- **Failure modes:** `release` needs `test` and `scan`, so neither failed run published anything.
- **Upgrade path and end of life:** documented in RUNBOOK.md for Godot and Windows 10. Node is the gap (ARCH-27).
- **Traceability of decisions:** the static-test command is recorded in 8F624B54 and needs no ADR. Open gaps are ARCH-15,
  ARCH-20, ARCH-24 and ARCH-26.

## Strengths worth keeping
- One workflow, with the release gated on the test and scan jobs of the same commit.
- Hash-checked engine download and actions pinned by SHA.
- The dev report lists which CI steps have not run on GitHub.

## Summary
The second CI fix is small, correct as far as it can be checked here, and fails closed. There are no critical or high
findings, so the verdict is pass. Two points need attention before the merge: CI must go green on the new commit (ARCH-4),
and the missing NFR-008 benchmark needs a fix or a human decision (ARCH-26). ARCH-16 stays a medium follow-up.

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
