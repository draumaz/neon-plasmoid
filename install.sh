#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ID="org.kde.plasma.homeassistant"
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/$PLUGIN_ID"
RELOAD=false

if [[ "${1:-}" == "--reload" ]]; then
    RELOAD=true
fi

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "Error: kpackagetool6 not found. This plasmoid requires KDE Plasma 6." >&2
    exit 1
fi

STOPPED_MODE=""
restart_plasma_if_stopped() {
    if [[ "$STOPPED_MODE" == "systemd" ]]; then
        echo "Starting plasmashell via systemd..."
        systemctl --user start plasma-plasmashell.service
        STOPPED_MODE=""
    elif [[ "$STOPPED_MODE" == "process" ]]; then
        echo "Starting plasmashell..."
        if command -v systemd-run >/dev/null 2>&1; then
            systemd-run --user --collect -- /usr/bin/plasmashell >/dev/null 2>&1
        else
            setsid -f /usr/bin/plasmashell >/dev/null 2>&1 < /dev/null
        fi
        STOPPED_MODE=""
    fi
}
trap restart_plasma_if_stopped EXIT

if [[ "$RELOAD" == true ]]; then
    if systemctl --user is-active --quiet plasma-plasmashell.service 2>/dev/null; then
        echo "Stopping plasmashell (systemd) before updating (preserves widget configuration)..."
        systemctl --user stop plasma-plasmashell.service
        STOPPED_MODE="systemd"
    elif pgrep -x plasmashell >/dev/null 2>&1; then
        echo "Stopping plasmashell before updating (preserves widget configuration)..."
        kquitapp6 plasmashell 2>/dev/null || killall plasmashell 2>/dev/null || true
        for _ in $(seq 1 20); do
            pgrep -x plasmashell >/dev/null 2>&1 || break
            sleep 0.25
        done
        STOPPED_MODE="process"
    fi
fi

if [[ -d "$INSTALL_DIR" ]]; then
    # Update files in-place instead of `kpackagetool6 -u`, which deletes the
    # package directory first and causes System Tray to destroy the applet
    # instance and wipe its saved config (URL, access token, entities).
    echo "Updating existing $PLUGIN_ID plasmoid in-place..."
    mkdir -p "$INSTALL_DIR/contents"
    if command -v rsync >/dev/null 2>&1; then
        rsync -a --delete "$SCRIPT_DIR/contents/" "$INSTALL_DIR/contents/"
    else
        cp -a "$SCRIPT_DIR/contents/." "$INSTALL_DIR/contents/"
    fi
    cp -f "$SCRIPT_DIR/metadata.json" "$INSTALL_DIR/metadata.json"
else
    echo "Installing $PLUGIN_ID plasmoid..."
    kpackagetool6 -t Plasma/Applet -i "$SCRIPT_DIR"
fi

echo ""
echo "Installed $PLUGIN_ID successfully."

if [[ "$RELOAD" == true ]]; then
    echo "Clearing Plasma QML cache..."
    rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/plasmashell/qmlcache"
    restart_plasma_if_stopped
    echo "Plasma reloaded."
else
    echo "  - Desktop / Panel: Right-click desktop or panel -> Add Widgets -> Home Assistant"
    echo "  - System Tray:     Right-click System Tray -> Configure System Tray -> Entries -> Home Assistant"
    echo "  - Standalone test: plasmawindowed $PLUGIN_ID"
    echo "  - Reload Plasma:   ./install.sh --reload"
fi
