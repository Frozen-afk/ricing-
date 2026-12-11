#!/usr/bin/env bash
# Screenshot: "area" (select with mouse) or "full".
# Saves to ~/Pictures/Screenshots, copies to the clipboard, then shows a notification
# whose buttons open it in Loupe (image viewer), edit it in Satty, or show it in Files.
# Opens Loupe explicitly, so your system default for PNG (a browser) is left alone.
set -u
dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
file="$dir/Screenshot_$(date +%F_%H-%M-%S).png"

if [ "${1:-area}" = full ]; then
    grim "$file" || exit 1
else
    region=$(slurp -d -b '#1e1e2e88' -c '#cba6f7ff' -w 2) || exit 0   # Esc cancels
    grim -g "$region" "$file" || exit 1
fi
wl-copy --type image/png < "$file"

actions=(-A open=Open)
command -v satty >/dev/null && actions+=(-A edit=Edit)
actions+=(-A folder="Show in Files")

choice=$(notify-send -a Screenshot -i "$file" -h "string:image-path:$file" \
    "Screenshot saved" "$(basename "$file") · copied to clipboard" "${actions[@]}")

case "$choice" in
    open)   loupe "$file" ;;
    edit)   satty --filename "$file" --output-filename "$file" ;;
    folder) nautilus --select "$file" ;;
esac
