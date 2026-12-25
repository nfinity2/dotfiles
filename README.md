# dotfiles

My CachyOS rice: KDE Plasma in graphite and silver, with a thin top bar, a floating dock and kitty.

![Desktop](screenshots/desktop.jpg)

## Setup

| Part | What |
|---|---|
| OS | CachyOS (Arch-based) |
| Desktop | KDE Plasma 6, Wayland |
| Theme | Graphite (Kvantum), Tela-circle grey icons |
| Terminal | kitty with bash, fish as login shell |
| Fetch | fastfetch with a custom SS03 logo |
| Music | Riptide (TUI), High Tide (GUI) |
| CPU / GPU | AMD Ryzen 5 7500X3D / Intel Arc B580 |
| Display | 1080p at 144 Hz |

## Wallpapers

Two of my own are in [`wallpapers/`](wallpapers):

![Silver waves](wallpapers/silver-waves-ss03.png)

The photo in the screenshot is not included in this repo.

```bash
plasma-apply-wallpaperimage "$PWD/wallpapers/silver-waves-ss03.png"
```

## Shortcuts

| Keys | Action |
|---|---|
| `Ctrl+Q` | open kitty |
| `Meta+C` | open Claude |

## Scripts

| Script | What it does |
|---|---|
| `graphite.sh [light\|dark\|undo]` | installs and applies the theme and icons |
| `panel.sh [undo]` | builds the top bar and dock (replaces existing panels), installs the Tidal players |
| `look.sh [undo]` | translucent top bar, quieter system tray (uses my panel IDs) |
| `install.sh` | installs `home/` into `$HOME`; dry run unless `--apply` |
| `collect.sh` | copies an allowlist of configs from the machine back into the repo |

## Install

```bash
git clone https://github.com/nfinity2/dotfiles && cd dotfiles
bash install.sh            # see what would change
bash install.sh --apply    # back up existing files, then install
```

Read before applying: the shortcuts and panel layout are mine, and existing files are replaced (with a backup).

## Layout

- `home/` mirrors `$HOME`
- `screenshots/`, `wallpapers/` hold images
- `report/` holds local hardware and package reports and is never committed
