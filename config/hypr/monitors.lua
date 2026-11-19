-- monitors.lua: monitor rules for every machine (hl.monitor).
-- Wiki: https://wiki.hypr.land/Configuring/Basics/Monitors/
-- Per-machine rules (a VM's resolution, a laptop panel's scale) go in
-- local.lua, not here.

-- Catch-all: any monitor without its own rule gets its preferred
-- (native) mode, is placed to the right of the others, at scale 1.
-- output = "" means "every monitor". A rule naming a monitor wins over
-- this one, wherever it is in the config.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })


-- ---------------------------------------------------------------------------
--  Hotplug: a screen is plugged in or unplugged
-- ---------------------------------------------------------------------------
-- Saved per-screen settings (settings app, projector menu SUPER+SHIFT+P) are
-- hl.monitor rules too, so a screen that was set up once comes back as it
-- was kept. Two things rules can't do are done here:
--   1. Workspaces. Hyprland moves a removed screen's workspaces to another
--      screen and leaves them there. We note which ones they were (only
--      Hyprland knows, and only at that moment).
--   2. Tell `settingsctl hotplug` (modules/settings/sctl/projector.py): it
--      moves the noted workspaces back when their screen returns, shows a
--      notification, and switches a screen back on when the only one in use
--      was unplugged.
-- A screen switched off / on in the settings counts as removed / added too.
-- Notes are kept in $XDG_RUNTIME_DIR (private, gone at log out), one small
-- file per screen: this Lua state starts fresh on every config reload.
local runtime = os.getenv("XDG_RUNTIME_DIR")

-- A screen's name as a safe word (it becomes part of a file name and of a
-- command line): connector names are like "HDMI-A-1"; anything else is refused.
local function safe_name(monitor)
    local name = monitor and monitor.name or ""
    -- FALLBACK: Hyprland's stand-in while no real screen is in use.
    if name == "FALLBACK" then return nil end
    return name:match("^[%w_-]+$")
end

local function notes_file(name)
    return runtime .. "/hypr-workspaces-" .. name
end

-- Where each workspace was when it last moved: id -> { from = "DP-1", at = time }.
local seen, moved = {}, {}
for _, ws in ipairs(hl.get_workspaces()) do
    if ws.id and ws.monitor then seen[ws.id] = ws.monitor.name end
end

if runtime then
    hl.on("workspace.created", function(ws)
        if ws and ws.id and ws.monitor then seen[ws.id] = ws.monitor.name end
    end)

    -- Fires for a move by hand and, just before "monitor.removed", for every
    -- workspace Hyprland takes off the screen that is going away.
    hl.on("workspace.move_to_monitor", function(ws, monitor)
        if not (ws and ws.id and monitor) then return end
        moved[ws.id] = { from = seen[ws.id], at = os.time() }
        seen[ws.id] = monitor.name
    end)

    hl.on("monitor.removed", function(monitor)
        local name = safe_name(monitor)
        if not name then return end
        -- The workspaces that left this screen in the last moments.
        local ids = {}
        for id, m in pairs(moved) do
            if m.from == name and os.time() - m.at <= 2 and id > 0 then ids[#ids + 1] = id end
        end
        if #ids > 0 then
            local f = io.open(notes_file(name), "w")
            if f then f:write(table.concat(ids, " ")); f:close() end
        end
        hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/settingsctl hotplug removed " .. name)
    end)

    hl.on("monitor.added", function(monitor)
        local name = safe_name(monitor)
        if not name then return end
        hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/settingsctl hotplug added " .. name)
    end)
end
