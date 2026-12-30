# Architecture review: iteration 6 (requirements version 2, the new graphics)
Reviewer: architecture-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

ARCH-29 needs a short human answer before the first automatic Godot update. It does not block this iteration.

## Method (what you did, including commands run and tools that were unavailable)
- **Read:** REQUIREMENTS.md version 2 (assumptions, FR-030 to FR-035, all NFR and SEC items, scope, decisions made for the user), ADR-001 to
  ADR-005, the baseline, the iteration 5 gate verdict, my iteration 5 review, the dev report, the scan summary, `ci.yml`,
  `renovate.json`, `install-godot.sh`, `sbom.mjs`, `RUNBOOK.md`, `ASSETS.csv`, and the diffs of `src/core`, `project.godot` and
  `export_presets.cfg`.
- **Read in `src/game` and tools:** all of world, farm_map, landscape, plants, horse, horse_clips, poser, obstacle, ride_view, walker,
  follow_camera, materials, quality and main; most of buildings; `src/tools/stage.gd` and `bench.gd`; the import script, `prepare_models.py`
  and `make_far_trees.gd`. **Not read:** `tack.gd`, `person.gd`, `horse_hair.gd`, `pictures.gd`, the shaders and the `ui.gd` diff.
- **Independence:** I opened no other iteration 6 review.
- **Ran in a scratch copy** (tracked and new files, without `.godot` and `.factory/iterations`), on this PC, Node 26.13.0:

  | Step | Result | Time |
  |---|---|---|
  | First `--import` | completed; the second import returned rc 0 and `assets/` was unchanged | 76 s, then 8 s |
  | Parse check | `checked 53 scripts, 0 with errors` | - |
  | Unit tests | `63 tests, 0 failed checks` | 13 s |
  | Game acceptance | `158 tests, 158 passed, 0 failed` | 56 s |
  | Static acceptance | no failure listed; 3 skipped (they need the exe, the benchmark file or the pictures) | - |

- **Also ran:** `npm ls --omit=dev --all` (`(empty)`); the test-lock comparison (only generated `.uid` files differ, which git ignores);
  `gh run view 51547121457` (iteration 5: `test` 1 min 3 s, `scan` 57 s, `release` not run).
- **Not done:** I did not run the benchmark, make the pictures or export the exe, because the first two need the owner's screen. Frame rates
  below come from the developer's `bench.json`. I did not verify the scan; the security review does that. Nothing of
  iteration 6 has run on GitHub.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-29 | medium | NFR-015, NFR-008, NFR-001, SMB-DEP-4 | New. NFR-015 allows no release without the user's yes to the pictures, and NFR-008 none below 30 fps. NFR-001 wants Godot security fixes released with no manual step. Nothing reconciles them. `renovate.json` automerges Godot patches, and every push to `main` releases (`ci.yml:94-98`). The two checks exist only as a RUNBOOK step "before merging a change to the 3D world", which does not mention Godot updates. ADR-004 row 7 says speed is measured "before each release"; for an automerged update that is not true. | A Godot patch can change the import, the lighting or the speed and reach families unseen. CI has no graphics card and would stay green. Stopping automerge instead would break NFR-001. | Ask the human which rule wins. Suggested: Godot patches and action updates keep the automatic path; the look and speed checks are required when `src/game`, `assets`, `tools/import`, rendering settings or the Godot minor version change, and are repeated soon after an automatic Godot patch. Write it into NFR-008, NFR-015, RUNBOOK.md and ADR-004. |
| ARCH-4 | medium | NFR-001, SMB-SUP-1 | Carried over. The `release` job has never run. This iteration changes it: selective unpacking of the templates (`install-godot.sh:38-47`), 18 MB of new models to import, and a 12-minute limit instead of 45. The developer has not seen the exported exe's picture either (the screen was locked). | The patch path is unproven at its last step. If the job fails or times out, `main` has no release and someone must step in. | Require green `test` and `scan` on the final commit. After the merge, check the five release files, open the released exe on a screen, and record real job times in RUNBOOK.md. |
| ARCH-16 | medium | NFR-003, FR-019, SMB-MNT-2 | Carried over. `make_voice.py --check` finds only placeholder files; nothing links a voice file to its text. | An edited text ships with its old audio while CI stays green. Children who cannot read will not notice. | Commit a manifest of `key -> SHA-256 of the spoken text` and let `--check` compare it with `i18n/texts.csv`. |
| ARCH-30 | low | SMB-MNT-5, NFR-008 | New. Far trees need nine committed pictures (1.1 MB), a shader, `make_far_trees.gd` and a manual run with a screen (`RUNBOOK.md`, Generated content). ADR-005 calls them "the main reason the wood is affordable" but gives no measurement without them. "madal" runs at 192 to 214 fps on the reference PC, against a target of 30. Nothing detects pictures that no longer match the trees. | Possibly avoidable machinery. After a change to a tree or the light, far and near trees can differ without a failing test. | Measure the five views with real models only (they already have coarser versions) and put the numbers in ADR-005. Remove the pictures if the result is good enough; otherwise store a hash of the tree files, materials and light settings beside them and check it in a unit test. |
| ARCH-31 | low | SMB-MNT-5 | New. ADR-005 rejects AnimationPlayer because it "lags or needs its own clock". Godot 4's AnimationMixer has a manual callback mode in which `advance(delta)` applies the pose at once, so the stated reason does not hold. `poser.gd:1-107` rebuilds clip playback and cross-fading. | About 100 lines of own animation code rest on a wrong reason. The bone helpers (`turn`, `aim`, `place`, `bend`) are needed either way. | Try manual mode when this code is next changed. Until then, correct the reason in ADR-005. |
| ARCH-32 | low | SMB-MNT-5 | New. `plants.gd:266-273` builds one dictionary per visible grass tuft (up to 92,000) at start and at every quality change. In `src/`, only `world.scenery()` exposes the list, and only the acceptance tests ask for `grass`. | Start time and memory in the shipped game are spent on test data. I did not measure how much. | Keep only `_grass_entries`, and build the list inside `scenery("grass")` when it is asked for. |
| ARCH-33 | low | SMB-MNT-4 (decision traceability) | New. ADR-003 line 24 still says each job may take up to 60 minutes. The 12-minute limits and the 25-minute rule (5AA218FF) are only in `ci.yml` and RUNBOOK.md. | The ADR misstates the release limits. | Amend ADR-003 with the 25-minute rule and the limits. |
| ARCH-21 | low | SMB-MNT-5 | Carried over, mostly better: `farm_map.gd` now holds the plan. Building and yard areas are still repeated as bare numbers in `plants.gd` (`_free`, `_grow_grass`) and `landscape.gd` (`_mask`), and `ZONES` repeats both fence rectangles. | Moving a building in `farm_map.gd` leaves trees, grass and paths where they were. | Give `farm_map.gd` one list of built areas, use it in both files, and derive `ZONES` from the fences. |
| ARCH-7 | low | SMB-MNT-5 | Carried over, slightly larger: `core.gd` 1273 lines, `ui.gd` 929 (was 822). | Change hotspots in stage 2 (G-5). | Split out navigation, voice state and the menu screens before stage 2. |
| ARCH-23 | low | SMB-SUP-2 | Mostly fixed: `CC-BY-4.0` is back and the game's licence is listed. It is free text (`sbom.mjs`, `metadata.component.licenses`), not an SPDX ID. | Licence tools cannot read the game's own licence. | Use the SPDX ID and move the explanation to a property. |
| ARCH-24 | low | NFR-011, SMB-MNT-4 | Carried over. No ADR covers one exe with GPL-3.0 code and non-commercial voices, and the release does not include `LICENSE`. | Recipients cannot tell what they may pass on. The legal question itself is open. | Add a short licensing ADR and attach `LICENSE` to the release. |
| ARCH-27 | low | SMB-SUP-1, SMB-MNT-6 | Carried over. CI uses Node 24, this PC 26.13.0; RUNBOOK.md says only "Node.js LTS". | Local green runs do not predict CI. | Use one major version in both and name it in RUNBOOK.md. |
| ARCH-28 | low | SMB-MNT-3 | Carried over, partly fixed. `tests/acceptance/README.md:19` and `TRACEABILITY.md:8,237` still show the folder form, which fails on Node 24. | Following them gives `Cannot find module`. | The test-designer corrects the three lines. |

**Carried over unchanged, all low** (details in my iteration 5 report): ARCH-5 (no check that `config/features` matches `GODOT_VERSION`),
ARCH-6 (the SBOM lists Godot as one component), ARCH-8 (an older exe meeting a newer save), ARCH-11 (no `CODEOWNERS` for the triage file),
ARCH-12 (`%APPDATA%` check is headless), ARCH-13 (the exe always says 0.1.0), ARCH-15 (outdated text in ADR-002), ARCH-17 (unpinned Python in CI),
ARCH-18 (unused wav and mp3 paths), ARCH-19 (size of voice files in git), ARCH-22 (leaving a place is not reported).

## Items from the previous gate
The gate gave my role no separate task; its follow-up list contains my findings.

| Item | Status | Evidence |
|---|---|---|
| ARCH-26 (benchmark scene) | closed | `src/tools/bench.tscn` runs headless in the acceptance tests, and `bench.json` holds all five views on three levels |
| ARCH-25 (templates in `test`) | closed | only `release` passes `with-templates`; the script header is correct |
| ARCH-20 (solid objects) | closed | the new FR-032 AC-5 tests check visible objects and invisible obstacles, and pass |
| ARCH-23, ARCH-28 | partly fixed | see the table |

The iteration 5 merge conditions no longer fit: the blob list covers ten old files, and most of this iteration is still untracked (models,
textures, ADR-004, ADR-005, 16 new scripts in `src/game`, `src/tools`). The next gate must check that the commit contains all of them.

## Architecture assessment
- **Simplest architecture:** yes in its overall shape: one portable exe, one runtime component, no server, database or container. The view
  code grew from one 463-line file to about 3,000 lines. The requirements explain most of that. ARCH-30 to ARCH-32 are what could go.
- **Patch blast radius:** one engine version, three SHA-pinned actions, three pinned scanners and two runner images; no base image. The model
  files are parsed only by the importer on the developer's PC and in CI, never on a player's PC.
- **Patch time:** the limits add up to 24 minutes, within the 25 of NFR-001 and the 1-hour target, not counting the wait for runners. My
  local import, unit and game test runs took about 2.5 minutes together. `release` is unmeasured (ARCH-4). Godot patches at least 3 days old
  need no manual step; Godot minor versions and faster fixes need a manual merge.
- **Dependency budget:** 0 npm packages, 1 runtime dependency (Godot), against a ceiling of 15. Nothing was added. ADR-001 justifies Godot.
- **ADRs:** all five are present. ADR-004 is a usable threat model and closes the gap accepted for version 1. ADR-005 is clear on structure but
  weak on evidence in two places (ARCH-30, ARCH-31).
- **Boundaries and data flow:** good. `src/core` does not depend on the 3D view. The core changes are one read-only function, one event field
  and colour tables. The view repeats one rule constant (`LOGIC_STOP`), and a unit test compares it with the original.
- **State:** saves stay local files with an unchanged format. SMB-RUN-6 (managed Postgres) does not apply to an offline desktop game.
- **Failure modes:** `release` still needs `test` and `scan` of the same commit. A missing model fails the 3D tests before a release.
- **Upgrade path and end of life:** documented for Godot and Windows 10. The import runs again from the original files after a Godot update,
  which is better than committing converted models. Node is the gap (ARCH-27).

## Strengths worth keeping
- Original model files in git, with a repeatable import script and only used files included.
- The game's own clock drives every movement, so pause and headless tests behave the same as play.
- Benchmark and picture commands run the real game scene and are left out of the exe.
- The dev report states plainly what was not seen or not run.

## Summary
The new graphics fit the existing architecture without a new dependency or a change to the rules, and all suites pass from a clean copy.
There are no critical or high findings, so the verdict is pass. The main open point is ARCH-29: the automatic release path and the rule
"no release without the user's yes" contradict each other for Godot updates, and the human should decide. ARCH-4 (the release job has never
run) and ARCH-16 (voice files not tied to their texts) stay medium.

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
