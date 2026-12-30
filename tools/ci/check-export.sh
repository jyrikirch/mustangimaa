#!/usr/bin/env bash
# Checks the exported game (tools/ci/check_export.gd): texts, voices, sounds, fonts, pictures and models come from the pack, and
# every screen shows Estonian and no text keys. An exe is also started itself, without a window.
# Usage: bash tools/ci/check-export.sh <game.pck | Mustangimaa.exe>
# A pack needs no export templates: godot --headless --path . --export-pack "Windows Desktop" <game.pck>
set -euo pipefail
native() { cygpath -m "$1" 2>/dev/null || echo "$1"; }
game="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
project="$(cd "$(dirname "$0")/../.." && pwd)"
# An empty folder: from the project folder Godot would find every file, also one that is missing in the game.
empty="$(mktemp -d)"
trap 'cd /; rm -rf "$empty" || true' EXIT     # an exe is copied into it, 173 MB
mkdir "$empty/check" "$empty/saves" "$empty/game"
cd "$empty/check"
EXPORT_CHECK_FOLDER="$(native "$empty/saves")" godot --headless --main-pack "$(native "$game")" \
  -s "$(native "$project")/tools/ci/check_export.gd" -- "--project=$(native "$project")"

case "$game" in
  *.exe)
    cp "$game" "$empty/game/"
    cd "$empty/game"
    rc=0
    "./$(basename "$game")" --headless --quit-after 300 > "$empty/exe.txt" 2>&1 || rc=$?
    cat "$empty/exe.txt"
    # Stopped after 300 frames in the middle of the music, the engine complains of the sounds still in use. Nothing else may be wrong.
    # One awk that reads to the end: with a pipe into grep -q and pipefail an exe with very many errors would pass.
    if [ "$rc" != 0 ] || ! awk '/ERROR/ && !/resources still in use at exit/ { bad = 1 } END { exit bad }' "$empty/exe.txt"; then
      echo "The exe ended with exit code $rc or reported an error (above)." >&2
      exit 1
    fi
    if ! grep -q 'game started' mustangimaa.log || [ ! -d save ]; then
      echo "The exe did not make its log and its save folder beside itself." >&2
      exit 1
    fi
    echo "The exe starts and ends without an error."
    ;;
esac
