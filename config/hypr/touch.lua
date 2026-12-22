-- touch.lua: touch mode, and the built-in keyboard while the laptop is folded.
-- Full description: modules/touch/README.md.
--
-- Touch mode = everything bigger, edge swipes, a dock (config/quickshell/apps/
-- Touch) and an on-screen keyboard. It starts when the screen is folded over
-- (the laptop's tablet switch) or by hand (SUPER+CTRL+T, `touchctl`).
--
-- The keyboard block and the way back live here, inside Hyprland, on purpose:
-- they must work even when Quickshell or a script does not.
--
-- State: a small file in $XDG_RUNTIME_DIR (gone after log out, so a new
-- session always starts as a laptop). Every change writes it and reloads the
-- config; this file, loaded last, then applies what it says.
local runtime = os.getenv("XDG_RUNTIME_DIR")
if not runtime then return end
local file = runtime .. "/hypr-touch"

-- The built-in keyboard (the name nearly every laptop has) and the switch.
local KEYBOARD = "at-translated-set-2-keyboard"
local SWITCH   = "HP WMI hotkeys"
local SUBMAP   = "tablet"

--   touch     on / off: touch mode
--   folded    on / off: the screen is folded over (from the switch)
--   keyboard  on / off: the built-in keyboard and touchpad
--   auto      on: folding started touch mode, so unfolding ends it
--   rotate    0-3: quarter turns of the picture
--   lock      on: the picture stays as it is when the laptop is turned
--   base      the screen's scale before touch mode
--   session   which Hyprland wrote it: a file left by an earlier one (log out
--             and in again quickly, a crash) is ignored
local session = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or ""
local state = { session = "", touch = "off", folded = "off", keyboard = "on", auto = "off", rotate = "0", lock = "off", base = "" }
local fresh = {}
for k, v in pairs(state) do fresh[k] = v end
local f = io.open(file, "r")
if f then
    for line in f:lines() do
        local k, v = line:match("^(%w+)=([%w._-]*)$")
        if k and state[k] then state[k] = v end
    end
    f:close()
    if state.session ~= session then state = fresh end
end

local function builtin_screen()
    for _, m in ipairs(hl.get_monitors()) do
        if m.name:match("^eDP") then return m end
    end
end

-- Written in place (not replaced), so Quickshell's file watch sees it.
local function write()
    state.session = session
    local out = io.open(file, "w")
    if not out then return end
    for _, k in ipairs({ "session", "touch", "folded", "keyboard", "auto", "rotate", "lock", "base" }) do
        out:write(k, "=", state[k], "\n")
    end
    out:close()
end

-- Keyboard and touchpad on again, at once and without the reload below: that
-- one does nothing when the config has an error at that moment.
local blocked = state.touch == "on" and state.keyboard == "off"
local function unblock()
    blocked = false      -- a failed reload still calls the handler below
    if hl.get_current_submap() == SUBMAP then hl.dispatch(hl.dsp.submap("reset")) end
    hl.device({ name = KEYBOARD, kb_file = "", resolve_binds_by_sym = false, repeat_delay = 400 })
    for _, d in ipairs(hl.get_devices()) do
        if d.name:match("%-touchpad$") then hl.device({ name = d.name, enabled = true }) end
    end
end

local function save()
    if state.touch == "on" and state.base == "" then
        local m = builtin_screen()
        state.base = m and tostring(m.scale) or ""
    elseif state.touch == "off" then
        state.base, state.rotate, state.lock, state.keyboard, state.auto = "", "0", "off", "on", "off"
    end
    write()
    if state.keyboard == "on" then unblock() end
    hl.exec_cmd("hyprctl reload")
    -- The rest (on-screen keyboard, a short notification) is not needed to
    -- get back to a working laptop.
    hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/touchctl sync")
end

-- Called by the switch, the keys below and `touchctl` (hyprctl eval).
touch = {}
function touch.on()     state.touch = "on"; state.auto = "off"; save() end
function touch.laptop() state.touch = "off"; save() end      -- the way back: everything normal
function touch.toggle() if state.touch == "on" then touch.laptop() else touch.on() end end
function touch.keyboard(v)
    if state.touch ~= "on" then return end
    state.keyboard = v or (state.keyboard == "on" and "off" or "on")
    save()
end
function touch.rotate(v)
    if state.touch ~= "on" then return end
    state.rotate = tostring((v or (tonumber(state.rotate) + 1)) % 4)
    state.lock = "on"                          -- turned by hand: leave it like that
    save()
end
function touch.autorotate()
    if state.touch ~= "on" then return end
    state.lock = state.lock == "on" and "off" or "on"
    save()
end
-- The laptop was turned (touch-sensors.service).
function touch.turned(v)
    if state.touch ~= "on" or state.lock == "on" or state.rotate == tostring(v) then return end
    state.rotate = tostring(v)
    save()
end
-- Both can come twice: from the switch and from touch-sensors.service.
function touch.fold()
    if state.folded == "on" then return end
    state.folded = "on"
    if state.touch ~= "on" then state.touch = "on"; state.auto = "on" end
    state.keyboard = "off"
    save()
end
function touch.unfold()
    if state.folded == "off" and state.keyboard == "on" then return end
    state.folded = "off"
    state.keyboard = "on"
    state.rotate = "0"
    if state.auto == "on" then state.touch = "off" end        -- started by hand: stays on
    save()
end

-- `locked`: also on the lock screen (unfold the laptop to type the password).
-- `dont_inhibit`: also while an app (a virtual machine, remote desktop) takes
-- all shortcuts for itself.
hl.bind("switch:on:" .. SWITCH,  touch.fold,   { locked = true, dont_inhibit = true, submap_universal = true, description = "Screen folded over: tablet" })
hl.bind("switch:off:" .. SWITCH, touch.unfold, { locked = true, dont_inhibit = true, submap_universal = true, description = "Screen folded back: laptop" })

local only_builtin = { inclusive = true, list = { KEYBOARD } }

-- While the keyboard is off, this "submap" is active. The normal shortcuts
-- keep working in it for other keyboards (bindings.lua: submap_universal).
hl.define_submap(SUBMAP, function()
    -- The way back: hold Esc + Backspace + Space together for 2 seconds (the
    -- time is repeat_delay below). Hyprland wants exactly these keys, in the
    -- order they went down, so every order is listed; any other key held
    -- down at the same time (a leg on the keyboard) makes it not count.
    for _, k in ipairs({
        "Escape + BackSpace + space", "Escape + space + BackSpace", "BackSpace + Escape + space",
        "BackSpace + space + Escape", "space + Escape + BackSpace", "space + BackSpace + Escape",
    }) do
        hl.bind(k, touch.laptop, { long_press = true, locked = true, dont_inhibit = true, ignore_mods = true, device = only_builtin,
                                   description = "Back to laptop mode (hold 2 s)" })
    end
    -- Everything else on the built-in keyboard ends here.
    hl.bind("catchall", function() end, { locked = true, dont_inhibit = true, ignore_mods = true, device = only_builtin,
                                          description = "Built-in keyboard is off" })
end)

hl.on("config.reloaded", function()
    local now = hl.get_current_submap()
    if blocked then hl.dispatch(hl.dsp.submap(SUBMAP))
    elseif now == SUBMAP then hl.dispatch(hl.dsp.submap("reset")) end
end)

-- Finger and pen belong to the laptop's own screen. Without this they act on
-- whichever screen has the focus. Also outside touch mode.
local own = builtin_screen()
local own_name = own and own.name or "eDP-1"
hl.config({ input = { touchdevice = { output = own_name }, tablet = { output = own_name } } })

if state.touch ~= "on" then return end

-- ---------------------------------------------------------------------------
--  Touch mode is on
-- ---------------------------------------------------------------------------
local turn = tonumber(state.rotate) or 0

hl.config({
    general = {
        -- A one-finger swipe from the left / right edge switches workspace.
        -- Hyprland only takes swipes that start in the outer gap, so there
        -- has to be one; being narrow, it is not touched by accident.
        gaps_out = { left = 12, right = 12, top = 0, bottom = 0 },
        border_size = 3,
    },
    gestures = {
        workspace_swipe_touch = true,
        workspace_swipe_cancel_ratio = 0.25,   -- let go before a quarter of the screen: nothing happens
    },
    input = {
        touchdevice = { transform = turn },    -- finger and pen turn with the picture
        tablet      = { transform = turn },
    },
})

-- Bigger: the next scale at least a fifth larger at which the screen still
-- divides into whole pixels (Hyprland refuses others). 1.6 becomes 2.
local m = own
if m and state.base == "" then state.base = tostring(m.scale); write() end   -- started before the screen was there
local base = tonumber(state.base)
if m and base then
    local scale = base
    for _, s in ipairs({ 1.25, 1.5, 1.6, 1.875, 2, 2.4, 2.5, 3 }) do
        if s >= base * 1.2 and m.width % s == 0 and m.height % s == 0 then scale = s; break end
    end
    hl.monitor({
        output = m.name, mode = string.format("%dx%d@%.2f", m.width, m.height, m.refresh_rate),
        position = string.format("%dx%d", m.x, m.y), scale = scale, transform = turn,
    })
end

if blocked then
    hl.device({
        name = KEYBOARD,
        kb_file = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr/keyboard-off.xkb",
        resolve_binds_by_sym = true,           -- shortcuts look at that layout, not at the normal one
        repeat_delay = 2000,                   -- how long the way back is held
    })
    for _, d in ipairs(hl.get_devices()) do
        if d.name:match("%-touchpad$") then hl.device({ name = d.name, enabled = false }) end
    end
end
