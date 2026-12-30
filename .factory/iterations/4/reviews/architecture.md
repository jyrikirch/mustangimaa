# Architecture review: iteration 4
Reviewer: architecture-reviewer · Date: 2026-12-21 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
- I read these documents:
  - `.factory/iterations/3/approval.md`. It gives this role no rework item. The two rework items (UX-17 and UX-18) belong to the developer.
  - `.factory/iterations/4/dev-report.md`.
  - `state.json`, which records human decision 9912FDD1: one extra round, limited to the two fixes.
  - My own iteration-3 review.
  - The three ADRs.
  - REQUIREMENTS FR-004 and NFR-001..014.
  - Baseline sections DEP, SUP, RUN-6 and MNT-1..6.
  - Decisions E70BD02F, 61756DE9, 25C2C4AE and BEB2F419.
- I did not read any other review in `reviews/`.
- Change list: `git status --short` shows 15 entries. Outside `.factory`, these files changed:
  - `JUHEND.md`, `RUNBOOK.md`, `project.godot`
  - `core.gd`, `main.gd`, `ui.gd`, `world.gd`
  - `tests/unit/runner.gd`
  - three new unit files
- `git diff HEAD --stat` gives 350 insertions and 19 deletions. I read the full diff of `world.gd`, `core.gd`, `main.gd`, `project.godot`, `runner.gd` and `RUNBOOK.md`.
- Test runs:
  - `godot --headless --path . -s res://tools/ci/check_scripts.gd` printed `checked 28 scripts, 0 with errors`.
  - `godot --headless --path . -s res://tests/unit/runner.gd` printed `==== Unit tests: 46 tests, 0 failed checks ====` with rc=0. The runner still calls `quit(1)` when a check fails (`runner.gd:48`).
  - `godot --headless --path . -s res://tests/acceptance/game/runner.gd` printed `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`.
  - `sha256sum -c tests/acceptance/.lock` reported 0 lines not OK. `git diff --name-only HEAD -- tests/acceptance .factory/requirements` is empty.
- Dependency budget:
  - `npm ls --omit=dev --all` printed `(empty)`, so there are 0 npm dependencies.
  - Runtime: 1 component, the Godot 4.8 export template.
  - This iteration added no add-on, GDExtension, CI tool or service.
- Git and remote state:
  - `git merge-base --is-ancestor origin/main HEAD` printed NOT_ANCESTOR.
  - `origin/main` is `597a3e4 Initial commit`. The pushed branches are `iteration-1..3`, and iteration 4 is not committed.
- `gh` is not installed (`which gh` finds nothing), so I could not check PRs, CI runs or branch protection.
- Static scan (`scans/review/SUMMARY.md`): COMPLETE, 1 finding, the known `SCAN-133d25ca`. The inline suppressions are the same 4 as in iteration 3. Judging them is the security review's job.

## Findings
Severity uses the one scale in `standards/security-maintainability-baseline.md` (section SEV): critical, high,
medium or low. Nothing else goes in the Severity cell.

| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| ARCH-20 | low | SMB-MNT-4 (decision traceability), SMB-MNT-2, FR-004 AC-3 | <ul><li>Collision is now a project-wide convention: an object blocks the character only if it is built with `_solid()` and not `_box()` (`world.gd:337-341`).</li><li>That convention is recorded only in decision E70BD02F and in the `world.gd` header comment. No ADR covers it, and ADR-001 still describes the engine without the custom collision model.</li><li>`test_no_building_fence_or_tree_can_be_walked_through` (`test_farm_walk.gd:81-108`) loops over `w.solids()`. It proves that every *registered* collider blocks, but cannot see a new building drawn with `_box()`.</li></ul> | <ul><li>A future change that adds a building, a second paddock or a new fence with `_box()` turns walk-through, and every test stays green.</li><li>FR-004 AC-3 could regress silently.</li></ul> | <ul><li>Add a short ADR-004, or an ADR-001 amendment, for "World collision: rectangle footprints via `_solid()`; Godot physics deliberately unused". Give the reason (headless and deterministic) and the rule for new world objects.</li><li>Add one unit check: every `MeshInstance3D` under `World` that is taller than about 0.5 m and has its base below 0.5 m must overlap a rectangle in `solids()`. Course jumps, gate posts and fence posts go on an explicit allow-list.</li></ul> |
| ARCH-21 | low | SMB-MNT-5 (clear boundaries, no duplication) | <ul><li>The farm layout now lives in seven hand-kept constant tables in `world.gd:15-34`: `PLACE_POS`, `TRACK_START`, `ZONES`, `PADDOCK_FENCE`, `ARENA_FENCE`, `SPOT`, and `HUB`/`ROUTE`.</li><li>`ZONES["paddock"]` and `ZONES["arena"]` repeat the literals of `PADDOCK_FENCE` and `ARENA_FENCE` instead of referring to them.</li><li>The routes are hand-placed waypoints.</li></ul> | <ul><li>Moving a building or fence means editing several tables.</li><li>The route test (`test_farm_walk.gd:138`) catches a route that crosses a collider. Nothing catches a place zone that no longer matches its fence, or a horse `PLACE_POS` outside its zone.</li></ul> | <ul><li>Derive `ZONES` from the fence constants (`"paddock": PADDOCK_FENCE`, `"arena": ARENA_FENCE`).</li><li>Add one assertion that every `PLACE_POS` and `SPOT` lies inside its own `ZONES` rectangle.</li></ul> |
| ARCH-22 | low | FR-004 (data flow between the 3D layer and the facade), NFR-013 | <ul><li>The world tells the core only when the character *enters* a zone (`world.gd` `walk()`, which calls `core.arrive_on_foot`). It never reports leaving one.</li><li>So `core.location()` stays at the last place while the character stands in the open yard or far out on the meadow. The dev report says so under "Known limitations" ("the panel keeps showing that place's actions, for example the stall's care buttons").</li><li>`arrive_on_foot` (`core.gd:548-556`) accepts any place, with no check that it is adjacent to the current one. The world is trusted to keep that consistent.</li></ul> | <ul><li>The care, lead and mount actions of a place are offered while the character is visibly elsewhere.</li><li>Mounting stays correctly gated, because `core.gd:903` needs `horse_location == location`. So this is about consistency, not integrity.</li><li>The save keeps the last place, which is reasonable.</li></ul> | <ul><li>Either let the world report "left the place", using a core state such as `location = "yard"` with a schema migration, or hide the place panel while the character is outside every `ZONES` rectangle. The second option is UI-only and needs no schema change. I recommend it for version 1.</li><li>Record the choice as a decision.</li></ul> |
| ARCH-4 | medium | NFR-001, SMB-SUP-1, SMB-MNT-3 | <ul><li>Carried over and re-checked.</li><li>`git merge-base --is-ancestor origin/main HEAD` printed NOT_ANCESTOR (`origin/main` = `597a3e4 Initial commit`).</li><li>CI triggers only on `push: main` and on `pull_request` (`ci.yml:8-10`). The pushed `iteration-1..3` branches have no PR, so the workflow has still never run.</li><li>The worst case by timeouts is still 30 + 45 = 75 min (`ci.yml:21,57,92`), against NFR-001's 60 min.</li></ul> | The patch path in NFR-001 is shown only in config. The PR base is unrelated history. | As in iteration 3 (gate merge condition 1): <ul><li>Merge or rebase onto `origin/main` before opening the PR.</li><li>Set `release` `timeout-minutes: 30`.</li><li>Record the real durations after the first run.</li></ul> |
| ARCH-14 | medium | NFR-011 | <ul><li>Unchanged: `assets/ASSETS.csv:6` still says "LICENCE TO BE CONFIRMED".</li><li>Status: needs_validation. The missing fact is TartuNLP's terms for synthesised output. The safe check is that the owner reads them and records a decision.</li></ul> | Unchanged (gate merge condition 5). | <ul><li>The owner records a human decision on the licence.</li><li>Then remove the "to be confirmed" text.</li></ul> |
| ARCH-15, ARCH-16 | medium | SMB-MNT-4; NFR-003/FR-019 | <ul><li>Unchanged:<ul><li>`ADR-002` still says "Known gap: voice lines are silent" (line 32) and "TartuNLP speech: blocked here" (line 22).</li><li>There is no voice manifest (`ls assets/voice \| grep -c manifest` printed 0).</li></ul></li><li>The human limited iteration 4 to UX-17 and UX-18 (decision 9912FDD1), so this is not a regression.</li></ul> | As in iteration 3. | As in iteration 3. |
| ARCH-17, 18, 19, 5, 6, 7, 8, 11, 12, 13 | low | as in iteration 3 | <ul><li>Unchanged:<ul><li>`ci.yml:48` runs `python` with no setup step.</li><li>`main.gd:9` still has `VOICE_EXTS := ["ogg", "wav", "mp3"]`.</li><li>There is no `.github/CODEOWNERS`.</li></ul></li><li>File sizes grew: `core.gd` from 1243 to 1267 lines, `ui.gd` from 772 to 822, and `world.gd` is now 463 (SMB-MNT-5, tracked as CODE-1).</li></ul> | As in iteration 3. | As in iteration 3. These are tracked follow-ups. |

## Rework items assigned to this role (iteration-3 gate)
None. Gate items 1 (UX-18) and 2 (UX-17) belong to the developer and the UX reviewer. The architectural side of
both items checks out:
- **Boundary:** `src/core` still does not depend on `src/game`.
  - The three new core methods are small, headless queries or commands: `arrive_on_foot`, `travel_state` and `horse_location` (`core.gd:548-569`).
  - The place geometry stays in the 3D layer, so NFR-013 holds.
  - The math and horse gate is not bypassed: mounting still needs `horse_location == location` (`core.gd:903`).
- **Dependencies:** none added (NFR-002).
- **Collision:** done without Godot physics (E70BD02F). It is deterministic, and it is tested headless in CI by the existing unit runner (`ci.yml:40`).

## Architecture assessment
- **Simplest architecture?** Yes. It is still one portable exe, one runtime component, and no server, database or container.
  - Hand-rolled rectangle collision (about 60 lines) instead of `CharacterBody3D` and `StaticBody3D` is the smaller choice here. The world is flat, the obstacles are axis-aligned boxes, and the shapes come from the same call that draws them.
  - It also keeps the physics engine out of the upgrade surface. A change to Godot's 3D physics backend cannot break walking.
  - The cost is a convention that nothing enforces (ARCH-20).
  - What could be removed: the `.mp3`/`.wav` probing (ARCH-18) and Python in CI (ARCH-17). Both are unchanged.
- **Patch blast radius:** unchanged.
  - A Godot CVE touches 1 pinned component (`ci.yml:16`) and 2 runner images. There are no base images, and the actions are pinned by SHA.
  - The path is Renovate PR, then `test` and `scan`, then automerge, then `release`, with no manual step.
  - The worst case is 75 min by timeouts, and the path has never run (ARCH-4).
- **Dependency budget:** 0 npm packages and 1 runtime component, against NFR-002's ceiling of 15. No change.
- **Data flow:**
  - The input path is: `main._process` calls `_farm_walk`, which calls `world.walk` and then `core.arrive_on_foot`.
  - The farm has a walking mode and a menu mode (61756DE9). This solves the clash between `ui_*` and `move_*` without editing the shared input actions that NFR-003 relies on.
  - The new `menu` action is in `project.godot`, so it can be remapped centrally.
  - Location semantics after leaving a place are loose (ARCH-22).
- **Failure modes:**
  - The step is capped at 0.05 s, so the character cannot tunnel through a wall, even with a large frame delta.
  - `BOUNDS` clamps the character inside the world, so it cannot fall out.
  - Trees are placed with a fixed seed (`world.gd:400`), so the colliders are reproducible.
  - Walking is ignored during trips and while mounted.
- **Statelessness (RUN-6):** not applicable in the server sense. `walk_pos` is transient, and only `location` is saved. On load, the character is placed on the place's `SPOT`.
- **Upgrade path and EOL (MNT-6):** unchanged and adequate. The test runner now runs on the first `_process` frame, a documented SceneTree API (`RUNBOOK.md` updated), and nothing new is engine-version-specific.
- **Traceability:**
  - Every change traces to UX-17 or UX-18 and to decisions E70BD02F, 61756DE9, 25C2C4AE and BEB2F419.
  - The collision model deserves an ADR (ARCH-20).
  - ADR-002 is still stale (ARCH-15).

## Strengths worth keeping
- The colliders are registered by the same call that draws the mesh, so what is seen is what blocks. There is one source of truth for each shape.
- The scene tests drive real `InputEventKey` and `InputEventJoypadButton` events through the viewport and the real `World`. They were red before the fix and close the TRACEABILITY gap that let UX-17 pass two gates.
- The core changes are additive. Every existing facade method kept its behaviour, and the locked acceptance tests are untouched and green (114/114).
- The jump fix (Pause set to `FOCUS_NONE` on the ride) keeps Space and A as `ui_accept` everywhere else. That is the less invasive option, and it does not degrade NFR-003.

## Summary
Iteration 4 adds the walking character with colliders, a walk and menu mode on the farm, and the jump and pause focus
fix. It does so without a new dependency, runtime or CI component, and without breaking the core/game boundary. The
blast radius and dependency budget are unchanged. Lint, the 46 unit tests and the 114 game acceptance tests are green
here, and the lock is intact.

There are no critical or high findings, so the verdict is pass.

New lows:
- **ARCH-20:** the `_solid()` convention is not enforced and has no ADR.
- **ARCH-21:** the layout constants are duplicated.
- **ARCH-22:** the location stays at the last place after the character walks out of it.

Carried over, outside this iteration's human-limited scope:
- ARCH-4 (medium): the PR base is unrelated history, CI has never run, and the worst case is 75 min.
- ARCH-14 (medium, needs_validation): the voice licence.
- ARCH-15 and ARCH-16 (medium).
- The lows.

REVIEW_DONE: architecture — verdict=pass, critical=0, high=0
