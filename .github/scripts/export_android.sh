#!/usr/bin/env bash
# export_android.sh <debug|release> <preset> <file name>: exports into build/ and writes a checksum.
# The shader baker needs a renderer, so the editor runs on a virtual screen with a software Vulkan driver.
set -euo pipefail

mode="$1"
preset="$2"
file="$3"
mkdir -p build
extra=()
if [[ "$file" == *.aab ]]; then extra=(--install-android-build-template); fi

log="$RUNNER_TEMP/export-$file.log"
if ! ls /usr/share/vulkan/icd.d/lvp_icd*.json > /dev/null 2>&1; then
    sudo apt-get update -qq
    sudo apt-get install -y -qq --no-install-recommends mesa-vulkan-drivers libvulkan1 xvfb > /dev/null
fi
xvfb-run -a godot --path . --rendering-method mobile --audio-driver Dummy "${extra[@]}" "--export-$mode" "$preset" "$PWD/build/$file" > "$log" 2>&1 || true
if [ ! -s "build/$file" ] || grep -qE 'SCRIPT ERROR|ERROR:' "$log"; then
    tail -n 60 "$log"
    echo "::error::Export of $file failed"
    exit 1
fi
baked="$(unzip -l "build/$file" | grep -c 'shader_cache/SceneForwardMobileShaderRD.*\.cache' || true)"
echo "$file: $baked baked scene shaders"
if [ "$baked" -eq 0 ]; then
    echo "::error::$file holds no baked shaders"
    exit 1
fi
cd build
sha256sum "$file" | tee "$file.sha256"
ls -l "$file"
