-- hyprland.lua: Hyprland's main config file. It only loads the topic
-- files below, in this order; the settings live in those files.
-- require("x") loads x.lua from this folder (~/.config/hypr/).

require("env")
require("monitors")
require("input")
require("looknfeel")
require("windows")
require("bindings")
require("autostart")

-- Per-machine overrides (e.g. the VM's screen size). Loaded last so they
-- win. Not in git (see .gitignore); pcall = no error if the file is missing.
pcall(require, "local")
