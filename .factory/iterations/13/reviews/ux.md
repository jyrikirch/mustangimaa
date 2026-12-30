# UX review, iteration 13 (Mustangimaa): small camera round, requirements version 6

Build reviewed: the delivered `Mustangimaa.exe`, SHA-256 `9c171b15…1bedc02` (checked with `sha256sum`).
Type: desktop game (Godot 4.8), no web interface. `SIGNOFF.json` has `prototype_sha256=none`, so there is no prototype table and
the hash script was not run.

**Verdict: pass. critical=0, high=0.** UX-47 is fixed: with something behind the character it is now seen from over the shoulder,
with the way ahead and the horizon. Two new low findings (UX-49, UX-50).

## Method and limits
- Read the developer report, the game and unit-test diff since `820c906`, the walking instructions in `JUHEND.md` and the previous
  gate verdict (it asks for UX-47 and the 3.3 s case to be taken along).
- Ran the exe's own data (`--main-pack`) with `ux-screens/walk.gd` to `walk4.gd`: real arrow key events, a throw-away save,
  the debug hook to put the character at places.
- Not done: playing the exe as a program, physical keyboard or gamepad, listening (no sound changed), screen reader, riding and
  getting off (CODE-47 is left to the developer's test and the code review).
- The `e_wall*.png` pictures are misnamed: they are standing places by the arena jumps, not by walls.

## Personas and key tasks
| Persona | Tasks touched by this round | Result |
|---|---|---|
| Small child (3-6) | walk about, stop with the back against a tree, wall or fence, walk on | can be completed |
| School child (7-12), youth (13+) | same, steering by what is on screen | can be completed |
| Parent | read the walking instructions | unchanged and still true |

## What I checked
- **Back to a wall or a tree** (stable, barn, silo, the conifer of iteration 12's picture): the camera is 1.7 m away, tilted 28°,
  with the horizon in the picture (`b_tree.png`, `g_building0.png`, `g_building1.png`). Before: 66°, only grass and hair.
- **Step to the side from there:** the character stayed in the picture in every case (`g_building2_left.png`).
- **South fence** (the 3.3 s place): the camera looks over the fence, character seen (`c_fence.png`).
- **Random walks:** seed 5 (the walk of iteration 12): chest out 13 of 9092 frames, at most 0.37 s (was 212, 3.3 s).
  Seeds 11 and 23: at most 0.20 s and 0.33 s; head out at most 0.10 s. Never looked down more than 30°.
- **Menu panel:** the head was behind it for one frame in the seed 5 walk.
- **No traps:** every place where the character can stand can be walked to from the stable (flood fill, 0.25 m steps, 0 unreachable),
  so the wider body (50 cm) and wider tree stops closed no passage.
- **Text and controls:** none changed, so SMB-UX-1, SMB-UX-2 and SMB-UX-4 are not affected.

## Findings

### UX-49 (low, needs_validation) FR-032 AC-5: the character stops well short of the trunk of the low conifers
- Seven conifers inside the farm now stop the character 1.5 to 2.05 m from the trunk's axis in each direction of a square, plus its own
  50 cm. Walking straight in, it stopped 2.20 m and 2.55 m from the middle of the trunk (`i_conifer1.png`, `i_conifer2.png`).
- From behind there is open grass between the character and the trunk, and the branches look higher than the head. A child may
  read it as being stuck on nothing. AC-5 says there are no invisible obstacles on free ground.
- Low: the tree is visible, any other direction works, and nothing is blocked off.
- **Fix:** ask the human to walk into one. If it feels wrong, make the stop narrower (e.g. to where the branches are below head
  height) and let the camera, not the character, keep out of the branches.

### UX-50 (low) UX-47: the new test silently skips two of its three named places
- `test_with_the_back_to_something_the_way_ahead_is_seen` in `tests/unit/test_farm_walk.gd` lists (-2.8, 28.6) and (-61.8, 33.1) as
  places where the character was lost. `can_stand` is false at both now (checked on the exe: `walk.gd` prints "cannot stand"), and
  the loop does `continue`. Only the count of all places (`stood > 20`) is checked, so these two are not covered.
- The behaviour there is good: I moved each forward to the nearest standable point (1.7 m and 0.05 m) and it passed.
- **Fix:** move the two places to standable points and fail the test if a named place cannot be stood on.

### UX-48 (low, needs_validation, carried over) NFR-003: the camera movement cannot be switched off
- This round adds to it: right behind the character the picture widens from 60° to 72°, and beside a tree the camera can jump by
  up to about 2 m (2 to 5 jumps over 1.5 m in each of my walks of 3 to 5 minutes).
- **Fix:** as before, only if the human or a child finds it unpleasant.

## Closed
- **UX-47** (steep view of the head; the 3.3 s case): fixed, see above.

## For the human's trial (not findings)
- Against a wall or tree the back of the head is large in the middle of the picture. The way ahead is seen above and beside it.
- Stand with the back to a tree and step aside: is the close view and the pull back pleasant?

## Still open from earlier iterations (not rechecked)
- **UX-21 (medium):** walking mode and menu mode have no on-screen or spoken cue.
- **UX-7, UX-9, UX-15, UX-22, UX-25, UX-44, UX-45, UX-46 and the rest of UX-35 (low).**

## Not covered: manual release checks
Physical gamepad, the exe on an unlocked screen in full screen, Windows 10/11, USB stick, second PC, and whether a child finds the
camera comfortable.

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
