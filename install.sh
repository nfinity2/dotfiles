#!/usr/bin/env bash
# install.sh - put the dotfiles in home/ onto this machine.
#   bash install.sh              dry run, changes nothing
#   bash install.sh --apply      back up existing files, then install
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
apply=0
for arg in "$@"; do
    case $arg in
        --apply) apply=1 ;;
        *) echo "Unknown option: $arg" >&2; exit 2 ;;
    esac
done
[[ $EUID -eq 0 ]] && { echo "Run without sudo." >&2; exit 1; }

changed=0
while IFS= read -r -d '' src; do
    rel=${src#"$REPO/home/"}
    dst="$HOME/$rel"
    # Never installed: holds machine-local paths.
    [[ $rel == .config/spectaclerc ]] && continue
    # Hand-edited files are symlinked. Files KDE and GTK rewrite are copied.
    case $rel in
        .bashrc|.bash_profile|.zshrc|.config/fish/*|.config/kitty/*|.config/micro/*|.config/lsfg-vk/*) mode="link" ;;
        *) mode="copy" ;;
    esac
    # Files with the /home/USER placeholder are copied with your home path filled in.
    if grep -q '/home/USER' "$src"; then mode="copy"; fi
    if [[ $mode == link ]]; then
        [[ -L $dst && $dst -ef $src ]] && continue
    else
        [[ -f $dst && ! -L $dst ]] && cmp -s <(sed "s|/home/USER|$HOME|g" "$src") "$dst" && continue
    fi
    changed=$((changed + 1))
    echo "$mode  ~/$rel"
    ((apply)) || continue
    if [[ -e $dst || -L $dst ]]; then
        mkdir -p "$(dirname -- "$BACKUP/$rel")"
        mv -- "$dst" "$BACKUP/$rel"
    fi
    mkdir -p "$(dirname -- "$dst")"
    if [[ $mode == link ]]; then ln -s -- "$src" "$dst"; else sed "s|/home/USER|$HOME|g" "$src" >"$dst"; fi
done < <(find "$REPO/home" -type f -print0)

if ((changed == 0)); then
    echo "Dotfiles already up to date."
elif ((apply)); then
    echo "Installed $changed file(s). Replaced files are in $BACKUP"
else
    echo "Dry run: $changed file(s) would change. Re-run with --apply."
fi
