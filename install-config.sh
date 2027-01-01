#!/usr/bin/env bash
# =============================================================================
#  install-config.sh  -  Stage 2: config files (dotfiles) + their packages
# =============================================================================
#
#  Run as your normal user, after install-base.sh, inside or outside Hyprland:
#
#      ./install-config.sh --dry-run        # print every change, change nothing
#      ./install-config.sh                  # packages + links + user services
#      ./install-config.sh uninstall        # remove the links, disable the services (backups stay)
#      ./install-config.sh restore <time>   # undo that run: links, services, backups back
#
#  How it works
#    Config lives in this repo under config/. Each entry of LINKS below makes
#    a symlink in ~/.config pointing into the repo, so editing the file in
#    ~/.config edits the repo file and `git diff` shows the change.
#    Anything already at a target is MOVED (never deleted) to
#      ~/.local/state/arch-build/backups/<time>/<same path under ~>
#    and listed in that folder's "manifest", which restore reads.
#    Each entry of USER_UNITS is a systemd user unit the packages ship; it is
#    enabled (starts with every graphical session) and started now.
#
#  Safe to re-run: links that are already right are skipped.
#  A log of each run is written to ~/.local/state/arch-build/. --dry-run
#  changes no config or system file, but it still creates that folder and a
#  log file (the log is how you read back what it printed).
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_FILE="$SCRIPT_DIR/packages.txt"

# =============================================================================
#  The link list: one line per config, "repo path|target".
#  Folder link when everything in the folder is config; file links when the
#  app also writes state or temp files next to its config. Exception: the
#  module folders weather, wallpaper and lock are linked whole, because their
#  scripts read config files that sit next to them; their README and scripts
#  then show up in ~/.config too (harmless).
#  Each module of docs/config-roadmap.md adds its line here.
# =============================================================================
LINKS=(
    # folder: only config; local.lua (per machine) is in .gitignore
    "config/hypr|$HOME/.config/hypr"
    # uwsm: session environment (cursor, Qt theme). File link: ~/.config/uwsm
    # may also hold the machine-local env-hyprland (extras/vm-cursor).
    "config/uwsm/env|$HOME/.config/uwsm/env"
    # folder: only config
    "config/waybar|$HOME/.config/waybar"
    # folder: only config.rasi (rofi keeps its history in ~/.cache)
    "config/rofi|$HOME/.config/rofi"
    # folder: LazyVim config + lazy-lock.json (plugins live in ~/.local/share/nvim)
    "config/nvim|$HOME/.config/nvim"
    # folder: only config (colours are included from ~/.local/state/theme)
    "config/kitty|$HOME/.config/kitty"
    # Brave: start options (its profile is not in the repo)
    "config/brave/brave-flags.conf|$HOME/.config/brave-flags.conf"
    "modules/plasma/onscreen-keyboard.desktop|$HOME/.local/share/applications/onscreen-keyboard.desktop"
    "modules/plasma/brave-web-apps.sh|$HOME/.config/plasma-workspace/env/brave-web-apps.sh"
    # Spotify: start options (sharp text, the native Wayland mode)
    "config/spotify/spotify-launcher.conf|$HOME/.config/spotify-launcher.conf"
    # folder: the Quickshell apps (QML, plus small helper scripts some apps ship);
    # its service file is linked separately
    "config/quickshell|$HOME/.config/quickshell"
    "config/quickshell/systemd/quickshell.service|$HOME/.config/systemd/user/quickshell.service"

    # --- Modules (modules/<name>/: everything for one feature in one folder).
    # Scripts are FILE links: ~/.local/bin also holds other programs.
    # Drop-ins are folder links: ~/.config/systemd/user also holds systemd's
    # own enable links.
    # clipboard: cliphist config (history itself in ~/.cache), wipe-at-login
    # drop-in, the picker
    "modules/clipboard/cliphist|$HOME/.config/cliphist"
    "modules/clipboard/cliphist.service.d|$HOME/.config/systemd/user/cliphist.service.d"
    "modules/clipboard/clipboard-menu|$HOME/.local/bin/clipboard-menu"
    # notifications: swaync config (history lives in memory); drop-in: start
    # with the settings app's merged config when there is one
    "modules/notifications/swaync|$HOME/.config/swaync"
    "modules/notifications/swaync.service.d|$HOME/.config/systemd/user/swaync.service.d"
    # power-menu: the script
    "modules/power-menu/power-menu|$HOME/.local/bin/power-menu"
    # weather: the script (Waybar runs it); location file in the folder
    "modules/weather/weather|$HOME/.local/bin/weather"
    "modules/weather|$HOME/.config/weather"
    # wallpaper: hyprpaper config (folder; `wallpaper` finds pick-file there too),
    # its drop-in (start with -c), the script
    "modules/wallpaper|$HOME/.config/wallpaper"
    "modules/wallpaper/hyprpaper.service.d|$HOME/.config/systemd/user/hyprpaper.service.d"
    "modules/wallpaper/wallpaper|$HOME/.local/bin/wallpaper"
    # night-light: the script (its config is reached through config/hypr/,
    # see modules/night-light/README.md)
    "modules/night-light/night-light|$HOME/.local/bin/night-light"
    # media-keys: the script behind the laptop's special keys
    "modules/media-keys/media|$HOME/.local/bin/media"
    # screenshot: the script (file link) and satty's config (folder link)
    "modules/screenshot/screenshot|$HOME/.local/bin/screenshot"
    "modules/screenshot/satty|$HOME/.config/satty"
    # launcher: app launcher + calculator / windows / actions menus
    "modules/launcher/launcher|$HOME/.local/bin/launcher"
    # lock: configs (folder) and the hypridle drop-in (start with -c)
    "modules/lock|$HOME/.config/lock"
    "modules/lock/hypridle.service.d|$HOME/.config/systemd/user/hypridle.service.d"
    "modules/lock/stay-awake|$HOME/.local/bin/stay-awake"
    "modules/lock/lock-screen|$HOME/.local/bin/lock-screen"
    "modules/privacy/privacy|$HOME/.local/bin/privacy"
    # default-apps: which terminal runs terminal apps (xdg-terminal-exec)
    "modules/default-apps/xdg-terminals.list|$HOME/.config/xdg-terminals.list"
    # shell: zsh env (file: ~ holds much else), zsh config (folder: only
    # config; history in ~/.local/state, cache in ~/.cache), tldr settings,
    # git's delta settings (name / email stay in ~/.gitconfig)
    "modules/shell/zshenv|$HOME/.zshenv"
    "modules/shell/zsh|$HOME/.config/zsh"
    "modules/shell/tealdeer|$HOME/.config/tealdeer"
    "modules/shell/git/config|$HOME/.config/git/config"
    # yazi: keys matching LazyVim (folder: only config)
    "modules/shell/yazi|$HOME/.config/yazi"
    # theme: the script (palettes and templates are read from the repo;
    # generated colour files go to ~/.local/state/theme/current)
    "modules/theme/themectl|$HOME/.local/bin/themectl"
    # login: the login-screen tool (the theme itself is installed by `login-theme set`)
    "modules/login/login-theme|$HOME/.local/bin/login-theme"
    # layouts: tiling layout per workspace (SUPER+Y)
    "modules/layouts/layoutctl|$HOME/.local/bin/layoutctl"
    # mode: Normal / Performance (SUPER+CTRL+P, bar)
    "modules/mode/modectl|$HOME/.local/bin/modectl"
    # power: battery warnings, critical action, profile on plug / unplug,
    # idle steps by power source; its service (enabled below)
    "modules/power/powerctl|$HOME/.local/bin/powerctl"
    "modules/power/power-watch.service|$HOME/.config/systemd/user/power-watch.service"
    # touch: touch mode; its service runs only while the mode is on (touchctl)
    "modules/touch/touchctl|$HOME/.local/bin/touchctl"
    "modules/touch/touch-sensors|$HOME/.local/bin/touch-sensors"
    "modules/touch/touch-sensors.service|$HOME/.config/systemd/user/touch-sensors.service"
    "modules/touch/touch-keyboard.service|$HOME/.config/systemd/user/touch-keyboard.service"
    # devices: notice USB sticks, disks, phones and offer what to do; its service
    "modules/devices/devicectl|$HOME/.local/bin/devicectl"
    "modules/devices/device-watch.service|$HOME/.config/systemd/user/device-watch.service"
    # vpn: the bar's shield, and Windscribe at login (does nothing without it)
    "modules/vpn/vpnctl|$HOME/.local/bin/vpnctl"
    # off until "Connect when I log in" in the VPN panel. In .local/share: systemctl
    # disable deletes a unit linked in .config/systemd/user
    "modules/vpn/vpn-connect.service|$HOME/.local/share/systemd/user/vpn-connect.service"
    # Windscribe's autostart waits for the bar's tray (its window stays hidden)
    "modules/vpn/windscribe-wait-for-tray.conf|$HOME/.local/share/systemd/user/app-windscribe@autostart.service.d/wait-for-tray.conf"
    # updates: the update script and its timer (counts updates for the bar)
    "modules/updates/sysup|$HOME/.local/bin/sysup"
    # looks at every AUR package before paru builds it (called by paru.conf)
    "modules/updates/aur-check|$HOME/.local/bin/aur-check"
    # paru settings (folder: only paru.conf; its build cache is in ~/.cache)
    "modules/updates/paru|$HOME/.config/paru"
    "modules/updates/sysup-check.service|$HOME/.config/systemd/user/sysup-check.service"
    "modules/updates/sysup-check.timer|$HOME/.config/systemd/user/sysup-check.timer"
    # spotify: plays hidden, its window comes when asked for
    "modules/spotify/spotify-window|$HOME/.local/bin/spotify-window"
    "modules/spotify/spotify-launcher.desktop|$HOME/.local/share/applications/spotify-launcher.desktop"
    # diagnose: read-only "what is missing / won't start" report
    "modules/diagnose/diagnose|$HOME/.local/bin/diagnose"
    # settings: the owner script of the settings app (choices are kept outside
    # the repo, in ~/.config/arch-build) and its launcher entry
    "modules/settings/settingsctl|$HOME/.local/bin/settingsctl"
    "modules/settings/arch-build-settings.desktop|$HOME/.local/share/applications/arch-build-settings.desktop"
    # Waybar's start condition: it stays away only while the Quickshell bar is
    # chosen and answers (`settingsctl bar quickshell | waybar`)
    "modules/settings/waybar.service.d|$HOME/.config/systemd/user/waybar.service.d"
)
# plasma: the services that belong to Hyprland start only in the Hyprland
# session, never inside KDE Plasma (one drop-in, linked once per unit; in
# ~/.local/share/systemd/user so it can't clash with the modules' own drop-in
# folders in ~/.config). Harmless without Plasma.
for unit in hyprpolkitagent swaync cliphist waybar hypridle hyprpaper hyprsunset quickshell power-watch device-watch touch-sensors; do
    LINKS+=("modules/plasma/hyprland-only.conf|$HOME/.local/share/systemd/user/$unit.service.d/hyprland-only.conf")
done

# =============================================================================
#  Module setup scripts: run after linking, for settings that can't be a link
#  (e.g. default apps, written into ~/.config/mimeapps.list by xdg-mime).
#  Each must be safe to run again. Skipped in --dry-run (it only lists them).
# =============================================================================
MODULE_SETUP=(
    modules/default-apps/setup      # which app opens which file type
    modules/shell/setup             # login shell -> zsh, plocate index timer
    modules/theme/setup             # render the colour files (default: Tokyo Night)
    modules/wallpaper/setup         # the default wallpaper, when none is set
    modules/dolphin/setup           # Dolphin settings (views, previews, right-click menu)
    modules/updates/setup           # snapper: snapshots of / (sudo), what to keep
    modules/settings/setup          # settings app: (re)build its override files
    modules/plasma/setup            # Hyprland and KDE Plasma side by side (works without Plasma too)
)

# The "@stage" blocks of packages.txt this installer installs.
STAGES=( config shell lazyvim )

# =============================================================================
#  User services: systemd user units shipped by the packages, started with
#  the graphical session (uwsm). Each module adds its line here.
# =============================================================================
USER_UNITS=(
    hyprpolkitagent.service      # asks for your password when an app needs root (polkit)
    swaync.service               # notifications (modules/notifications)
    gnome-keyring-daemon.socket  # saved passwords for apps (unlocked at login via PAM)
    cliphist.service      # clipboard history (modules/clipboard)
    waybar.service        # the bar (module 7); config: config/waybar/
    hypridle.service      # idle: dim, lock, screen off, sleep (modules/lock)
    hyprpaper.service     # desktop wallpaper (modules/wallpaper)
    hyprsunset.service    # night light schedule (modules/night-light)
    quickshell.service    # own panels / apps (config/quickshell)
    power-watch.service   # battery warnings + power profile by charger (modules/power); ends at once without a battery
    touch-sensors.service # notices folding and turning the laptop, for touch mode (modules/touch)
    device-watch.service  # new USB sticks, disks, phones: what to do with them (modules/devices)
    sysup-check.timer # counts waiting updates for the bar (modules/updates)
)

STATE_DIR="$HOME/.local/state/arch-build"
BACKUP_ROOT="$STATE_DIR/backups"
STAMP="$(date +%Y%m%d-%H%M%S)"

DRY_RUN=false
COMMAND=install
case "${1:-}" in
    --dry-run) DRY_RUN=true ;;
    "")        ;;
    uninstall) COMMAND=uninstall ;;
    restore)   COMMAND=restore; RESTORE_STAMP="${2:-}" ;;
    *)         echo "Usage: $0 [--dry-run | uninstall | restore <time>]"; exit 1 ;;
esac

# KDE Plasma (modules/plasma): an optional second desktop, a fallback when
# Hyprland breaks. Asked once; when it is installed already its stage stays
# in, so a re-run keeps it up to date and never asks again.
if [[ $COMMAND == install ]]; then
    if pacman -Q plasma-desktop >/dev/null 2>&1; then
        STAGES+=( plasma )
    elif [[ -t 0 ]]; then
        read -rp "Also install KDE Plasma as a fallback desktop (several hundred MB)? [y/N] " answer
        [[ $answer == [yY] ]] && STAGES+=( plasma )
    fi
fi

# A really new installation: nothing of ours configured before. Only then may a
# setup script pick a new default (modules/settings/setup: notifications by
# Quickshell); an existing desktop keeps what it runs.
if [[ ! -e $HOME/.config/arch-build && ! -L $HOME/.config/quickshell && ! -L $HOME/.config/swaync ]]; then
    export ARCH_BUILD_FRESH=yes
else
    unset ARCH_BUILD_FRESH
fi

# Everything printed from here on also goes to a log file.
mkdir -p "$STATE_DIR"
LOG_FILE="$STATE_DIR/install-config-$STAMP.log"
exec > >(tee -a "$LOG_FILE") 2>&1


# =============================================================================
#  Helpers (same as install-base.sh)
# =============================================================================

info() { printf '\e[1;34m::\e[0m %s\n' "$*"; }
ok()   { printf '\e[1;32m ✓\e[0m %s\n' "$*"; }
warn() { printf '\e[1;33m !\e[0m %s\n' "$*"; }
die()  { printf '\e[1;31m ✗\e[0m %s\n' "$*"; exit 1; }
step() { printf '\n\e[1;35m==> %s\e[0m\n' "$*"; }

# Run a command that changes the system, or only print it in --dry-run.
run() {
    if $DRY_RUN; then
        # stderr, so a caller's `>/dev/null` does not hide this line
        printf '   [dry-run] %s\n' "$*" >&2
    else
        "$@"
    fi
}

# Print the entries of one stage of packages.txt (see install-base.sh).
list_entries() {
    awk -v want="$1" '
        { sub(/#.*/, "") }
        $1 == "@stage" { stage = $2; next }
        stage == want { for (i = 1; i <= NF; i++) print $i }
    ' "$PKG_FILE"
}

# Is $1 a symlink pointing exactly at $2?
links_to() { [[ -L "$1" && "$(readlink "$1")" == "$2" ]]; }


# =============================================================================
#  uninstall: remove the links that point into this repo
# =============================================================================
if [[ $COMMAND == uninstall ]]; then
    step "Disabling the user services"
    for unit in "${USER_UNITS[@]}"; do
        systemctl --user disable --now "$unit" 2>/dev/null || true
        ok "disabled $unit"
    done
    step "Removing the config links"
    for entry in "${LINKS[@]}"; do
        src="$SCRIPT_DIR/${entry%%|*}" dest="${entry#*|}"
        if links_to "$dest" "$src"; then
            rm "$dest"
            ok "removed $dest"
        else
            ok "$dest is not linked to the repo, left alone"
        fi
    done
    info "Backups are still in $BACKUP_ROOT (put one back with: $0 restore <time>)"
    exit 0
fi


# =============================================================================
#  restore <time>: remove that run's links, move its backups back
# =============================================================================
if [[ $COMMAND == restore ]]; then
    MANIFEST="$BACKUP_ROOT/${RESTORE_STAMP}/manifest"
    if [[ -z "$RESTORE_STAMP" || ! -f "$MANIFEST" ]]; then
        echo "Backups you can restore:"
        ls -1 "$BACKUP_ROOT" 2>/dev/null || echo "  (none)"
        die "Usage: $0 restore <time>"
    fi
    step "Restoring backup $RESTORE_STAMP"
    #  manifest lines: "link <target> <source>", "backup <target> <saved copy>",
    #  "unit <name>" (enabled by that run)
    while read -r kind dest other; do
        if [[ $kind == unit ]]; then
            systemctl --user disable --now "$dest" 2>/dev/null || true
            ok "disabled $dest"
        fi
    done < "$MANIFEST"
    while read -r kind dest other; do
        if [[ $kind == link ]] && links_to "$dest" "$other"; then
            rm "$dest"
            ok "removed link $dest"
        fi
    done < "$MANIFEST"
    while read -r kind dest other; do
        if [[ $kind == backup ]]; then
            [[ -e "$dest" || -L "$dest" ]] && die "$dest exists, not overwriting it"
            mv "$other" "$dest"
            ok "restored $dest"
        fi
    done < "$MANIFEST"
    info "Reload what uses these files (Hyprland: hyprctl reload)"
    exit 0
fi


# =============================================================================
#  1. Packages of the stages in STAGES (packages.txt)
# =============================================================================
step "1/4  Packages"
$DRY_RUN && warn "DRY RUN: nothing will be changed"
info "Log: $LOG_FILE"

mapfile -t PACKAGES < <(for st in "${STAGES[@]}"; do list_entries "$st"; done)
for pkg in "${PACKAGES[@]}"; do
    pacman -Si "$pkg" >/dev/null 2>&1 || die "Not in the repos: $pkg (fix packages.txt)"
done
#  pacman -T prints the ones that are not installed (sudo only if needed).
mapfile -t MISSING < <(pacman -T "${PACKAGES[@]}" || true)
if (( ${#MISSING[@]} > 0 )); then
    #  -Syu, not -S: refresh the package lists and upgrade the system in the
    #  same step. A plain -S against old lists fails with 404s (mirrors only
    #  keep current versions), and -Sy without -u is a partial upgrade, which
    #  Arch doesn't support. No --noconfirm: you see the upgrade before it runs.
    run sudo pacman -Syu --needed "${MISSING[@]}"
    if $DRY_RUN; then ok "would install: ${MISSING[*]}"; else ok "installed: ${MISSING[*]}"; fi
else
    ok "all ${#PACKAGES[@]} packages already installed"
fi

# Every package of packages.txt counts as "installed on purpose" (explicit),
# also when it was already on the system as another package's dependency:
# otherwise pacman would call it an orphan once that package goes.
mapfile -t NOT_EXPLICIT < <(comm -23 <(printf '%s\n' "${PACKAGES[@]}" | sort -u) <(pacman -Qeq | sort) \
                             | while read -r p; do pacman -Q "$p" >/dev/null 2>&1 && echo "$p"; done)
if (( ${#NOT_EXPLICIT[@]} > 0 )); then
    run sudo pacman -D --asexplicit "${NOT_EXPLICIT[@]}" >/dev/null
    if $DRY_RUN; then ok "would mark as installed on purpose: ${NOT_EXPLICIT[*]}"
    else ok "marked as installed on purpose: ${NOT_EXPLICIT[*]}"; fi
fi


# =============================================================================
#  2. Links
# =============================================================================
BACKUP_DIR="$BACKUP_ROOT/$STAMP"
MANIFEST="$BACKUP_DIR/manifest"

# Add a line to this run's manifest (the backup folder is made on first use).
record() {
    $DRY_RUN && return
    mkdir -p "$BACKUP_DIR"
    echo "$*" >> "$MANIFEST"
}

step "2/4  Linking config into ~/.config"

for entry in "${LINKS[@]}"; do
    src="$SCRIPT_DIR/${entry%%|*}" dest="${entry#*|}"
    [[ -e "$src" ]] || die "Missing in the repo: $src"
    [[ "$dest" == "$HOME"/* ]] || die "Target outside your home: $dest"

    if links_to "$dest" "$src"; then
        ok "$dest already linked"
        continue
    fi

    #  Something else is there: move it to the backup folder first.
    if [[ -e "$dest" || -L "$dest" ]]; then
        saved="$BACKUP_DIR/${dest#"$HOME"/}"
        run mkdir -p "$(dirname "$saved")"
        run mv "$dest" "$saved"
        record backup "$dest" "$saved"
        info "old $dest moved to $saved"
    fi

    run mkdir -p "$(dirname "$dest")"
    run ln -s "$src" "$dest"
    record link "$dest" "$src"
    ok "$dest -> $src"
done


# =============================================================================
#  3. Module setup scripts
# =============================================================================
step "3/4  Module setup"
#  Before the services: theme/setup renders the colour files that Waybar,
#  swaync and Quickshell read when they start (on a fresh machine they don't
#  exist yet). Its app reloads simply skip what is not running.
# One failing setup (e.g. snapper on an unusual disk layout) must not stop
# the rest: the user services below (bar, notifications, idle lock, polkit
# agent) matter more. Failures are listed at the end; re-run to retry.
FAILED_SETUP=()
for script in "${MODULE_SETUP[@]}"; do
    [[ -x "$SCRIPT_DIR/$script" ]] || die "Not executable: $script"
    if $DRY_RUN; then
        printf '   [dry-run] would run %s\n' "$script"
    else
        info "$script"
        "$SCRIPT_DIR/$script" || { warn "$script failed (see above); continuing"; FAILED_SETUP+=("$script"); }
    fi
done


# =============================================================================
#  4. User services
# =============================================================================
step "4/4  User services"
#  Started now only inside a graphical session: these units need it.
in_session=false
systemctl --user is-active --quiet graphical-session.target && in_session=true

#  Re-read unit files, so new or changed drop-ins (linked above) take effect.
run systemctl --user daemon-reload

for unit in "${USER_UNITS[@]}"; do
    if ! systemctl --user cat "$unit" >/dev/null 2>&1; then
        #  In a dry run, units this repo links (step 2) don't exist yet.
        $DRY_RUN && { warn "$unit: not there yet (linked in a real run)"; continue; }
        die "No such user unit: $unit (package missing?)"
    fi
    if systemctl --user is-enabled --quiet "$unit" 2>/dev/null; then
        ok "$unit already enabled"
    else
        run systemctl --user enable "$unit"
        record unit "$unit"
        ok "$unit enabled"
    fi
    #  A running Quickshell keeps its old pages after an update: load the new ones.
    if $in_session && [[ $unit == quickshell.service ]] && systemctl --user is-active --quiet "$unit"; then
        run systemctl --user restart "$unit"
        ok "$unit restarted (loads the updated bar and apps)"
    elif $in_session && ! systemctl --user is-active --quiet "$unit"; then
        run systemctl --user start "$unit"
        #  A unit with a start condition may decide to stay away (waybar.service
        #  does while the Quickshell bar is chosen: modules/settings).
        if $DRY_RUN || systemctl --user is-active --quiet "$unit"; then
            ok "$unit started"
        else
            info "$unit not started: its start condition said no (waybar: the Quickshell bar is chosen)"
        fi
    fi
done
$in_session || info "Not in a graphical session: services start at the next login."


# =============================================================================
#  Done
# =============================================================================
step "Done"
for script in "${FAILED_SETUP[@]}"; do
    warn "setup failed: $script (fix what it printed, then run ./install-config.sh again)"
done
# Wallpapers and login backgrounds are not in the repo, except one default
# wallpaper drawn for it (modules/wallpaper/default.svg; pictures and videos
# are often not ours to publish, and they are big; .gitignore blocks them).
# The folders are made empty here; the files come from the user.
# Pictures folder: the one xdg-user-dirs knows (it may be translated), else ~/Pictures.
pics=$(xdg-user-dir PICTURES 2>/dev/null) || pics=$HOME/Pictures
for d in "$pics/Wallpapers" "$pics/Live_wallpapers"; do
    run mkdir -p "$d"
    if [[ -z $(find "$d" -maxdepth 1 -type f -print -quit 2>/dev/null) ]]; then
        warn "$d is empty: download your own wallpapers / videos into it (they are not in the repo)"
    fi
done
[[ -f "$SCRIPT_DIR/config/hypr/local.lua" ]] \
    || info "No config/hypr/local.lua: fine unless this machine needs its own overrides."
if [[ -f "$MANIFEST" ]]; then info "Undo this run: $0 restore $STAMP"; fi
info "Apply: hyprctl reload (inside Hyprland)"
