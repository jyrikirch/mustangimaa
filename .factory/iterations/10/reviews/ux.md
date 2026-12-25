# UX review, iteration 10 (Mustangimaa): requirements version 5

Tree reviewed: commit `7e33bff`. Type: desktop game (Godot 4.8), no web interface. `SIGNOFF.json` has `prototype_sha256=none`,
so there is no prototype table and the hash script was not run.

**Verdict: pass. critical=0, high=0.** UX-39 to UX-43 are fixed. One new low finding (UX-44).

## Method and limits
- Read the previous gate verdict, the developer report and the source diff of this round, and searched the requirements.
- Ran the real game through `src/tools/stage.gd` with throw-away saves (`ux-screens/shots.mjs`), with injected keyboard and
  gamepad-button events. Much of the state was set by calling the game directly.
- No physical gamepad or mouse, nothing heard, motion not judged. No screen-reader check. The video and pictures were not opened.
- The `settings_*.png` screenshots showed the Windows account name in the save folder path, so I removed them. The values below
  come from the run that made them.

## Personas and key tasks
| Persona | Tasks walked | Result |
|---|---|---|
| Small child (3-6) | create form, care, food, four treats | can be completed; the message no longer covers the view |
| School child (7-12) | task sentences of every kind | readable and punctuated |
| Youth (13+) | profit, budget and equation sentences | readable and punctuated |
| Parent | parent gate, settings with 1 and 4 players, delete question, Esc and B | can be completed |

Arrows and d-pad reached every focusable control on every screen measured (`missed=[]`), including settings (25/25 and 28/28)
and the new-player form (23/23), where left and right changed in this round.

## Items assigned by the previous gate
| ID | Status | Evidence |
|---|---|---|
| UX-39 (medium) | fixed | fourth treat by key presses: 1360 x 117 in small letters and capitals, 1154 x 62 in handwriting; `colic_upper.png` shows a strip at the top |
| UX-40 (medium) | fixed | face and name under the question, right for each of 4 players, also a 20-letter name; focus on "Ei, jäta alles" (`delete_own_1.png`, `delete_4_4.png`) |
| UX-41 (low) | fixed | 29 kinds of question printed: each sentence ends with its mark, calculations end in "= ?" |
| UX-42 (low) | fixed for the two screens named | Esc and B close the settings; on the delete question they return to the settings and the player stays |
| UX-43 (low) | fixed | 1 player: no scrolling in the three letter styles; the folder path breaks after a slash |

## Findings

### UX-44 (low) NFR-003: Esc and B do not leave the parent gate
They now leave the settings and the delete question, but `Esc on parent gate -> parent_gate`. There is no dead end: the screen
can be left with its own control, which the arrows reach (3/3). The developer report names this limit. **Fix:** let Esc / B go
back from the parent gate too. Not worth a round of its own, because any change to the game needs new pictures and a new yes.

## Still open from earlier iterations (not rechecked)
- **UX-21 (medium):** walking mode and menu mode have no on-screen or spoken cue.
- **UX-7, UX-9, UX-15, UX-22, UX-25 and the rest of UX-35 (low).**

## Checked and good
- Button margins: the pictures in each row of the side panel stand level (`stall.png`, `food_upper.png`).
- Nothing new is destructive by default; no dark pattern found.
- With 4 players the settings still scroll (1255 of 952 pixels), as the developer report says.
- For a later translation: the added punctuation depends on Estonian key order (`ui_gate.gd`, `ASKING`). This is no fault now.

## Not covered: manual release checks
Physical gamepad, real-mouse hover read-aloud, listening, the minimum PC, Windows 10/11 smoke test, USB stick, second PC and
the moving picture (NFR-015).

REVIEW_DONE: ux — verdict=pass, critical=0, high=0
