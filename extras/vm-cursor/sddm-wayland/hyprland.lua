-- /etc/sddm/hyprland.lua  -  VM ONLY, EXPERIMENTAL
-- Hyprland config for the SDDM login screen only, not for your session.
-- It runs as the `sddm` user, so it can't read anything in your home.
hl.config({
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
        background_color         = "rgb(000000)",
    },
    animations = { enabled = false },
})
