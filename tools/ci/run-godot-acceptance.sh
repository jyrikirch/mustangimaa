#!/usr/bin/env bash
# Runs the locked Godot acceptance runner headless, keeps its output in a log and writes JUnit XML from it.
# Usage: bash tools/ci/run-godot-acceptance.sh <log file> <junit xml file>
# Exit code: the runner's own (non-zero when any acceptance test failed).
set -uo pipefail
log="$1"
xml="$2"
godot --headless --path . -s res://tests/acceptance/game/runner.gd 2>&1 | tee "$log"
rc=${PIPESTATUS[0]}
node tools/ci/godot-log-to-junit.mjs "$log" "$xml" || rc=1
exit "$rc"
