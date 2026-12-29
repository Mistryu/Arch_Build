-- 20-palm-guard.lua: no accidental touches while typing (part of modules/touchpad).
-- A libinput plugin: it runs below Hyprland and KDE Plasma alike.
--
-- libinput already pauses the touchpad for half a second after a key. On a very
-- large touchpad that is too short: the ball of the hand rests on the upper
-- corners in every pause for thought. So while somebody types,
--   1. a touch that begins anywhere within `everywhere` after a key, and
--   2. a touch that begins in the top corners or at the very top within `corners`
-- counts as a palm until it is lifted. Typing = `keys` letters in `span`: one
-- key now and then, or a shortcut, blocks nothing.
libinput:register({1})

local everywhere = 0.8        -- seconds after the last key: the whole touchpad
local corners    = 2.5        -- seconds after the last key: the top corners and the top edge
local side, high = 0.32, 0.45 -- a corner: this share of the width and of the height
local edge       = 0.10       -- the top edge: this share of the height
local keys, span = 3, 2.0     -- typing: so many keys in so many seconds

local FINGER, PALM = 0, 2     -- MT_TOOL_FINGER, MT_TOOL_PALM (linux/input.h)

local modifier = {}
for _, name in ipairs({ "KEY_LEFTCTRL", "KEY_RIGHTCTRL", "KEY_LEFTALT", "KEY_RIGHTALT", "KEY_LEFTMETA", "KEY_RIGHTMETA" }) do
    modifier[evdev[name]] = true
end
local harmless = { [evdev.KEY_LEFTSHIFT] = true, [evdev.KEY_RIGHTSHIFT] = true, [evdev.KEY_CAPSLOCK] = true, [evdev.KEY_FN or -1] = true }

local pressed = {}            -- the times of the last keys, newest first (microseconds)
local typed_at = nil          -- the last key of real typing
local held = {}               -- modifiers held down now

local function on_key(_, frame, time)
    for _, e in ipairs(frame) do
        if modifier[e.usage] then
            held[e.usage] = e.value ~= 0 or nil
        -- Key codes below 0x100 are keys, above are buttons; value 1 = pressed (2 = repeats).
        elseif e.value == 1 and e.usage >= 0x10000 and e.usage < 0x10100 and not harmless[e.usage] and next(held) == nil then
            table.insert(pressed, 1, time)
            pressed[keys + 1] = nil
            if pressed[keys] and time - pressed[keys] <= span * 1e6 then typed_at = time end
        end
    end
end

local function guard(device)
    local abs = device:absinfos()
    local ax, ay, tool = abs[evdev.ABS_MT_POSITION_X], abs[evdev.ABS_MT_POSITION_Y], abs[evdev.ABS_MT_TOOL_TYPE]
    if not (ax and ay) then return end
    if not tool or tool.maximum < PALM then device:set_absinfo(evdev.ABS_MT_TOOL_TYPE, { minimum = 0, maximum = PALM }) end

    local slot, touches = 0, {}         -- touches: slot -> { x, y, fresh, palm, down }
    local function in_corner(t)
        if not (t.x and t.y) then return false end
        local x = (t.x - ax.minimum) / (ax.maximum - ax.minimum)
        local y = (t.y - ay.minimum) / (ay.maximum - ay.minimum)
        return y < edge or (y < high and (x < side or x > 1 - side))
    end

    device:connect("evdev-frame", function(_, frame, time)
        for _, e in ipairs(frame) do
            if e.usage == evdev.ABS_MT_SLOT then
                slot = e.value
            else
                -- The position stays known between touches: the kernel only tells changes.
                local t = touches[slot] or {}
                touches[slot] = t
                if e.usage == evdev.ABS_MT_TRACKING_ID then
                    t.down = e.value >= 0
                    t.fresh = t.down
                elseif e.usage == evdev.ABS_MT_POSITION_X then t.x = e.value
                elseif e.usage == evdev.ABS_MT_POSITION_Y then t.y = e.value
                elseif e.usage == evdev.ABS_MT_TOOL_TYPE then t.tool = e.value      -- the touchpad's own opinion
                end
            end
        end

        local since = typed_at and (time - typed_at) / 1e6 or math.huge
        local more = {}
        local function mark(s, value)
            more[#more + 1] = { usage = evdev.ABS_MT_SLOT, value = s }
            more[#more + 1] = { usage = evdev.ABS_MT_TOOL_TYPE, value = value }
        end
        for s, t in pairs(touches) do
            if t.down then
                local palm
                if t.fresh then palm = since < everywhere or (since < corners and in_corner(t))
                else palm = t.palm or (since < 0.3 and in_corner(t)) end    -- rested there before the typing began
                if palm then
                    -- Said again when the touchpad itself has just called it a finger.
                    if not t.palm or t.tool == FINGER then mark(s, PALM) end
                elseif t.palm then
                    mark(s, t.tool or FINGER)            -- a new touch in the place of an old palm
                end
                t.palm, t.fresh, t.tool = palm, false, t.tool ~= FINGER and t.tool or nil
            end
        end
        if #more == 0 then return nil end
        for _, e in ipairs(more) do frame[#frame + 1] = e end
        frame[#frame + 1] = { usage = evdev.ABS_MT_SLOT, value = slot }
        return frame
    end)
end

libinput:connect("new-evdev-device", function(device)
    local is, info = device:udev_properties(), device:info()
    if is.ID_INPUT_TOUCHPAD then
        guard(device)
        libinput:log_info("palm-guard: watches " .. device:name())
    elseif is.ID_INPUT_KEYBOARD and info.bustype == evdev.BUS_I8042 then   -- the built-in one: no palms with another
        device:connect("evdev-frame", on_key)
    end
end)
