#!/usr/bin/env bash
# Starts the tests with a save folder of their own, so the designer's saves and settings are never touched.
#   tests/run.sh                    all checks of the quick test
#   tests/run.sh gauhati save       only these
#   tests/run.sh old h_fight roof_arena        an old test from tests/old, with its words
#   tests/run.sh old -w k_run city 3           the same in a window (for pictures: .godot/quick_test/pictures)
cd "$(dirname "$0")/.." || exit 3
G="${GODOT:-/c/game DeV/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
[ -x "$G" ] || { echo "Godot was not found: $G"; exit 3; }
HERE="$(cygpath -m "$PWD")"
export APPDATA="$(cygpath -w "$PWD/.godot/quick_test/appdata")"
mkdir -p .godot/quick_test/appdata .godot/quick_test/pictures
if [ "$1" = old ]; then
	shift; how=(--headless --fixed-fps 60)
	[ "$1" = -w ] && { how=(--resolution 1280x720); shift; }
	name="$1"; shift
	exec timeout "${T:-120}" "$G" "${how[@]}" --path . --script "$HERE/tests/old/$name.gd" -- "$@" </dev/null
fi
exec "$G" --headless --path tests/runner --script "$HERE/tests/quick_test.gd" -- "$@" </dev/null
