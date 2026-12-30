# ADR-001: Godot 4 with GDScript only, no addons, instead of the TypeScript web stack
Date: 2026-12-20 · Author (agent): developer · Status: accepted · Requirement IDs: NFR-002, NFR-005, NFR-009, NFR-013, SMB-DEP-1

## Context
Mustangimaa is an offline 3D game for children that ships as one portable Windows exe (NFR-009). The signed-off
requirements name Godot 4 and GDScript (NFR-005) and limit the direct dependencies to 15, Godot and CI actions
included (NFR-002). The factory default stack (typescript-stack.md: Node, a web server, Docker) is built for web
services, not for a desktop 3D game.

## Decision
- Engine: Godot 4, pinned to one exact version (`GODOT_VERSION: 4.8-stable` in the workflows; `config/features`
  "4.8" in project.godot). GL Compatibility renderer so older family PCs run it.
- Language: GDScript only. No C#/.NET, no GDExtension, no addons, no editor plugins.
- The game logic is a headless facade (`src/core/core.gd` and small modules next to it) so all acceptance tests
  run with `godot --headless` in CI (NFR-013). Scenes and UI (`src/game/`) only call the facade.
- Everything else (number words, fonts, pictures, sounds, voice placeholders, SBOM) is produced by small project
  scripts in `tools/` with the Python and Node standard libraries; nothing is downloaded at build time except the
  hash-checked Godot release in CI.

## Alternatives considered (including "do nothing" and "write it ourselves")
- TypeScript + three.js in Electron: a browser engine and Node runtime in the exe (hundreds of transitive
  packages), against NFR-002 and the one-exe rule.
- Godot with C#: needs the .NET runtime in the exe and a second toolchain; rejected by NFR-005.
- Unity / Unreal: proprietary licences, large runtimes, accounts; no offline-only guarantee.
- Write our own engine: far beyond a 30-line rule; Godot is the smallest complete option.

## Consequences: security & maintenance cost
- New dependencies (direct/transitive): 1 runtime dependency (Godot engine export template, MIT); its third-party
  components (FreeType, HarfBuzz, libogg/vorbis, …) ship inside it and are listed by Godot's COPYRIGHT.txt.
  CI uses 3 pinned actions (checkout, setup-node, attest-build-provenance).
- Maintainer health: Godot Foundation, large active community, regular stable and patch releases.
- Patch frequency: patch releases every few weeks to months; Renovate's custom manager proposes them, minimum
  release age 3 days; RUNBOOK commits to moving to a supported Godot version within 3 months of end of support.
- Exit cost: high for the scenes (Godot-specific), low for the logic (plain GDScript dictionaries and JSON save
  files that any engine could read).
