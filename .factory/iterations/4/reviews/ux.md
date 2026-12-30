# UX review, iteration 4 (Mustangimaa)

Type: desktop game (Godot 4.8), no web interface, prototype_sha256 = none. There is no prototype to compare, so there is no prototype table. The UI review is a skipped stub (decision 712621C3), so the UI-routed manual checks are done here.
Method: ran the game windowed (1920x1080 render) from a throw-away copy of the project, driven by scripts with real key events. Screenshots, scripts and logs are in `ux-screens/` (`walk.gd`/`walk.log`, `ride.gd`/`ride.log`, `gate.gd`/`gate.log`). The project copy and its test saves were deleted after the run (merge condition 4: `ux-screens/work` is gone).

## Iteration-3 high findings: re-checked

| Item | Result | Evidence |
|---|---|---|
| UX-17 / FR-004 AC-1: arrows, WASD and the gamepad walk a visible character, third-person camera follows | PASS (keyboard). The gamepad was not run (no device). | Each of right/left/up/down and D/A/W/S held 0.5 s moved the character about 2.5 m the right way, with no menu focus (`walk.log`). `01_farm_start_7_9.png`: character visible, camera behind. |
| FR-004 AC-3: collision walk, no walking through buildings and fences, no falling out | PASS | 24 walks of 2 s from 6 start points in 4 directions. None ended inside a collider (`blocked_at_end=false` every time). The character stops at the stable wall (y 1.9), the paddock fence (y 6.5) and the arena fence. It stops against the visible gate posts: `03_at_paddock_fence_or_gate.png`, `04_at_stable_wall.png`, `05_at_arena_fence.png`. Edge-of-world not walked in full; the dev unit test covers it. |
| FR-004 AC-2: "Kuhu lähme?" walks, no teleport (3-6) | PASS | Trip to the paddock: character at the yard hub mid-trip (-9.5, 12), ends at (-2, 4) in the paddock (`27_trip_mid.png`). |
| UX-18 / FR-014, FR-013: Space and gamepad A only jump on the ride | PASS (Space). Gamepad A not run. | 18 jump taps in a 3-4 ride and 20 in a 7-9 ride: 0 screen changes, 0 pauses, 3 stars both times (`ride.log`). Focus on the ride screen is `none`. Esc still pauses (`pause_*.png`). |
| UX-19: first focus after a ride | PASS | Space pressed as the ride ends does nothing (screen stays `ride`). After 1.2 s the focus is "Sõida uuesti" (`08_result_focus_7-9.png`). |

## New observations in the walking feature

### UX-20 (medium) FR-004 AC-2, SMB-UX-2: misleading message and wrong buttons when the player walks to a place without the horse
Walking into a zone sets the location but the horse stays in the stall (by design). The panel then shows the arena menu with "Istu selga" (mount) and "Vii hobune talli" although the horse is in the stall. Pressing "Istu selga" gives "Selga saab istuda treeningväljakul või niidul." (`mount.place`) while the child stands in the arena (`02_mount_refused.png`, `gate.log`: `loc=arena horse_loc=stall`, `reason=place`). The message is wrong here. A 7-9 child cannot tell what to do next, and the text is read aloud.
Fix: show the mount button only when the horse is at the place. Otherwise show a "Too hobune siia" action, or give a reason that fits ("Hobune on tallis. Too ta siia."). Do the same for "Vii hobune talli" (hide it when the horse is already there). New text needs a voice line (FR-019 AC-4).

### UX-21 (medium) NFR-003, FR-019: walk mode and menu mode have no visible or spoken cue
The farm starts with no focus. The arrows walk until Tab (or gamepad Y) moves focus into the menu, and WASD or B goes back (`walk.log`: after Tab `walk_allowed=false`, after W `walk_allowed=true`). Nothing on screen or in the voice says so. It is documented only in `JUHEND.md`. A keyboard-only player (a parent, or a 7-12 child) who presses an arrow key cannot see the panel buttons being used, and has no way to find Tab. The focus ring only appears after Tab. Mouse users are not affected: a click on the farm releases the focus.
Fix: a small icon-plus-text hint on the farm ("Tab: menüü" / "WASD: kõnni") with a voice line, shown at least the first time. Show the mode (walking or menu) in the panel. This also helps screen-reader-like use through the read-aloud voice.

### UX-22 (low) place label and actions go stale while walking
Between zones (in the yard) the panel keeps the last place name and its actions. In `27_trip_mid.png` the character is mid-yard and the panel says "Tall" with stall care buttons. This is not wrong for the stall, but the heading does not follow the character.
Fix: show a neutral "Õu" heading or the stall actions only inside the zone.

### UX-23 (low) result screen: star labels wrap away from their stars
On "Rada on läbi!" the stars and labels wrap as `★ Aja täht ★ Puhtuse täht ★` and then `Tuju täht` on the next line (`08_result_focus_7-9.png`). The third star appears to belong to "Puhtuse täht". Fix: one row per star, with the star next to its own label.

## Carried-over items (not re-tested this round, no code change seen in the dev report)
- UX-11 (medium): the farm panel is cut off at 1920x1080 ("Toit", "Maiused", "Vii hobune talli" are partly hidden below the fold; a scrollbar exists). Seen again in `01_farm_start_7_9.png`. The panel is also a third of the screen width.
- UX-10 (medium) age buttons without pictures (FR-002 AC-4): the button list in `walk.log` still shows text-only age buttons ("3-4 aastat" ... "13 aastat ja rohkem"). Likely still open.
- UX-7, UX-6, UX-9, UX-13, UX-14, UX-15 (low to medium): not re-run.

## Not covered, stay as manual release checks
Gamepad (walking, Y menu, A jump), real-mouse hover read-aloud (FR-019 AC-2), listening to the voice and sounds, NFR-008 frame rate, Windows 10 smoke. The synthetic key events used here prove the logic, not the physical devices.

## Security UX
No change in this round. No new dark patterns. The parent gate, delete confirmation and reminder are as in iteration 3.

## Verdict
Both iteration-3 highs are fixed and verified by playing the game. The remaining items are medium or low. There is no open critical or high UX finding.

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
