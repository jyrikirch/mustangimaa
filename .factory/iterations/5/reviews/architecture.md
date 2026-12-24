# Architecture review: iteration 5
Reviewer: architecture-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- Read: REQUIREMENTS.md (NFR and SEC sections), SIGNOFF.json, the three ADRs, `.factory/iterations/4/approval.md`, my own iteration-3 and
  iteration-4 reviews, the iteration-5 dev report and scan summary, `ci.yml`, `renovate.json`, `RUNBOOK.md`, and the
  baseline. I opened no other iteration-5 review. While reading `decisions.jsonl` I saw the one-line verdict records of
  the UX and code reviewers (41190699, 1A8AA045); no finding here is taken from them.
- Read the full working-tree diff against `e6a3832`. `git diff --stat HEAD -- src project.godot .github renovate.json`
  is empty: game code, workflow and Renovate config did not change.
- Ran: static acceptance (`tests 27, pass 26, fail 0, skipped 1`), unit tests (`46 tests, 0 failed checks`), lock check
  (0 lines not OK), `npm ls --omit=dev --all` (`(empty)`), `git merge-base --is-ancestor origin/main HEAD` (rc 0).
- Read the only CI run with `gh run view 51534752718`: `scan` passed in 1m17s, `test` failed at
  `install-godot.sh: line 24: unzip: command not found`, `release` did not run.
- Not done: I did not run `install-godot.sh`, the game acceptance suite or the export. The developer's report covers
  them. The factory guard blocks `gh api`, so branch protection is taken from decision 7E203B08. It also blocked
  running `sbom.mjs`, so ARCH-23 rests on reading the code.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over, narrower. Closed parts: `origin/main` is now an ancestor of HEAD; branch protection is recorded as on (7E203B08); the human accepted 75 min for version 1 (C2A2D14E). Open part: the only CI run failed in `test`, and the fix in `tools/ci/install-godot.sh:24-41` is uncommitted and has not run on `windows-2025`. `release` has never run anywhere on GitHub. | The patch path of NFR-001 is still unproven end to end. A further runner difference would block every patch, not only this release. | Commit and push, and require a green `test` and `scan` on PR 1 before merging. After the first merge, check that `release` published all five files and record the real duration of each job in RUNBOOK.md. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over, unchanged. `make_voice.py --check` detects only placeholder bytes; nothing links a voice file to the text it speaks. | An edited text ships with its old audio while CI stays green. Children who cannot read will not notice. | Commit a manifest of `key -> SHA-256 of the spoken text`, written by `--generate`, and let `--check` compare it with `i18n/texts.csv`. |
| ARCH-23 | low | SMB-SUP-2, NFR-012 | New, introduced this iteration. `tools/release/sbom.mjs:36`: the edit replaced `CC-BY-4\.0` with `CC-BY-NC-SA-4\.0` in the SPDX list instead of adding it. NFR-011 still allows CC BY 4.0. The main component (`sbom.mjs:49-54`) also has no `licenses` field, although the code is now GPL-3.0. | No effect on today's assets, since none is CC-BY-4.0. A later CC-BY-4.0 asset would appear as a free-text licence name, and the SBOM does not state the game's own licence. | Use `CC-BY(-NC-SA)?-4\.0` in the pattern, and add the GPL-3.0 SPDX ID to `metadata.component.licenses`. |
| ARCH-24 | low | SMB-MNT-4 (decision traceability), NFR-011 | New. The GPL-3.0 choice exists only as decision 71C62221 and as notes in RUNBOOK, LITSENTSID and the ADR-002 amendment. No ADR covers how one exe holds GPL-3.0 code and CC-BY-NC-SA-4.0 voices. The release step (`ci.yml:136-139`) publishes neither `LICENSE` nor a link to it; `LITSENTSID.txt` says only that it is in the source repository. | People who receive the exe cannot tell from the release files what they may pass on. The owner's own release is not blocked: the owner accepted the voice licence (389EC9B3). Whether others may redistribute the combined exe is a legal question I have not settled. | Add a short licensing ADR: code GPL-3.0, voices separate and non-commercial, and what that means for the combined exe. Attach `LICENSE` to the release and put the repository URL in `LITSENTSID.txt`. |
| ARCH-25 | low | SMB-SUP-1, NFR-001 | Existing design, noticed while reviewing the script. `install-godot.sh:18-22,34-38` always downloads and unpacks the export templates, but the `test` job (`ci.yml:33-34`) never exports. Its header (`:5-6`) also says the version moves "only by a reviewed Renovate pull request", while `renovate.json` automerges Godot patch versions. | The `test` job depends on a download and an unpack step it does not need, so it has one more way to fail. The time cost is small: about 10 s of download in the CI log. The comment misstates the patch path. | Make templates an optional third argument that only `release` passes, and correct the comment. |
| ARCH-15 | low (was medium) | SMB-MNT-4 | Partly fixed. The ADR-002 amendment records the TartuNLP voices, their licence and the exit. The original text still says "blocked here" and "voice lines are silent", and nothing records that the service's model version is unpinned, so regenerated audio may differ. | Small: the amendment corrects the main contradiction. | Mark the outdated lines as superseded, and add one line on the unpinned service. |
| ARCH-5, 6, 7, 8, 11, 12, 13, 17, 18, 19, 20, 21, 22 | low | as in iterations 2 to 4 | Carried over. No file they concern changed, apart from the SBOM script (ARCH-23) and documents. | As before. | As before; tracked follow-ups. |

**Closed: ARCH-14 (voice licence).** The human accepted CC-BY-NC-SA-4.0 for the voice files, knowing that TartuNLP
states no terms for generated audio (389EC9B3). NFR-011 allows this by the user's decision. The records agree with each
other, and `TO BE CONFIRMED` no longer appears in `ASSETS.csv` or `LITSENTSID.txt`. That missing statement remains an accepted
risk, not a resolved fact.

## Rework items assigned to this role
None in the iteration-4 verdict. Its merge condition 5 (licence) has its decision and matching records. Condition 7
(CI time) has its decision. Condition 2 (green CI) is open, see ARCH-4. Condition 6 (manual checks) belongs to the human.

## Architecture assessment
- **Simplest architecture:** yes. One portable exe, one runtime component, no server, database or container. Using the
  `tar.exe` that ships with Windows is simpler than installing `unzip` or adding an action. The `godot` launcher works
  only from bash; every step that calls Godot uses bash, so that is sufficient.
- **What could be removed:** the templates download in `test` (ARCH-25), Python in CI (ARCH-17), and the unused audio
  formats (ARCH-18).
- **Patch blast radius:** one engine version (`GODOT_VERSION`), three SHA-pinned actions and two runner images. No base
  images. Godot patch releases, once 3 days old, flow from Renovate PR to release with no manual step. Godot minor
  versions and urgent fixes inside the 3 days need a manual merge, as RUNBOOK says. Under 1 hour is not yet
  demonstrated: the timeouts allow 75 min, which the human accepted for version 1.
- **Dependency budget:** 0 npm packages and 1 runtime dependency (Godot), against a ceiling of 15. ADR-001 justifies it.
  Nothing was added this iteration.
- **Boundaries, data flow and state:** unchanged. Saves stay local files, so RUN-6 (managed Postgres) does not apply to
  an offline desktop game.
- **Failure modes:** the install script keeps `set -euo pipefail`, checks SHA-512 before unpacking, and ends with a
  version check, so a broken install stops the job. The checksum list comes from the same release as the files, which
  is already tracked as SEC-F-2.
- **Upgrade path and end of life:** documented in RUNBOOK.md for Godot and Windows 10. Adequate.
- **Locked test change:** the exception matches exactly the path `voice/` and the licence `CC-BY-NC-SA-4.0`. That is the
  scope the human allowed (776DBE82), and the lock matches.

## Strengths worth keeping
- The CI fix stays inside one script. The workflow, its pins and the release gate are untouched.
- `release` needs `test` and `scan`, so the CI failure could not publish anything.
- The licence records state plainly what is not known about the generated audio.

## Summary
Iteration 5 repairs the Godot install step and corrects the voice licence, with no change to the game, its dependencies
or its structure. There are no critical or high findings, so the verdict is pass. The main open point is ARCH-4: the
repaired script must go green on GitHub before the merge. ARCH-16 stays a medium follow-up. ARCH-23, ARCH-24 and ARCH-25
are new and low.

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
