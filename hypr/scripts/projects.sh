#!/usr/bin/env bash
# Project picker: lists git repos under ~ (newest first), opens the chosen one in VS Code
# plus a kitty terminal in that folder. Alt+1 in rofi opens only the terminal, Alt+2 only VS Code.
H="$HOME/.config/hypr"
list=$(find "$HOME" -maxdepth 5 \( -name node_modules -o -name target -o -name "Trash" -o \( -name ".*" ! -name .git \) \) -prune \
         -o -name .git -type d -printf '%T@ %h\n' 2>/dev/null | sort -rn | cut -d' ' -f2- | sed "s|^$HOME|~|")
pick=$(printf '%s\n' "$list" | rofi -dmenu -i -p Projects -config "$H/rofi/config.rasi" \
         -kb-custom-1 alt+1 -kb-custom-2 alt+2 -mesg "Enter: VS Code + terminal   Alt+1: terminal   Alt+2: VS Code")
rc=$?
[ -z "$pick" ] && exit 0
dir="${pick/#\~/$HOME}"
[ -d "$dir" ] || exit 1
command -v zoxide >/dev/null && zoxide add "$dir"
case $rc in
    0)  code "$dir"; RICE_NOFETCH=1 kitty --directory "$dir" & ;;
    10) RICE_NOFETCH=1 kitty --directory "$dir" & ;;
    11) code "$dir" ;;
esac
