# ADR-005: The realistic look: free models prepared at import, own poser, pictures for far trees
Date: 2026-12-24 · Author (agent): developer · Status: accepted · Requirement IDs: FR-030 to FR-035, NFR-008, NFR-011, NFR-015, SMB-DEP-1

## Context
Requirements version 2 replace the box graphics with the approved sample (C0EBC65D). The sample was one 450-line file that
ran at 26 to 41 frames per second. The game must reach 30 on "madal" on integrated graphics, start within 15 s, run all
tests headless within the CI time, and move only on its own clock.

## Decision
- **Models:** CC0 packs of Quaternius and two CC0 ground pictures of ambientCG; only used files, with their licence files.
  `tools/art/prepare_models.py` copies them and sets the import options, so the step can be repeated.
- **Prepared at import, not at start:** `tools/import/model_import.gd` smooths the hard normals, joins every tree and
  building into one mesh, makes coarser versions for the distance, and leaves out the unused (also the harsh) animations.
- **Own poser (`src/game/poser.gd`, 140 lines) instead of AnimationPlayer/AnimationTree:** the seat, reins, hooves and head
  need the bone poses of this very moment, gaits run by the distance covered so hooves do not slide, and a paused game
  must stand still. (Corrected in iteration 7, ARCH-31: AnimationPlayer can do this too, in its manual mode with
  `advance()`. The real reason is smaller: the game sets the phase of a clip directly, from metres and from the jump, and needs
  the bone helpers in the same file anyway. Manual mode is worth trying when this file is next changed.)
- **Trot and lying down** are not in the pack. `horse_clips.gd` makes them once at start (50 ms) from hoof paths and
  two-bone bending.
- **Far trees are pictures** of the same models, taken from eight sides in the game's own light and committed (1.2 MB). The
  nearest 36 m are real models. This is the main reason the wood is affordable.
- **Few texture reads on the ground** (five, no normal maps), grass in 14 m groups with a visible range, two shadow splits.
- **World in parts** instead of one file: map, landscape, buildings, plants, obstacle, horse, tack, person, walker, ride
  view, camera, quality. The rules in `src/core` are unchanged; the facade only got `care_action()` and a `cause` in the
  `horse_reaction` event, which the rules do not use.

## Alternatives considered (including "do nothing" and "write it ourselves")
- Keep the boxes: rejected by the user.
- Smooth and join the models at every start: 1 to 2 s more at each start and in every test run.
- Make the tree pictures at start: needs a graphics card, so headless runs would have no far trees, and it delays the start.
- An addon for grass, vegetation or cameras: against NFR-002, and each needed part is under 300 lines.
- Paid models with a trot: the user decided not to buy anything (A-06).

## Consequences: security & maintenance cost
- New dependencies (direct/transitive): none at run time; no new developer tool (Python standard library and Godot).
- Repository: 18 MB more. Threats of the downloaded files: ADR-004.
- Patch frequency: a Godot update runs the same import again in CI; the 3D acceptance tests then measure the meshes.
  After a change to a tree, its material or the light, run `make_far_trees.tscn` again (RUNBOOK.md).
- Exit cost: medium. Another horse model needs the same bone names, or new names in `horse.gd`, `horse_clips.gd` and
  `tack.gd`, and the locked tests name the bones too.
