#!/usr/bin/env bash
# export_android.sh <debug|release> <preset> <file name>: exports into build/ and writes a checksum.
set -euo pipefail

mode="$1"
preset="$2"
file="$3"
mkdir -p build
extra=()
if [[ "$file" == *.aab ]]; then extra=(--install-android-build-template); fi

log="$RUNNER_TEMP/export-$file.log"
godot --headless --path . "${extra[@]}" "--export-$mode" "$preset" "$PWD/build/$file" > "$log" 2>&1 || true
if [ ! -s "build/$file" ] || grep -qE 'SCRIPT ERROR|ERROR:' "$log"; then
    tail -n 60 "$log"
    echo "::error::Export of $file failed"
    exit 1
fi
cd build
sha256sum "$file" | tee "$file.sha256"
ls -l "$file"
