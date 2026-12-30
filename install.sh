#!/usr/bin/env bash
# For a minimal Arch via eG Archinstall: it installs the needed packages, backups you own .config and then clones my config
# To start it use bash install.sh

set -euo pipefail

PACKAGES=(
  # Git and base build tools
  git base-devel github-cli

  # Umbriel Wayland compositor and Noctalia desktop shell
  umbriel

  # Terminal and file manager
  alacritty nautilus

  # Editors and editor extensions
  winc vis vis-lexers lua-lpeg

  # Coding agent
  opencode

  # Audio, brightness and media buttons
  pipewire pipewire-pulse wireplumber brightnessctl playerctl

  # "System-level" things eG wlan, bluetooth, battery and system monitor
  iwd iw impala bluez bluez-utils bluetui upower btop

  # Wayland clipboard and desktop portals
  wl-clipboard xdg-desktop-portal xdg-desktop-portal-gtk

  # Fonts
  ttf-jetbrains-mono-nerd

  # Browser, system info, small CLI helpers and Spotify launcher
  librewolf macchina less unzip spotify-launcher
)

CONFIG="$HOME/.config"
BACKUP_DIR="$HOME/backup"

die() { echo "Error: $*" >&2; exit 1;}

REPO_URL="${1:-https://github.com/DerkurzeTyp/.config}"
[[ $EUID -ne 0 ]] || die "Please start as a normal user, not sudo"
command -v pacman >/dev/null || die "pacman not found, this script is meant for arch"

echo ":: Installing packages"
sudo pacman -Syu --needed --noconfirm "${PACKAGES[@]}"

post_install() {
  # Symlink the walls directory from .config so autostart.lua works correctly
  [[ -e $HOME/walls || -L $HOME/walls ]] || ln -s "$CONFIG/walls" "$HOME/walls"
  # Enable bluetooth
  sudo systemctl enable --now bluetooth.service
  echo ":: Done: You can now start umbriel by typing start-umbriel in a tty or use your favorite login-/display-manager"

}

# If the configs already there it will automatically pull changes and update your system
if [[ -d $CONFIG/.git && $(git -C "$CONFIG" config --get remote.origin.url) == "$REPO_URL" ]]; then
  echo ":: Repo's already existing: updating now"
  git -C "$CONFIG" pull --ff-only
  post_install
  exit 0
fi

# For security reasons the script will clone into a tmp directory befor moving that into .config
# This way if something goes wrong you won't end up with a messy config

echo ":: Cloning repo"
TMP=$(mktemp -d "$HOME/.config-clone.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
git clone --recurse-submodules "$REPO_URL" "$TMP/repo"

if [[ -e $CONFIG || -L $CONFIG ]]; then
  mkdir -p "$BACKUP_DIR"
  backup="$BACKUP_DIR/config-$(date +%Y%m%d-%H%M%S)"
  mv "$CONFIG" "$backup"
  echo ":: Old configs saved to $backup"
fi

mv "$TMP/repo" "$CONFIG"
post_install
