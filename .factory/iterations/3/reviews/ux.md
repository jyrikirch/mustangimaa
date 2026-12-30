# UX review, iteration 3 (Mustangimaa)

Type: desktop game (Godot 4.8), no web interface, prototype_sha256 = none (no prototype comparison; the UI review is a stub, so the UI-routed MANUAL checks are taken over here, as the gate asked in item 3).
Method: the game was run windowed from a throw-away copy of the project, driven by a script (`ux-screens/walk.gd.txt`) with real key events (Tab, Space, arrows, WASD, Esc) and calls on the game core. Screenshots and `walk.log` are in `ux-screens/`. The project copy with the test save was deleted after the run (merge condition 4).

## Checks taken over from the UI review / gate item 3

| Check | Result |
|---|---|
| FR-001 AC-4, 4 profiles | PASS on screen and in logic. No "Uus mängija" button; the text "Mängijaid on juba neli. Lapsevanem saab seadetes mõne mängija kustutada." is shown and `speaking=["start.full"]` (05_start_4_profiles_restart.png). The audible voice itself was not listened to. |
| FR-004 AC-1 walking with arrows/WASD, third-person follow | FAIL, see UX-17. Eight movement keys held 0.6 s each changed nothing (location stays, no character node in the world; only the idle camera drift). |
| FR-004 AC-3 collision walk | NOT POSSIBLE: there is no walkable character (UX-17). |
| FR-004 AC-2 "Kuhu lähme?" (3-6) | PASS in logic: 4 places reachable; travel to meadow and paddock worked (11_travel_meadow.png, 12_paddock.png). |
| Mounting and a full ride on course 1 (FR-013, FR-014, FR-015, FR-016) | Mounting after the gate worked (helmet explanation spoken), ride started, auto-trot, 3 stars, "course.meadow_unlocked" spoken, result screen reached. BUT see UX-18: Space (jump) also presses the focused Pause button. |
| Bars, coat on 3D model (FR-005 AC-3, FR-006 AC-1) | Five bars with icons top-left; coat changes (chestnut, black, white, grey) visible on the box-model horse (13..16 coat screenshots). PASS, but the horse is a primitive block model. |
| Wrong answer: no red, no penalty (FR-012 AC-1, FR-018 AC-2) | PASS: hint.1, hint.2, then the solution shown after the third wrong answer; the gate then opens (21..23 gate_wrong screenshots). |
| Mouse hover 0.5 s (FR-019 AC-2) | INCONCLUSIVE: with synthetic mouse-motion events (warp plus InputEventMouseMotion) after 0.9 s `speaking` stayed empty on a profile button and on a gate answer. A script cannot prove real hover; the dev report claims a windowed check. Keep as a named release check with a real mouse. Keyboard focus: Tab onto "Loe ette" spoke `common.speaker` (PASS). |
| Graphics quality change (FR-026 AC-3) | PASS: low = scale 0.6, no MSAA; high = scale 1.0, MSAA on, applied without restart (62/63 screenshots). |
| Parent gate wrong answer | Returns silently to the previous screen, no message (UX-7, still open). |
| Gamepad, audio listening | Not run (no device / no listening). Remain release checks. |

## Findings

UX-17 (high) FR-004 AC-1 and AC-3 (must, primary persona 7+): there is no player character to walk. Arrow keys, WASD and the gamepad do nothing on the farm (the only movement is the place menu, which teleports the view). Evidence: walk.log "FR-004 AC-1: camera moved ... location=stall"; world has only meshes, lights and horses; `after_move_keys` screenshot shows the same stall view. TRACEABILITY marked this MANUAL, so no automated test covers it. The 7+ personas who "tahavad ise juhtida" get only menus. Fix: add a controllable character with collision (or, if the human descopes it, record that decision and amend FR-004).

UX-18 (high) FR-014 / FR-013 (must): during a ride the keyboard focus sits on the "Paus" button, and Space is both the jump key and "ui_accept". Every Space press jumped AND opened the pause menu (walk.log: 18 of 18 jump taps ended in `screen=pause`, "PAUSED BY SPACE"). A player who rides with the keyboard is interrupted on every jump and has to press Esc or "Jätka" again. Fix: on the ride screen release focus (`release_focus()`) or make the Pause button non-focusable (`focus_mode = FOCUS_NONE`) and keep Esc/menu button for pause; add a scene test that Space does not change the screen.

UX-12 (closed) Voice lines are real now (dev report: 1254 distinct files, none equals the silence placeholder, CI check added). Audible quality not listened to; keep as release check.

UX-10 (medium, still open) FR-002 AC-4: the five age buttons are text only ("3-4 aastat", ... "13 aastat ja rohkem"); no pictures (01_first_launch_empty.png). The same screen: the form is taller than the window, "kirjatähed" is already cut off and "Alustame!" is below the fold (UX-11, medium, still open); the stall panel cuts off "Toit" and "Maiused" (09_after_move_keys.png).

UX-15 (low, open) face buttons have no distinguishable names; UX-14, UX-13, UX-6, UX-7, UX-9 unchanged.

UX-19 (low) After a ride the first focus is again on "Paus" (a non-reading child's pad users have to move away); consider focusing "Uuesti"/"Maha". Note only.

## Positives
Four-profile hint is both displayed and spoken; wrong answers are gentle; settings apply immediately; focus ring is clear; ride result gives stars with icons; pause menu focuses "Jätka".

## Verdict
fail: critical=0, high=2 (UX-17, UX-18). Both are must-requirement defects reproducible in the running game. UX-18 is a small fix; UX-17 needs either implementation or a human descope decision.

REVIEW_DONE: ux — verdict=fail, critical=0, high=2
