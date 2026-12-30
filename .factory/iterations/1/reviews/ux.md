# UX review, iteration 1 (Mustangimaa)

Type: desktop game (Godot), no web interface; no signed-off prototype (none). Method: static reading of
src/game/ui.gd, ui_settings.gd, main.gd, i18n/texts.csv. The game was NOT run or screenshotted (headless review, no
display); contrast values are computed from theme colours. Verdict: fail (2 high).

Personas/tasks: small child (pick profile, create profile, care for horse, open gate with picture task, ride);
school child (same, typed answers); parent (gate, settings, delete profile, copy saves).

## Findings

UX-1 (high) FR-019 AC-2 / G-1 / NFR-003: buttons are not read aloud on focus or hover. grep finds no focus_entered /
mouse_entered handler; only the separate speaker button speaks. The care, place, food and horse-colour buttons are icon-only
(ui.gd:346,362,381) with just a tooltip, which a non-reading child cannot use and a tooltip does not reach keyboard/gamepad users.
Fix: connect focus_entered and a 0.5 s hover timer on every button to core.speak(name key); give icon buttons a text label or speak the tooltip key.

UX-2 (high) SMB-UX-2 / NFR-003: error text in profile creation is amber Color(1,0.8,0.3) on a cream panel (0.98,0.95,0.88),
contrast about 1.5:1 (needs 4.5:1) (ui.gd:251-252). Also it is not tied to the field, and the "choose age group" error is not spoken
(ui.gd:~295 only speaks the name error). Fix: dark text with an icon, spoken, focus moved to the offending field.

UX-3 (medium) NFR-003 "no info by colour alone": the selected option in all pickers (gender, face, age, letters, reminder,
graphics, language of toggles) is shown only by dimming (modulate alpha 0.55/0.45) (ui.gd:260,277,282; ui_settings.gd:23,50).
Unreadable for low vision and gives no screen-reader state. Fix: add a check mark/border and toggle_mode with button_pressed.
Horse coat buttons have no selected state at all (ui.gd:~418).

UX-4 (medium) Keyboard focus is lost on every choice: _set_form calls _rebuild, which frees all controls and _focus_first puts focus on
the first control (the name field). Picking a face with the keyboard throws focus back to the top, and typing in the name field is not
preserved visually. Fix: restore focus to the equivalent control after a rebuild, or update in place.

UX-5 (medium) Contrast: white button text on green (0.36,0.55,0.30) is about 4.0:1 and on hover (0.42,0.63,0.35) about 3.1:1; NFR-003 requires 4.5:1.
Fix: darker green or dark text. The focus ring (amber 5 px) is clearly visible: good. 34 px text and 72/96 px buttons meet the size rules.

UX-6 (medium) Timed information: toast messages (hints, "cabinet", cabinet awards list) vanish after 4-5 s (ui.gd:41,49). Awards in the
cabinet are shown only as a 5 s toast, so a reader or a child with slow reading cannot revisit them (FR-017 AC-4). Hints are
shown with voice only if read aloud is on. Fix: a persistent panel with a close button for the cabinet; keep hint until the next answer.

UX-7 (low) Parent gate: the question "a x b" is ok and not spoken (as required), but a wrong answer returns silently to the previous screen
with no message; a parent may think the gate is broken. Fix: brief neutral message "Proovi uuesti" before returning.

UX-8 (low) Bar blink recolours the bar (red tint) in addition to blinking; ok at <=1 Hz, but the picture is also the cue (FR-006 AC-1 met). Note only.

UX-9 (low) Settings screen is one long scroll list (profile settings, 3 sliders, graphics, save path, overview, delete). Fine for a parent, but
destructive "Kustuta" buttons sit directly beside the overview text; the second confirmation screen mitigates this (confirm.no listed first: good).

## Positives
No time limit on math tasks; hint instead of punishment (friendly "Loeme koos!"); the name error texts are friendly Estonian; the screen
flow after launch is short (profile, then farm); auto-save means no lost progress; all texts come from one CSV (NFR-010, translation-ready);
Esc pause and gamepad actions are in the input map; parent safety (gate, delete confirmation, 4-profile message) matches the requirements.

## Not verifiable (needs a run with a display)
Real contrast and layout, 3D camera, reading order, hoof/voice sounds, gamepad-only navigation, whether the panel overlaps the bars on small
windows. Recommend a screenshot pass in the next iteration (Godot is available at ~/.local/bin/godot).
