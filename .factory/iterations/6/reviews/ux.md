# UX review, iteration 6 (Mustangimaa): requirements version 2, the new graphics

Tree reviewed: commit a2bfc04 plus the uncommitted iteration-6 changes.
Type: desktop game (Godot 4.8), no web interface. `signoff-hash.sh mustangimaa` gives `requirements_sha256=3283364a...` and
`prototype_sha256=none`, as in `SIGNOFF.json`. There is no prototype table. The approved sample pictures are a look reference,
and the user judges the look (NFR-015).

**Verdict: pass. critical=0, high=0.** Nine medium findings are open. UX-28, UX-29, UX-31 and, with many awards, UX-6 miss part of a signed-off acceptance criterion.

## Method and limits
- Read the changed UI and view code, the diff of `ui.gd`, `main.gd` and `JUHEND.md`, and the developer report.
- Ran the real game at 1920x1080 through `src/tools/stage.gd` on a throw-away save folder. Scripts and 28 screenshots are in
  `ux-screens/` (`shots.mjs`, `shots2.mjs`). The scripts drive the logic facade, so they do not prove physical keyboard, mouse or
  gamepad input, and nothing was heard. Motion was judged from still frames only.

## Personas and key tasks
| Persona | Key tasks walked | Result |
|---|---|---|
| Small child (3-6) | name horses, care, switch horse, gate maths, ride and jump, result | can be completed; UX-20, UX-28, UX-30 |
| School child (7-12) | walk the farm, maths, courses, result, cabinet | can be completed; UX-6, UX-20, UX-29 |
| Youth (13+) | harder maths, meadow | gate shown; meadow ride seen only in the developer's picture 12 |
| Parent | first start, settings, four profiles, guide | can be completed; UX-25, UX-27 |

## Checked and good in this iteration
- **UX-11 fixed** (FR-035 AC-1, AC-3). The new-player form and the stall panel fit without scrolling in lower case, upper case and
  cursive (`02`, `04`, `05_*`; content height equals view height). The panel is 470 to 478 px wide.
- **UX-23 fixed.** Each star sits beside its name (`17`).
- **UX-24, UX-26 fixed** in `JUHEND.md`. The guide also explains the three graphics levels in plain words.
- The character and horse no longer sit behind the menu (FR-035 AC-2). Top messages have a dark outline (AC-4).
- The result screen focuses "Sõida uuesti" (`17`). The age error and name error stay under their fields.

## Medium findings

### UX-27 (medium, new) FR-029: on the farm the pause button is now a bare "play" triangle
`ui.gd:621` passes an empty text key, so the button shows only `menu/continue` (▶). The word "Paus" was there before this
iteration and is still there on the ride screen (`04` compared with `14`). ▶ means "start" or "continue". This button is the
mouse user's way to "Vaheta mängijat" and "Välju". A parent looking for the exit may not find it; a child may press it
expecting to play. The name is only in a hover tooltip.
**Fix:** draw a pause icon (two bars), and keep the word "Paus" if it fits beside the gear and place name.

### UX-28 (medium, new in this report) FR-005 AC-2, FR-006: nothing shows which horse is chosen
AC-2 asks for the name on the stall sign **and beside the horse's bars**. The sign is there; the panel shows only the place
("Tall"). After "Vaheta hobust" the screen does not change: `26_selected_first.png` and `27_selected_after_switch.png` show
`selected=h2` and then `h1` with the same panel, camera and horses. A child cannot tell whose bars these are or which horse
"Toit" will feed. The acceptance test for AC-2 is titled and written for the stall sign only. The code before this iteration did
not show the name either.
**Fix:** put the chosen horse's name (and a small pony or horse picture) above the five bars. No new voice line is needed for a
name. Optionally mark the chosen stall sign.

### UX-29 (medium, new in this report) FR-015 AC-1: the result screen has no fault count
AC-1 asks for time, **number of faults** and stars. `_result()` (`ui.gd:852-864`) shows time and stars only (`17`). The count
("Vead 2", `16`) disappears when the ride ends. The logic already returns `faults` (`core.gd:999`). Carried from earlier code.
**Fix:** add `ride.faults` and the number under the time, and read it aloud with the result.

### UX-30 (medium, new in this report) FR-010 AC-3, G-1: the answer pictures for ages 3-6 are dots about 10 px wide
In `11_gate_small.png` the three answers are large empty tiles with tiny dots in the top edge. A 3-year-old has to count and
compare these specks, and one, two and four look much alike. Unchanged since iteration 3.
**Fix:** draw large dots (or the item itself) spread over the tile in the generated number pictures, in rows of at most five.

### UX-20 (medium, carried, widened) FR-004 AC-2, SMB-UX-2: actions offered when the horse is not there
- On foot in the meadow the panel offers "Istu selga" and "Vii hobune talli" (`18`).
- **New evidence:** walking back to the stable while the horse is in the arena shows all eight stall buttons beside an empty
  stall (`19`). `begin_care`, `feed` and `fill_water` then return `false` (`core.gd:705-772`) with no text or voice, so pressing
  "Harja hobust" or "Toit" does nothing at all.
**Fix:** when the horse is elsewhere, replace those buttons with one picture button that brings it back, plus a short spoken line.

### UX-31 (medium, new in this report) FR-004 AC-2: "Kuhu lähme?" offers only the stable and the paddock
The criterion names four places. `ui.gd:658` leaves out the arena and the meadow, so no button takes a 3-6 year old there
without the horse (`04`, `10`). Leading the horse from the paddock works, so riding is not blocked. The developer reported this
as found and not changed. My iteration-4 pass for this criterion covered the paddock only.
**Fix:** add the two places (picture and voice line exist), or ask the user to change the criterion.

### UX-21 (medium, carried) NFR-003, FR-019
Walking mode and menu mode (Tab, gamepad Y) still have no on-screen or spoken cue.

### UX-10 (medium, carried) FR-002 AC-4
The age buttons are text only (`02`).

### UX-6 (medium, carried, now shown to lose information) FR-017 AC-4
The cabinet is a timed one-line message. With all nine awards it is 3550 px wide on a 1920 px screen and starts at x=-815, so
about half of the awards are never visible (`28_cabinet_nine_awards.png`).
**Fix:** a panel with one row per award and a close button.

The gate should decide whether to accept the criterion gaps (UX-6, 28, 29, 31). I rate them medium, not high, because the child
can still finish each task. None of them was introduced by the new graphics.

## Low findings

### UX-32 (low, new) FR-005 AC-2: long horse names run over the stall boards and each other
Signs are new in this iteration. `Label3D` has no width limit (`world.gd`, `_show_name`). Two 20-letter names overlap into one
unreadable line (`23`, a worst case with "W"). **Fix:** shrink the text to the board width, or wrap to two lines.

### Carried
- **UX-13:** the name error shows twice (top message and field box, `02`, `03`). Top messages also stay over the next screen
  ("Hästi tehtud!" over the settings title, `21`).
- **UX-14:** first focus is "Loe ette" on the new-player form (`01`), not the name field.
- **UX-7, UX-9, UX-15, UX-22, UX-25:** unchanged.

### For the user's NFR-015 decision (not findings)
- At the stable, dark coats sit in shade and are small (`03`), which is where the child picks the colour.
- The glowing rail turns pale yellow on pale sand (`15`). It is visible, with less contrast than the red and white rail.
- On the ride the rider covers the middle of the next obstacle; the posts stay visible.
- Developer-reported: after a refusal the horse appears 12 m back at once; the 3-6 jump looks slow.

## Errors, accessibility, translation, security UX
- Errors are plain Estonian, show no internals and are recoverable, apart from the silent buttons in UX-20.
- All new visible text comes from text keys; the guide's additions are Estonian. No time limit was added. No dark pattern.

## Not covered: manual release checks
Physical gamepad, real-mouse hover read-aloud, listening to voice and sounds, the minimum PC, Windows 10/11 smoke, USB stick,
second PC, and the moving picture (NFR-015).

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
