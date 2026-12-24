# ADR-002: Fonts, pictures, sounds and voice are made in the project (with placeholders for voice)
Date: 2026-12-20 · Author (agent): developer · Status: accepted · Requirement IDs: NFR-010, NFR-011, FR-002, FR-019, FR-020, SMB-DEP-1

## Context
Every asset needs a source, an allowed licence and an author (NFR-011). The developer environment has no network
access (downloads are blocked) and no Estonian speech synthesiser. The game still needs: print and handwriting
fonts with all Estonian letters (FR-002), pictures for menus and tasks, hoof/neigh/ambient sounds and acoustic
music (FR-020), and a voice file for every text and every number 0–1000 (FR-019 AC-4).

## Decision
- Print font: Open Sans SemiBold (OFL-1.1), the default font compiled into Godot 4.8, saved unchanged as
  `assets/fonts/OpenSans-SemiBold.woff2`; OFL text in LITSENTSID.txt.
- Handwriting font: `Kirjatahed.ttf` (CC0), drawn from pen strokes by `tools/fonts/make_cursive_font.py`; the
  script fails when a text uses a character the font lacks.
- Pictures: SVGs drawn by `tools/art/make_icons.py` (CC0).
- Sounds and music: synthesised by `tools/audio/make_sounds.py` (Karplus-Strong guitar, filtered noise hooves),
  encoded to Ogg Vorbis with the locally installed VLC (a developer tool, not shipped).
- Voice: `tools/voice/make_voice.py` creates a silent Ogg placeholder per text key so the build check passes and
  the game runs; a real Estonian recording or synthesised line replaces the file with the same name.

## Alternatives considered (including "do nothing" and "write it ourselves")
- Download OFL/CC0 assets (Google Fonts, freesound, TartuNLP speech): blocked here; remains the plan for voice
  and recorded sounds in a later iteration, each with its own ASSETS.csv row.
- Windows system fonts / voices: licences do not allow shipping; Windows has no Estonian voice.
- Leave voice files out: fails FR-019 AC-4 and the build.

## Consequences: security & maintenance cost
- New dependencies (direct/transitive): none at runtime; Python 3 and VLC are developer tools only.
- Maintainer health: own scripts, about 600 lines in total.
- Patch frequency: re-run the scripts when texts change (RUNBOOK lists them).
- Exit cost: low; any file can be replaced by a better asset with the same name.
- Known gap: voice lines are silent and sounds are synthesised, not recorded (FR-019 AC-1..3, FR-020 "päris
  salvestatud"); reported as a known limitation and listed for the manual release checks.

## Amendment 2026-12-24 (iteration 5): voice licence
- The voice files are no longer silent: the human generated them with the TartuNLP text-to-speech service in
  iteration 3. They were recorded as CC BY 4.0, which nothing supports.
- They are now recorded as CC-BY-NC-SA-4.0, the licence on the model card of TartuNLP's model
  (<https://huggingface.co/tartuNLP/fastpitch-est>), which also asks for prior written consent for commercial use.
  TartuNLP does not state terms for the generated audio.
- NFR-011 allows other licences only by the human's decision. The human accepted this one, with that open point,
  for the voice files of the free game (decision 389EC9B3).
- Consequences: the voices, and a game that contains them, may not be used commercially. The repository's GPL-3.0
  `LICENSE` covers the code, not `assets/voice/`. Exit: replace the files in `assets/voice/`.
