#!/usr/bin/env bash
# Screenshots, GNOME style. The interactive UI is the shell's ShotUI.qml (Print); this script does the work.
#   screenshot.sh freeze <dir>        grab the focused monitor (with and without the pointer) into <dir>
#                                     and print {mon, wins} JSON for the UI
#   screenshot.sh save <src> [x,y,w,h] crop <src> (image pixels), then save + copy + notify
#   screenshot.sh full | window       instant: focused monitor / active window
#   screenshot.sh ocr <src> [x,y,w,h]  read the text in the area (tesseract) and copy it, no image saved
# Saved as ~/Pictures/Screenshots/Screenshot From <date> <time>.png (GNOME's name), copied to the
# clipboard, and the notification offers Open (Loupe), Edit (Satty, if installed) and Show in Files.
set -u
out_dir="$HOME/Pictures/Screenshots"
mkdir -p "$out_dir"
file="$out_dir/Screenshot From $(date '+%Y-%m-%d %H-%M-%S').png"

# text from an image: upscaled + greyscale first (tesseract reads small screen text much better), copy, notify
ocr() {
    if ! command -v tesseract >/dev/null; then
        notify-send -a Screenshot -i dialog-warning "Text extraction needs tesseract" "sudo dnf install tesseract tesseract-langpack-eng"; return 1
    fi
    local text
    text=$(magick "$1" -colorspace Gray -resize 200% png:- | tesseract - - --psm 6 2>/dev/null | sed -e 's/[[:space:]]*$//' | sed -e '/./,$!d')
    if [ -z "${text//[[:space:]]/}" ]; then
        notify-send -a Screenshot -i edit-find "No text found" "Try a tighter selection around the text."; return 1
    fi
    printf '%s' "$text" | wl-copy
    notify-send -a Screenshot -i edit-copy "Text copied" "$(printf '%s' "$text" | head -c 220)"
}

mon_json() { hyprctl monitors -j | python3 -I -c 'import sys,json; m=[m for m in json.load(sys.stdin) if m["focused"]][0]; print(json.dumps(m))'; }

finish() {
    wl-copy --type image/png < "$file"
    actions=(-A open=Open)
    command -v satty >/dev/null && actions+=(-A edit=Edit)
    command -v tesseract >/dev/null && actions+=(-A text="Copy text")
    actions+=(-A folder="Show in Files")
    choice=$(notify-send -a Screenshot -i "$file" -h "string:image-path:$file" \
        "Screenshot captured" "You can paste the image from the clipboard." "${actions[@]}")
    case "$choice" in
        open)   loupe "$file" ;;
        edit)   satty --filename "$file" --output-filename "$file" ;;
        folder) nautilus --select "$file" ;;
        text)   ocr "$file" ;;
    esac
}

case "${1:-}" in
freeze)
    dir=$2; mkdir -p "$dir"
    mon=$(mon_json); name=$(printf '%s' "$mon" | python3 -I -c 'import sys,json; print(json.load(sys.stdin)["name"])')
    grim -o "$name" "$dir/plain.png" & grim -c -o "$name" "$dir/cursor.png" & wait
    # windows on the visible workspace(s) of this monitor, newest focus first
    hyprctl clients -j | python3 -I -c '
import sys, json
mon = json.loads(sys.argv[1])
ws = {mon["activeWorkspace"].get("name"), mon["specialWorkspace"].get("name")} - {"", None}
wins = [{"x": c["at"][0] - mon["x"], "y": c["at"][1] - mon["y"], "w": c["size"][0], "h": c["size"][1],
         "title": c["title"], "cls": c["class"], "order": c["focusHistoryID"], "floating": c["floating"]}
        for c in json.load(sys.stdin) if c["mapped"] and not c["hidden"] and c["workspace"]["name"] in ws]
wins.sort(key=lambda w: w["order"])
print(json.dumps({"mon": {"name": mon["name"], "w": mon["width"], "h": mon["height"], "scale": mon["scale"]}, "wins": wins}))
' "$mon"
    ;;
save)
    src=$2
    if [ -n "${3:-}" ]; then
        IFS=, read -r x y w h <<< "$3"
        magick "$src" -crop "${w}x${h}+${x}+${y}" +repage "$file" || exit 1
    else
        cp "$src" "$file" || exit 1
    fi
    finish
    ;;
ocr)
    tmp=$(mktemp --suffix .png)
    if [ -n "${3:-}" ]; then
        IFS=, read -r x y w h <<< "$3"
        magick "$2" -crop "${w}x${h}+${x}+${y}" +repage "$tmp" || exit 1
    else
        cp "$2" "$tmp"
    fi
    ocr "$tmp"; rm -f "$tmp"
    ;;
full)
    grim -o "$(mon_json | python3 -I -c 'import sys,json; print(json.load(sys.stdin)["name"])')" "$file" || exit 1
    finish
    ;;
window)
    geom=$(hyprctl activewindow -j | python3 -I -c 'import sys,json; c=json.load(sys.stdin); print(f"{c[\"at\"][0]},{c[\"at\"][1]} {c[\"size\"][0]}x{c[\"size\"][1]}")') || exit 1
    grim -g "$geom" "$file" || exit 1
    finish
    ;;
*)
    echo "usage: $0 freeze <dir> | save <src> [x,y,w,h] | full | window" >&2; exit 2 ;;
esac
