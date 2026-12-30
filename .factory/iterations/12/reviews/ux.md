# UX review, iteration 12 (Mustangimaa): requirements version 6

Build reviewed: the delivered `Mustangimaa.exe`, SHA-256 `29145af9…a51d81b` (checked with `sha256sum`, as in the developer report).
Type: desktop game (Godot 4.8), no web interface. `SIGNOFF.json` has `prototype_sha256=none`, so there is no prototype table and
the hash script was not run.

**Verdict: pass. critical=0, high=0.** Both things the human asked for work in my walk: the view turns behind the walking
character, and the chewing gets quieter with distance. Two new low findings (UX-47, UX-48).

## Method and limits
- Read the requirements (FR-004, FR-020, personas), the developer report, the diff area (`view_turn.gd`, `follow_camera.gd`,
  `place_sounds.gd`, `main.gd`), `JUHEND.md` and the previous gate verdict. The gate assigned no item to this role.
- Ran the exe's own data (`--main-pack`) with my scripts in `ux-screens/` (`walk.gd`, `walk2.gd`, `walk3.gd`), with real arrow
  key events and a throw-away save. The scripts stepped the game and moved the character by the debug hook for some places.
- Not done: playing the exe as a program, physical keyboard or gamepad, stick and D-pad, listening (chewing was read from the
  player's volume), screen reader, pause or settings in mid-turn (locked tests and the developer cover these).

## Personas and key tasks
| Persona | Tasks touched by this round | Result |
|---|---|---|
| Small child (3-6) | walk out of the stable, turn, walk back, tap and mash keys, walk along walls | can be completed; the view can end up looking down on the head (UX-47) |
| School child (7-12), youth (13+) | same walking, steering by what is on screen | can be completed |
| Parent | read the walking instructions in `JUHEND.md` | plain and matches what I saw |

## What I measured
- **Turning:** holding down from the stall turned the view from 90° to -90° while the character walked straight south; holding
  left then went straight east and the view settled behind (`b_down_4.png`, `c_left_3.png`). The horizon stayed level.
- **Mashing:** 12 short presses (left, right, down, up) moved the character 0.6 m and left it in the picture. No dead end.
- **Walls:** facing the barn, silo and windmill and then stepping sideways, the character stayed in the picture in all 273 frames
  (`h_wall_13_3.png`).
- **Chewing:** 70 % at 5 m, 31 % at 10 m, 8 % at 15 m, silent at 19 m and further. This matches FR-020 AC-8.
- **Controls and text:** the side panel and "Kuhu lähme?" buttons are unchanged, so the child can get to every place without
  knowing the direction. No on-screen text changed (developer report), so SMB-UX-2 and SMB-UX-4 are not affected.

## Findings

### UX-47 (low) FR-032 AC-7, NFR-003: with the back against something, the view looks down on the top of the head
- Standing with a tree trunk or wall behind, the camera is 2 m from the character and tilted 66° down. The picture is grass, the
  trunk and the top of the hair at the lower edge (`l_stand_field.png`, at (-2.8, 28.6)). The child cannot see where to go. It
  stays like this while the character stands. The same happened at (-62.3, 15.6) by the western edge.
- While the tilt catches up, the chest is below the picture: in two cases it was still outside 0.7 s after the key was let go. It
  was back within 5 s of standing.
- In a random walk of 150 key presses the chest was out of the picture in 212 of 9092 frames (2.3 %), once for 3.3 s in a row.
  The developer measured at most 1.1 s. I did not find the place of the 3.3 s case; a second walk of 240 presses had no case of
  1 s or more.
- Standing places tried over the farm in eight directions: chest not in the picture in 54 of 18712 (0.3 %), measured right after
  a cut.
- Low because it is rare, nothing is lost, and any step or a place button gets the child out. The developer report names it.
- **Fix:** next time the camera is changed, prefer a sideways offset or see-through obstacle over tilting past about 35°, so the
  horizon stays visible. Ask the human to try walking backwards into a tree or wall.

### UX-48 (low, needs_validation) NFR-003: the turning of the view cannot be switched off
- The view now turns up to 90° a second whenever the child walks another way, a half turn takes about 2 s. Some players get
  motion sickness or lose their bearings from automatic camera movement. The settings have no switch for it.
- The human asked for the turning and the requirements ask for no switch, so this is not a defect against them.
- **Fix:** if the human or a child finds it unpleasant, add one parent setting ("Vaade keerab kaasa", on by default).

## For the human's trial (not findings)
- Holding one arrow walks straight; the character does not go in a circle. To steer, let go and press again, or add a second key.
- With a gamepad stick, a nudge of more than 20° after the view has turned is read against the new view, so the turn can be
  sharper than the nudge. Worth trying with the real gamepad.

## Still open from earlier iterations (not rechecked)
- **UX-21 (medium):** walking mode and menu mode have no on-screen or spoken cue.
- **UX-7, UX-9, UX-15, UX-22, UX-25, UX-44, UX-45, UX-46 and the rest of UX-35 (low).**

## Not covered: manual release checks
Physical gamepad, listening, the exe on an unlocked screen in full screen, Windows 10/11, USB stick, second PC, and whether a
child likes the turning speed and chewing distances (A-13).

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
