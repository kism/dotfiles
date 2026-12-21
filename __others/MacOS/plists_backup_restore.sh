#!/usr/bin/env bash

if [ "$(uname)" != "Darwin" ]; then
    echo "This script is for MacOS only."
    exit 1
fi

if [ "$1" != "backup" ] && [ "$1" != "restore" ]; then
    echo "Usage: $0 [backup|restore]"
    exit 1
fi

# Set working dir
cd "$(dirname "$0")" || exit

plists=(
    "Application Support/com.nuebling.mac-mouse-fix/config.plist"
    "Preferences/com.crowdcafe.windowmagnet.plist"
    # Sandboxed (App Store), the container is blocked without Full Disk Access for your terminal
    "Containers/com.coteditor.CotEditor/Data/Library/Preferences/com.coteditor.CotEditor.plist"
)

for plist in "${plists[@]}"; do
    echo "$1 $plist"
    if [ "$1" == "backup" ]; then
        mkdir -p "Library/$(dirname "$plist")"
        # defaults exports an empty plist instead of failing when it can't read the file (e.g. blocked container)
        exported="$(defaults export "$HOME/Library/$plist" - 2>/dev/null)"
        if ! grep -q "<key>" <<<"$exported"; then
            echo "Nothing readable at $HOME/Library/$plist (Full Disk Access for your terminal?), skipping"
            continue
        fi
        echo "$exported" >"Library/$plist"
    else
        defaults import "$HOME/Library/$plist" "Library/$plist"
    fi
done
