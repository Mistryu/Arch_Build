"""The parts of settingsctl (modules/settings). One small file per job:
store.py     the saved choices (settings.json) and every allowed key
generate.py  writes the override files the apps load last
live.py      makes a change show right now (hyprctl eval, reloads...)
trial.py     changes that can lock you out: try, keep, revert
monitors.py  screen settings: checks, Hyprland rules
projector.py whole layouts (laptop only, extend, mirror, external only), hotplug
system.py    root-only settings, through polkit
defapps.py   default applications (xdg-mime)
autostart.py autostart entries on / off
pages.py     JSON for the app's pages (current values, lists to choose from)
cli.py       the command line
"""
