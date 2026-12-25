#!/usr/bin/env bash
# collect.sh - snapshot this machine into the dotfiles repo it lives in.
# Run as your normal user (no sudo):  bash collect.sh
#
#   home/       allowlisted dotfiles (safe to commit after review)
#   report/     hardware report, package and service lists (git-ignored, stays local)

set -uo pipefail
export LC_ALL=C.UTF-8

[[ $EUID -eq 0 ]] && { echo "Run without sudo." >&2; exit 1; }

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPORT="$REPO/report/system.txt"
QUARANTINE="$REPO/report/quarantine"
mkdir -p "$REPO/home" "$REPO/report"
touch "$REPO/.gitignore"
grep -qxF 'report/' "$REPO/.gitignore" || echo 'report/' >>"$REPO/.gitignore"

have() { command -v "$1" >/dev/null 2>&1; }

# Strip colour codes, UUIDs and MAC addresses from anything we record.
scrub() {
    sed -E \
        -e 's/\x1b\[[0-9;]*m//g' \
        -e 's/[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}/<uuid>/g' \
        -e 's/([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}/<mac>/g'
}

section() { # section "Title" command [args...]
    local title=$1; shift
    printf '\n===== %s =====\n' "$title"
    if have "$1"; then
        timeout 20 "$@" 2>&1 | scrub
    else
        echo "(not installed: $1)"
    fi
}

echo "[1/4] System report"
{
    echo "Generated: $(date -Is)"
    section "OS"            cat /etc/os-release
    section "Kernel"        uname -srm
    section "Kernel cmdline" cat /proc/cmdline
    section "CPU"           lscpu
    section "Memory"        free -h
    section "PCI + drivers" lspci -k
    section "GPU (ReBAR = large prefetchable region)" sh -c "lspci -v | grep -A14 -E 'VGA|3D controller'"
    section "Vulkan"        vulkaninfo --summary
    section "Displays"      kscreen-doctor -o
    section "Disks"         lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS,MODEL
    section "Usage"         df -hT -x tmpfs -x devtmpfs
    section "Boot files"    sh -c 'ls /boot /boot/EFI /boot/loader/entries 2>&1'
    section "Plasma"        plasmashell --version
    section "Session"       sh -c 'echo "$XDG_CURRENT_DESKTOP / $XDG_SESSION_TYPE / shell: $SHELL"'
    section "Steam games"   sh -c 'grep -h "\"name\"" "$HOME"/.local/share/Steam/steamapps/appmanifest_*.acf'
    section "USB"           lsusb
    section "Failed units"  systemctl --failed --no-pager
} >"$REPORT"

echo "[2/4] Packages and services"
save() { # save file command [args...]
    local out="$REPO/report/$1"; shift
    have "$1" || return 0
    "$@" 2>/dev/null >"$out"
    [[ -s $out ]] || rm -f "$out"
}
save pacman.txt          pacman -Qqen
save aur.txt             pacman -Qqem
save flatpak.txt         flatpak list --app --columns=application
save services-system.txt systemctl list-unit-files --state=enabled --no-legend --no-pager
save services-user.txt   systemctl --user list-unit-files --state=enabled --no-legend --no-pager

echo "[3/4] Dotfiles"
# Allowlist only: nothing is copied unless it is named here.
FILES=(
    .bashrc .bash_profile .zshrc .gtkrc-2.0
    .config/fish/config.fish
    .config/kitty/kitty.conf
    .config/kitty/bashrc
    .config/kitty/riptide.conf
    .local/share/applications/riptide-mouse.desktop
    .config/fastfetch/config.jsonc
    .config/fastfetch/logo.txt
    .config/alacritty/alacritty.toml
    .config/micro/settings.json
    .config/micro/bindings.json
    .config/kdeglobals
    .config/kdedefaults/kdeglobals
    .config/kdedefaults/plasmarc
    .config/kdedefaults/kcminputrc
    .config/kdedefaults/kwinrc
    .config/Kvantum/kvantum.kvconfig
    .config/kwinrc
    .config/kglobalshortcutsrc
    .config/plasma-org.kde.plasma.desktop-appletsrc
    .config/plasmashellrc
    .config/gtk-3.0/settings.ini
    .config/gtk-4.0/settings.ini
)
DIRS=(
    .config/fish/functions .config/fish/conf.d
    .config/hypr .config/waybar .config/fuzzel .config/mako .config/yazi
)

# Lines that look like credentials.
SECRETS='ghp_|gho_|github_pat_|\bsk-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|PRIVATE KEY|(token|secret|passw(or)?d|api_?key)[A-Za-z0-9_]*["'\'' ]*[=:]|set +-[a-z]+ +[a-z_]*(token|secret|password|key)'

copied=0
held=()
# Remove machine and personal identifiers from a copied file before it can be committed.
sanitize() {
    awk '/^\[/ { skip = /^\[(ScreenMapping|ActivityManager|Tiling)\]/ } !skip' "$1" |
        sed -e "s|$HOME\([/\"' ]\)|/home/USER\1|g" \
            -e '/^Image=/d' -e '/^SlidePaths=/d' -e '/^Id_[0-9]*=/d' -e '/switch-to-activity-/d' \
            -e 's/^activityId=.*/activityId=/' >"$1.tmp"
    mv -- "$1.tmp" "$1"
}
copy_one() { # copy_one path-relative-to-HOME
    local rel=$1 src="$HOME/$1" dst="$REPO/home/$1"
    [[ -f $src ]] || return 0
    if [[ $src -ef $dst ]]; then   # symlinked into the repo, nothing to copy
        grep -qiE -- "$SECRETS" "$src" && held+=("$rel (LIVE IN REPO: do not commit)")
        return 0
    fi
    if grep -qiE -- "$SECRETS" "$src"; then
        mkdir -p "$(dirname -- "$QUARANTINE/$rel")"
        cp -- "$src" "$QUARANTINE/$rel"
        rm -f -- "$dst"
        held+=("$rel")
        return 0
    fi
    mkdir -p "$(dirname -- "$dst")"
    cp -- "$src" "$dst" && sanitize "$dst" && copied=$((copied + 1))
}

for f in "${FILES[@]}"; do copy_one "$f"; done
for d in "${DIRS[@]}"; do
    [[ -d $HOME/$d ]] || continue
    while IFS= read -r -d '' f; do
        copy_one "${f#"$HOME"/}"
    done < <(find "$HOME/$d" -type f -print0)
done

echo "[4/4] Done"
echo "  dotfiles copied: $copied"
echo "  report:          $REPORT"
if ((${#held[@]})); then
    echo "  held back (possible secrets, see report/quarantine):"
    printf '    %s\n' "${held[@]}"
    printf '%s\n' "${held[@]}" >"$REPO/report/held.txt"
else
    rm -f "$REPO/report/held.txt"
fi
