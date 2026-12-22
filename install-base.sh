#!/usr/bin/env bash
# =============================================================================
#  install-base.sh  -  Stage 1: packages + basic system configuration
# =============================================================================
#
#  Run once after a fresh Arch install, as your normal user, from a TTY,
#  with working internet (Wi-Fi: `nmtui`):
#
#      ./install-base.sh --dry-run   # print every change, change nothing
#      ./install-base.sh             # do it
#
#  Steps
#    1. Checks: Arch, not root, sudo works, internet
#    2. Full system update
#    3. Packages of "@stage base" in packages.txt (+ Vulkan driver for your GPU)
#    4. AUR packages of "@stage base" (Brave), after you review each PKGBUILD,
#       and Flatpak apps if any are listed
#    5. Basic config: services, mirrors, login screen, folders
#
#  Not in this script (on purpose)
#    - Dotfiles: Hyprland, Waybar, kitty, LazyVim... -> stage 2 (install-config.sh)
#    - Security hardening (firewall, faillock, sysctl, SSH...): kept in a
#      separate, private security repo and applied after this script
#    - AUR packages beyond the reviewed allow-list in packages.txt
#    - NVIDIA drivers, snapshots / backups
#
#  Safe to re-run: every step checks first and skips what is already done.
#  A log of each run is written to ~/.local/state/arch-build/.
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_FILE="$SCRIPT_DIR/packages.txt"

DRY_RUN=false
case "${1:-}" in
    --dry-run) DRY_RUN=true ;;
    "")        ;;
    *)         echo "Usage: $0 [--dry-run]"; exit 1 ;;
esac

# Everything printed from here on also goes to a log file.
LOG_DIR="$HOME/.local/state/arch-build"
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/install-base-$(date +%Y%m%d-%H%M%S).log"
exec > >(tee -a "$LOG_FILE") 2>&1


# =============================================================================
#  Helpers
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

# Print the entries of one stage of packages.txt, one per line, without
# comments. A stage starts at "@stage <name>" and ends at the next @stage.
list_entries() {
    awk -v want="$1" '
        { sub(/#.*/, "") }                        # drop comments
        $1 == "@stage" { stage = $2; next }       # stage header
        stage == want { for (i = 1; i <= NF; i++) print $i }
    ' "$PKG_FILE"
}

# Enable (and start) a system service unless it is already enabled.
enable_service() {
    # $2 is the flag for systemctl: left out = "--now" (also start it);
    # pass "" to only enable (sddm starts at the next boot).
    local unit="$1" now="${2-"--now"}"
    if systemctl is-enabled --quiet "$unit" 2>/dev/null; then
        ok "$unit already enabled"
    else
        # shellcheck disable=SC2086  # $now is empty on purpose for sddm
        run sudo systemctl enable $now "$unit"
        ok "$unit enabled"
    fi
}

# Write a root-owned config file only if its content differs.
# The first time a file is replaced, the original is kept as <file>.orig.
write_root_file() {
    local dest="$1" content="$2"
    if sudo test -f "$dest" && [[ "$(sudo cat "$dest")" == "$content" ]]; then
        ok "$dest already up to date"
        return
    fi
    if sudo test -f "$dest" && ! sudo test -f "$dest.orig"; then
        run sudo cp -a "$dest" "$dest.orig"
        info "original kept as $dest.orig"
    fi
    if $DRY_RUN; then
        printf '   [dry-run] write %s:\n%s\n' "$dest" "$(sed 's/^/      | /' <<<"$content")"
    else
        sudo mkdir -p "$(dirname "$dest")"
        printf '%s\n' "$content" | sudo tee "$dest" >/dev/null
    fi
    ok "$dest written"
}


# =============================================================================
#  1. Checks
# =============================================================================
step "1/5  Checking the system"
$DRY_RUN && warn "DRY RUN: nothing will be changed"

[[ -f /etc/arch-release ]] || die "This is not Arch Linux."
[[ $EUID -ne 0 ]]          || die "Run as your normal user, not root (sudo is used where needed)."
[[ -f "$PKG_FILE" ]]       || die "Missing $PKG_FILE"

info "sudo password (asked once, kept alive while the script runs)"
sudo -v || die "Your user cannot use sudo. Add it to the wheel group first."
while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done 2>/dev/null &
SUDO_KEEPALIVE_PID=$!
trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT

curl -fsS --max-time 5 -o /dev/null https://archlinux.org \
    || die "No internet connection (Wi-Fi: run nmtui)."
ok "Arch, normal user, sudo and internet all fine"
info "Log: $LOG_FILE"


# =============================================================================
#  2. Full system update
# =============================================================================
#  Arch does not support partial upgrades: update everything first.
#  No --noconfirm (same as install-config.sh): you see the upgrade, and any
#  question pacman asks (a conflict, a provider), before anything changes.
step "2/5  Updating the system"
run sudo pacman -Syu


# =============================================================================
#  3. Packages from the official repos
# =============================================================================
step "3/5  Installing packages"

# Split packages.txt into repo packages, AUR packages and Flatpak apps.
PACKAGES=()
AURS=()
FLATPAKS=()
while read -r entry; do
    case "$entry" in
        aur:*)     AURS+=("${entry#aur:}") ;;
        flatpak:*) FLATPAKS+=("${entry#flatpak:}") ;;
        *)         PACKAGES+=("$entry") ;;
    esac
done < <(list_entries base)
(( ${#PACKAGES[@]} > 0 )) || die "No packages under '@stage base' in $PKG_FILE"

# --- GPU: add the matching Vulkan driver -------------------------------------
command -v lspci >/dev/null || run sudo pacman -S --needed pciutils
GPU_INFO="$(lspci 2>/dev/null | grep -Ei 'vga|3d controller|display controller' || true)"

if grep -qi 'intel' <<<"$GPU_INFO"; then
    PACKAGES+=(vulkan-intel intel-media-driver)      # Vulkan + video decoding
    info "Intel GPU: adding vulkan-intel, intel-media-driver"
fi
if grep -Eqi '\b(amd|ati|radeon)\b' <<<"$GPU_INFO"; then
    PACKAGES+=(vulkan-radeon)                        # video decoding (VA-API) is part of mesa now
    info "AMD GPU: adding vulkan-radeon"
fi
if grep -qi 'nvidia' <<<"$GPU_INFO"; then
    warn "NVIDIA GPU found: its driver is NOT installed by this script."
    warn "Read the Arch wiki 'NVIDIA' and Hyprland wiki 'Nvidia' pages first."
fi

# --- Check that every name exists, before installing anything ----------------
missing=()
for pkg in "${PACKAGES[@]}"; do
    pacman -Si "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
done
(( ${#missing[@]} == 0 )) || die "Not in the repos: ${missing[*]} (fix packages.txt)"

# --- One pacman call for everything; --needed skips what is installed ---------
run sudo pacman -S --needed "${PACKAGES[@]}"      # pacman lists them and asks once

#  --needed leaves a package that was already present as a dependency marked
#  "dependency". Mark every listed package as explicitly installed, so the
#  orphan check (pacman -Qdt) never offers to remove something on the list.
run sudo pacman -D --asexplicit "${PACKAGES[@]}" >/dev/null
ok "${#PACKAGES[@]} packages installed or already present"


# =============================================================================
#  4. AUR and Flatpak
# =============================================================================
#  AUR packages are built from scripts (PKGBUILDs) written by users, not by
#  Arch. Only the packages listed as "aur:" in packages.txt are installed
#  (the allow-list), and you read every PKGBUILD before it is built.
#  These steps are interactive, so they talk to the terminal directly
#  (</dev/tty) and are not captured in the log.
step "4/5  Installing AUR and Flatpak packages"

# --- AUR helper: paru, built from source the first time ----------------------
#  paru shows each PKGBUILD (and on updates the diff) and asks before building.
#  Returns non-zero when paru is not there afterwards (you said no, or the
#  build failed): the AUR step is then skipped, never the rest of the install.
install_paru() {
    if command -v paru >/dev/null; then
        ok "paru already installed"
        return 0
    fi
    local dir="$HOME/.cache/arch-build/paru"
    if $DRY_RUN; then
        printf '   [dry-run] clone https://aur.archlinux.org/paru.git, show its PKGBUILD, build with makepkg\n'
        return 0
    fi
    rm -rf "$dir"
    git clone --depth 1 https://aur.archlinux.org/paru.git "$dir" || { warn "could not download paru (AUR down?)"; return 1; }
    info "Read paru's PKGBUILD (q closes the viewer)"
    less "$dir/PKGBUILD" </dev/tty >/dev/tty
    read -rp "Build and install paru? [y/N] " answer </dev/tty
    [[ "$answer" == [yY] ]] || { warn "paru not installed"; return 1; }
    #  -s installs missing build dependencies, -i installs paru.
    #  (rust, which provides cargo, is already in packages.txt and stays.)
    #  --noconfirm here only skips pacman's second question: you said yes above.
    (cd "$dir" && makepkg -si --noconfirm) </dev/tty >/dev/tty 2>&1 || { warn "building paru failed"; return 1; }
    ok "paru installed"
}

# An AUR problem (you said no, the AUR is down, a build failed) skips the AUR
# packages only: step 5 (services, login screen) must still run. Re-run the
# script later to get them.
if (( ${#AURS[@]} > 0 )); then
    if ! install_paru; then
        warn "AUR packages skipped: ${AURS[*]} (re-run this script to install them)"
    elif $DRY_RUN; then
        #  --aur: only look in the AUR (never mix up names with repo packages).
        #  --needed: skip what is installed. paru asks you to review each PKGBUILD.
        printf '   [dry-run] paru -S --needed --aur %s\n' "${AURS[*]}"
    elif paru -S --needed --aur "${AURS[@]}" </dev/tty >/dev/tty 2>&1; then
        ok "AUR packages installed or already present: ${AURS[*]}"
    else
        warn "AUR packages not (all) installed: ${AURS[*]} (re-run this script, or: paru -S --aur <name>)"
    fi
else
    ok "no AUR packages listed"
fi

# --- Flatpak apps ------------------------------------------------------------

if (( ${#FLATPAKS[@]} > 0 )); then
    run sudo flatpak remote-add --if-not-exists flathub \
        https://dl.flathub.org/repo/flathub.flatpakrepo
    for app in "${FLATPAKS[@]}"; do
        if flatpak info "$app" >/dev/null 2>&1; then
            ok "$app already installed"
        else
            run sudo flatpak install --noninteractive flathub "$app"
            ok "$app installed"
        fi
    done
else
    ok "no Flatpak apps listed"
fi


# =============================================================================
#  5. Basic configuration
# =============================================================================
step "5/5  Basic configuration"

# --- Services ----------------------------------------------------------------
info "Services"
enable_service NetworkManager.service
enable_service bluetooth.service
enable_service power-profiles-daemon.service
enable_service systemd-timesyncd.service   # correct clock
enable_service fstrim.timer                # weekly SSD TRIM
enable_service paccache.timer              # keep only 3 old versions per package
#  PipeWire is a per-user, socket-activated service: nothing to enable.
#  Check it later in Hyprland with `wpctl status`.

# --- Mirrors: HTTPS only, refreshed weekly -----------------------------------
#  MIRROR_COUNTRIES: countries near you, comma-separated, e.g. "Germany,France"
#  (names as in `reflector --list-countries`). Empty = the fastest of the
#  most recently synced HTTPS mirrors worldwide. Set it before running:
#      MIRROR_COUNTRIES="Germany,France" ./install-base.sh
MIRROR_COUNTRIES="${MIRROR_COUNTRIES:-}"
info "Mirrors (reflector)"
REFLECTOR_CONFIG='# Written by Arch_Build/install-base.sh
--save /etc/pacman.d/mirrorlist
--protocol https'
[[ -n $MIRROR_COUNTRIES ]] && REFLECTOR_CONFIG+=$'\n'"--country $MIRROR_COUNTRIES"
REFLECTOR_CONFIG+='
--latest 10
--sort rate'
write_root_file /etc/xdg/reflector/reflector.conf "$REFLECTOR_CONFIG"
enable_service reflector.timer

# --- Login screen: SDDM ------------------------------------------------------
#  Pick "Hyprland (uwsm-managed)" in the session menu on the first login;
#  SDDM remembers it. No autologin. A nicer theme comes in a later stage.
info "Login screen (SDDM)"

#  Only one login manager may own the screen. If another one is enabled
#  (e.g. greetd), leave it and tell the user how to switch.
#  (Read the symlink: `systemctl show` returns "display-manager.service"
#  itself when nothing is enabled, which looked like another manager.)
dm_link="$(readlink /etc/systemd/system/display-manager.service 2>/dev/null || true)"
current_dm="${dm_link##*/}"
if [[ -n "$current_dm" && "$current_dm" != "sddm.service" ]]; then
    warn "$current_dm is the active login manager; not switching automatically."
    warn "To switch: sudo systemctl disable $current_dm && sudo systemctl enable sddm"
else
    #  Enabled, not started: starting it now would take over this TTY.
    enable_service sddm.service ""
fi

# --- User folders ------------------------------------------------------------
info "User folders"
run xdg-user-dirs-update
ok "user folders (Documents, Downloads, ...) present"


# =============================================================================
#  Done
# =============================================================================
step "Done"
cat <<'EOF'
Next:
  1. sudo reboot
  2. On the SDDM screen pick the session "Hyprland (uwsm-managed)"
     (default config: SUPER+Q = kitty, SUPER+M = exit).
  3. Check:  wpctl status · systemctl --failed
  4. Stage 2: Waybar first, then the rest of the config (install-config.sh).
EOF
