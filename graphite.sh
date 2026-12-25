#!/usr/bin/env bash
# graphite.sh [light|dark|undo] - install and apply the Graphite look on KDE Plasma.
set -euo pipefail

mode=${1:-light}
case $mode in
    light) laf=Graphite-light kv=Graphite     icons=Tela-circle-grey ;;
    dark)  laf=Graphite-dark  kv=GraphiteDark icons=Tela-circle-grey-dark ;;
    undo)
        plasma-apply-lookandfeel -a org.kde.breezedark.desktop
        /usr/lib/plasma-changeicons breeze-dark
        exit 0 ;;
    *) echo "Usage: bash graphite.sh [light|dark|undo]" >&2; exit 2 ;;
esac
[[ $EUID -eq 0 ]] && { echo "Run without sudo." >&2; exit 1; }

sudo pacman -S --needed git kvantum

src="$HOME/.cache/rice"
mkdir -p "$src"
for repo in Graphite-kde-theme Tela-circle-icon-theme; do
    [[ -d $src/$repo/.git ]] || git clone --depth 1 "https://github.com/vinceliuice/$repo" "$src/$repo"
done

"$src/Graphite-kde-theme/install.sh"
"$src/Tela-circle-icon-theme/install.sh" grey

plasma-apply-lookandfeel -a "com.github.vinceliuice.$laf"
kvantummanager --set "$kv"
/usr/lib/plasma-changeicons "$icons"
echo "Done. Log out and back in."
