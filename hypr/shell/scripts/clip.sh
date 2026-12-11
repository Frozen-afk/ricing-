#!/usr/bin/env bash
# Clipboard helper for Clip.qml (cliphist backend).
#   clip.sh list   print history (id<TAB>preview); decode image entries once to ~/.cache/rice-clip/<id>.<ext>
#                  so the popup can show thumbnails, and drop thumbnails whose entry is gone.
#   clip.sh pin-image <id> <ext>   copy an image entry into ~/.local/share/rice-clip and print the new path.
cache="${XDG_CACHE_HOME:-$HOME/.cache}/rice-clip"
data="${XDG_DATA_HOME:-$HOME/.local/share}/rice-clip"
mkdir -p "$cache" "$data"
case $1 in
list)
    list=$(cliphist list 2>/dev/null)
    keep=" "
    re='^\[\[ binary data .* (png|jpeg|jpg|bmp|webp|gif) [0-9]+x[0-9]+ \]\]$'
    while IFS=$'\t' read -r id rest; do
        [[ $rest =~ $re ]] || continue
        f="$id.${BASH_REMATCH[1]}"; keep+="$f "
        [ -s "$cache/$f" ] || cliphist decode "$id" > "$cache/$f"
    done <<< "$list"
    for f in "$cache"/*; do [ -e "$f" ] && [[ $keep != *" ${f##*/} "* ]] && rm -f "$f"; done
    printf '%s\n' "$list"
    ;;
pin-image)
    out="$data/pin-$(date +%s%N).$3"
    cliphist decode "$2" > "$out" && printf '%s\n' "$out"
    ;;
esac
