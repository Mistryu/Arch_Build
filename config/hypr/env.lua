-- env.lua: environment variables (hl.env).
--
-- Started from Hyprland's default (2026-10-27); own choices since 2026-11-09.

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

-- Cursor (decided 2026-11-09): KDE's white Breeze cursor, size 25 (one
-- pixel above its native 24, so it's drawn slightly scaled; 32 is the next
-- sharp size). GTK / KDE / X11 apps get the same through modules/theme/setup.
hl.env("XCURSOR_THEME", "Breeze_Light")
hl.env("XCURSOR_SIZE", "25")
hl.env("HYPRCURSOR_SIZE", "25")

-- Qt apps (Dolphin, Okular, Gwenview, Ark, ...) take their style, colours
-- and icons from qt6ct; themectl (modules/theme) writes its settings.
-- KDE's own way (plasma-integration) would pull in most of Plasma (56 packages).
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
