# ADR-002: Fonts, pictures, sounds and voice are made in the project (with placeholders for voice)
Date: 2026-12-20 · Author (agent): developer · Status: accepted, amended 2026-12-24 and 2026-12-25 (below: the font, pictures and sounds are different now) · Requirement IDs: NFR-010, NFR-011, FR-002, FR-019, FR-020, FR-036, SMB-DEP-1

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

## Amendment 2026-12-25 (iteration 9, requirements version 5): real recordings, Nunito, new pictures
The human played iteration 8 and rejected it: a squeak in the sound and an old-fashioned look. The synthesised bird song was a
row of 2.5 to 5 kHz tones, as loud as the voices.
- **Sounds and music are real recordings**, all CC0, from bigsoundbank.com and archive.org (decision A0FA0B46). The synthesiser
  script and its files are gone. `tools/audio/cut_recordings.mjs` cuts and joins the recordings and evens out loudness and tone; it
  names every section and every change, so a sound can be made again or replaced. Each file has its own row in `ASSETS.csv`.
- **Hooves:** a walk played faster is no trot. Single steps are cut out and set in the time of each gait (four beats, two, three
  and a pause). Each hoof file holds the three gaits one after the other, and `place_sounds.gd` repeats the part of the gait. The
  pitch rises by 6 % at most; the synthesised hooves needed 75 %.
- **Loops:** the end is faded into the beginning, music where the same bars come again. VLC leaves out a bit of the end and writes
  only rough positions, so `tools/audio/ogg_cut.mjs` ends the Ogg file at the exact sample.
- **Print font:** Nunito (OFL-1.1, variable, unchanged), used in weight 800 through `NunitoExtraBold.tres`. Open Sans is gone.
- **Pictures** in `assets/ui/` are plain SVG files without black outlines, edited by hand; the script that drew the old ones is gone.
- Alternatives: keep the synthesiser with softer tones (the requirement and the human ask for recordings); a separate file for each
  gait (three times the files, and the locked tests expect one hoof sound for each ground); numpy or ffmpeg for the cutting (another
  tool to keep up to date; Node and VLC are here already).
- New dependencies: none at runtime. Node replaces Python for the sounds. Exit cost: low, as before.
- Known gap: the developer measures sounds but cannot hear them. The human listens before a release (NFR-015).
