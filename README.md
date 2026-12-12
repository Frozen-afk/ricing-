# Hyprland rice (Fedora, Catppuccin Mocha)

A separate Hyprland desktop session that sits next to GNOME. Pick it from the gear icon on the login screen; GNOME's settings, extensions and app configs are not touched.

![desktop](screenshots/desktop.png)

## What's in it

- **Hyprland** (0.57, Lua config): 12px gaps, 14px rounded corners, blur, mauve to sapphire gradient border on the focused window, dimmed unfocused windows.
- **Quickshell** shell, written in QML:
  - Floating top bar: workspace pills showing the icons of the apps open on each, window title, clock with date and weather, CPU and RAM, battery ring, Wi-Fi, Bluetooth, volume, notification bell with badge, avatar, and a media progress line.
  - Separate popups under the bar, each closing when you click outside or press Esc:
    - Fedora logo or `Super+D`: system gauges with sparklines, network graph, temperatures, uptime, media player.
    - Clock or `Super+C`: calendar with agenda.
    - Bell or `Super+N`: notification history.
    - Avatar, tray icons or `Super+A`: quick settings with Wi-Fi, Bluetooth, Do Not Disturb, Caffeine and Performance toggles, GPU mode (envycontrol: Integrated / Hybrid / NVIDIA, then reboot), brightness and volume, and a power row whose reboot button lists other boot entries (for example Windows) and firmware setup.
  - Notification daemon with toasts.
  - Wallpaper layer.
- **kitty** with a git-aware prompt and fastfetch on open:
  - Rounded pill tabs on top (`Ctrl+Shift+T` new, `Ctrl+Shift+W` close, `Ctrl+Tab` / `Ctrl+PageDown` switch, `Alt+1..9` jump, `Ctrl+Shift+Alt+T` rename).
  - `Ctrl+C` copies when text is selected and otherwise interrupts as usual; `Ctrl+V` pastes.
  - Catppuccin Mocha in dark mode, Latte in light mode, switching automatically.
- **Dark Style** toggle in quick settings. It writes GNOME's own `color-scheme` setting, so GNOME, GTK/libadwaita apps, the shell and kitty all follow it.
- **rofi** spotlight-style launcher.
- **hyprlock** lock screen, **hypridle** idle rules (dim 5 min, lock 10 min, suspend 30 min; Caffeine pauses them).
- **Screenshots**: saved to `~/Pictures/Screenshots`, copied to the clipboard, with Open (Loupe), Edit (Satty) and Show in Files buttons.
- **Clipboard history** with cliphist (`Super+V`).
- **Neovim** config (`nvim-rice`): catppuccin, neo-tree, lualine, gitsigns, which-key, treesitter.
- A generated night-sky wallpaper (`hypr/wallpapers/make-wallpaper.py`).

## Layout

```
hypr/
  hyprland.lua          compositor config, keybinds, rules
  hyprlock.conf         lock screen
  hypridle.conf         idle rules
  scripts/screenshot.sh screenshot + notification
  fastfetch.jsonc       fetch layout
  agenda.txt            calendar events: "YYYY-MM-DD HH:MM Title"
  kitty/                kitty.conf + bashrc (prompt, fastfetch)
  rofi/config.rasi      launcher theme
  shell/                Quickshell (bar, dashboard, toasts, wallpaper)
    scripts/stats.sh    CPU/RAM/GPU/disk/temps/network, one JSON line every 2 s
  wallpapers/
nvim-rice/init.lua      Neovim config
install.sh              links the configs into ~/.config, installs fonts
plan.md                 original design plan
```

## Install (Fedora 44)

```bash
sudo dnf copr enable sdegler/hyprland
sudo dnf install hyprland xdg-desktop-portal-hyprland hyprlock hyprpolkitagent \
    quickshell kitty fastfetch rofi neovim grim wl-clipboard ImageMagick brightnessctl playerctl \
    hypridle cliphist satty loupe zoxide fzf fd-find tesseract tesseract-langpack-eng qalculate
# optional prompt: sudo dnf copr enable atim/starship && sudo dnf install starship
# optional, for the GPU mode switch: envycontrol
# optional Neovim language servers: sudo dnf install qt6-qtdeclarative-devel (qmlls); npm i -g bash-language-server;
#   lua-language-server from its GitHub releases
git clone https://github.com/<you>/<repo>.git ~/dotfiles/rice
~/dotfiles/rice/install.sh
```

Log out, click the gear icon, choose **Hyprland**.

### How it stays out of GNOME

- All config lives in `~/.config/hypr` and `~/.config/nvim-rice`, which GNOME never reads.
- kitty and Neovim are pointed at the rice configs with `KITTY_CONFIG_DIRECTORY` and `NVIM_APPNAME`, set only inside the Hyprland session.
- No `gsettings` or GTK theme changes.

## Keybinds

`Super` is the Windows key.

### Apps and panels

| Key | Action |
|---|---|
| `Super+Enter` | Terminal (kitty) |
| `Super+Space` | Launcher (rofi; `Esc` or `Super+Space` closes). Modes, switch with `Ctrl+Tab` or the buttons: Apps, Calc (type `2560*0.48`, Enter shows the result, Enter again copies it), Files (search your home folder, Enter opens), Windows, Commands |
| ``Super+` `` | Scratchpad terminal: drops down over everything, same key hides it |
| `Super+P` | Project picker: `Enter` VS Code + terminal in that repo, `Alt+1` terminal only, `Alt+2` VS Code only |
| `Super+E` | Files (Nautilus) |
| `Super+M` | Show / hide the background audio player |
| `Super+Tab` | Workspace overview: live window previews; click a window to focus it, click a tile to go there, drag a window onto another tile to move it, `1`–`9` jump, `←`/`→` switch, `Esc` close |
| 3-finger swipe left / right | Previous / next workspace |
| 3-finger swipe up / down | Open / close the workspace overview |
| `Super+T` | Colour scheme picker (Catppuccin Mocha, Rosé Pine Moon, Tokyo Night Storm, Kanagawa Dragon, Everforest): click a card |
| `Super+V` | Clipboard history (needs cliphist), see below |
| `Super+D` | System monitor (OS and temperatures, CPU / memory / graphics / disk rings with live graphs, per-core load, network, busiest apps) + media |
| `Super+C` | Calendar + weather |
| `Super+N` | Notifications |
| `Super+A` | Quick settings (Wi-Fi, Bluetooth, DND, caffeine, dark style, power, GPU mode, power menu) |
| `Super+L` | Lock screen |
| Open the lid | Screen on + lock screen (with hypridle installed it locks before every suspend instead) |
| Black lock screen | `Ctrl+Alt+F3`, log in, run `pkill -USR1 hyprlock` (unlocks), then `Ctrl+Alt+F2` back |
| `Super+Shift+E` | Session screen: lock, suspend, log out, restart, shut down, restart to Windows / firmware |

### Windows and workspaces

| Key | Action |
|---|---|
| `Super+Q` | Close window |
| `Super+F` | Fullscreen |
| `Super+Shift+V` | Toggle floating |
| `Super+J` | Swap split direction (side by side / stacked) |
| `Super+Arrows` | Focus window in that direction |
| `Super+Shift+Arrows` | Move window in that direction |
| `Super+1..0` | Go to workspace 1-10 |
| `Super+Shift+1..0` | Move window to workspace 1-10 |
| `Super+Scroll` | Previous / next workspace |
| `Super+Left drag` | Move window |
| `Super+Right drag` | Resize window |

### Quick settings (`Super+A`)

| Where | Action |
|---|---|
| Tile | Turn Wi-Fi / Bluetooth / Do Not Disturb / Caffeine / Dark Style on or off |
| Chevron on Wi-Fi | Nearby networks: click to connect (password asked inline), hover to disconnect or forget, refresh to rescan |
| Chevron on Bluetooth | Paired devices with battery level: click to connect / disconnect, hover to forget; search to pair new ones |
| Power Mode tile or its chevron | Performance / Balanced / Power Saver |
| Tall sliders | Brightness and volume: drag or scroll; click the speaker icon to mute |
| Sound button under the sliders | Output device, per-app volume (click an app's icon to mute just it), microphone level and input device |
| "… Settings" at the bottom of a dropdown | Opens that page of GNOME Settings |
| Header | Greeting, battery ring around your picture (green badge when charging), charge and time left; click the line for Power settings |
| Header buttons | Screenshot UI, GNOME Settings, lock, power menu (asks before restart, log out, shut down) |
| Now playing strip | Local players only: previous / play-pause / next |
| Graphics | Integrated / Hybrid / NVIDIA (envycontrol, restart to apply) |

### Clipboard (`Super+V`)

| Key / mouse | Action |
|---|---|
| Type | Search |
| `Up` / `Down` | Select |
| `Enter` or click | Copy and close |
| `Shift+Enter` or middle-click | Paste into the window underneath |
| `Delete` (search empty) | Remove the item |
| Pin icon | Pin / unpin (pinned items stay at the top and survive Clear) |
| Eye icon | Private mode: stop saving copies |
| Broom icon | Clear history (click twice) |

### Session screen (`Super+Shift+E`, or the power button in quick settings)

| Key | Action |
|---|---|
| `Left` / `Right`, `Enter` | Choose and select |
| `L` / `S` / `O` / `R` / `P` | Lock / suspend / log out / restart / shut down |
| `Enter` / `Esc` on the confirmation | Do it / go back |
| `Esc` | Close |

Log out, restart, shut down, restart to another OS and firmware setup ask first and show which apps will close. Lock and suspend act at once. From a script: `qs -p ~/.config/hypr/shell ipc call power ask reboot`.

### Screenshots (like GNOME's)

| Key | Action |
|---|---|
| `Print` or `Super+Shift+S` | Screenshot UI over a frozen screen: Selection, Screen or Window |
| `Shift+Print` | Whole screen at once |
| `Alt+Print` | Active window at once |

In the screenshot UI nothing is taken when you let go of the mouse; press the capture button, `Enter` or `Space` (or double-click).

| Key / mouse | Action |
|---|---|
| Drag | New selection; drag inside it to move, drag the handles to resize (it is remembered next time) |
| `Arrows` / `Shift+Arrows` | Move the selection 1 px / 10 px |
| `Ctrl+Arrows` | Resize the selection |
| `S` / `C` / `W` | Selection / Screen / Window mode |
| Click, `Tab` or arrows (Window mode) | Pick a window |
| `P` or pointer button | Include the mouse pointer |
| `T` or text button | Copy the text in the area instead of an image (OCR, needs tesseract) |
| `Esc` or ✕ | Close |

Saved as `~/Pictures/Screenshots/Screenshot From <date> <time>.png`, copied to the clipboard; the notification offers Open, Edit (Satty), Copy text (OCR) and Show in Files.

### Calendar (`Super+C`)

| Action | Result |
|---|---|
| Click a day | Show its events |
| `+ Add` | Type `14:30 Standup` or `2pm Gym`, `Enter` saves to that day, `Esc` cancels |
| Hover an event, click `✕` | Delete it |

### Hardware keys

Volume up/down/mute, mic mute, brightness up/down, play/pause, next, previous. They work on the lock screen too.

### Mouse on the bar

| Where | Action |
|---|---|
| Fedora logo | System monitor |
| Workspace pill | Go to that workspace |
| Clock | Calendar |
| Bell | Notifications |
| Status icons / avatar | Quick settings |
| Speaker icon | Click mutes, scroll changes volume |
| Sliders in quick settings | Drag or scroll |

### Terminal (kitty)

| Key | Action |
|---|---|
| `Ctrl+C` | Copy if text is selected, else interrupt the command |
| `Ctrl+V` | Paste |
| `Ctrl+Shift+C` / `Ctrl+Shift+V` | Copy / paste |
| `Ctrl+Shift+T` | New tab in the same folder |
| `Ctrl+Shift+W` | Close tab |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Next / previous tab (also `Ctrl+PageDown` / `Ctrl+PageUp`) |
| `Alt+1..9` | Go to tab 1-9 |
| `Ctrl+Shift+.` / `Ctrl+Shift+,` | Move tab right / left |
| `Ctrl+Shift+Alt+T` | Rename tab |
| `Ctrl+Shift+Enter` | Split pane (side by side or stacked, by shape) |
| `Ctrl+Shift+\` / `Ctrl+Shift+-` | Split side by side / stacked |
| `Alt+Arrows` | Focus pane |
| `Alt+Shift+Arrows` | Move pane |
| `Ctrl+Alt+Arrows` | Resize pane |
| `Ctrl+Shift+Z` | Zoom pane full size and back |
| `Ctrl+Shift+Q` | Close pane |

### Shell

| Key / command | Action |
|---|---|
| `Ctrl+R` | Search command history (fzf) |
| `Ctrl+T` | Insert a file path (fzf) |
| `Alt+C` | cd into a folder (fzf) |
| `z name` | Jump to the best-matching folder you have visited (zoxide) |
| `zi` | Pick a visited folder with fzf (zoxide) |

### Neovim (`nvim`, rice config)

| Key | Action |
|---|---|
| `Space e` | File tree |
| `gd` | Go to definition |
| `Space r` / `Space a` / `Space f` | Rename / code action / format |
| `Space d` | Show the diagnostic under the cursor |
| `Tab` / `Shift+Tab`, `Enter` | Move through completions, accept |

Language servers (Lua, QML, Bash) start only when installed (see Install). The colour scheme follows `Super+T`.

A command that runs over 10 s sends a notification when it finishes, if kitty is not focused.

## Notes

- **Popups** never grow past the bottom of the screen; when the content is taller (e.g. `Super+D` with music playing) it scrolls with the mouse wheel or touchpad, with a thin scroll bar on the right.

- **On-screen display**: volume, mute, microphone mute, brightness, Caps Lock and Num Lock changes show a small pill at the bottom centre for 1.5 s (no bar icons, like your GNOME lock-keys setup).
- **Wallpaper** fades smoothly when you switch colour scheme.

- **Colour schemes**: `Super+T`, or `~/.config/hypr/scripts/theme.sh <name>` (catppuccin, rosepine, tokyonight, kanagawa, everforest). Switching changes the bar and popups, wallpaper, window borders, kitty, rofi, the lock screen, the starship prompt and fzf colours (new terminals) and Neovim (next start) at once; the choice is saved in `~/.local/state/rice/theme`. Palettes are in `hypr/themes/<name>.colors`: copy one to add your own scheme. Light mode (Dark Style off) uses Catppuccin Latte for every scheme.
- **Wallpapers**: one per scheme in `hypr/wallpapers/` (`night.png` for Catppuccin; the others are Gemini images, 1920×1080). To use a different image, drop it in `hypr/wallpapers/` and set `wallpaper = <file>` in that scheme's `.colors` file.

- Clipboard history keeps text and images (newest 200) through cliphist, which is started by the shell. Image thumbnails are cached in `~/.cache/rice-clip`; pins live in `~/.local/share/rice-clip`. Password managers that mark copies as sensitive are not saved.

- VS Code and other Electron apps run as native Wayland windows here (`ELECTRON_OZONE_PLATFORM_HINT=auto`, set only in this session).

- The GPU gauge shows the Intel iGPU's current clock as a share of its max clock, because Intel exposes no load percentage in sysfs.
- Weather comes from wttr.in, which guesses your location from your IP.
- The media card (`Super+D`) shows local players only (Decibels, Showtime, music apps), never browser tabs. Its slider sets that app's own volume. Loop repeats the current track; shuffle hides itself for players that ignore it.
- PDFs open full size on the next empty workspace (Papers). Audio plays in the background: Decibels opens hidden (`Super+M` shows it) and is controlled from the media card or media keys. Images, video and archives open in a centred floating window (Loupe, Showtime, File Roller); `Super+Shift+V` tiles one if you want it side by side.
- File open/save dialogs are GNOME's own (Nautilus's file chooser), centred and floating. `hypr/xdg-portal/portals` holds the portal backend list for this session (`nautilus.portal` + `hyprland-portals.conf`); `gnome-sync.sh` restarts the portal with it at login, and it is stopped at logout so GNOME is unaffected. The old GTK dialog, used only as a fallback, is started dark.
- Files open in the same apps as in GNOME (Papers, Loupe, Showtime, Decibels, Text Editor...): `~/.local/share/applications/hyprland-mimeapps.list` links to GNOME's default-apps list (only read when the desktop is Hyprland), and your own choices in `~/.config/mimeapps.list` still win.
- Fonts, text size (GNOME Accessibility > Large Text) and cursor size are read from your GNOME settings at every login (`hypr/scripts/gnome-sync.sh`), so change them in GNOME Settings and they follow here. The cursor theme (Bibata Modern Classic) is set in `hypr/hyprland.lua`.
- Display scale is 1 to match GNOME; change `scale` in `hyprland.lua` if you want things bigger.
- `hypr/systemd/hyprland-session.target` starts systemd's graphical session for Hyprland so the desktop portal runs (app dark mode, file pickers, screen sharing). It is stopped at logout.
- In envycontrol's NVIDIA mode, `hyprland.lua` sets the NVIDIA environment variables Hyprland needs.

## Test without logging out

Run the session in a window inside GNOME, on its own D-Bus session so it does not take over GNOME's notifications:

```bash
RICE_TEST=1 dbus-run-session -- Hyprland -c ~/.config/hypr/hyprland.lua
```
