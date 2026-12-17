#!/usr/bin/env bash
# For a minimal Arch via eG Archinstall: it installs the needed packages, backups you own .config and then clones my config
# To start it use bash install.sh

set -euo pipefail

PACKAGES=(
  # Needed for cloning
  git base-devel github-cli
  # Hyprland and desktop components including quickshell
  hyprland xdg-desktop-portal-hyprland qt6-wayland quickshell swaybg alacritty
  # Audio, Brighness and Mediabuttons
  pipewire pipewire pipewire-pulse wireplumber brightnessctl playerctl
  # Stuff for the qs-bar
  iwd iw impala bluez bluez-utils bluetui upower btop
  # Fonts
  otf-monaspace-nerd
  # Editor
  zed
  # Miscellaneuos
  librewolf macchina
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
  echo ":: Done: You can now start hyprland by typing start-hyprland in a tty or use you favorite login-/display-manager"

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
