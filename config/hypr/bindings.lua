-- bindings.lua: keybindings (hl.bind). Every bind gets a description
-- (shown by `hyprctl binds`, and by the SUPER+/ cheat sheet).
-- Wiki: https://wiki.hypr.land/Configuring/Basics/Binds/
-- Started (2026-10-31) from Omarchy 4's basic keys (basecamp/omarchy,
-- default/hypr/bindings/*.lua); the keys for my own scripts and apps
-- (menus, lock, clipboard, ...) were added since.
--
-- KEY LAYERS (the rule that keeps system and app keys from clashing)
--   System: SUPER + ...  and hardware keys (volume, brightness, Print).
--           Only Hyprland binds these; apps never see SUPER.
--   Apps:   CTRL / CTRL+SHIFT / ALT + ...  Hyprland never binds these, so
--           e.g. CTRL+SHIFT+T can mean "new tab" in every app.
--   Editor: LazyVim keeps its defaults.
--   Exception (decided 2026-10-31): ALT+TAB (window cycling habit).
--
-- Number keys are bound by key position (code:10 = "1" ... code:19 = "0",
-- code:20 = "-", code:21 = "=") so they work on both us and pl layouts.

-- Every app is started through uwsm, so it runs in its own systemd unit.
local function app(cmd)
    return hl.dsp.exec_cmd("uwsm app -- " .. cmd)
end

local function bind(keys, description, action, flags)
    flags = flags or {}
    flags.description = description
    -- Also while the built-in keyboard is off (touch.lua): other keyboards
    -- keep every shortcut.
    flags.submap_universal = true
    hl.bind(keys, action, flags)
end


-- ---------------------------------------------------------------------------
--  Apps
-- ---------------------------------------------------------------------------
bind("SUPER + RETURN",         "Terminal",                app("kitty"))
-- The launcher (modules/launcher): Quickshell, or rofi without it. Typing "="
-- "@" "#" or ">" first: calculator / windows / clipboard / actions.
bind("SUPER + SPACE",          "App launcher",            hl.dsp.exec_cmd("$HOME/.local/bin/launcher"))
bind("SUPER + SHIFT + B",      "Browser",                 app("brave"))
bind("SUPER + SHIFT + RETURN", "Browser",                 app("brave"))
bind("SUPER + SHIFT + ALT + B","Browser (private window)",app("brave --incognito"))
bind("SUPER + SHIFT + F",      "File manager",            app("dolphin"))
bind("SUPER + SHIFT + N",      "Editor (Neovim)",         app("kitty -e nvim"))
-- Rarely used.
bind("SUPER + SHIFT + T",      "Activity monitor (btop)", app("kitty -e btop"))


-- ---------------------------------------------------------------------------
--  Windows
-- ---------------------------------------------------------------------------
bind("SUPER + W", "Close window", hl.dsp.window.close())

-- SUPER+T: a tiled window becomes floating at 60 % of the monitor, centred
-- (the size its tile had is rarely a good floating size); a floating one
-- goes back into the tiles. Idea from pocket-dots. Only this key does it:
-- dialogs and windows with their own rules (windows.lua) float by themselves
-- and keep their size.
bind("SUPER + T", "Toggle floating / tiled (floats centred, 60 %)", function()
    local w = hl.get_active_window()
    if not w then return end
    if w.floating or (w.fullscreen or 0) > 0 then
        hl.dispatch(hl.dsp.window.float({ action = "toggle" }))   -- as before
        return
    end
    local m = hl.get_active_monitor()
    hl.dispatch(hl.dsp.window.float({ action = "enable" }))
    if not m then return end
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(m.width * 0.6), y = math.floor(m.height * 0.6) }))
    hl.dispatch(hl.dsp.window.center())
end)
bind("SUPER + F",       "Fullscreen",                         hl.dsp.window.fullscreen({ mode = "fullscreen" }))
bind("SUPER + ALT + F", "Maximize (fill the screen, bar stays)", hl.dsp.window.fullscreen({ mode = "maximized" }))
bind("SUPER + V",       "Toggle split direction",             hl.dsp.layout("togglesplit"))
bind("SUPER + P",       "Pseudo-tile (keep window's own size)", hl.dsp.window.pseudo())

-- Focus by direction. In the monocle layout (SUPER+Y) every window fills
-- the screen, so there is no "window to the left": there the same keys go to
-- the previous (left / up) or next (right / down) window instead.
local function focus(dir)
    return function()
        local ws = hl.get_active_workspace()
        if ws and ws.tiled_layout == "monocle" then
            hl.dispatch(hl.dsp.layout((dir == "l" or dir == "u") and "cycleprev" or "cyclenext"))
        else
            hl.dispatch(hl.dsp.focus({ direction = dir }))
        end
    end
end
bind("SUPER + LEFT",  "Focus left",  focus("l"))
bind("SUPER + RIGHT", "Focus right", focus("r"))
bind("SUPER + UP",    "Focus up",    focus("u"))
bind("SUPER + DOWN",  "Focus down",  focus("d"))
-- Vim keys next to the arrows (h j k l = left down up right), as in
-- LazyVim (Ctrl+h/j/k/l), yazi and the Quickshell menus. Decided 2026-11-09.
bind("SUPER + H", "Focus left",  focus("l"))
bind("SUPER + J", "Focus down",  focus("d"))
bind("SUPER + K", "Focus up",    focus("u"))
bind("SUPER + L", "Focus right", focus("r"))

bind("SUPER + SHIFT + LEFT",  "Swap window left",  hl.dsp.window.swap({ direction = "l" }))
bind("SUPER + SHIFT + RIGHT", "Swap window right", hl.dsp.window.swap({ direction = "r" }))
bind("SUPER + SHIFT + UP",    "Swap window up",    hl.dsp.window.swap({ direction = "u" }))
bind("SUPER + SHIFT + DOWN",  "Swap window down",  hl.dsp.window.swap({ direction = "d" }))
bind("SUPER + SHIFT + H", "Swap window left",  hl.dsp.window.swap({ direction = "l" }))
bind("SUPER + SHIFT + J", "Swap window down",  hl.dsp.window.swap({ direction = "d" }))
bind("SUPER + SHIFT + K", "Swap window up",    hl.dsp.window.swap({ direction = "u" }))
bind("SUPER + SHIFT + L", "Swap window right", hl.dsp.window.swap({ direction = "r" }))

-- Pop a window out (Omarchy's SUPER+O): float it, pin it (shown on every
-- workspace), 60 % of the screen, centred. Again: back into the tiles.
-- Move it with SUPER + left drag, resize with SUPER + right drag.
bind("SUPER + O", "Pop window out / back in", function()
    local w = hl.get_active_window()
    if not w then return end
    if w.floating and w.pinned then
        hl.dispatch(hl.dsp.window.pin())
        hl.dispatch(hl.dsp.window.float({ action = "disable" }))
    else
        local m = hl.get_active_monitor()
        if not w.floating then hl.dispatch(hl.dsp.window.float({ action = "enable" })) end
        hl.dispatch(hl.dsp.window.resize({ x = math.floor(m.width * 0.6), y = math.floor(m.height * 0.6) }))
        hl.dispatch(hl.dsp.window.center())
        if not w.pinned then hl.dispatch(hl.dsp.window.pin()) end
    end
end)

-- Tiling layout of this workspace (modules/layouts): dwindle (tiles) ->
-- scrolling (columns, the view scrolls) -> monocle (one window fills the
-- screen; switching focus switches apps). Other workspaces keep theirs.
bind("SUPER + Y", "Next layout for this workspace", hl.dsp.exec_cmd("$HOME/.local/bin/layoutctl cycle"))
-- Quick panel (Quickshell): Wi-Fi, Bluetooth, sound, toggles, media, tools
bind("SUPER + A", "Quick panel", hl.dsp.exec_cmd("qs ipc call quickpanel toggle"))
-- System panel (Quickshell): CPU, memory, network, battery, storage; opens the
-- page shown last, h / l or 1-5 change it. Fallback: btop (SUPER+SHIFT+T).
bind("SUPER + CTRL + M", "System panel (CPU, memory, network, battery, storage)", hl.dsp.exec_cmd("qs ipc call system toggle ''"))
-- Media tab of the card under the clock (config/quickshell/apps/Media): what
-- plays, Spotify's playlists. Fallback: the media keys below (playerctl).
bind("SUPER + M", "Media: what plays, Spotify playlists", hl.dsp.exec_cmd("qs ipc call media toggle"))
-- Settings app (Quickshell; modules/settings): every setting in one place.
-- Fallback without Quickshell: `settingsctl` in a terminal, or the config files.
bind("SUPER + CTRL + S", "Settings", hl.dsp.exec_cmd("qs ipc call settings toggle"))
-- Normal <-> Performance: animations, blur, shadows, power profile (modules/mode)
bind("SUPER + CTRL + P", "Normal / Performance mode", hl.dsp.exec_cmd("$HOME/.local/bin/modectl toggle"))
-- Projector menu (config/quickshell/apps/Projector): laptop screen only /
-- extend / mirror / external only. SUPER+P is pseudo-tile, so SHIFT is added;
-- the laptop's display key (often Fn+F7 / F8) does the same. `settingsctl
-- projector` opens the Quickshell menu, or a rofi list when Quickshell isn't
-- running; a chosen layout is tried for 15 s (modules/settings).
bind("SUPER + SHIFT + P", "Projector menu (second screen)", hl.dsp.exec_cmd("$HOME/.local/bin/settingsctl projector"))
bind("XF86Display",       "Projector menu (second screen)", hl.dsp.exec_cmd("$HOME/.local/bin/settingsctl projector"))

-- ALT+TAB: focus the next window and raise it (useful for floating windows).
bind("ALT + TAB",         "Next window",     hl.dsp.window.cycle_next())
bind("ALT + TAB",         "Raise window",    hl.dsp.window.bring_to_top())
bind("ALT + SHIFT + TAB", "Previous window", hl.dsp.window.cycle_next({ next = false }))
bind("ALT + SHIFT + TAB", "Raise window",    hl.dsp.window.bring_to_top())

-- Resize: "-" / "=" change width; +SHIFT height; +ALT small steps; +CTRL big steps.
local resize_steps = { { "", 100, "" }, { "ALT + ", 25, " a little" }, { "CTRL + ", 300, " a lot" } }
for _, s in ipairs(resize_steps) do
    local mod, px, how = s[1], s[2], s[3]
    bind("SUPER + " .. mod .. "code:20",         "Narrower" .. how, hl.dsp.window.resize({ x = -px, y = 0, relative = true }))
    bind("SUPER + " .. mod .. "code:21",         "Wider" .. how,    hl.dsp.window.resize({ x = px,  y = 0, relative = true }))
    bind("SUPER + SHIFT + " .. mod .. "code:20", "Shorter" .. how,  hl.dsp.window.resize({ x = 0, y = -px, relative = true }))
    bind("SUPER + SHIFT + " .. mod .. "code:21", "Taller" .. how,   hl.dsp.window.resize({ x = 0, y = px,  relative = true }))
end

-- Mouse: hold SUPER and drag with the left button to move a window,
-- with the right button to resize it.
bind("SUPER + mouse:272", "Move window (drag)",   hl.dsp.window.drag(),   { mouse = true })
bind("SUPER + mouse:273", "Resize window (drag)", hl.dsp.window.resize(), { mouse = true })


-- ---------------------------------------------------------------------------
--  Workspaces
-- ---------------------------------------------------------------------------
for i = 1, 10 do
    local key = "code:" .. (i + 9)
    bind("SUPER + " .. key,               "Go to workspace " .. i,               hl.dsp.focus({ workspace = i }))
    bind("SUPER + SHIFT + " .. key,       "Move window to workspace " .. i,      hl.dsp.window.move({ workspace = i }))
    bind("SUPER + SHIFT + ALT + " .. key, "Send window to workspace " .. i .. " (stay here)",
         hl.dsp.window.move({ workspace = i, follow = false }))
end

bind("SUPER + TAB",          "Next workspace",           hl.dsp.focus({ workspace = "m+1" }))
bind("SUPER + SHIFT + TAB",  "Previous workspace",       hl.dsp.focus({ workspace = "m-1" }))
bind("SUPER + CTRL + TAB",   "Back to last workspace",   hl.dsp.focus({ workspace = "previous_per_monitor" }))
bind("SUPER + mouse_down",   "Next workspace",           hl.dsp.focus({ workspace = "m+1" }))
bind("SUPER + mouse_up",     "Previous workspace",       hl.dsp.focus({ workspace = "m-1" }))
-- Overview (config/quickshell/apps/Overview): every workspace with its
-- windows; go to one, or drag / Shift+h j k l a window to another workspace.
-- E as in "everything" (SUPER+TAB and SUPER+W were taken). Fallback without
-- Quickshell: SUPER+TAB, SUPER+1..0, the window switcher (SUPER+CTRL+W).
-- Touch mode by hand (modules/touch); folding the screen over does the same.
bind("SUPER + CTRL + T",     "Touch mode on / off", hl.dsp.exec_cmd("$HOME/.local/bin/touchctl toggle"))
bind("SUPER + E",            "Overview (all workspaces)", hl.dsp.exec_cmd("qs ipc call overview toggle"))

-- Scratchpad: a hidden workspace that slides over the current one.
bind("SUPER + S",       "Toggle scratchpad",          hl.dsp.workspace.toggle_special("scratchpad"))
-- SUPER+SHIFT+S sends the window there (hidden): see Screenshots, the F12 key
-- of HP laptops sends the same keys.
-- Drop-down terminal: a kitty that slides down from the top and keeps
-- running between uses (rules in windows.lua). grave = the key left of 1.
bind("SUPER + grave", "Drop-down terminal", hl.dsp.workspace.toggle_special("dropdown"))


-- ---------------------------------------------------------------------------
--  Groups (several windows stacked in one tile, with tabs)
-- ---------------------------------------------------------------------------
bind("SUPER + G",       "Toggle group",              hl.dsp.group.toggle())
bind("SUPER + ALT + G", "Take window out of group",  hl.dsp.window.move({ out_of_group = true }))

bind("SUPER + ALT + LEFT",  "Move window into group left",  hl.dsp.window.move({ into_group = "l" }))
bind("SUPER + ALT + RIGHT", "Move window into group right", hl.dsp.window.move({ into_group = "r" }))
bind("SUPER + ALT + UP",    "Move window into group above", hl.dsp.window.move({ into_group = "u" }))
bind("SUPER + ALT + DOWN",  "Move window into group below", hl.dsp.window.move({ into_group = "d" }))
bind("SUPER + ALT + H",     "Move window into group left",  hl.dsp.window.move({ into_group = "l" }))
bind("SUPER + ALT + J",     "Move window into group below", hl.dsp.window.move({ into_group = "d" }))
bind("SUPER + ALT + K",     "Move window into group above", hl.dsp.window.move({ into_group = "u" }))
bind("SUPER + ALT + L",     "Move window into group right", hl.dsp.window.move({ into_group = "r" }))

bind("SUPER + ALT + TAB",         "Next window in group",     hl.dsp.group.next())
bind("SUPER + ALT + SHIFT + TAB", "Previous window in group", hl.dsp.group.prev())
bind("SUPER + CTRL + LEFT",       "Previous window in group", hl.dsp.group.prev())
bind("SUPER + CTRL + RIGHT",      "Next window in group",     hl.dsp.group.next())
bind("SUPER + ALT + mouse_down",  "Next window in group",     hl.dsp.group.next())
bind("SUPER + ALT + mouse_up",    "Previous window in group", hl.dsp.group.prev())
for i = 1, 5 do
    bind("SUPER + ALT + code:" .. (i + 9), "Group window " .. i, hl.dsp.group.active({ index = i }))
end


-- ---------------------------------------------------------------------------
--  System
-- ---------------------------------------------------------------------------
-- Power menu (modules/power-menu): lock, sleep, hibernate, log out, reboot, shut down;
-- the last three ask "No / Yes" first. Full path: ~/.local/bin is not in
-- Hyprland's PATH.
bind("SUPER + ESCAPE", "Power menu", hl.dsp.exec_cmd("$HOME/.local/bin/power-menu"))

-- Devices (modules/devices): USB sticks, disks, SD cards, phones: open, read
-- only, unlock, eject. New ones also announce themselves with a notification.
bind("SUPER + CTRL + D", "Devices (open / eject USB sticks, phones)", hl.dsp.exec_cmd("$HOME/.local/bin/devicectl menu"))

-- VPN (modules/vpn): Windscribe and Tailscale.
bind("SUPER + SHIFT + V", "VPN (Windscribe, Tailscale)", hl.dsp.exec_cmd("qs ipc call vpn toggle"))

-- Lock now (modules/lock): goes through hypridle's lock_cmd, no grace period.
-- lock-screen: through hypridle, or hyprlock directly if hypridle isn't running.
bind("SUPER + CTRL + L", "Lock screen", hl.dsp.exec_cmd("$HOME/.local/bin/lock-screen"))

-- Rarely used: only two layouts, so one key cycles through them.
bind("SUPER + I", "Next keyboard layout", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"))

-- Clipboard history (modules/clipboard + config/quickshell/apps/Clipboard;
-- rofi when Quickshell is not running). Enter copies the entry
-- back; then paste with Ctrl+V (Ctrl+Shift+V in kitty).
bind("SUPER + CTRL + V", "Clipboard history", hl.dsp.exec_cmd("$HOME/.local/bin/clipboard-menu"))

-- Night light on / off (modules/night-light); lasts until the next scheduled switch.
bind("SUPER + CTRL + ALT + N", "Night light on / off", hl.dsp.exec_cmd("$HOME/.local/bin/night-light toggle"))

-- Wallpaper picker (modules/wallpaper + config/quickshell/apps/Wallpaper).
-- `wallpaper` without arguments opens the Quickshell picker, or the rofi one
-- (`wallpaper menu`) when Quickshell isn't running.
bind("SUPER + CTRL + SPACE", "Wallpaper picker", hl.dsp.exec_cmd("$HOME/.local/bin/wallpaper"))

-- Theme menu (modules/theme + config/quickshell/apps/ThemeMenu). Fallback
-- without Quickshell: `themectl set <name>` in a terminal.
bind("SUPER + CTRL + SHIFT + SPACE", "Theme menu", hl.dsp.exec_cmd("qs ipc call themes toggle"))

-- Cheat sheet: every shortcut from docs/shortcuts.md, one page per app
-- (config/quickshell/apps/Cheatsheet). Fallback: read docs/shortcuts.md.
bind("SUPER + slash", "Cheat sheet (all shortcuts)", hl.dsp.exec_cmd("qs ipc call cheatsheet toggle"))

-- Launcher menus (modules/launcher; the same menus open by typing a prefix
-- in the app launcher).
bind("SUPER + CTRL + C", "Calculator",      hl.dsp.exec_cmd("$HOME/.local/bin/launcher calc"))
bind("SUPER + CTRL + W", "Window switcher (all workspaces)", hl.dsp.exec_cmd("$HOME/.local/bin/launcher windows"))

-- Waybar hides on SIGUSR1; when no Waybar runs (pkill finds nothing), the
-- Quickshell bar is the bar (`settingsctl bar quickshell`): ask it instead.
bind("SUPER + SHIFT + SPACE", "Hide / show the bar", hl.dsp.exec_cmd("pkill -SIGUSR1 -x waybar || qs ipc call bar toggle"))

-- Notifications (modules/notifications). xkb names the key "comma".
-- notifyctl asks Quickshell, or swaync when that shows them.
local notify = "$HOME/.config/quickshell/apps/Notifications/notifyctl "
bind("SUPER + comma",              "Dismiss newest notification",            hl.dsp.exec_cmd(notify .. "close-latest"))
bind("SUPER + SHIFT + comma",      "Dismiss all notifications",              hl.dsp.exec_cmd(notify .. "close-all"))
bind("SUPER + ALT + comma",        "Run newest notification's main action",  hl.dsp.exec_cmd(notify .. "action"))
bind("SUPER + CTRL + comma",       "Notification centre (history)",          hl.dsp.exec_cmd(notify .. "toggle"))
bind("SUPER + CTRL + ALT + comma", "Do not disturb on / off",                hl.dsp.exec_cmd(notify .. "dnd"))

-- Screenshots (modules/screenshot): copied to the clipboard, not saved;
-- save from satty with Ctrl+S.
-- (F12 no longer reaches apps; the browser's developer tools also open with
-- CTRL+SHIFT+I.)
local shot, picker = "$HOME/.local/bin/screenshot ", "pkill hyprpicker || hyprpicker -a"
bind("SUPER + SHIFT + O", "Read text from an area (OCR, copy)", hl.dsp.exec_cmd(shot .. "ocr"))
-- The keys are Omarchy's, with colour picker and OCR swapped; F12 stands in for Print on laptops without one.
for _, key in ipairs({ "PRINT", "F12" }) do
    bind(key, "Screenshot: area", hl.dsp.exec_cmd(shot .. "region"))
    bind("SHIFT + " .. key, "Screenshot: whole screen (copy)",           hl.dsp.exec_cmd(shot .. "screen"))
    bind("CTRL + " .. key, "Screenshot: click a window (copy)",         hl.dsp.exec_cmd(shot .. "window"))
    bind("SUPER + " .. key, "Read text from an area (OCR, copy)",       hl.dsp.exec_cmd(shot .. "ocr"))
    bind("SUPER + CTRL + " .. key, "Colour picker (copies the colour)", hl.dsp.exec_cmd(picker))
end
-- HP's F12 key (screenshot symbol) types SUPER+SHIFT+S, the Windows screenshot
-- shortcut; only with Fn it is a real F12. The keyboard "presses" the three at
-- once, fingers need longer: that tells the F12 key from SUPER+SHIFT+S typed by
-- hand (scratchpad). A Super or Shift that was down longer is held by a finger:
-- SUPER+F12, SHIFT+F12. Only the times of these keys are looked at, nothing is
-- kept or written.
local F12_MS = 25                                   -- "at once": at most this long before S
local SUPER, SHIFT = { [133] = true, [134] = true }, { [50] = true, [62] = true }
local held, by_key = {}, {}
hl.on("input.keyboard.key", function(code, ms, down)
    down = down == 1 or down == true                -- 0 (released) is "true" in Lua
    if SUPER[code] or SHIFT[code] then
        held[code] = down and (held[code] or ms) or nil
    elseif code == 39 and down then                 -- S
        by_key = { super = false, shift = false }
        for c, since in pairs(held) do
            if ms - since <= F12_MS then by_key[SUPER[c] and "super" or "shift"] = true end
        end
    end
end)
bind("SUPER + SHIFT + S", "Send window to scratchpad (HP's F12 key: screenshot)", function()
    if by_key.super and by_key.shift then hl.exec_cmd(shot .. "region")       -- F12
    elseif by_key.shift then hl.exec_cmd(shot .. "ocr")                       -- SUPER + F12
    elseif by_key.super then hl.exec_cmd(shot .. "screen")                    -- SHIFT + F12
    else hl.dispatch(hl.dsp.window.move({ workspace = "special:scratchpad", follow = false })) end
end)
bind("SUPER + CTRL + SHIFT + S", "HP's F12 key with CTRL or SUPER + CTRL (screenshots)", function()
    if by_key.super and by_key.shift then hl.exec_cmd(shot .. "window")       -- CTRL + F12
    elseif by_key.shift then hl.exec_cmd(picker) end                          -- SUPER + CTRL + F12
end)


-- ---------------------------------------------------------------------------
--  Hardware keys
-- ---------------------------------------------------------------------------
-- The laptop's special keys (Fn + F-keys), handled by modules/media-keys.
-- locked = also works on the lock screen; repeating = repeats while held.
local media = "$HOME/.local/bin/media "
local held  = { locked = true, repeating = true }
local once  = { locked = true }
bind("XF86AudioRaiseVolume",         "Volume up",             hl.dsp.exec_cmd(media .. "volume up"),       held)
bind("XF86AudioLowerVolume",         "Volume down",           hl.dsp.exec_cmd(media .. "volume down"),     held)
bind("XF86AudioMute",                "Mute",                  hl.dsp.exec_cmd(media .. "mute"),            once)
bind("SHIFT + XF86AudioMute",        "Next audio output",     hl.dsp.exec_cmd(media .. "output-next"),     once)
bind("XF86AudioMicMute",             "Mute microphone",       hl.dsp.exec_cmd(media .. "mic-mute"),        once)
bind("XF86MonBrightnessUp",          "Brightness up",         hl.dsp.exec_cmd(media .. "brightness up"),   held)
bind("XF86MonBrightnessDown",        "Brightness down",       hl.dsp.exec_cmd(media .. "brightness down"), held)
bind("ALT + XF86MonBrightnessUp",    "Brightness up 1 %",     hl.dsp.exec_cmd(media .. "brightness up 1"), held)
bind("ALT + XF86MonBrightnessDown",  "Brightness down 1 %",   hl.dsp.exec_cmd(media .. "brightness down 1"), held)
bind("SHIFT + XF86MonBrightnessUp",  "Brightness maximum",    hl.dsp.exec_cmd(media .. "brightness max"),  once)
bind("SHIFT + XF86MonBrightnessDown","Brightness minimum",    hl.dsp.exec_cmd(media .. "brightness min"),  once)
bind("XF86KbdBrightnessUp",          "Keyboard light up",     hl.dsp.exec_cmd(media .. "kbd up"),          held)
bind("XF86KbdBrightnessDown",        "Keyboard light down",   hl.dsp.exec_cmd(media .. "kbd down"),        held)
bind("XF86KbdLightOnOff",            "Keyboard light cycle",  hl.dsp.exec_cmd(media .. "kbd cycle"),       once)
bind("XF86AudioPlay",                "Play / pause",          hl.dsp.exec_cmd("playerctl play-pause"),     once)
bind("XF86AudioPause",               "Play / pause",          hl.dsp.exec_cmd("playerctl play-pause"),     once)
bind("XF86AudioNext",                "Next track",            hl.dsp.exec_cmd("playerctl next"),           once)
bind("ALT + XF86AudioPlay",          "Next track",            hl.dsp.exec_cmd("playerctl next"),           once)
bind("XF86AudioPrev",                "Previous track",        hl.dsp.exec_cmd("playerctl previous"),       once)


-- ---------------------------------------------------------------------------
--  Later (not bound yet)
-- ---------------------------------------------------------------------------
--  Module 12:         monitor keys (SUPER-based, test with a real monitor)
--  Much later:        a spare laptop key (e.g. Copilot) for SUPER+ALT combos
--  Idea, probably not: universal clipboard (SUPER+C/V/X/A sending the right
--                     copy/paste keys per app, like Omarchy)
