#!/usr/bin/env bash
# Installs the pinned Godot editor (console build) and its export templates on a Windows CI runner.
# Usage: bash tools/ci/install-godot.sh <version, e.g. 4.8-stable> <install folder>
# Both downloads are checked against the SHA512-SUMS.txt that the Godot project publishes with the release;
# a file missing from that list or with another hash stops the build. The version itself is pinned in the
# workflows (GODOT_VERSION) and moved only by a reviewed Renovate pull request.
set -euo pipefail

ver="$1"
dest="$2"
base="https://github.com/godotengine/godot/releases/download/${ver}"
editor="Godot_v${ver}_win64.exe.zip"
templates="Godot_v${ver}_export_templates.tpz"

mkdir -p "$dest"
cd "$dest"
curl -fsSL --retry 3 -o SHA512-SUMS.txt "${base}/SHA512-SUMS.txt"
for f in "$editor" "$templates"; do
  curl -fsSL --retry 3 -o "$f" "${base}/${f}"
  grep -E "[[:space:]]\*?${f}\$" SHA512-SUMS.txt > "${f}.sha512"
  sha512sum -c "${f}.sha512"
done

# Git Bash on the GitHub runner has no unzip, and its own tar cannot read zip files. The tar.exe that ships with
# Windows can (a .tpz is a zip file too).
wintar="$(cygpath -u "$SYSTEMROOT")/System32/tar.exe"

"$wintar" -xf "$editor"
# The console build finds the editor by its own file name and refuses to run when renamed ("Invalid wrapper
# executable name"), so `godot` is a one-line launcher for the bash steps.
printf '#!/usr/bin/env bash\nexec "$(dirname "$0")/Godot_v%s_win64_console.exe" "$@"\n' "$ver" > godot
chmod +x godot

# Export templates go where the editor looks for them: %APPDATA%/Godot/export_templates/<x.y.stable>/
tdir="$(cygpath -u "$APPDATA")/Godot/export_templates/${ver/-/.}"
mkdir -p "$tdir"
# The archive holds one folder, templates/; its files go straight into $tdir.
"$wintar" -xf "$templates" --strip-components=1 -C "$(cygpath -w "$tdir")"

echo "$(cygpath -w "$dest")" >> "$GITHUB_PATH"
./godot --headless --version
