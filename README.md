# Hyprland rice (Fedora, Catppuccin Mocha)

A separate Hyprland desktop session that sits next to GNOME. Pick it from the gear icon on the login screen; GNOME's settings, extensions and app configs are not touched.

![desktop](screenshots/desktop.png)

## What's in it

- **Hyprland** (0.57, Lua config): 12px gaps, 14px rounded corners, blur, mauve to sapphire gradient border on the focused window, dimmed unfocused windows.
- **Quickshell** shell, written in QML:
  - Floating top bar: workspace pills with app icons, window title, clock with date and weather, CPU and RAM, battery ring, Wi-Fi, Bluetooth, volume, notification bell with badge, avatar, and a media progress line.
  - Dashboard (`Super+D`): system gauges with sparklines, network graph, temperatures, uptime, media player, calendar with agenda, quick settings (Wi-Fi, Bluetooth, Do Not Disturb, Performance, brightness, volume, power menu) and notification history.
  - Notification daemon with toasts.
  - Wallpaper layer.
- **kitty** with Catppuccin Mocha, a git-aware prompt and fastfetch on open.
- **rofi** spotlight-style launcher.
- **hyprlock** lock screen.
- **Neovim** config (`nvim-rice`): catppuccin, neo-tree, lualine, gitsigns, which-key, treesitter.
- A generated night-sky wallpaper (`hypr/wallpapers/make-wallpaper.py`).

## Layout

```
hypr/
  hyprland.lua          compositor config, keybinds, rules
  hyprlock.conf         lock screen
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
    quickshell kitty fastfetch rofi neovim grim slurp wl-clipboard brightnessctl playerctl
git clone https://github.com/<you>/<repo>.git ~/dotfiles/rice
~/dotfiles/rice/install.sh
```

Log out, click the gear icon, choose **Hyprland**.

### How it stays out of GNOME

- All config lives in `~/.config/hypr` and `~/.config/nvim-rice`, which GNOME never reads.
- kitty and Neovim are pointed at the rice configs with `KITTY_CONFIG_DIRECTORY` and `NVIM_APPNAME`, set only inside the Hyprland session.
- No `gsettings` or GTK theme changes.

## Keybinds

| Key | Action |
|---|---|
| `Super+Enter` | Terminal |
| `Super+Space` | Launcher |
| `Super+D` | Dashboard (`Esc` closes) |
| `Super+Q` | Close window |
| `Super+F` / `Super+V` | Fullscreen / float |
| `Super+1..0`, `Super+Shift+1..0` | Go to / move window to workspace |
| `Super+Arrows`, `Super+Shift+Arrows` | Focus / move window |
| `Super+L` | Lock |
| `Super+Shift+S` | Area screenshot to clipboard |
| `Print` | Full screenshot to `~/Pictures/Screenshots` |
| `Super+Shift+E` | Log out |

## Notes

- The GPU gauge shows the Intel iGPU's current clock as a share of its max clock, because Intel exposes no load percentage in sysfs.
- Weather comes from wttr.in, which guesses your location from your IP.
- There is no idle lock or screen blanking; install `hypridle` if you want that.

## Test without logging out

Run the session in a window inside GNOME, on its own D-Bus session so it does not take over GNOME's notifications:

```bash
RICE_TEST=1 dbus-run-session -- Hyprland -c ~/.config/hypr/hyprland.lua
```
