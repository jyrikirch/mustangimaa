# UX review, iteration 11 (Mustangimaa): requirements version 5

Tree reviewed: commit `83859e2`, and the delivered `Mustangimaa.exe` (SHA-256 `f25e90a5…1a242d`, as in the developer report).
Type: desktop game (Godot 4.8), no web interface. `SIGNOFF.json` has `prototype_sha256=none`, so there is no prototype table and
the hash script was not run.

**Verdict: pass. critical=0, high=0.** The fault the human reported (text keys on the naming screen) is fixed in the delivered exe.
Two new low findings (UX-45, UX-46).

## Method and limits
- Read the previous gate verdict, the developer report and the source diff of this round.
- Ran the **exe's own data** (`--main-pack Mustangimaa.exe`) with my script (`ux-screens/shots.mjs`, `walk.gd`), in capitals,
  small letters and handwriting, with a throw-away save. Mouse movement was injected; much of the state was set by calling the game.
- I did not run the exe as a program, and did not use a physical mouse or gamepad, listen, or use a screen reader. Care, cabinet,
  course, result and reminder were not looked at. The missing-texts message was read in the code, not triggered.

## Personas and key tasks
| Persona | Tasks walked | Result |
|---|---|---|
| Small child (3-6) | new player, naming both horses, farm menu, food, treats, paddock, gate task | can be completed; texts are Estonian |
| School child (7-12) | the same screens in small letters and handwriting, arena, pause | can be completed |
| Youth (13+) | not walked separately; no change for this persona except what is shared | - |
| Parent | parent gate, settings, delete question | can be completed |

Arrows and d-pad reached every focusable control on every screen measured (new player 23/23, naming 9/9, stall 14/14, settings
25/25, delete question 2/2).

## Checked and good
- **The reported fault:** the naming screen shows "PANE HOBUSELE NIMI (PONI)" and Estonian coat names (`u_naming1.png`), also in
  handwriting on its first frames (`c_naming_first.png`). No key on any screenshot I opened.
- **Names under the mouse:** every picture-only button I rested on showed its name, readable in all three letter styles, inside
  the screen and never on its own button (`hover_c_gate.png`). It also appears with read-aloud off.
- **Missing-texts message (SMB-UX-2):** plain Estonian, says what is wrong and what to do, no internals, logged, exit code 1.
- The long colic message is a strip at the top (`c_treats.png`). The delete question still shows face and name, with focus on
  "Ei, jäta alles" (`p_delete.png`).

## Findings

### UX-45 (low) NFR-003: the name under the mouse lies on a neighbouring control
- Place buttons in the side panel: the name covers the button below. Stall: "TREENINGVÄLJAK" hides most of the "Vii hobune
  aedikusse" button (`hover_u_stall_2.png`). Paddock: "Tall" hides the start of "Vii hobune talli" (`hover_c_paddock_1.png`).
- Start screen: "Loe ette" and "Lapsevanemale" lie on the picture of "Uus mängija" (`hover_u_start_1.png`).
- New player: "Loe ette" covers the right end of the name field (`hover_u_create_1.png`).
- Impact is small: the name is shown only while the mouse rests, and the label does not take clicks. The developer report names
  the side-panel case only.
- **Fix:** for the place row show the name above (over the "Kuhu lähme?" heading, which is not a control); in general choose the
  side that overlaps no control. Not worth a round of its own.

### UX-46 (low, needs_validation) SMB-UX-1: named tile buttons may have lost their name for screen readers
- `ui.gd` `tile()` no longer sets `tooltip_text`. These buttons have an empty `text`; the name is in a child `Label`. As far as I
  know Godot gives a button without text its tooltip as the accessible name, so these buttons may now be announced without one.
  I could not read the accessibility tree or check the engine source here.
- The game's own read-aloud (FR-019) is not affected, and no requirement asks for screen-reader support.
- **Fix:** in `tile()` set `b.accessibility_name = text`. Take it with the next change of the game.

## Still open from earlier iterations (not rechecked)
- **UX-44 (low):** Esc and B do not leave the parent gate. The parent gate code did not change.
- **UX-21 (medium):** walking mode and menu mode have no on-screen or spoken cue.
- **UX-7, UX-9, UX-15, UX-22, UX-25 and the rest of UX-35 (low).**

The previous gate assigned no item to this role. Its condition 5 (screenshots committed) applies to the orchestrator.

## Not covered: manual release checks
Physical gamepad, real mouse and hover read-aloud, listening, the exe on an unlocked screen in full screen, Windows 10/11 smoke
test, USB stick, second PC and the moving picture (NFR-015).

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
