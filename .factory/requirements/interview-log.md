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
