-- input.lua: keyboard layouts, key repeat, mouse, touchpad, gestures.
-- Wiki: https://wiki.hypr.land/Configuring/Basics/Variables/ (section "input")
-- Module 3, decided 2026-10-27. The layout-switch keys are in bindings.lua.

hl.config({
    input = {
        -- Two layouts: US first (keybindings are matched against the FIRST
        -- layout, so SUPER + letter binds work in both), Polish second.
        -- Switch: SUPER+I (bindings.lua). Not the XKB option
        -- grp:alts_toggle (Left+Right Alt, Omarchy's old way): it turns
        -- Right Alt into a plain Alt, so AltGr letters (ą ę ł ...) break.
        kb_layout  = "us,pl",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        -- Hold a key 400 ms, then it repeats 35 times per second
        -- (Hyprland default: 600 ms, 25/s).
        repeat_delay = 400,
        repeat_rate  = 35,

        -- NumLock on when Hyprland starts.
        numlock_by_default = true,

        -- Keyboard focus moves only on click (decided 2026-11-09, was 1).
        -- The pointer still scrolls / hovers the window under it, but a
        -- stray touchpad touch while typing can't steal the keyboard.
        -- 1 = focus follows the pointer at once.
        follow_mouse = 2,

        -- Mouse: pointer speed = hand speed, no acceleration.
        accel_profile = "flat",
        sensitivity   = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll       = false, -- classic scroll direction
            tap_to_click         = true,  -- 1/2/3-finger tap = left/right/middle click
            disable_while_typing = true,  -- libinput pauses the touchpad briefly after a key press (more: modules/touchpad)
        },
    },
})

-- Status: Hyprland default, not reviewed yet.
-- 3-finger horizontal swipe on the touchpad switches workspace.
hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})
