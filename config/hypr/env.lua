-- env.lua: environment variables (hl.env).
--
-- Status: Hyprland's auto-generated default, copied unchanged on 2026-10-27
-- (only split by topic). Not reviewed yet: module 6/9 (cursor theme) replaces it with my own
-- choices, so `git diff` will show default -> mine.

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Qt apps (Dolphin, Okular, Gwenview, Ark, ...) take their style, colours
-- and icons from qt6ct; themectl (modules/theme) writes its settings.
-- KDE's own way (plasma-integration) would pull in most of Plasma (56 packages).
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
