# ADR-004: Threat model (Ohumudel)
Date: 2026-12-24 · Author (agent): developer · Status: accepted · Requirement IDs: SEC-001 to SEC-008, NFR-011, NFR-012, SMB-APP-4

## Context
Version 1 went without a written threat model, a risk the human accepted for that version only (B962569E). Version 2 adds
18 MB of downloaded 3D models and textures. This is a short STRIDE-style model of the whole game.
Amended 2026-12-25 (requirements version 5, SEC-F-19): the downloaded font and recordings, VLC and the speech service (7a to 7d).
Reviewed 2026-12-29 for requirements version 7 (and 6, SEC-F-21): it still fits. `seaded.json` has new values for the picture and the window
(threat 1); each is taken only when it is in a fixed list (`machine_settings.gd`), and there is no new outside file, network function or
release path.

**What is worth protecting**
1. The child's data: first name or nickname, chosen face, age group, progress. It stays on the family PC.
2. The family PC: the game must never become a way to run foreign code.
3. The release: parents trust that the exe is what this repository builds.

**Who or what could do harm:** a save folder copied from another PC or USB stick; a changed or badly made model or
texture file; a compromised build dependency (Godot release, GitHub action, Renovate update); someone with write access
to the repository or the GitHub release; a child or sibling at the same PC. The game has no network connection, no
server, no accounts and no payments, so there is no remote attacker at run time.

**Trust boundaries:** save folder and settings file → game · downloaded asset files → repository → Godot importer →
exe · downloaded font → repository → exe → the player's PC · downloaded recordings and answers of the speech service → VLC on
the developer's PC → repository → exe · GitHub Actions, Godot release and scanners → build · GitHub release page → the parent's PC.

## Decision: threats and how they are handled

| # | Part | Threat (STRIDE) | What stops it | What is left |
|---|---|---|---|---|
| 1 | Save files (`save/*.json`, `seaded.json`) | Tampering, elevation: a file made to run code when it is loaded | Plain JSON with a schema (`profile_schema.gd`), at most 1 MB, unknown fields dropped. No Godot resource, scene or script is ever loaded from the save folder; the locked SEC-003 test forbids the unsafe calls | Anyone with the folder can change a child's stars. Accepted: it is a game |
| 2 | Save files | Information disclosure: the child's name | Local files only, no network code (SEC-002 test), no names in the log, the form suggests a nickname | Another user of the PC, or whoever finds the USB stick, can read the names. Accepted, and the guide says where the files are |
| 3 | Save files | Denial of service: broken or half-written files | Temporary file and rename, `.bak`, unreadable files are set aside as `.rikutud` | none known |
| 4 | Parent gate | Elevation: a child gets into the settings | Documented as a child lock, not a security control (SEC-005) | Accepted |
| 5 | Downloaded 3D models and textures (Quaternius, ambientCG) | Tampering, elevation: a crafted glTF, FBX, JPG or PNG that attacks a parser | The files are read only by Godot's importer, on the developer's PC and in CI, never on a player's PC: the exe holds only the converted meshes and pictures. Models carry no scripts; the import script (`tools/import/model_import.gd`) keeps only meshes, bones and ten named animations, and drops the rest. The `test` job imports first, with a read-only token and no secrets | A parser flaw in Godot could be used against the build. The `release` job imports too and can sign and publish (see 9). The files are fixed in git and change only by a reviewed pull request |
| 6 | Models and textures | Repudiation, legal: a file with another licence or origin gets in | `assets/ASSETS.csv` names page, licence and author of every file; CI fails without an entry, without CC0 for world models, for a model without its licence file, and for unused files | The CC0 statement was read on the pack pages once (2026-12-24). A later change of a page does not change what was granted |
| 7 | Models and textures | Denial of service: files so large that the game does not start | Only used files are copied (`tools/art/prepare_models.py`), exe size limit in the release job, start time and frame rate measured on the reference PC before each release (NFR-008). After a small Godot update, which goes out by itself, they are measured within 7 days | A slow engine update can be out for up to 7 days, or longer when nobody answers |
| 7a | The print font `Nunito.ttf` (downloaded from the Google Fonts repository) | Tampering, elevation: a crafted font that attacks the font parser. Unlike the models, the font is in the exe as it was downloaded and is read on the player's PC whenever text is drawn | One file from a known source, unchanged; `assets/ASSETS.csv` holds its address and SHA-256 and a unit test compares them, so a swapped file is seen in CI. It is part of the game hash, so a new font needs a new yes. The game never loads a font from outside the exe | The hash was taken from our own download (2026-12-25); a file altered at the source before that would not be noticed. Whoever changes font and hash in one pull request passes the test; the review is what stops it |
| 7b | The nine source recordings (BigSoundBank, Internet Archive) and VLC, which decodes and encodes them | Tampering, elevation: a crafted MP3 that attacks VLC on the developer's PC; a page that later serves another file | The MP3 files are not in the repository or the exe and are never read in CI or by a player. `tools/audio/cut_recordings.mjs` compares each one with its SHA-256 in `assets/ASSETS.csv` before VLC opens it. The game holds only the Ogg files that VLC wrote anew, and Godot's decoder reads those on the player's PC | The first download was decoded without a hash to compare it with. VLC is the developer's own installation and is updated by hand |
| 7c | Font and recordings | Repudiation, legal: a file with another licence or origin gets in | A row of its own for every sound and the font: page, author, licence, what was changed (locked tests of FR-020 AC-5 and NFR-011) | The licences were read on the pages once. One page did not name its recordist, so the site is named |
| 7d | The speech service (TartuNLP) that made the voice files | Tampering: a wrong or crafted answer becomes a voice file. Information disclosure: what is sent to it | Development time only, started by hand, over HTTPS. It gets only the game's own texts, never a name of a player or horse. The answers are encoded anew by VLC, fixed in git and part of the game hash; CI fails on a missing or silent file | The answer has no size limit, and no list of hashes shows a swapped voice file (SEC-F-12, low). Whether a line says the right words only a listener can tell |
| 8 | Build dependencies | Tampering: a poisoned Godot release or GitHub action | Actions pinned by commit hash, Godot checked against the published SHA-512 list, new versions wait 3 days, no addons and no packages in the game. Only small Godot updates of an approved game are released without the user; larger ones and any other change wait for a yes (`tools/release/plan.mjs`) | The hash list comes from the same place as the archive, and small Godot updates merge and are released by themselves; the user chose that (FAAFEA1A) and looks at each within 7 days (open finding SEC-F-2, medium) |
| 9 | Building and signing the release | Elevation: code in the release job uses the signing token | The job runs only on `main` after `test` and `scan` passed and `plan` said `release` for the same commit; `plan` has a read-only token; the tools in `src/tools` are not in the exe | One job both builds and signs, and may also open issues (SEC-F-8, low) |
| 10 | The release page | Spoofing: a false exe is offered | SHA-256 checksum, sigstore build provenance, built only in CI from `main`; the guide shows how to check both | The checksum lies beside the exe, so only the provenance proves the origin (SEC-F-6, low). The exe has no Authenticode signature, so Windows warns; the parent decides |
| 10a | The user's yes (`release/approvals.json`) | Spoofing, repudiation: a release goes out that the user never approved | The newest record must be a yes from the user with its decision ID, the hash of exactly this game, the hashes of all pictures and the video, and measured speed within the limits; a no stops everything after it; a withdrawn game stays held back until a yes that knows of the withdrawal, even when nobody recorded a no; an engine version that was withdrawn with one game does not come back by itself with a newer one (SEC-F-17); an unreadable file or an unreachable GitHub releases nothing | The script cannot tell who wrote the record. Whoever may merge into `main` could write a false one; the pull request, the branch protection and the decision log are what shows it |
| 11 | Files next to the exe | Tampering: an `override.cfg` or `.pck` changes the game | Overrides are off in `project.godot`; the data is inside the exe | Whoever can write there can replace the exe itself. Accepted |
| 12 | Test and picture commands | Elevation: test hooks reachable by players | `debug_*` functions do nothing in a release build; `src/tools` is left out of the exe; the commands run on a throw-away folder | none known |

## Alternatives considered (including "do nothing" and "write it ourselves")
- Do nothing: allowed only for version 1.
- Import the models at run time from files beside the exe: rejected, because it would move the parsers for foreign files to
  the players' PCs (threat 5).
- Convert the models in a separate sandbox and commit only the result: safer against a flaw in the importer, but the
  origin could no longer be compared with the pack, and every Godot update would need the conversion by hand.

## Consequences: security & maintenance cost
- New dependencies (direct/transitive): none.
- Review this model when a new kind of outside file, a network function or a new release path is added, and at each new
  requirements version.
- Open items with an owner in the security follow-ups: SEC-F-2, SEC-F-6, SEC-F-8, SEC-F-9. None is high.
