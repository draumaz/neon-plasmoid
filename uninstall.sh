#!/usr/bin/env bash
set -euo pipefail

PLUGIN_ID="org.kde.plasma.homeassistant"

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "Error: kpackagetool6 not found." >&2
    exit 1
fi

kpackagetool6 -t Plasma/Applet -r "$PLUGIN_ID"
echo "Uninstalled $PLUGIN_ID."
