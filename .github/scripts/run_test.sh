#!/usr/bin/env bash
# run_test.sh <script in tests/> [arguments]: Godot exits with 0 after a failed assert too, so the log decides.
set -uo pipefail

name="$1"
shift
label="$(echo "$name $*" | tr -c 'A-Za-z0-9\n' '_')"
mkdir -p logs
log="logs/$label.log"

XDG_DATA_HOME="$RUNNER_TEMP/user_$label" timeout 600s godot --headless --audio-driver Dummy --language hu --path . \
    --script "res://tests/$name.gd" -- "$@" > "$log" 2>&1
code=$?

if [ $code -ne 0 ] || grep -qE 'SCRIPT ERROR|ERROR:' "$log" || ! grep -qE '_SMOKE_OK|^PASS' "$log"; then
    echo "::error::$name $* failed (exit $code)"
    grep -nE -A3 'SCRIPT ERROR|ERROR:' "$log" | head -n 40
    tail -n 15 "$log"
    exit 1
fi
grep -E '_SMOKE_OK|^PASS' "$log"
