# UX review, iteration 15 (Mustangimaa), requirements version 7

Build reviewed: the delivered `Mustangimaa.exe`, SHA-256 `092712ad...5a9d0` (checked with `sha256sum`; equals the developer report).
Type: desktop game (Godot 4.8), no web interface. `SIGNOFF.json` has `prototype_sha256=none`, so there is no prototype table and the
hash script was not run.

**Verdict: pass. critical=0, high=0.** The three things the human asked for can be done: buttons take a held click, a page shows
the controls, and a parent can choose resolution and the other graphics parts. Four new low findings.

## Method and limits
- Read the developer report, `ui_controls.gd`, `ui_graphics.gd`, `ui_focus.gd`, `ui_settings.gd`, `ui_overlay.gd`,
  `machine_settings.gd`, the diff of `ui.gd`, `main.gd`, `core.gd`, `quality.gd`, `JUHEND.md` and the previous gate verdict.
- Ran the exe's own data (`--main-pack`) with `ux-screens/walk.gd` and `walk2.gd`: injected key and gamepad button events, simulated
  mouse clicks held for 5 frames, a throw-away save, real display (3840 x 2160), stage window 1920 x 1080.
- Looked at the pictures in `ux-screens/`: start, controls (three letter styles), pause, graphics page (full screen on and off).
- Not done: real gamepad or physical mouse, resizing the real window (the stage does not own it), listening, screen reader, tests
  (not run again), small window sizes looked at.

## Personas and key tasks
| Persona | Task in this round | Result |
|---|---|---|
| Small child (3-6) | click a picture button, then walk with arrows | completed in the walk (every click acted) |
| School child (7-12), youth (13+) | find out the controls (start or pause, "Juhtimine"); go to the menu and back with Tab or Y | completed by mouse, keyboard only and gamepad only |
| Parent | gear, gate, "Graafika täpsemalt", change resolution or a part, window size, go back | completed; 2 clicks from settings to any choice |

## What I checked
- **Controls page:** opens from start and pause, Esc, B and "Tagasi" return. Fits without scrolling in all three letter styles.
  Keys read well and pictures have words beside them (nothing is told by colour alone).
- **Tab and Y:** lead into the farm menu and back, both ways.
- **Graphics page:** all 22 controls (29 with full screen off) are reached with arrow keys. Focus stays on the choice after the
  screen is rebuilt. The panel takes under half of the screen and needs no scrolling. Window choices and the note for full screen
  are clear. "Madal" restores a whole level with one press. Sizes beside the percentages follow the screen or window.
- **SMB-UX-2:** no new error messages; a choice that is not offered is not shown.
- **SMB-UX-4:** all new texts are keys in `i18n/texts.csv`; no literal Estonian text in the new pages.

## Findings

### UX-51 (low): focus does not return to the button that opened a page
Evidence (`walk.gd` output): Esc on the graphics page lands on `age_group|5-6` in settings (left column), not on
"Graafika täpsemalt" (right column). Esc on the controls page opened from the pause lands on "Jätka", not on "Juhtimine".
A keyboard or gamepad user loses the place (WCAG 2.4.3). Nothing changes by accident: choosing the current age group again is a
no-op (FR-026 AC-6).
Fix: on return from `graphics` or `controls`, focus the control that opened it.

### UX-52 (low): the riding text is not true for ages 3-6 on a course
`controls.ride_note` says "üles kiiremini, alla aeglasemalt". For the small groups up and down do nothing on a course
(`riding.gd` `input`: `not (on_course and small())`, as FR-013 AC-3 asks). Evidence: age 5-6 on the pony course, gait `trot` after
up and after down. A parent who reads the page to a child tells them something that does not work (FR-038 AC-3).
Fix: add to the note that on a course the small child's horse goes by itself, or show the note by age group.

### UX-53 (low): the explanations on the two new pages are not read aloud
`controls_speech()` holds only the eight action names, so `controls.ride_note` and `controls.care_note` are never heard although
their voice files exist. The graphics page has no speaker button, and with read-aloud on nothing is said when it opens
(`speaking()` was empty), so `graphics.advice` and `graphics.window_note` are not heard either (FR-019 AC-1, AC-3).
The settings page already behaves like this for its notes, and these readers are mostly adults.
Fix: add the two notes to `controls_speech()` after their action names; give the graphics heading a speaker with the advice.

### UX-54 (low): the gamepad "back" button is not shown on the controls page
The row "Paus ja tagasi" shows only the menu button. On the controls, settings and graphics pages "back" is B; the menu button does
nothing there (`core.pause()` does not apply to these screens). The page follows FR-038 AC-2 word for word.
Fix: show B in that row beside the menu button ("tagasi").

## Still open from earlier iterations
- **UX-21 (medium):** no on-screen cue for walking mode versus menu mode. The controls page and the Tab toggle now explain the way,
  but the farm screen itself still says nothing.
- **UX-44 (low):** Esc and B do not leave the parent gate. More visible now, because the new page says Esc is "tagasi"
  (`main.gd` `_unhandled_input` has no `parent_gate` entry). Fix: add it with the same "go back" action.
- **UX-49, UX-48 (low, needs_validation); UX-7, UX-9, UX-15, UX-22, UX-25, UX-45, UX-46 and the rest of UX-35 (low):** not
  rechecked.

## For the human's trial (not findings)
- Full screen off, then each window size: does the window stay fully visible, and is the text in "väga väike" still easy to read?
  Menus shrink with the window (`canvas_items` stretch); NFR-003 sizes are defined for 1920 x 1080 only.
- Listen to the controls page with read-aloud on.
- A real gamepad.

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
