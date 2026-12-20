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
