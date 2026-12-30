# UX review, iteration 2 (Mustangimaa)

Type: desktop game (Godot 4.8), no web interface, prototype_sha256 = none (no prototype comparison). Method: the game was RUN windowed
(AMD GPU, OpenGL) from a copy of the project, driven by a script (`ux-screens/work/walk.gd`, copy of the project in `ux-screens/work/`,
safe to delete) with real Tab key events and button presses. Screenshots are in `ux-screens/`. Verdict: pass with findings (0 critical, 0 high).

## Re-check of iteration 1 findings

| ID | Result | Evidence |
|---|---|---|
| UX-1 read-aloud on focus/hover (FR-019 AC-2) | fixed in logic | Tab onto the name field gave `speaking=["create.name"]`. Icon-only buttons now carry visible names (care, place, food, gear, pause, speaker). Gate answer buttons speak `num.N`. Voice files are still SILENT placeholders (dev report), so audible read-aloud cannot be confirmed. See UX-12. |
| UX-2 error text | fixed | 07_error_name.png: dark-blue text in bordered box under the field, focus moved to the field, `name.empty` spoken; age error moved focus to "3-4 aastat" and spoke `create.age`. |
| UX-5 button contrast | fixed | White on dark green (~6.8:1) on screenshots; navy 5 px focus ring clearly visible. |
| UX-3 selected state | fixed | Gold border plus darker fill (not dimming). Slightly subtle, still visible. |
| UX-4 focus lost on rebuild | fixed | After choosing age the focus stayed on "3-4 aastat". |
| UX-6, 7, 9 | not changed (dev report) | still open, medium/low. |

## MANUAL checks assigned to the UX review

| Check | Result |
|---|---|
| FR-019 AC-2 keyboard focus | PASS (logic). Name field spoke on Tab. Gender button "Tüdruk" on the next Tab showed `speaking=[]` after 25 frames; the clip may simply have ended (silent file) so this is inconclusive. |
| FR-019 AC-2 gamepad | NOT RUN: no gamepad on this machine. Same `focus_entered` path, and ui_* actions are mapped to pad buttons in project.godot. Replaced by: release check with a pad (add to the release checklist). |
| FR-019 AC-2 mouse hover 0.5 s | NOT RUN with a real mouse (script-driven session). Dev report shows a windowed check; code reviewed (`voice()` uses a 0.5 s timer and a mouse-moved guard). |
| FR-001 AC-4 spoken 4-profile hint | NOT RUN (only one profile created). Static check only. |
| FR-004 AC-3 collision walk | NOT RUN (needs live character input; not feasible in this script). Replace with a release playtest. |
| FR-020 AC-1..3 hoof, music, ambience | CANNOT BE DONE: the voice files are silent placeholders and audio output was not audible to this review. Replace with a release playtest with speakers. |
| Ride screens | NOT REACHED: mounting from the gate failed because my script was still on the gate screen; riding visuals were not reviewed. |

## Findings

UX-10 (medium) FR-002 AC-4 (age choice "iga valik on näidatud ka pildiga") : the five age buttons are text only ("3-4 aastat" ...);
a non-reading 3-4 year old cannot tell them apart. Evidence 01_first_launch.png. Fix: add a picture (e.g. small/large child, number of candles) to each age button.
This is a requirement miss, medium because the parent usually sets this up.

UX-11 (medium) G-1 / NFR-003: the profile form and the stall panel are taller than the window; "kirjatähed", "Sees/Väljas" and "Alustame!" are below the fold and
the care buttons "Toit" and "Maiused" are cut off (01_first_launch.png, 18_farm_small.png). A small child must scroll to find the main "start" button. Fix: shrink buttons or use a two-column grid;
keep "Alustame!" pinned at the bottom. Also the side panel covers the left half of the 3D view and the horse in the box.

UX-12 (medium) FR-019 / G-1: voice files are silent placeholders, so a non-reading child hears nothing; the first screen for a new child has no audible help. Not a code bug but the release must not ship
silent voice; add a release gate (e.g. voice file duration > 0.3 s, or a check of file hash vs placeholder). Known by the dev report; keep it a tracked release blocker.

UX-13 (low) SMB-UX-2: errors are duplicated: a white outlined toast "Kirjuta siia nimi." appears at the top of the screen and overlaps the speaker button (07_error_name.png),
as well as the inline message. Fix: suppress the toast when the inline error is shown.

UX-14 (low) Initial focus on every screen with an icon button is the speaker button "Loe ette" (not the name field). Keyboard users must Tab once; sighted but non-reading children are not hurt. Consider focusing the name field on the new-player form.

UX-15 (low) Face buttons (8) have no text name; a screen reader or Tab user hears only `create.picture` for each, so they cannot be told apart. Fix: speak "Nägu 1" ... "Nägu 8".

UX-16 (low) Gate answers for 3-4 are shown as dice-dot cards, while the question asks "how many horseshoes"; the picture count is fine, but numerals are not shown (not needed for G-1). Note only.

Open from iteration 1 (unchanged): UX-6 (toasts vanish in 4-5 s, FR-017 AC-4 cabinet), UX-7 (silent return after wrong parent gate answer; confirmed: screen returned to the game with no message, 43_gate_wrong.png), UX-9.

## Positives
Tall tile buttons with picture plus name (150x164), 72 px minimum buttons, 34 px text and 24 px tile captions (meet NFR-003 size on a 1920x1080 canvas); strong focus ring;
bars carry pictures; the gate hint "Loeme koos!" is non-punitive; settings flow and pause menu (Jätka / Vaheta mängijat / Välju, 96 px high) work with the keyboard and the focus lands on the first item.

## Verdict
pass: critical=0, high=0. The earlier high findings are fixed on screen. The release checklist must cover gamepad, hover, collision, audio and ride visuals (not verified here).
