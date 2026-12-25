# UX review, iteration 9 (Mustangimaa): requirements version 5

Tree reviewed: commit `2081009`. Type: desktop game (Godot 4.8), no web interface. `SIGNOFF.json` has
`prototype_sha256=none`, so there is no prototype table and the hash script was not run.

**Verdict: pass. critical=0, high=0.** Two new medium findings. **UX-39 should be fixed before the human judges the final
pictures**, because any later change to the game needs new pictures and a new yes (NFR-015).

## Method and limits
- Read the requirements, the previous gate verdict, the developer report, `ui.gd`, `ui_overlay.gd`, `ui_gate.gd`,
  `ui_settings.gd`, `ui_style.gd`, `ui_focus.gd`, `main.gd` and parts of `core.gd`.
- Ran the real game through `src/tools/stage.gd` with throw-away saves (`ux-screens/shots.mjs`, `shots2.mjs`, `shots3.mjs`).
  I looked at a selection of the screenshots. For every screen in `shots.mjs` the script also printed the focus, any
  scrolling and which controls the arrows or d-pad can reach.
- Much of the state was set by calling the game directly, with some injected key events. No physical gamepad or mouse,
  nothing heard, motion not judged. The look and the sounds are for the human (NFR-015).

## Personas and key tasks
| Persona | Tasks walked | Result |
|---|---|---|
| Small child (3-6) | create, name horse, care, food, treats, cabinet, gate with pictures | can be completed; UX-39 |
| School child (7-12) | typed gate tasks, wrong answers, pony course, result, pause | can be completed |
| Youth (13+) | profit and equation tasks | can be completed; UX-41 |
| Parent | parent gate, wrong answer, settings with 1 and 4 players, delete, reminder | UX-40 |

Arrows and d-pad reached every focusable control on every screen measured (`missed=[]`).

## Earlier findings
| ID | Status | Evidence |
|---|---|---|
| UX-37 | fixed | settings open on the selected age group; after the gate, one more Enter left `age=7-9` (`shots3`) |
| UX-38 | fixed | `31_gate_explain.png`: keyboard with E, gamepad with X |
| UX-36 | fixed (code) | `math_progress.gd:128` accepts "345" as 3:45; not typed by me |
| UX-14 | fixed | first focus on the new-player form is the name field (`01`) |
| UX-13 | name error fixed | `03_create_bad_name.png` shows one message only |

## Findings

### UX-39 (medium, new in this iteration) FR-035, FR-036, FR-008 AC-3: a long message turns into a white sheet over the game
When the fourth treat brings colic, the message card is 1360 x 3567 pixels instead of about 117 high. It covers everything
beside the menu at 97 % opacity: the horse that lies down, the character and the stable. A small child sees a white screen.
- **Evidence:** `29_colic_keys_lower.png`, `29_colic_keys_upper.png`, `11_colic.png`. `shots2` printed
  `size=(1360.0, 3567.0)`, unchanged one second later, both after four Enter presses on "Porgand". The same message shown a
  second time measured `(1360.0, 117.0)`, so it is the first wrapped layout that is wrong.
- **Cause:** `ui_overlay.gd`, `message()`: autowrap is switched on and `reset_size()` runs while the label still has its old,
  narrow width, so the height is computed for that width. Iteration 8 had autowrap on at all times.
- **Why medium:** it goes away after 4 seconds, the text stays readable, clicks pass through and no task is blocked.
- **Fix:** give the label its width before the height is computed (for example `_toast.size.x = width` before
  `reset_size()`, or reset the size again on the next frame). Add a test that shows a wrapped message on the farm as the
  first message and checks that the card is under 200 pixels high.

### UX-40 (medium) FR-026 AC-4, SMB-UX-2: the delete confirmation does not say which player
"Kas kustutame selle mängija? Seda ei saa tagasi võtta." names nobody, and the settings with its list of players is no longer
on screen (`24_confirm_delete.png`). With up to four children's profiles, a parent who pressed the wrong row cannot notice it,
and the progress is gone for good. The safe button has the focus, which is good. Not raised in earlier iterations.
**Fix:** show the name (and the face) of the profile on the confirmation, for example a second line with the name under the
question. A name needs no new voice file.

### UX-41 (low) NFR-010, SMB-UX-4: task sentences run together
"Müüsid hobusetarvikud hinnaga 590 eurot Ostsid need hinnaga 460 eurot Muud kulud olid 0 eurot Kui suur on..." has no full
stops, "Kui palju on pool arvust 18" has no question mark (`16_gate_13p_2_wrong3.png`, `16_gate_10-12_2_wrong3.png`), and
"8 × 9 = Kui palju see on?" reads oddly. The sentences are built by joining voice keys with spaces (`ui_gate.gd`, `_line`).
**Fix:** one line per sentence, with its punctuation. Sentence templates would also make translation into English possible.

### UX-42 (low) NFR-003: Esc and the gamepad back button do nothing in the settings
`Esc on settings -> settings`. "Sulge" is reachable, so there is no dead end. **Fix:** Esc / B closes the settings and
answers "no" on the confirmation.

### UX-43 (low) FR-036: small layout faults in the settings
- With one player and small letters the page already scrolls by 21 pixels (973 of 952). The developer report names two or
  more players only.
- The save folder path breaks in the middle of the last word ("sav" / "e", `23_settings_4players.png`).

## Still open from earlier iterations
- **UX-21 (medium):** walking mode and menu mode have no on-screen or spoken cue.
- **UX-7 (low):** a wrong parent-gate answer returns with no message (`22_parent_gate_wrong.png`).
- **UX-35, remainder (low):** the time is read as two numbers.
- **UX-15, UX-22, UX-25 (low):** not rechecked.

## Checked and good
- The new-player form fits without scrolling; errors stand under their field, move the focus and contain no internals.
- The chosen option is marked by fill or a thick frame, and the focus ring is clearly separate from it.
- The delete confirmation and the reminder open on the safe button.
- Three wrong answers lead to a worked solution, with no red, no penalty and no time limit.
- The explanation box does not cover the gate task, and E skips it.
- No dark pattern found.

## Not covered: manual release checks
Physical gamepad, real-mouse hover read-aloud, listening, the minimum PC, Windows 10/11 smoke test, USB stick, second PC and
the moving picture (NFR-015).

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
