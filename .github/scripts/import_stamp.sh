#!/usr/bin/env bash
# Godot does not import a file again when only its import settings changed, so a
# cache would keep the old result. "drop" removes the imports whose settings
# differ from the stamp in the cache, "write" records the settings just used.
set -euo pipefail
store=.godot/imported
stamp=$store/settings.txt
now=$(mktemp)
{
    echo "$(grep '^textures/' project.godot | md5sum | cut -d' ' -f1)  project"
    find assets -name '*.import' -print0 | sort -z | xargs -0 md5sum
} > "$now"
mkdir -p "$store"
if [ "$1" = write ]; then
    mv "$now" "$stamp"
elif [ ! -f "$stamp" ] || [ "$(head -n 1 "$stamp")" != "$(head -n 1 "$now")" ]; then
    echo "No stamp for these settings: importing everything"
    find "$store" -type f -delete
else
    { grep -vxFf "$stamp" "$now" || true; } | while read -r _ file; do
        [ -f "$file" ] || continue
        echo "Settings changed: $file"
        # The results are listed in the file as res://.godot/imported/<name>.
        { grep '^dest_files=' "$file" || true; } | { grep -o 'res://[^"]*' || true; } | sed 's|^res://||' | while read -r made; do
            rm -f -- "$made" "$(sed -E 's/(-[0-9a-f]{32}).*/\1.md5/' <<< "$made")"
        done
    done
fi
