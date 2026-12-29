# UX review, iteration 14 (Mustangimaa): last small fix round, requirements version 6

Build reviewed: the delivered `Mustangimaa.exe`, SHA-256 `293259c9…a7b12390c` (checked with `sha256sum`).
Type: desktop game (Godot 4.8), no web interface. `SIGNOFF.json` has `prototype_sha256=none`, so there is no prototype table and
the hash script was not run.

**Verdict: pass. critical=0, high=0. No new findings.** Both faults the human would have met are gone: a trip by button walks round
things, and the view turns gently when walking begins right after brushing. UX-50 is closed.

## Method and limits
- Read the developer report, the diff of `src/` and `tests/unit/` since `9e4c867`, and the previous gate verdict (it gives UX-50 and
  UX-49 to this round).
- Ran the exe's own data (`--main-pack`) with `ux-screens/walk.gd`, `one.gd` and `care.gd`: real arrow key events, simulated mouse
  clicks on the game's buttons, a throw-away save, the debug hook to put the character at places.
- The brushing strokes were given through the game's logic, not with the mouse. The unit and acceptance tests were not run again.
- Not done: playing the exe as a program, physical keyboard or gamepad, listening (no sound changed), screen reader, riding.

## Personas and key tasks
| Persona | Tasks touched by this round | Result |
|---|---|---|
| Small child (3-6) | walk up to something, press a "Kuhu lähme?" picture; brush, then walk off | both can be completed |
| School child (7-12), youth (13+) | the same, also leading the horse by button | can be completed |
| Parent | read the walking instructions | no text changed |

## What I checked
- **Trips from against things, by mouse click** (CODE-51, FR-004 AC-2, AC-3, AC-8): two after holding an arrow key into a wall
  (stable back, barn) and 27 from right against other things, to all four places. All arrived in 3.0 s with the view to the north.
  The character was inside nothing. In one trip (to the paddock from about -55.9, -33.2) the straight line between two pictures
  (14 cm) clipped the margin kept round a thing; both ends were free, so this is not visible. In one trip the character was out of
  the picture for 0.17 s.
- **Routes from 4462 standing places hugging every thing:** none goes through anything.
- **Walking right after brushing** (CODE-50, FR-004 AC-4, AC-5): up, right, down and left, 0.1 s and 2 s after the last stroke. The
  first walking picture heads north, the view turns at most 3 degrees per frame at 30 frames a second (limit 4), the character
  walks within 2 degrees of the pressed screen direction, and it stayed in the picture.
- **UX-50:** the two places are moved to where somebody can stand, and the test now fails if a named place cannot be stood on
  (read in the diff).
- **Text and controls:** none changed, so SMB-UX-1, SMB-UX-2 and SMB-UX-4 are not affected.

## Findings
None new.

## Closed
- **UX-50** (the test skipped two of its three named places).

## For the human's trial (not findings)
- Walk into the back of the stable and press a place picture: the first moment shows the back of the head large, then the walk
  round the building.
- UX-49: walk into a low fir tree and see whether stopping that far from the trunk feels like being stuck.

## Still open from earlier iterations
- **UX-21 (medium):** walking mode and menu mode have no on-screen or spoken cue.
- **UX-49 (low, needs_validation):** the character stops well short of the trunk of the low conifers. The distance is unchanged in
  this round; not rechecked.
- **UX-48 (low, needs_validation):** the camera movement cannot be switched off.
- **UX-22 (low):** between places the panel keeps the last place. Seen again, with one consequence to add: the button of that last
  place is not offered, so a child who has walked out of the paddock has no paddock picture to press until another place has been
  entered (`held_left_paddock_west.png`). The code is unchanged in this round. Fix: between places, offer all four.
- **UX-7, UX-9, UX-15, UX-25, UX-44, UX-45, UX-46 and the rest of UX-35 (low)**, not rechecked.

## Not covered: manual release checks
Physical gamepad, the exe in full screen, Windows 10/11, USB stick, second PC, and whether a child finds the camera comfortable.

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
