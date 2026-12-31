#!/usr/bin/env bash
# run_preview.sh <script in tests/> [arguments]: writes screenshots into previews/ with the software renderer.
set -uo pipefail

name="$1"
shift
label="$(echo "$name $*" | tr -c 'A-Za-z0-9\n' '_')"
log="$RUNNER_TEMP/$label.log"
XDG_DATA_HOME="$RUNNER_TEMP/user_$label" timeout 300s xvfb-run -a godot --path . --rendering-method gl_compatibility \
    --audio-driver Dummy --language hu --script "res://tests/$name.gd" -- "$@" > "$log" 2>&1
code=$?
if [ $code -ne 0 ] || grep -qE 'SCRIPT ERROR|ERROR:' "$log"; then
    echo "::error::$name $* failed (exit $code)"
    grep -nE -A3 'SCRIPT ERROR|ERROR:' "$log" | head -n 40
    tail -n 15 "$log"
    exit 1
fi
echo "$name $*: $(ls previews | wc -l) files so far"
