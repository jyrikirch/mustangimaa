# UX review, iteration 8 (Mustangimaa): requirements version 4

Tree reviewed: the working tree of iteration 8. Type: desktop game (Godot 4.8), no web interface.
`SIGNOFF.json` has `prototype_sha256=none`, so there is no prototype table. The hash script was not run.

**Verdict: pass. critical=0, high=0.** The gate items that touch this role are met on screen. One medium finding is new.

## Method and limits
- Read the previous gate verdict, the developer report, `ui.gd`, `ui_overlay.gd`, `ui_gate.gd`, `ui_task_pictures.gd`,
  `ui_settings.gd`, `main.gd` and parts of `core.gd` and `math_progress.gd`.
- Ran the real game through `src/tools/stage.gd` with throw-away saves (`ux-screens/shots.mjs`, `shots2.mjs`). Key and pad
  events were injected. Buttons were focused by code before Enter. Some states were set directly (stage, hint flag, awards).
- No physical gamepad or mouse, nothing heard, motion not judged. Reins and look are not judged here (NFR-015).

## Personas and key tasks
| Persona | Tasks walked | Result |
|---|---|---|
| Small child (3-6) | care, feed, cabinet, explanations, gate, helmet, pony course, result | can be completed |
| School child (7-9) | gate with a clock, typed answer, three wrong answers | can be completed; UX-36 |
| Youth (13+) | not walked; code paths are shared | - |
| Parent | new player form, gate to settings | UX-37 |

## Gate items and earlier findings
| ID | Criterion | Status | Evidence in `ux-screens/` |
|---|---|---|---|
| CODE-25 | FR-011 AC-3: hint with a picture | shape and full-hour clock seen | `15_shape_hint` (hint flag set by the script); `12_clock_wrong_3` (same marked clock face) |
| UX-33 | FR-018 AC-3, NFR-003: skip by key and pad | fixed: E on care and riding, pad X on gate and helmet; the box shows the keys | `03`, `04`, `05`, `08` |
| UX-34 | NFR-003: focus after panels | fixed: opens on Hein, "Tagasi" returns to Toit and to Auhinnakapp | `02` and the script output |
| UX-35 | FR-015 AC-1: time read aloud | tenths are now read; wording remains (below) | script output |
| UX-36 | SMB-UX-2: clock answer format | partly: example "3:45" shown; message unchanged (below) | `10`, `11` |
| UX-20 | silent stall buttons on a trip | fixed by hiding them (code) | `ui.gd`, `_farm` |

## Findings

### UX-37 (medium) NFR-003, FR-026 AC-1: one more Enter after the parent gate changes the child's age group
The settings open with the focus on "3-4 aastat", whatever the player's age group is. One more Enter applies it at once. The
age group becomes 3-4 and the maths stage restarts at 1. Setting the old age group back does not restore the stage.
Measured in `shots2.mjs`: `screen=settings age=7-9 stage=4`, then `after one more Enter: age=3-4 stage=1`. Picture `13`
shows the focus ring on 3-4 while 7-9 is selected. Medium, not high: an adult has just passed the gate, and it takes one extra
key press. This is probably not new in this iteration.
**Fix:** give the initial focus to the selected age button or to "Sulge" (`ui.gd`, `_focus_menu`, for `settings`). Consider a
confirmation before an age change that resets the stage.

### UX-35, remainder (low) FR-019: the time sounds like two numbers
"19,4 sekundit" is read as "19, sekundit, 4" (`result_speech()`: `num.19, ride.seconds, num.4`), followed by "Vead 0". A child
who cannot read may not understand it. The developer lists the missing "koma" line. **Fix:** add the line and read
"üheksateist koma neli sekundit".

### UX-36, remainder (low) SMB-UX-2: wrong clock format still gets a misleading message
Typing "345" answers "Kirjuta vastus numbritega.", although digits were typed (`11`). The field is cleared and shows "3:45".
**Fix:** a clock-specific message, for example "Kirjuta kellaaeg nii: 3:45".

### UX-38 (low) FR-018 AC-3: "E / X" has no explanation
The box shows only "E / X" under "Edasi" (`03`, `05`, `08`). X is the gamepad button, but a keyboard player can read it as the
key X, which does nothing. **Fix:** show a key cap and a gamepad symbol, or only the one for the device last used.

## Still open from earlier iterations
- **UX-21 (medium):** walking mode and menu mode (Tab, pad Y) have no on-screen or spoken cue.
- **UX-13 (low):** a message stays over the next screen; in `13` it covers the "Seaded" title.
- **UX-14 (low):** first focus on the new-player form is "Loe ette", not the name field (`14`).
- **UX-7, UX-9, UX-15, UX-22, UX-25 (low):** not rechecked.

## Checked and good
- The side panel keeps the focus on the food after feeding, so a child can feed again with one press.
- The explanation can be skipped without stopping the care or the ride, and Space stays the jump and the brush.
- A full-hour clock solution marks the hour and reads "Vastus on kell 10 = 10:00"; wrong answers give no red and no penalty.
- Result screen: the focus goes to "Sõida uuesti" after a pause; time, faults and each star are labelled.
- Texts seen are plain Estonian with no internals. No time limit and no dark pattern.

## Not covered: manual release checks
Physical gamepad, real-mouse hover read-aloud, listening, the minimum PC, Windows 10/11 smoke test, USB stick, second PC and the
moving picture (NFR-015).

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
