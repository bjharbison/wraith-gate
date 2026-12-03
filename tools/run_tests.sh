#!/usr/bin/env bash
# Runs the static validator, then the headless Godot suite.
# A SCRIPT ERROR anywhere in the Godot output fails the run, because GDScript
# runtime errors skip the rest of a test without counting as a failure.
set -u
cd "$(dirname "$0")/.."

python3 tests/validate_project.py || exit 1

GODOT="${GODOT_BIN:-$(command -v godot4 || command -v godot || true)}"
if [ -z "$GODOT" ]; then
	echo "Godot not found (set GODOT_BIN); skipped headless tests."
	exit 0
fi

"$GODOT" --headless --path . --import >/dev/null 2>&1
out="$("$GODOT" --headless --path . --script tests/headless_tests.gd 2>&1)"
code=$?
echo "$out" | grep -vE "^\s*$|ObjectDB instances leaked|Leaked instance|resources still in use|^\s+at: "
if echo "$out" | grep -q "SCRIPT ERROR"; then
	echo "FAILED: script errors during tests (see above)."
	exit 1
fi
exit $code
