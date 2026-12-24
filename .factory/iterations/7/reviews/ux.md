# UX review, iteration 7 (Mustangimaa): requirements version 3

Tree reviewed: the uncommitted working tree of iteration 7. Type: desktop game (Godot 4.8), no web interface.
`SIGNOFF.json` has `prototype_sha256=none`, so there is no prototype table. The hash script was not run. The sample pictures are a
look reference and the user judges the look (NFR-015).

**Verdict: pass. critical=0, high=0.** The three unmet must criteria from the last gate are now met on screen. Two medium keyboard
and gamepad findings are new.

## Method and limits
- Read `ui.gd`, `ui_overlay.gd`, `ui_gate.gd`, `ui_task_pictures.gd`, `main.gd`, parts of `core.gd` and `world.gd`, and the
  developer report.
- Ran the real game through `src/tools/stage.gd` on a throw-away save folder (`ux-screens/shots.mjs`, `shots2.mjs`). Key and
  gamepad events were pushed into the viewport. For UX-34 the button was focused by code, then Enter was pushed.
- No physical gamepad or mouse, nothing heard, motion not judged. Long stall-sign names were checked in code only.

## Personas and key tasks
| Persona | Tasks walked | Result |
|---|---|---|
| Small child (3-6) | new player, care, feed, places, gate, ride, result, cabinet | can be completed; UX-33, UX-34 |
| School child (7-12) | stall, gate (clock, wrong answer), ride, result | can be completed; UX-36 |
| Youth (13+) | not walked this iteration | code paths are shared |
| Parent | first start, gate to settings | entry seen; settings screens not re-shot |

## Gate items and earlier findings
| ID | Criterion | Status | Evidence in `ux-screens/` |
|---|---|---|---|
| UX-31 | FR-004 AC-2: a picture for each other place | fixed | `03`, `11` |
| UX-28 | FR-005 AC-2: name beside the bars | fixed, also while riding and in the profile's letters | `03`, `15`, `19_cabinet_upper` |
| UX-29 | FR-015 AC-1: fault count | fixed | `17`, `21` |
| UX-6 | FR-017 AC-4: all nine awards | fixed, fits in upper case without scrolling | `19_cabinet_upper` |
| UX-20 | silent stall buttons | fixed; during the 3 s trip they still do nothing (low) | `13` |
| UX-27 | pause shown as "play" | fixed | `03` |
| UX-10 | FR-002 AC-4: age pictures | fixed | `02` |
| UX-30 | tiny answer dots | fixed | `14` |
| UX-32 | long names on boards | fixed by scaling (code only) | `world.gd:298` |

## New findings

### UX-33 (medium) FR-018 AC-3, NFR-003: keyboard and gamepad players cannot skip an explanation on the farm or the ride
The "Edasi" button of the care, helmet and riding explanations has `focus_mode = FOCUS_NONE` (`ui_overlay.gd:128`), and no key or
pad button calls `skip_explanation()` (`main.gd`). In `shots2.mjs` the care explanation was still playing after Tab, Enter, Esc
(which only pauses) and pad buttons 0 to 3. Only the mouse can skip (`07`, `15`). The gate explanation is focusable and is fine.
The explanation does not block play and ends by itself (up to 15 s), so nothing is lost.
**Fix:** bind a key and a pad button that are not jump (for example Esc or pad B while the box is open) to `skip_explanation()`,
and show it on the button.

### UX-34 (medium) NFR-003: after "Toit", "Maiused", "Auhinnakapp" or "Tagasi" the focus jumps to the parent-settings gear
The focused button is gone from the new panel, so `_rebuild` calls `_focus_first`, which is the gear (`ui.gd`, `_rebuild` and
`_farm`). Measured: focus `stall.feed`, Enter, focus `gear|parent.title` (`25_after_stall_feed`). Pressing Enter twice on the
treats button ended on the parent gate (`screen=parent_gate`, `26`). A keyboard or gamepad child is thrown out of the flow, and
has to move several steps to reach the food or "Tagasi". The multiplication gate stops any harm and "Tagasi" recovers.
**Fix:** after a panel opens, focus its first item; after it closes, focus the button that opened it. Never fall back to the gear.

### UX-35 (low) FR-015 AC-1, FR-019: the time read aloud differs from the time shown
The screen shows "19,3 sekundit"; `result_speech()` reads `int(time)`, so the child hears 19 (`core.gd:1030`). A child who cannot
read gets the cut value. **Fix:** read the tenth too, or round and show the same whole number.

### UX-36 (low) SMB-UX-2: the typed clock answer does not say its format
`parse_typed` accepts only `h:mm` or `h.mm` for clock tasks (`math_progress.gd:73-76`). A child who types "345" or "3" gets
"Kirjuta vastus numbritega." although digits were typed. The answer buttons still work (`23`).
**Fix:** a clock-specific hint with an example ("näiteks 3:45").

## Still open from earlier iterations
- **UX-21 (medium):** walking mode and menu mode (Tab, pad Y) have no on-screen or spoken cue.
- **UX-13 (low):** the name error shows twice and the top message stays over the next screen (`02`, `03`).
- **UX-14 (low):** first focus on the new-player form is "Loe ette", not the name field (`01`).
- **UX-7, UX-9, UX-15, UX-22, UX-25 (low):** not rechecked.

## Checked and good
- The side panel fits without scrolling in lower case, upper case and cursive, with nine awards too (content equals view height).
- With the horse elsewhere, one clear picture button fetches it, and "Istu selga" is offered only when the horse is there.
- The clock task now has a clock; a wrong answer gives "Loeme koos!" with no red and no penalty.
- Errors are plain Estonian with no internals. New text comes from text keys. No time limit and no dark pattern.

## Not covered: manual release checks
Physical gamepad, real-mouse hover read-aloud, listening, the minimum PC, Windows 10/11 smoke test, USB stick, second PC and the
moving picture (NFR-015).

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
