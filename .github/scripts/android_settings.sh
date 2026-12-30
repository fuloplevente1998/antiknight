#!/usr/bin/env bash
# Tells the headless Godot editor where the Android SDK and Java are.
set -euo pipefail

if [ ! -x "$ANDROID_HOME/build-tools/36.1.0/apksigner" ] || [ ! -d "$ANDROID_HOME/platforms/android-36" ]; then
    manager="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
    yes | "$manager" --licenses > /dev/null || true
    "$manager" --install "build-tools;36.1.0" "platforms;android-36" > /dev/null
fi
echo "$ANDROID_HOME/build-tools/36.1.0" >> "$GITHUB_PATH"

config="${XDG_CONFIG_HOME:-$HOME/.config}/godot"
mkdir -p "$config"
cat > "$config/editor_settings-4.7.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$JAVA_HOME"
SETTINGS
