# Hyprland Rice v2: Visual Plan

Goal: one 16:9 (2560x1440) desktop screenshot of a Hyprland setup on Arch Linux. It should look cleaner, more coherent and more useful than v1. Every piece of text must be readable, real English or real code. No gibberish.

---

## 1. What is wrong with v1 (fix these)

1. **Garbled text everywhere.** Code, fastfetch output, music title, calendar ("May Oo 21") and stats ("4.268/46B") are nonsense. All text must be real and correct.
2. **Duplicate data.** CPU/RAM/network show up in the top bar, the stat cards *and* the terminal panel. Each metric should appear once in full and once at most as a small glance in the bar.
3. **Weak hierarchy.** Every panel has the same weight, so nothing stands out. Use one hero panel and smaller secondary ones.
4. **The launcher covers the editor** and looks pasted on. It needs a proper floating overlay with blur and a shadow, or it should be left out.
5. **Wasted space.** The big bar chart has no label or meaning. Every widget needs a title and a clear purpose.
6. **The wallpaper is mostly hidden.** Show more of it through gaps and translucent panels.
7. **Inconsistent styling.** Corner radii, padding, border colors and font sizes vary from card to card.

---

## 2. Design system

**Theme:** Catppuccin Mocha base, with one accent gradient (Mauve `#cba6f7` to Sapphire `#74c7ec`).

| Token | Value |
|---|---|
| Base | `#1e1e2e` at 72% opacity + 24px background blur |
| Surface (cards) | `#313244` at 55% opacity |
| Border | 1px `#cba6f7` at 25% opacity; focused window border is the full accent gradient, 2px |
| Text | `#cdd6f4` main, `#a6adc8` muted, `#6c7086` faint |
| Status colors | Green `#a6e3a1` ok, Yellow `#f9e2af` warn, Red `#f38ba8` critical |
| Corner radius | 14px windows, 10px cards, 999px pills |
| Gaps | 12px between windows, 16px from screen edge |
| Shadow | Soft, 0 8px 32px black at 40% |
| Fonts | UI: Inter or Geist; mono: JetBrains Mono Nerd Font; numbers use tabular figures |
| Icons | Lucide or Phosphor line icons, all one weight |

**Wallpaper:** a calm night scene: deep indigo sky, faint stars, misty mountain range, a lake reflecting a soft violet aurora. Low contrast so the UI reads cleanly on top.

---

## 3. Layout (left to right, top to bottom)

```
+-----------------------------------------------------------------------------+
| [ws pills]  [active window title]   [ clock + date ]   [tray][stats][avatar]|  <- floating bar
+-----------------------------+-----------------------------------------------+
|                             |  HERO: System overview (single card)          |
|   Neovim (main window)      +-----------------------+-----------------------+
|   with file tree + real     |  Media player         |  Calendar + agenda    |
|   Lua code                  +-----------------------+-----------------------+
|                             |  Terminal: fastfetch + btop-style mini view   |
+-----------------------------+-----------------------------------------------+
|                         [ dock / notification toast ]                       |
+-----------------------------------------------------------------------------+
```

The left column (about 48% width) holds the editor. The right column is a widget dashboard laid out as a tidy bento grid.

---

## 4. Components

### 4.1 Top bar (floating, detached from the edges, rounded pill sections)
- **Left:** Arch logo button, then workspace pills 1 to 6. The active pill is wider, filled with the accent gradient and shows app icons. Occupied workspaces get a dot; empty ones are faint.
- **Left-center:** the focused window title, muted ("nvim: widgets.lua").
- **Center:** clock "22:42", date "Fri, Dec 11", weather icon "4°C". Hovering it (show as a subtle glow) opens the calendar.
- **Right:** a compact tray holding CPU 18%, RAM 4.2/16 GB, battery 88% with a charge ring, Wi-Fi, Bluetooth, volume 68%, a notification bell with a badge "3", and the user avatar.
- The bar has a thin progress line along its bottom edge that shows media playback.

### 4.2 Editor window (Neovim)
- Title: "nvim ~/.config/hypr". Tabs: `widgets.lua`, `hyprland.conf`.
- Left: neo-tree file explorer with real folder names (`hypr/`, `waybar/`, `quickshell/`, `scripts/`, `themes/`, `hyprland.conf`, `keybinds.conf`, `README.md`) and colored file icons.
- Main: **real, valid Lua** that configures widgets, with line numbers, a highlighted current line, indent guides, git signs (green/yellow bars) and one inline diagnostic hint.
- Bottom: a lualine statusline: mode pill "NORMAL", git branch "main +2 ~1", filename, LSP "lua_ls", position "42:18", encoding "utf-8".
- Small detail: a floating which-key or completion popup over the code, so it looks alive.

### 4.3 Hero card: System overview (replaces the 4 stat cards and the unlabeled bar chart)
- One wide card titled "System". Four radial gauges in a row: CPU 18%, RAM 26%, GPU 12%, Disk 61%. Each has a label, a value and a small sparkline underneath.
- Below them, one clean area chart labelled "Network: last 60 s" with ↓ 6.9 MB/s and ↑ 420 KB/s, in two accent colors.
- Right edge: temperature readings "CPU 52°C" and "GPU 47°C", plus uptime "3h 43m".

### 4.4 Media player card
- Album art (abstract, no real artist art) with a blurred color glow behind it taken from the art.
- Title "Midnight Drive", artist "Lofi Collective", source icon "Spotify".
- Progress bar 02:23 / 03:58, controls (shuffle, previous, play/pause, next, repeat) and a volume slider.
- A smooth, mirrored audio visualizer in the accent gradient. This replaces the separate bar chart.

### 4.5 Calendar + agenda card
- Month view "December 2026" with today (11) circled in the accent color, weekends muted, dots on days that have events.
- Below: 2 to 3 agenda items, e.g. "14:00 Standup", "19:30 Gym", with colored side bars.

### 4.6 Quick settings (small card, or a slide-out from the bar)
- Toggle pills: Wi-Fi (on, shows SSID "home-5G"), Bluetooth (on, "WH-1000XM5"), Night Light, Do Not Disturb, Performance mode, Caffeine.
- Sliders: brightness and volume.
- Power row: lock, logout, suspend, reboot, shutdown icons.

### 4.7 Terminal (kitty or foot, translucent)
- Prompt (starship): `~/.config/hypr  main  ❯ fastfetch`
- fastfetch output: a clean Arch logo in the accent gradient and **correct** fields: OS Arch Linux x86_64, Kernel 6.12.x, WM Hyprland 0.45, Shell zsh 5.9, Terminal kitty, Theme Catppuccin Mocha, Font JetBrains Mono, CPU, GPU, Memory 4.2 GiB / 16 GiB, Uptime 3h 43m. Finish with the color palette row.
- Second prompt with a blinking block cursor.

### 4.8 Launcher (optional overlay, centered if shown)
- Spotlight style: a centered, blurred, rounded box above a dimmed background.
- Search field with the typed text "fire", results grouped as Apps (Firefox highlighted), Files and Commands, each row with an icon, a name and a hint key ("↵ open").
- Footer hints: "Tab switch mode · Ctrl+K clipboard · = calculator".
- If it makes the image too busy, leave it out and keep the desktop clean.

### 4.9 Notification toast (top right, under the bar)
- One toast card: app icon, "Download complete", "arch-linux.iso · 1.2 GB", an "Open" button, and a thin countdown bar.

---

## 5. New features to show (each visible somewhere in the image)

1. Focused window has a glowing gradient border; unfocused windows are dimmed slightly.
2. Workspace pills show the app icons of the windows on them.
3. Notification center badge plus a toast.
4. Media playback progress line on the bar.
5. Calendar with an agenda.
6. Weather in the clock pill.
7. Temperature readings and GPU stats.
8. Quick settings with sliders and a power menu.
9. Battery ring and network up/down speeds.
10. Launcher with grouped results, calculator and clipboard modes.

---

## 6. Rendering rules for the image generator

- 2560x1440, sharp, a realistic UI screenshot. No illustration style, no perspective tilt, no device frame.
- All text must be legible and correctly spelled. Code must be valid Lua. Numbers must be consistent: the same RAM value everywhere.
- Even 12px gaps between all windows and cards. All panels align to one grid.
- At most one accent gradient. Do not use rainbow colors except in the fastfetch palette row.
- The wallpaper should be visible in the gaps and through translucent panels.

---

## 7. Ready-to-paste prompt for Gemini

> A realistic 2560x1440 desktop screenshot of an Arch Linux Hyprland rice, Catppuccin Mocha theme with a mauve-to-sapphire accent gradient, translucent frosted-glass panels with 24px blur, 14px rounded corners, 12px even gaps, soft shadows, and Inter and JetBrains Mono fonts. The wallpaper is a calm indigo night sky with faint stars, misty mountains and a violet aurora reflected in a lake. A floating top bar shows workspace pills 1 to 6 (the active one is wider, gradient-filled and shows app icons), the focused window title, a centered clock "22:42 · Fri, Dec 11 · 4°C", and on the right CPU 18%, RAM 4.2/16 GB, a battery ring at 88%, Wi-Fi, Bluetooth, volume 68%, a notification bell with badge 3 and an avatar, with a thin media progress line along the bottom of the bar. The left half is a Neovim window with a neo-tree file explorer (hypr/, waybar/, quickshell/, scripts/, hyprland.conf, README.md), valid syntax-highlighted Lua code with line numbers, git signs, indent guides, a completion popup, and a lualine statusline "NORMAL | main +2 | widgets.lua | lua_ls | 42:18". The right half is a bento dashboard: a wide "System" card with four radial gauges (CPU 18%, RAM 26%, GPU 12%, Disk 61%) with sparklines, a labelled network area chart (↓6.9 MB/s ↑420 KB/s) and temperatures; a media player card with abstract album art, "Midnight Drive by Lofi Collective", progress 02:23/03:58, controls and a mirrored gradient visualizer; a "December 2026" calendar with the 11th highlighted and an agenda list below; a quick settings card with Wi-Fi, Bluetooth, Night Light, DND and Performance toggles, brightness and volume sliders and power icons; and a translucent kitty terminal running fastfetch with a gradient Arch logo and correct system info. A notification toast "Download complete" sits under the bar at top right. The focused Neovim window has a glowing gradient border. All text is crisp, legible and correctly spelled, with no gibberish.
