#!/usr/bin/env bash
# Sends a newly opened audio player window (Decibels) to the hidden "music" workspace so audio plays
# in the background. Decibels only registers its media controls (MPRIS) once its window has had focus,
# so: focus it, wait for the controls to appear (max 3 s), hide it, give focus back.
addr=$1
prev=$(hyprctl activewindow -j | python3 -I -c 'import sys,json; print(json.load(sys.stdin).get("address",""))')
hyprctl dispatch "hl.dsp.focus({ window = \"address:$addr\" })" >/dev/null
for _ in $(seq 15); do
    busctl --user list 2>/dev/null | grep -q 'org.mpris.MediaPlayer2.org.gnome.Decibels' && break
    sleep 0.2
done
hyprctl dispatch "hl.dsp.window.move({ workspace = \"special:music\", follow = false, window = \"address:$addr\" })" >/dev/null
[ -n "$prev" ] && [ "$prev" != "$addr" ] && hyprctl dispatch "hl.dsp.focus({ window = \"address:$prev\" })" >/dev/null
