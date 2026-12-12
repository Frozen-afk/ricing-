-- Hyprland rice: Catppuccin Mocha, mauve -> sapphire accent.
-- Everything this session uses lives in ~/.config/hypr, so GNOME is untouched.

local H = os.getenv("HOME") .. "/.config/hypr"

-- colour scheme (scripts/theme.sh writes the name; palettes in themes/<name>.colors)
local T = {}
do
    local f = io.open(os.getenv("HOME") .. "/.local/state/rice/theme")
    local name = f and f:read("l") or "catppuccin"
    if f then f:close() end
    local g = io.open(H .. "/themes/" .. name .. ".colors") or io.open(H .. "/themes/catppuccin.colors")
    for line in g:lines() do
        local k, v = line:match("^(%w+)%s*=%s*#(%x+)")
        if k then T[k] = v end
    end
    g:close()
end

-- scale 1 matches your GNOME setup (GNOME enlarges text 1.25x, and GTK apps here pick that up too).
-- Auto picked 1.5 on this screen, which made everything, the cursor included, oversized. Try 1.25 if 1 feels small.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

------------------------------------------------------------------
-- Environment (only inside this session)
------------------------------------------------------------------
-- Cursor theme and size come from GNOME (Settings > Appearance / Accessibility).
local function gnome(key, fallback)
    local ok, f = pcall(io.popen, "gsettings get org.gnome.desktop.interface " .. key .. " 2>/dev/null")
    if not ok or not f then return fallback end
    local v = (f:read("*l") or ""):gsub("'", "")
    f:close()
    return v ~= "" and v or fallback
end
-- Bibata Modern Classic is the cursor you use in GNOME (in ~/.icons); size comes from GNOME.
local cursorTheme = "Bibata-Modern-Classic"
local cursorSize  = gnome("cursor-size", "24")
hl.env("XCURSOR_THEME", cursorTheme)
hl.env("XCURSOR_SIZE", cursorSize)
hl.env("HYPRCURSOR_SIZE", cursorSize)
hl.env("KITTY_CONFIG_DIRECTORY", H .. "/kitty")   -- rice kitty, your GNOME kitty config stays as is
hl.env("NVIM_APPNAME", "nvim-rice")               -- rice neovim lives in ~/.config/nvim-rice
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")   -- VS Code, Electron apps run native Wayland (sharp text)

-- Files open with the same apps as GNOME: see xdg-data/ (linked into ~/.local/share/applications
-- by hyprland.start below and by install.sh).

-- In envycontrol "nvidia" mode the NVIDIA card drives the display and needs these.
local ok, f = pcall(io.popen, "envycontrol --query 2>/dev/null")
if ok and f then
    if f:read("*l") == "nvidia" then
        hl.env("LIBVA_DRIVER_NAME", "nvidia")
        hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
        hl.env("NVD_BACKEND", "direct")
    end
    f:close()
end

local terminal = "kitty"
local launcher = "rofi -show drun -config " .. H .. "/rofi/config.rasi"
local shell    = "qs -p " .. H .. "/shell"

------------------------------------------------------------------
-- Autostart
------------------------------------------------------------------
hl.on("hyprland.start", function()
    -- systemd user session: portal (dark mode for apps, file pickers, screen share) needs it
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE XCURSOR_THEME XCURSOR_SIZE"
        .. " && systemctl --user link " .. H .. "/systemd/hyprland-session.target"
        .. " && systemctl --user start hyprland-session.target")
    -- GNOME's default apps (Papers, Loupe, Showtime...) for this session; GNOME ignores hyprland-* lists
    hl.exec_cmd("ln -sfn " .. H .. "/xdg-data/applications/hyprland-mimeapps.list ~/.local/share/applications/hyprland-mimeapps.list")
    -- GNOME font, text size and cursor into kitty/rofi/hyprlock, then the shell
    hl.exec_cmd(H .. "/scripts/gnome-sync.sh; " .. shell)
    -- optional extras, started only when installed
    hl.exec_cmd("command -v hypridle >/dev/null && hypridle -c " .. H .. "/hypridle.conf")
    if not os.getenv("RICE_TEST") then           -- skipped when test-running nested inside GNOME
        hl.exec_cmd("/usr/libexec/hyprpolkitagent")
    end
end)

-- Stop the session target on logout so nothing from Hyprland lingers into a GNOME login.
hl.on("hyprland.shutdown", function()
    os.execute("systemctl --user stop hyprland-session.target xdg-desktop-portal xdg-desktop-portal-gtk")
end)

------------------------------------------------------------------
-- Look and feel
------------------------------------------------------------------
hl.config({
    general = {
        gaps_in     = 6,     -- 6 + 6 = 12px between windows
        gaps_out    = 16,
        border_size = 2,
        col = {
            active_border   = { colors = { "rgba(" .. T.accent .. "ff)", "rgba(" .. T.accent2 .. "ff)" }, angle = 45 },
            inactive_border = "rgba(" .. T.accent .. "40)",
        },
        resize_on_border = true,
        layout = "dwindle",
    },

    decoration = {
        rounding       = 14,
        rounding_power = 2,
        active_opacity   = 1.0,
        inactive_opacity = 0.92,
        dim_inactive = true,
        dim_strength = 0.08,

        shadow = {
            enabled      = true,
            range        = 32,
            render_power = 3,
            offset       = "0 8",
            color        = "rgba(00000066)",
        },

        glow = {
            enabled      = true,
            range        = 14,
            render_power = 3,
            color          = "rgba(" .. T.accent .. "55)",
            color_inactive = "rgba(00000000)",
        },

        blur = {
            enabled  = true,
            size     = 8,
            passes   = 3,
            noise    = 0.02,
            vibrancy = 0.17,
            popups   = true,
        },
    },

    animations = { enabled = true },

    ecosystem = { no_donation_nag = true, no_update_news = true },

    dwindle = { preserve_split = true },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        disable_splash_rendering = true,
        allow_session_lock_restore = true,   -- a crashed/killed lock screen can be started again instead of a dead red screen
    },

    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        touchpad = { natural_scroll = true },
    },
})

hl.curve("smooth",  { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("linear",  { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("spring",  { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",     enabled = true, speed = 10,  bezier = "default" })
hl.animation({ leaf = "border",     enabled = true, speed = 5,   bezier = "smooth" })
hl.animation({ leaf = "borderangle",enabled = true, speed = 60,  bezier = "linear", style = "loop" })
hl.animation({ leaf = "windows",    enabled = true, speed = 4.8, spring = "spring" })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 4.1, spring = "spring", style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5, bezier = "linear", style = "popin 87%" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3,   bezier = "smooth" })
hl.animation({ leaf = "layersIn",   enabled = true, speed = 4,   bezier = "smooth", style = "slide" })
hl.animation({ leaf = "layersOut",  enabled = true, speed = 1.5, bezier = "linear", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4,   bezier = "smooth", style = "slidefade 15%" })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

------------------------------------------------------------------
-- Rules
------------------------------------------------------------------
-- Frosted glass behind every Quickshell surface.
hl.layer_rule({ name = "qs-blur", match = { namespace = "^rice-.*" }, blur = true, ignore_alpha = 0.2 })
hl.layer_rule({ name = "rofi-blur", match = { namespace = "^rofi$" }, blur = true, ignore_alpha = 0.2, dim_around = true })

-- scratchpad: a terminal is started the first time the special workspace opens
hl.workspace_rule({ workspace = "special:term", on_created_empty = "env RICE_NOFETCH=1 kitty --class rice-scratch" })
hl.window_rule({ name = "scratch-float", match = { class = "^rice-scratch$" }, float = true, size = "(monitor_w*0.7) (monitor_h*0.62)", center = true })
hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })
-- PDFs open full size on the next empty workspace, so a document gets the whole screen to itself
hl.window_rule({ name = "pdf-own-workspace", match = { class = "^(org.gnome.Papers|org.gnome.Evince|evince)$" }, workspace = "empty" })
-- audio plays in the background: the player opens hidden on a special workspace (Super+M shows it);
-- play/pause/skip from the media card (Super+D) or the media keys
-- It opens as a small corner window, then scripts/audio-bg.sh hides it once its media controls are up.
hl.window_rule({ name = "audio-background", match = { class = "^org.gnome.Decibels$" },
                 float = true, size = "420 180", move = "(monitor_w-440) (monitor_h-200)", no_initial_focus = true })
hl.on("window.open", function(w)
    if w and w.class == "org.gnome.Decibels" then hl.exec_cmd(H .. "/scripts/audio-bg.sh " .. w.address) end
end)
-- images, video and archives pop up in a centred floating window like on GNOME
hl.window_rule({ name = "viewers-float", match = { class = "^(org.gnome.(Loupe|Showtime|FileRoller)|eog|mpv)$" },
                 float = true, size = "(monitor_w*0.62) (monitor_h*0.78)", center = true })
-- file open/save dialogs (Nautilus's chooser, or the GTK one as fallback): centred floating window.
-- Normal Nautilus windows start with the title "Loading…", so the second rule keeps those tiled.
hl.window_rule({ name = "file-dialogs", match = { class = "^(xdg-desktop-portal-gtk|org.gnome.Nautilus)$" }, float = true, size = "(monitor_w*0.6) (monitor_h*0.72)", center = true })
hl.window_rule({ name = "nautilus-tiled", match = { class = "^org.gnome.Nautilus$", initial_title = "^Loading…$" }, float = false })
hl.window_rule({ name = "float-dialogs", match = { class = "^(pavucontrol|nm-connection-editor|blueman-manager|org.gnome.Calculator)$" }, float = true })

------------------------------------------------------------------
-- Keybinds (SUPER = Windows key)
------------------------------------------------------------------
local mod = "SUPER"
local ipc = shell .. " ipc call panel "
-- 3-finger swipe up / down: workspace overview
hl.gesture({ fingers = 3, direction = "up",   action = function() hl.exec_cmd(ipc .. "toggle overview") end })
hl.gesture({ fingers = 3, direction = "down", action = function() hl.exec_cmd(ipc .. "close") end })
local shot = H .. "/scripts/screenshot.sh"

hl.bind(mod .. " + RETURN", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + SPACE",  hl.dsp.exec_cmd(launcher))
hl.bind(mod .. " + D",      hl.dsp.exec_cmd(ipc .. "toggle system"))
hl.bind(mod .. " + N",      hl.dsp.exec_cmd(ipc .. "toggle notifs"))
hl.bind(mod .. " + A",      hl.dsp.exec_cmd(ipc .. "toggle quick"))
hl.bind(mod .. " + C",      hl.dsp.exec_cmd(ipc .. "toggle calendar"))
hl.bind(mod .. " + Q",      hl.dsp.window.close())
hl.bind(mod .. " + E",      hl.dsp.exec_cmd("nautilus"))
hl.bind(mod .. " + TAB",    hl.dsp.exec_cmd(ipc .. "toggle overview"))   -- workspace overview
hl.bind(mod .. " + T",      hl.dsp.exec_cmd(ipc .. "toggle themes"))     -- colour scheme + wallpaper picker
hl.bind(mod .. " + V",      hl.dsp.exec_cmd(ipc .. "toggle clipboard"))  -- clipboard history (needs cliphist)
hl.bind(mod .. " + SHIFT + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + F",      hl.dsp.window.fullscreen())
hl.bind(mod .. " + J",      hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + L",      hl.dsp.exec_cmd("pidof hyprlock || hyprlock -c " .. H .. "/hyprlock.conf"))
-- Opening the lid: make sure the screen is on, then show the lock screen if it is not up yet.
-- (Locking on lid *close* raced with suspend and could leave a black screen; hypridle, when installed,
-- locks properly before every suspend and waits for the lock screen to draw.)
hl.bind("switch:off:Lid Switch", hl.dsp.exec_cmd("hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'; pidof hyprlock || hyprlock -c " .. H .. "/hyprlock.conf"), { locked = true })
hl.bind(mod .. " + SHIFT + E", hl.dsp.exec_cmd(ipc .. "toggle session"))  -- lock / suspend / log out / restart / shut down
hl.bind(mod .. " + GRAVE",  hl.dsp.workspace.toggle_special("term"))  -- scratchpad terminal (Super+`)
hl.bind(mod .. " + M",      hl.dsp.workspace.toggle_special("music"))  -- show / hide the background audio player
hl.bind(mod .. " + P",      hl.dsp.exec_cmd(H .. "/scripts/projects.sh"))
-- screenshots like GNOME: Print opens the screenshot UI; Shift+Print whole screen, Alt+Print active window
hl.bind("Print",              hl.dsp.exec_cmd("qs -p " .. H .. "/shell ipc call shot open"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd("qs -p " .. H .. "/shell ipc call shot open"))
hl.bind("SHIFT + Print",      hl.dsp.exec_cmd(shot .. " full"))
hl.bind("ALT + Print",        hl.dsp.exec_cmd(shot .. " window"))

for _, d in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mod .. " + " .. d, hl.dsp.focus({ direction = d }))
    hl.bind(mod .. " + SHIFT + " .. d, hl.dsp.window.move({ direction = d }))
end

for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
