#!/usr/bin/env bash
# panel.sh [undo] - thin top bar + centred dock, and install the Tidal players.
set -euo pipefail

[[ $EUID -eq 0 ]] && { echo "Run without sudo." >&2; exit 1; }
cfg="$HOME/.config"
backup="$HOME/.dotfiles-backup/panel"
files=(plasma-org.kde.plasma.desktop-appletsrc plasmashellrc)

if [[ ${1:-} == undo ]]; then
    systemctl --user stop plasma-plasmashell
    for f in "${files[@]}"; do cp "$backup/$f" "$cfg/$f"; done
    systemctl --user start plasma-plasmashell
    exit 0
fi

# Keep the first backup, so re-running never overwrites the original layout.
mkdir -p "$backup"
for f in "${files[@]}"; do [[ -f $backup/$f ]] || cp "$cfg/$f" "$backup/$f"; done

js=$(cat <<'JS'
panels().forEach(function (p) { p.remove(); });

var top = new Panel;
top.location = "top";
top.height = 30;
top.floating = false;
["org.kde.plasma.kickoff", "org.kde.plasma.appmenu", "org.kde.plasma.panelspacer",
 "org.kde.plasma.systemtray", "org.kde.plasma.digitalclock"].forEach(function (w) {
    top.addWidget(w);
});

var dock = new Panel;
dock.location = "bottom";
dock.height = 52;
dock.alignment = "center";
dock.lengthMode = "fit";
dock.hiding = "dodgewindows";
dock.floating = true;
var tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", ["preferred://filemanager", "preferred://browser",
    "applications:kitty.desktop", "applications:com.anthropic.Claude.desktop",
    "applications:systemsettings.desktop"]);
JS
)
busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$js"
# Restart so the tray icons pick up the new theme colours.
systemctl --user restart plasma-plasmashell
echo "Panel done. Undo with: bash panel.sh undo"

paru -S --needed riptide high-tide
