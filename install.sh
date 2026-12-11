#!/usr/bin/env bash
# Link this repo's configs into ~/.config and install the fonts.
# Existing ~/.config/hypr or ~/.config/nvim-rice are moved to *.bak first.
set -euo pipefail
repo="$(cd "$(dirname "$0")" && pwd)"

for d in hypr nvim-rice; do
    target="$HOME/.config/$d"
    if [ -e "$target" ] && [ ! -L "$target" ]; then
        mv "$target" "$target.bak.$(date +%s)"
        echo "backed up $target"
    fi
    ln -sfn "$repo/$d" "$target"
    echo "linked $target -> $repo/$d"
done

# GNOME's default apps for opening files, used only in the Hyprland session
mkdir -p "$HOME/.local/share/applications"
ln -sfn "$repo/hypr/xdg-data/applications/hyprland-mimeapps.list" "$HOME/.local/share/applications/hyprland-mimeapps.list"

fonts="$HOME/.local/share/fonts/rice"
if ! fc-list | grep -q "JetBrainsMono Nerd Font"; then
    mkdir -p "$fonts"
    tmp="$(mktemp -d)"
    curl -fL -o "$tmp/jb.tar.xz" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
    tar -xJf "$tmp/jb.tar.xz" -C "$fonts" --wildcards '*.ttf'
    rm -r "$tmp"
fi
if ! fc-list | grep -q "Inter"; then
    echo "Inter font missing: install it with 'sudo dnf install rsms-inter-fonts' or from https://rsms.me/inter"
fi
fc-cache -f "$fonts" 2>/dev/null || true
echo "Done. Log out and pick Hyprland from the gear icon on the login screen."
