-- windows.lua: window rules and workspace rules.
--
-- The first rules are Hyprland's useful defaults; the sections below are
-- my own (floating dialogs, layouts per workspace, drop-down terminal).

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Default rules (kept from Hyprland's sample config)

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})


-- ---------------------------------------------------------------------------
--  Dialogs that open tiled but should be small, floating, centred
-- ---------------------------------------------------------------------------
-- Most dialogs float by themselves (fixed size or a parent window). These
-- don't, so they took half the screen. Exact titles: an archive's own window
-- is "<file name> — Ark" and stays tiled. Add more here when one turns up.
hl.window_rule({
    name  = "float-ark-extract",            -- Dolphin: right-click > Extract > Extract to...
    match = { class = "^org\\.kde\\.ark$", title = "^Extract — Ark$" },

    float  = true,
    center = true,
    size   = "monitor_w*0.45 monitor_h*0.6",
})

hl.window_rule({
    -- Open / Save dialog of GTK apps and Brave (xdg-desktop-portal-gtk).
    -- It asked for more height than the screen has under the bar, so its
    -- top and bottom borders were cut off.
    name  = "size-file-picker",
    match = { class = "^xdg-desktop-portal-gtk$" },

    float  = true,
    center = true,
    size   = "monitor_w*0.6 monitor_h*0.7",
})

hl.window_rule({
    -- The screenshot editor: room for its toolbars and menus, also around a very
    -- small picture. The title keeps its own dialogs out.
    name  = "satty-size",
    match = { class = "^satty$", title = "^satty$" },

    float    = true,
    center   = true,
    min_size = "960 600",
})

hl.window_rule({
    -- The same dialog, opened by the screenshot editor (satty: "Add Image",
    -- "Save Image As"). satty ignores every key and click
    -- while its dialog is open. One click beside the dialog put satty in front
    -- of it: the dialog was hidden and nothing worked any more. So the dialog
    -- keeps the focus until it is closed (Cancel, or SUPER+W).
    name  = "satty-dialog-in-front",
    match = { class = "^xdg-desktop-portal-gtk$", title = "^(Add Image|Save Image As)$" },

    stay_focused = true,
})

hl.window_rule({
    -- Windscribe draws a small card (350 x 270) at the top left of whatever size
    -- it gets, and it got the whole screen. The height leaves room for its lists;
    -- that part is transparent, so no border, blur or shadow around it.
    name  = "float-windscribe",
    match = { class = "^Windscribe$" },

    float       = true,
    center      = true,
    size        = "350 640",
    border_size = 0,
    no_blur     = true,
    no_shadow   = true,
})

-- ---------------------------------------------------------------------------
--  Notifications under fullscreen (part of modules/notifications)
-- ---------------------------------------------------------------------------
-- Hyprland shows a "top" layer surface that appears WHILE a window is
-- fullscreen above that window, so swaync's layer setting alone can't keep
-- new popups hidden. Instead: while the focused window is fullscreen, add a
-- swaync inhibitor named "fullscreen" (popups skip the screen and go straight
-- to the notification centre, like DND); remove it otherwise.
-- Checked on every fullscreen change and every focus change (also covers
-- switching workspaces). Hyprland passes the window, so the check is done
-- here in Lua; notifyctl only runs when the answer changes. (Quickshell's
-- notifications see this themselves; notifyctl does nothing then.)
local fullscreen_inhibited = nil          -- nil = not known yet (after a reload)
local function fullscreen_notifications(w)
    local fs = (w ~= nil and (w.fullscreen or 0) > 0)
    if fs == fullscreen_inhibited then return end
    fullscreen_inhibited = fs
    hl.exec_cmd("$HOME/.config/quickshell/apps/Notifications/notifyctl fullscreen " .. (fs and "on" or "off"))
end
hl.on("window.fullscreen", function() fullscreen_notifications(hl.get_active_window()) end)
hl.on("window.active", function(focused) fullscreen_notifications(focused) end)


-- ---------------------------------------------------------------------------
--  Tiling layout per workspace (modules/layouts, SUPER+Y)
-- ---------------------------------------------------------------------------
-- layoutctl keeps the chosen layouts in a file (runtime rules are lost on
-- every reload, e.g. a theme switch); apply them again here.
do
    -- Only from $XDG_RUNTIME_DIR (private); never /tmp, where anyone can write.
    local dir = os.getenv("XDG_RUNTIME_DIR")
    local ok, saved = false, nil
    if dir then ok, saved = pcall(dofile, dir .. "/hypr-layouts.lua") end
    if ok and type(saved) == "table" then
        for ws, layout in pairs(saved) do
            hl.workspace_rule({ workspace = ws, layout = layout })
        end
    end
end


-- ---------------------------------------------------------------------------
--  Spotify plays hidden (modules/spotify)
-- ---------------------------------------------------------------------------
-- Its window opens on a special workspace nobody sees. Started by hand it
-- comes to you at once; at login spotify-window keeps a flag file meanwhile.
hl.window_rule({
    name  = "spotify-hidden",
    match = { class = "^[Ss]potify$" },
    workspace = "special:spotify silent",
})
hl.on("window.open", function(w)
    if not w or not (w.class or ""):match("^[Ss]potify$") then return end
    local f = io.open((os.getenv("XDG_RUNTIME_DIR") or "") .. "/spotify-hidden")
    if f then f:close() return end
    hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/spotify-window open")
end)


-- ---------------------------------------------------------------------------
--  Drop-down terminal (SUPER+grave)
-- ---------------------------------------------------------------------------
-- A special workspace that slides down from the top (the scratchpad's
-- animation, looknfeel.lua). The first time it opens it starts a kitty with
-- the class "dropdown"; that kitty keeps running (same folder, same history)
-- until it's closed.
-- (Hyprland 0.56 deprecated the workspace rule `on_created_empty` for this:
-- an event handler does the same.)
hl.on("workspace.created", function(ws)
    if ws and ws.name == "special:dropdown" and ws.is_empty then
        hl.exec_cmd("uwsm app -- kitty --class dropdown")
    end
end)

hl.window_rule({
    name  = "dropdown-terminal",
    match = { class = "^dropdown$" },

    float = true,
    size  = "monitor_w monitor_h*0.45",
    move  = "0 30",                         -- just below the 30px bar
})
