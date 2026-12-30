# Interview log: mustangimaa

## Round 1 (2026-12-20), requirements-analyst

Input: IDEA.md ("Laste 3D hobusemäng Windowsile") and SOURCE-koondkirjeldus.md (consolidated game design, rev 20,
exported by the orchestrator). Facts relayed by the orchestrator: the human writes in Estonian, UI is Estonian,
target is Windows 10/11 x64 portable (ideally one exe) and the game folder with saves must move to another PC.

### Deductions
- Users: children 3–6 (core, non-readers), 7–12, 13+; a parent as administrator. Single player at a time, up to 4 profiles.
- Data: a child's first name or nickname per profile, stored locally only. Treated as a child's personal data; no network at all.
- Integrations: none at runtime. Build-time only: Estonian speech synthesis to pre-generate voice files; free-licence asset sources.
- Scale: one PC. Compliance: no data leaves the PC, so GDPR exposure is minimal; asset licences must be tracked.
- Web interface: no (a desktop 3D game; no page a person opens in a browser). The prototype stage does not apply.
- The seven ticked questions in the source are read as acceptance of the answers the source proposes (assumption A-01, medium).

### Questions asked
None. Every open point had a safe default taken from the source's own proposals (phase 1 first, name, voice by
speech synthesis, no multiplayer yet, Android later, magic horses at the end, 13+ as oldest group, no top-down
planning yet, free assets only, unsigned exe). They are listed under "Sinu eest otsustatud" in REQUIREMENTS.md
and the human can change any of them on the review page before signing off.

### Result
REQUIREMENTS.md v1 written, status AWAITING_HUMAN_SIGNOFF.

## Round 2 (2026-12-24), requirements-analyst: new graphics (requirements version 2)

Input: the human stopped the release because of the graphics (E21AF9A8), chose free models and a natural look with a
sample first (9F71269A), then approved moving the game to the sample's look (C0EBC65D: "Jah, vii üle"). The v1
sign-off is archived in `signoffs/v1.json`; the approved pictures are copied to `naidis/`.

### Findings that shaped the text
- The models have no trot and no lying animation; both are derived in the project. The message "Hobune heidab
  natukeseks puhkama" stays, so the lying pose is needed.
- The only people in the downloaded files are four adult models; the sample uses `Casual` (a woman). There is no child or boy model.
- The current 3D scene (`src/game/world.gd`) shows no jump arc and no falling pole, although FR-014 describes them.
- `License.txt` of the nature pack and of the people pack names another pack by the same author; both say CC0.
- The sample ran at 26 fps in the jump view, without quality levels. NFR-008 is a limit for low quality.
- The acceptance of the missing threat model (B962569E) was for version 1 only.

### Questions asked
None. Defaults are listed under "Sinu eest otsustatud" (part "Uue graafika kohta").

### Result
REQUIREMENTS.md v2 written, status AWAITING_HUMAN_SIGNOFF. New: FR-030 to FR-035, NFR-015, SEC-008. Changed: G-6
added, A-06, A-07, A-11, A-12, FR-026 AC-3, NFR-008, NFR-011, out of scope.

### Sign-off (2026-12-24)
- The human changed one answer: "25 minutit" (5AA218FF). NFR-001 now allows at most 25 minutes to build, test and
  release (was under 1 hour).
- The human signed off version 2: "Kinnitan, tee lõpuni (Recommended)" (491DD648). No default was objected to.

## Round 3 (2026-12-24), requirements-analyst: engine updates and three look fixes (requirements version 3)

Input: the human's answers to the iteration 6 approval cards: one more round (CBB4F79E, "Jah, veel üks voor"); the look
is fine, fix three things (70E6C204, "Sobib, paranda need kolm"); small engine updates automatic (FAAFEA1A, "Väikesed
automaatselt"). Reopened by B1E2D9CB. The v2 sign-off is archived in `signoffs/v2.json`.

### Interpretation
- Engine updates: NFR-001 defines a small update and the automatic path; NFR-008 and NFR-015 name it as the only
  exception and describe the check within 7 days. Everything else still waits for the human's yes.
- Lying horse: FR-030 AC-7 already asks for legs under the body but has no measure; AC-8 adds one.
- Blond hair: FR-031 AC-5 ties the hair to the face picture, which is bright yellow (#f1c40f); AC-6 sets a natural
  blond for both the picture and the model. AC-5 is unchanged.
- Rider in the jump: no criterion covered the posture; FR-031 AC-7 adds it. FR-031 AC-2 (stays in the saddle) and FR-033
  are unchanged.
- FR-004 AC-2, FR-005 AC-2, FR-015 AC-1, FR-017 AC-4 and FR-031 AC-1 are testable as written and unchanged.
- The limits (15 cm, HSV range, 20-45 degrees) are defaults and were not measured on the current build.

### Questions asked
None. Defaults are listed under "Sinu eest otsustatud" (part for version 3).

### Result
REQUIREMENTS.md v3 written, status AWAITING_HUMAN_SIGNOFF. New: FR-030 AC-8, FR-031 AC-6 and AC-7. Changed: NFR-001,
NFR-008, NFR-015.

### Sign-off (2026-12-24)
- The human signed off version 3: "Kinnitan, tee lõpuni (Recommended)" (88AE461A). No default was objected to.

## Round 4 (2026-12-25), requirements-analyst: when a horse is nervous (requirements version 4)

Input: FR-020 AC-3 named a nervous horse without saying when a horse is nervous. The orchestrator asked the human, who
answered "jah, mõlemad soovitatud" (B0A096A6): a horse is nervous when it refuses in front of an obstacle, and then it
snorts or neighs. The v3 sign-off is archived in `signoffs/v3.json`.

### Interpretation
- FR-020 AC-3 points to the refusal already defined in FR-014 AC-3, so a test can trigger it and check the sound
  (E155D549). No time limit or other condition was added.

### Questions asked
None by the analyst.

### Result
REQUIREMENTS.md v4 written. Changed: FR-020 AC-3 only.

### Sign-off (2026-12-25)
- The human signed off version 4 with the same answer, "jah, mõlemad soovitatud" (B284E468). The question had said that
  only this sentence changes and that the answer counts as the confirmation of the new version.

## Round 5 (2026-12-25), requirements-analyst: airy interface and recorded sounds (requirements version 5)

Input: the human tried the game and did not accept it (6D28A27E): "Helis on kuulda mingit veidrat piikusvat lisahäält. See
tuleb üle kontrollida ja eemaldada. Kasutajaliides (nupud, nende taustad jms) on kuidagi igavad ja vanamoelised. Tee need
moodsamaks." Of three samples they chose "1, õhuline" (A167B358). The squeak is the synthesised bird song (22C737C4).
The v4 sign-off is archived in `signoffs/v4.json`.

### Interpretation
- FR-036 binds the sample's colours, rounding, shadows and typeface, not its words, buttons, layout or bar pictures: the
  sample shows a drop and a heart where FR-006 AC-1 asks for a bucket and a smiling face, and FR-006 is unchanged.
- The sample's yellow, orange and blue have a contrast of 1.5 to 2.6:1 with white and the empty track. NFR-003 asks 3:1 for
  icons, so a darker edge of the same hue is allowed.
- FR-020 AC-5 to AC-7 make "päris salvestatud helid" checkable. The limits (30 s, 60 s, 35 %, 20 dB) are defaults; they
  were not measured on candidate recordings.
- FR-026 AC-6 covers UX-37; no earlier criterion did.
- NFR-015 gets three interface pictures. The present pictures 2 and 6 do show the farm panel, no other menu is shown.

### Questions asked
None. Defaults are listed under "Sinu eest otsustatud" (part for version 5).

### Result
REQUIREMENTS.md v5 written, status AWAITING_HUMAN_SIGNOFF. New: FR-036, FR-020 AC-5 to AC-7, FR-026 AC-6. Changed: NFR-015.

### Sign-off (2026-12-25)
- The human signed off version 5: "Kinnitan, tee lõpuni (Recommended)" (FDFAD5F6). No default was objected to.

## Round 6 (2026-12-28), requirements-analyst: turning view and chewing by distance (requirements version 6)

Input: the human tried the exe of iteration 11 and did not accept it (15D43604): "Maailmas ringi liikudes püsis vaade vaid
ühes suunas ja automaatset kaamera keeramist selja taha liikumisel ei toimunud. Ehk siis vaade võiks keerata kaasa. Hobuste
mälumise häält on kuulda kogu aeg sama valjusti. Loogiline oleks, et hobustele lähemal kuuleb häält valjemini ja kaugemale
minnes kuuleb vaiksemalt ja väga kaugelt ei kuule üldse." The v5 sign-off is archived in `signoffs/v5.json`.

### Interpretation
- FR-004 AC-4 to AC-8: the direction is taken from the view at the key press and kept while the key is held. Without that,
  a held "left" with a turning camera makes the character run in circles.
- FR-020 AC-8: distances come from farm_map.gd: the stall spot is 5.0 m from both horses, the paddock spot 14.9 m from the
  nearer one, the arena and meadow spots over 40 m. The other horse always stays in its stall, so "no horse in the
  stable" does not happen in normal play today; the rule is written all the same.
- FR-020 AC-2: the whole farm is outdoors, so birds are heard everywhere. Sound files do not change.
- The world's own walk directions (east, south) can stay as the tests use them; only the meaning of keys changes.
- JUHEND.md (walking) needs a sentence on what the keys mean. No text in the game changes, so no new voice lines.

### Locked acceptance tests that contradict version 6
- `test_ui_everywhere.gd`, `t_walk`: expects each key to walk in a fixed compass direction.
- `test_fr020_sounds.gd`, `t_fade`: its last check expects a sound file outdoors that does not play at the stable.
- `test_fr032_world.gd` needs no change: `t_ac7` checks the turning camera as it is.

### Questions asked
None. Defaults are listed under "Sinu eest otsustatud" (part for version 6).

### Result
REQUIREMENTS.md v6 written, status AWAITING_HUMAN_SIGNOFF. New: FR-004 AC-4 to AC-8, FR-020 AC-8 and AC-9, A-13. Changed:
FR-020 AC-2.

## Round 7 (2026-12-29), requirements-analyst: mouse clicks, controls page, own graphics settings (requirements version 7)

Input: the human tried the exe of iteration 14 and did not accept it (2EC0C0D0): "Mis nuppudega saan mängu juhtida? Hiirega
vajutades menüü nuppudele siis need ei toimi. Tahan valida ka resolutsiooni või muid parameetreid, et graafikat parandada või
muuta kehvemaks ning arvutile sobivamaks." Reopened by 3BCCB4F2. The v6 sign-off is archived in `signoffs/v6.json`.

### Interpretation
- FR-037: the length of a click was named nowhere. The locked `click()` in `ui_suite.gd` sends press and release without a
  frame between them.
- FR-039: "resolutsioon" is the size of the 3D picture in percent, with its pixels shown. The menus stay sharp, so no choice
  can make the way back unreadable. Values above 100 % are there because the human also wants a better picture.
- A-14: drawing the 3D picture larger than the screen was not tried in the game; the developer checks it first.
- FR-032 AC-5 gets one exception (shadows off), only for own settings.
- The present JUHEND.md has a section "Juhtimine" with the keys and names neither silent voices nor simple shapes. The old
  copy in `iterations/2/reviews/ux-screens/work/` is another file. So only the graphics part of JUHEND.md needs new text.
- New texts need new voice lines (FR-019 AC-4).

### Questions asked
None. Defaults are listed under "Sinu eest otsustatud" (part for version 7).

### Result
REQUIREMENTS.md v7 written, status AWAITING_HUMAN_SIGNOFF. New: FR-037, FR-038, FR-039, A-14. Changed: FR-026 AC-3, FR-029
AC-1, FR-032 AC-5, FR-034 (introduction and AC-4), FR-036 (list of screens), NFR-008.

### Sign-off (2026-12-29)
- The human signed off version 7: "Kinnitan, tee lõpuni" (48E2A556). No default was objected to.
