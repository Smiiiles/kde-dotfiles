#!/usr/bin/env bash
set -euo pipefail

IFACE=org.kde.KWin.InputDevice
MGR=/org/kde/KWin/InputDevice
DEV=""

prop() {
    busctl --user get-property org.kde.KWin "$1" $IFACE "$2" | cut -d' ' -f2- | tr -d '"'
}

osd() {
    gdbus call --session --dest org.kde.plasmashell --object-path /org/kde/osdService --method org.kde.osdService.showText input-touchscreen "$1" >/dev/null
}

for d in $(busctl --user get-property org.kde.KWin $MGR org.kde.KWin.InputDeviceManager devicesSysNames | sed 's/^as [0-9]* //' | tr -d '"'); do
    p="$MGR/$d"
    if [ "$(prop "$p" touch)" = "true" ] && [ "$(prop "$p" tabletTool)" = "false" ]; then
        DEV="$p"
        break
    fi
done

if [ -z "$DEV" ]; then
    osd "No touchscreen found"
    exit 1
fi

if [ "$(prop "$DEV" enabled)" = "true" ]; then
    busctl --user set-property org.kde.KWin "$DEV" $IFACE enabled b false
    osd "Touchscreen off"
else
    busctl --user set-property org.kde.KWin "$DEV" $IFACE enabled b true
    osd "Touchscreen on"
fi
