#!/usr/bin/env bash
# Translucent top panel and a quieter system tray.  Usage: bash look.sh [undo]
set -euo pipefail

rc=plasma-org.kde.plasma.desktop-appletsrc
panel=27
tray=31
tray_group=(--file "$rc" --group Containments --group "$panel" --group Applets --group "$tray")

plugin=$(kreadconfig6 "${tray_group[@]}" --key plugin)
if [[ $plugin != org.kde.plasma.systemtray ]]; then
    echo "Panel layout has changed (no system tray at $panel/$tray), nothing done." >&2
    exit 1
fi

# plasmashell rewrites these files on exit, so stop it before editing.
systemctl --user stop plasma-plasmashell.service
trap 'systemctl --user start plasma-plasmashell.service' EXIT

view=(--file plasmashellrc --group PlasmaViews --group "Panel $panel" --key panelOpacity)
hidden=("${tray_group[@]}" --group General --key hiddenItems)

if [[ ${1:-} == undo ]]; then
    kwriteconfig6 "${view[@]}" --delete
    kwriteconfig6 "${hidden[@]}" --delete
else
    kwriteconfig6 "${view[@]}" 2
    kwriteconfig6 "${hidden[@]}" \
        org.kde.plasma.clipboard,org.kde.plasma.mediacontroller,org.kde.plasma.bluetooth,org.kde.plasma.brightness,org.kde.kscreen
fi
echo "Done."
