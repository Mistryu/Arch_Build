-- autostart.lua: what starts with Hyprland and has no systemd user unit.
--
-- Status: Hyprland's auto-generated default, copied unchanged on 2026-10-27
-- (only split by topic). Not reviewed yet: module 5 replaces it with my own
-- choices, so `git diff` will show default -> mine.

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
-- hl.on("hyprland.start", function () 
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)
