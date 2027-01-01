# Keeps you logged in to websites when you switch between Hyprland and Plasma.
#
# Brave's web apps (WhatsApp) are started past config/brave/brave-flags.conf, and
# the first Brave that starts decides for all of them where the key for cookies
# is. So their starters need the same option. Brave sometimes writes these files
# again, so Plasma runs this at every login, before it starts any app.
# Linked into ~/.config/plasma-workspace/env by install-config.sh. Plasma sources
# this file, so it must not call exit.
for _starter in "$HOME"/.local/share/applications/brave-*.desktop "$HOME"/.config/autostart/*.desktop; do
    if grep -qs '^Exec=/opt/brave-bin/brave ' "$_starter" && ! grep -q -e '--password-store=' "$_starter"; then
        sed -i 's|^Exec=/opt/brave-bin/brave |&--password-store=gnome-libsecret |' "$_starter"
    fi
done
unset _starter
