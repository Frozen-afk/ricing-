#!/usr/bin/env bash
# rofi "Files" mode: fuzzy-search files in your home folder (fd), Enter opens with the default app.
# Skips hidden folders, caches and build output so the list stays fast.
cd "$HOME" || exit
if [ -n "${1:-}" ]; then
    setsid -f xdg-open "$HOME/$1" >/dev/null 2>&1
    exit
fi
printf '\0prompt\x1fFiles\n'
fd --type f --max-depth 7 --exclude node_modules --exclude target --exclude __pycache__ --exclude '*.o' \
   --exclude Trash --exclude go --exclude '.*' . 2>/dev/null | head -n 30000
