#!/usr/bin/env bash
# ==============================================================================
# apply-portable-kde.sh - Declaratively apply portable KDE Plasma 6 settings
# ==============================================================================
# Uses kwriteconfig6 so host-specific UUIDs (tiling, monitor IDs, kcminputrc)
# and distro-specific look-and-feel packages are never copied across machines.
set -euo pipefail

DRY_RUN=false
PROFILE="${PROFILE:-bazzite}"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run|-n)
            DRY_RUN=true
            shift
            ;;
        --profile)
            if [[ $# -lt 2 ]]; then
                echo "Error: --profile requires a value." >&2
                exit 1
            fi
            PROFILE="$2"
            shift 2
            ;;
        --profile=*)
            PROFILE="${1#*=}"
            shift
            ;;
        --help|-h)
            echo "Usage: $(basename "$0") [--profile <name>] [--dry-run|-n]"
            exit 0
            ;;
        *)
            echo "Error: Unknown option: $1" >&2
            exit 1
            ;;
    esac
done

if [[ "${DRY_RUN}" == "false" ]] && ! command -v kwriteconfig6 >/dev/null 2>&1; then
    echo "Error: kwriteconfig6 not found. Cannot apply KDE Plasma 6 settings." >&2
    exit 1
fi

kw6() {
    if [[ "${DRY_RUN}" == "true" ]]; then
        local display_args=()
        local arg
        for arg in "$@"; do
            arg="${arg//$'\t'/\\t}"
            if [[ -z "${arg}" || "${arg}" == *" "* ]]; then
                display_args+=("'${arg}'")
            else
                display_args+=("${arg}")
            fi
        done
        echo "  [DRY-RUN] kwriteconfig6 ${display_args[*]}"
    else
        kwriteconfig6 "$@"
    fi
}

echo "==> Applying portable KDE Plasma 6 configuration (profile: ${PROFILE})..."

# 1. kdeglobals (Look & Feel, Catppuccin Mocha scheme, monospace Nerd Font)
kw6 --file kdeglobals --group "KDE" --key "LookAndFeelPackage" "org.kde.breezedark.desktop"
kw6 --file kdeglobals --group "General" --key "ColorScheme" "RKO-CatppuccinMocha"
kw6 --file kdeglobals --group "General" --key "fixed" "JetBrainsMono Nerd Font,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"

# 2. kwinrc (macOS-style left window controls, Xwayland scale, 3 desktops in 1 row)
kw6 --file kwinrc --group "org.kde.kdecoration2" --key "ButtonsOnLeft" "XIA"
kw6 --file kwinrc --group "org.kde.kdecoration2" --key "ButtonsOnRight" ""
kw6 --file kwinrc --group "Xwayland" --key "Scale" "1"
kw6 --file kwinrc --group "Desktops" --key "Number" "3"
kw6 --file kwinrc --group "Desktops" --key "Rows" "1"

# 3. kglobalshortcutsrc (KRunner, KWin desktop/tiling/multi-monitor, unbind Meta+1..3 task entries)
kw6 --file kglobalshortcutsrc --group "services" --group "org.kde.krunner.desktop" --key "_launch" $'Meta+Space\tAlt+Space\tAlt+F2'

kw6 --file kglobalshortcutsrc --group "kwin" --key "Switch to Desktop 1" $'Meta+1\tCtrl+F1,Meta+F1\tCtrl+F1,Switch to Desktop 1'
kw6 --file kglobalshortcutsrc --group "kwin" --key "Switch to Desktop 2" $'Meta+2\tCtrl+F2,Meta+F2\tCtrl+F2,Switch to Desktop 2'
kw6 --file kglobalshortcutsrc --group "kwin" --key "Switch to Desktop 3" $'Meta+3\tCtrl+F3,Meta+F3\tCtrl+F3,Switch to Desktop 3'
kw6 --file kglobalshortcutsrc --group "kwin" --key "Window to Desktop 1" "Meta+Shift+1,,Window to Desktop 1"
kw6 --file kglobalshortcutsrc --group "kwin" --key "Window to Desktop 2" "Meta+Shift+2,,Window to Desktop 2"
kw6 --file kglobalshortcutsrc --group "kwin" --key "Window to Desktop 3" "Meta+Shift+3,,Window to Desktop 3"
kw6 --file kglobalshortcutsrc --group "kwin" --key "Overview" "Meta+W,Meta+W,Toggle Overview"
kw6 --file kglobalshortcutsrc --group "kwin" --key "Edit Tiles" "Meta+T,Meta+T,Toggle Tiles Editor"
kw6 --file kglobalshortcutsrc --group "kwin" --key "Window Quick Tile Left" "Meta+Left,Meta+Left,Quick Tile Window to the Left"
kw6 --file kglobalshortcutsrc --group "kwin" --key "Window Quick Tile Right" "Meta+Right,Meta+Right,Quick Tile Window to the Right"
kw6 --file kglobalshortcutsrc --group "kwin" --key "Window Quick Tile Top" "Meta+Up,Meta+Up,Quick Tile Window to the Top"
kw6 --file kglobalshortcutsrc --group "kwin" --key "Window Quick Tile Bottom" "Meta+Down,Meta+Down,Quick Tile Window to the Bottom"
kw6 --file kglobalshortcutsrc --group "kwin" --key "Window to Next Screen" "Meta+Shift+Right,Meta+Shift+Right,Move Window to Next Screen"
kw6 --file kglobalshortcutsrc --group "kwin" --key "Window to Previous Screen" "Meta+Shift+Left,Meta+Shift+Left,Move Window to Previous Screen"

kw6 --file kglobalshortcutsrc --group "plasmashell" --key "activate task manager entry 1" "none,Meta+1,Activate Task Manager Entry 1"
kw6 --file kglobalshortcutsrc --group "plasmashell" --key "activate task manager entry 2" "none,Meta+2,Activate Task Manager Entry 2"
kw6 --file kglobalshortcutsrc --group "plasmashell" --key "activate task manager entry 3" "none,Meta+3,Activate Task Manager Entry 3"

echo "==> Portable KDE Plasma 6 configuration complete."
