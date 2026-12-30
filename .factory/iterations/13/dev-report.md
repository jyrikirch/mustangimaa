# Dev report: iteration 13 (requirements version 6, small camera round)

## Summary of changes
- **With a tree or a wall behind it, the character is now seen from over the shoulder**, with the way ahead and the horizon. The view never looks down
  more than 32° (before: 66°).
- **The 3.3 s case is found, explained and fixed.** In about 87 minutes of free walking the head was out of the picture for at most 0.07 s and the chest for
  at most 0.33 s. In the reviewer's own walk one case of 0.4 s remains.
- **Getting off the horse close by**, the view is there at once.
- **All 314 locked tests pass** (258 game, 56 static). No locked test stood in the way.
- **Game hash of exe, pictures, video and speed:** `a40f5fb12503f7faf134212424801203bf1f2085bbedd36b86f10fa2066b0b24`.
- **Still open:** the speed was measured with the screen locked again.

## Rework items addressed
| Finding | What changed | Evidence |
|---|---|---|
| UX-47 | The nearest place of the camera is 35 cm behind the character and 1.62 m high, no longer over the head. There the picture is wider (72° instead of 60°) and tilts by 32° at most | `test_with_the_back_to_something_the_way_ahead_is_seen`; numbers and pictures below |
| Character out of the picture (3.3 s) | See "The 3.3 s case". Close to the character the camera also follows more tightly, so a step to the side no longer leaves the picture | The same test, with the reviewer's places; numbers below |
| CODE-47 | `world.gd` remembers whether the last picture was the walking view; if not, the view begins without a glide | `test_getting_off_close_by_the_view_does_not_fly` at 2, 5 and 20 m; film of the exe, near and far |
| CODE-48 | `follow_camera.gd` has one function for the ride and one for walking. The hidden `lag` switch is gone | Lint, locked ride tests; all 16 pictures and the video still look the same |
| ARCH-48 | In part: the walking view has its own function in `world.gd` and gets one `cut`. The rest of the state stays, as the reviewer advised | - |
| Sentence about the benchmark | Corrected in the report of iteration 12: its view "farm" walks in a circle | - |

**Why this way:** it is one rule for walls, trees, fences and horses. See-through trees would need new shaders and would not help at walls. A sideways
camera would still have the trunk in front of the character.

**What it needed:** room for the camera between wall and character.
- The character now keeps 50 cm from everything solid instead of 35 cm.
- The stops of the barn, the silo, the well and the sides of the stable are adjusted. In front of the horses it comes as near as before.
- One kind of conifer has branches down to 1.4 m. The character now stops at them and no longer walks in under them.

## The 3.3 s case
- **Place:** (-61.8, 33.2), pressed against the south fence of the farm, with a tree just outside behind the camera. I repeated the reviewer's walk with
  the same random numbers and got the same 212 frames and 3.3 s.
- **Cause:** the camera was held 0.9 m behind the character, and the tilt was set to keep the point at 1.2 m in the picture. The head was there, but the
  chest was cut off for as long as the key was held.
- **Why I had not found it:** I measured at 1.1 m, the reviewer at 1.0 m. That was enough to miss it. Now both the game and my measurement use 1.0 m.

## Measured before and after
The same script and the same random numbers on both games: 10 free walks of 300 key presses over the whole farm (about 157 000 frames), and the back to
every solid thing on the farm from four sides, standing and then stepping to both sides (about 65 000 frames).

| | Before | After |
|---|---|---|
| Free walks: head out of the picture | 0.57 %, at most 1.20 s | 0.01 %, at most 0.07 s |
| Free walks: chest out of the picture | 0.81 %, at most 1.13 s | 0.13 %, at most 0.33 s |
| Free walks: looking down over 35° | 1.34 % | 0 |
| Free walks: horizon not in the picture | 1.78 % | 0 |
| Free walks: something in front of the head | 0.11 %, at most 0.77 s | under 0.01 %, at most 0.20 s |
| The reviewer's own walk: chest out | 212 of 9092 frames, at most 3.3 s | 13 of 9092 frames, at most 0.4 s |
| Standing with the back to a thing: over 35° | 195 of 715 places (27 %) | 0 of 708 |
| The same: something in front of the head | 23 of 715 | 0 of 708 |
| Stepping sideways from there: chest out | 0.92 %, at most 0.87 s | 0.05 %, at most 0.17 s |
| Fastest tilting | 50° a second | 50° a second |
| Biggest jump of the camera in a frame, free walks | 2.5 m | 2.1 m |
| Jumps over 1.5 m, free walks | 8 | 21 |

**What got slightly worse:** the last row, one such jump in about 4 minutes of walking. It happens where a tree comes between camera and character.

**Inside models:** in 221 000 frames the camera came within 12 cm of a surface 13 times: 3 times a building, 10 times a tree. While fixing this I
found that at the back wall of the barn the camera first stood in the planks; that is corrected, and
`test_the_camera_fits_between_a_wall_and_the_character` checks over 300 places along all buildings.

## What I saw
**In the exe's own film** (final exe, real key and mouse messages, window of 1280 × 720, 30 frames a second):

| Walk | Seen |
|---|---|
| Along the south fence, past trees, against the fence with trees behind, steps to both sides | Character and horizon always there. Passing right beside a trunk, the camera comes close for under a second |
| Round silo, barn and windmill; against the barn wall and away again; round the arena, paddock and stable; a pause with the key held | As in iteration 12 |
| Getting off near the horse and far from it | The view is there at once |
| Leading the horse to the paddock and back | On the way back the horse is big in the lower half of the picture for a moment, with the character visible behind it |

**The same eleven places before and after** (tree, bush, farm fence, barn, silo, windmill, back and front of the stable, well, low conifer, paddock
fence): standing, 0.3 s and 1 s after a step to the side. "After" comes from the data in the final exe, run by Godot, because the exe itself cannot put
the character anywhere. "Before" comes from a copy of the old game.
- **Before:** at seven places the picture was only ground and hair. At the windmill it looked down less, but also without the horizon.
- **After:** all eleven show the character, the way ahead and the horizon.
- **At a bush and at fences** nothing changed; the camera looks over them.

I did not record the sound again; nothing about sound has changed. Brushing and the gate question were not filmed again; the locked tests cover them.

## Test results (paste summary lines)
All after the last change to the game.
- Lint: `checked 70 scripts, 0 with errors`
- Unit: `==== Unit tests: 116 tests, 0 failed checks ====`; release rules, hashes, workflow, scripts: `tests 7, pass 7, fail 0`
- Acceptance (game): `==== Acceptance summary: 258 tests, 258 passed, 0 failed ====`
- Acceptance (static) with the final exe, speed and pictures: `tests 56, pass 56, fail 0, skipped 0`
- Exported game, delivered exe: `==== Exported game: 1254 texts, 80 screens looked at, 0 faults ====`, `The exe starts and ends without an error.`
- `%APPDATA%` check: nothing written. Voice check: 0 silent placeholders. Lock: 45 of 45 OK
- Security scan: `SCAN COMPLETE: findings=1 blocking=1`, `TRIAGED` (the known false positive)
- npm audit: does not apply (no npm manifest); not run again
- JUnit results written to `results/acceptance-api.xml` (static) and `results/acceptance-ui.xml` (game): yes

## Speed on the reference PC (1920 × 1080, 10 s per view, average frames per second)
| View | madal | keskmine | kõrge |
|---|---|---|---|
| farm (walks in a circle) | 188 | 103 | 75 |
| horse close | 192 | 109 | 79 |
| pony course | 209 | 112 | 88 |
| jump | 198 | 116 | 89 |
| meadow course | 188 | 96 | 68 |

Start screen after 5.6 s (limit 15); the limit of 30 applies to "madal". Nothing else of mine was running. **The screen was locked**, so measure once
more with it unlocked before a yes.

## Where the results are
`C:/Users/jyrik/Claude/mustangimaa-valjund/`: `Mustangimaa.exe` (173 MB, SHA-256 `9c171b15…1bedc02`), `bench.json`, `pildid/`. The game was not open, so the
exe is replaced under its own name. `save/` and `mustangimaa.log` are unchanged (compared by hash). I looked at all 16 pictures: 15 and the video are the
same as in iteration 12, bit for bit; picture 16 shows another temporary folder.

## What the human should try
1. Walk about freely, also close to trees and along the walls, and stop there. Can you always see where you are going?
2. Stand with the back to a tree or a wall and step to the side. Is it pleasant that the camera comes so close?
3. Get off the horse near the start of the course and far down it.
4. The points of iteration 12: is the turning calm enough, and is the chewing right by distance?

## Known limitations
- The chest can still be out of the picture for 0.3 to 0.4 s, when the character steps aside while the camera is right behind it. The head was gone for
  at most 0.07 s.
- Right in front of a wall or a tree the back of the head is large in the picture.
- Beside a tree the camera can jump by up to about 2 m.
- The character stops 15 cm earlier at walls, fences and trees than before, and up to about 1.9 m earlier at the conifers with low branches.
- No physical gamepad, no second PC and no Windows 10 were used. All other open findings are left as asked.

## Process problems
- **Blocked commands:** three, all by the guard. (1) Locked tests together with a log of my measurement in one command; I ran them separately. (2) A command
  that made a changed copy of a scratch script with `sed`; I used Edit. (3) A clean-up of my scratch folder in one command with a look at the decision
  log; I ran it separately. Nothing was changed by the blocked commands.
- Project files were changed only with Write and Edit. Scratch scripts were also changed through the shell.
- I made all outputs once, then found the fault at the back of the barn and made them all again. Only the last ones were delivered.
- I closed no programs. Nothing was downloaded by me; the security scan may fetch its own rules. Nothing was committed or pushed.
  `release/approvals.json` has no records. The user folder was taken out of the paths in `acceptance-api.xml`.
- Decision recorded: C68B9399.

## Dependencies added or removed (link to ADRs)
None.

DEV_COMPLETE: 314/314 acceptance tests (258 game, 56 static)
