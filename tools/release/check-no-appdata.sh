#!/usr/bin/env bash
# NFR-006 / ARCH-2 / SEC-F-5: run the exported exe with %APPDATA% and %LOCALAPPDATA% pointed at empty folders and
# fail if anything (file or folder) is left there after the game exits. The game writes only to its own folder.
# Usage: check-no-appdata.sh <path/to/Mustangimaa.exe>
set -euo pipefail
exe="$1"
probe="$(mktemp -d)"
trap 'rm -rf "$probe" || true' EXIT     # the exe is copied into it, 173 MB
mkdir -p "$probe/roaming" "$probe/local"
# The exe runs from a copy in its own folder so its save folder does not land next to the release files.
mkdir -p "$probe/game"
cp "$exe" "$probe/game/"
APPDATA="$(cygpath -w "$probe/roaming" 2>/dev/null || echo "$probe/roaming")" \
LOCALAPPDATA="$(cygpath -w "$probe/local" 2>/dev/null || echo "$probe/local")" \
  "$probe/game/$(basename "$exe")" --headless --quit-after 300
left="$(find "$probe/roaming" "$probe/local" -mindepth 1)"
if [ -n "$left" ]; then
  echo "NFR-006 violated: the game left these under %APPDATA%/%LOCALAPPDATA%:" >&2
  echo "$left" >&2
  exit 1
fi
echo "NFR-006: nothing written to %APPDATA% or %LOCALAPPDATA%"
