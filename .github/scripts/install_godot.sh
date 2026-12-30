#!/usr/bin/env bash
# Pinned Godot 4.7.2 with the official SHA-512 sums; only the four Android template files are kept.
set -euo pipefail

base=https://github.com/godotengine/godot/releases/download/4.7.2-stable
editor=Godot_v4.7.2-stable_linux.x86_64
templates=Godot_v4.7.2-stable_export_templates.tpz
target="$HOME/.local/share/godot/export_templates/4.7.2.stable"

fetch() {
    curl --fail --location --silent --show-error --retry 3 -o "$RUNNER_TEMP/$1" "$base/$1"
    echo "$2  $RUNNER_TEMP/$1" | sha512sum --check --quiet
}

if [ "$NEED_EDITOR" = true ]; then
    fetch "$editor.zip" 9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65
    mkdir -p "$HOME/godot/bin"
    unzip -q -o "$RUNNER_TEMP/$editor.zip" -d "$RUNNER_TEMP/editor"
    mv "$RUNNER_TEMP/editor/$editor" "$HOME/godot/bin/godot"
    chmod +x "$HOME/godot/bin/godot"
fi

if [ "$NEED_TEMPLATES" = true ]; then
    fetch "$templates" ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079
    mkdir -p "$target"
    unzip -q -o -j "$RUNNER_TEMP/$templates" \
        templates/android_debug.apk templates/android_release.apk templates/android_source.zip templates/version.txt \
        -d "$target"
    rm "$RUNNER_TEMP/$templates"
fi

echo "$HOME/godot/bin" >> "$GITHUB_PATH"
"$HOME/godot/bin/godot" --version
