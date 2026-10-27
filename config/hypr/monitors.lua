-- monitors.lua: monitor rules for every machine (hl.monitor).
-- Wiki: https://wiki.hypr.land/Configuring/Basics/Monitors/
-- Per-machine rules (a VM's resolution, a laptop panel's scale) go in
-- local.lua, not here.

-- Catch-all: any monitor without its own rule gets its preferred
-- (native) mode, is placed to the right of the others, at scale 1.
-- output = "" means "every monitor". A rule naming a monitor wins over
-- this one, wherever it is in the config.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
