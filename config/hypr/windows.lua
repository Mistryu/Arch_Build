-- windows.lua: window rules and workspace rules.
--
-- Status: Hyprland's auto-generated default, copied unchanged on 2026-10-27
-- (only split by topic). Not reviewed yet: module 4/6 replaces it with my own
-- choices, so `git diff` will show default -> mine.

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example window rules that are useful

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

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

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

-- ---------------------------------------------------------------------------
--  Notifications under fullscreen (part of modules/notifications)
-- ---------------------------------------------------------------------------
-- Hyprland shows a "top" layer surface that appears WHILE a window is
-- fullscreen above that window, so swaync's layer setting alone can't keep
-- new popups hidden. Instead: while the focused window is fullscreen, add a
-- swaync inhibitor named "fullscreen" (popups skip the screen and go straight
-- to the notification centre, like DND); remove it otherwise.
-- Checked on every fullscreen change and every focus change (also covers
-- switching workspaces). Runs as an external command: never blocks Hyprland.
local fullscreen_notifications = [[
    if hyprctl -j activewindow | jq -e '.fullscreen > 0' >/dev/null 2>&1; then
        swaync-client -sw --inhibitor-add fullscreen >/dev/null
    else
        swaync-client -sw --inhibitor-remove fullscreen >/dev/null
    fi
]]
hl.on("window.fullscreen", function() hl.exec_cmd(fullscreen_notifications) end)
hl.on("window.active",     function() hl.exec_cmd(fullscreen_notifications) end)


-- ---------------------------------------------------------------------------
--  Tiling layout per workspace (modules/layouts, SUPER+Y)
-- ---------------------------------------------------------------------------
-- layoutctl keeps the chosen layouts in a file (runtime rules are lost on
-- every reload, e.g. a theme switch); apply them again here.
do
    local ok, saved = pcall(dofile, (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hypr-layouts.lua")
    if ok and type(saved) == "table" then
        for ws, layout in pairs(saved) do
            hl.workspace_rule({ workspace = ws, layout = layout })
        end
    end
end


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
