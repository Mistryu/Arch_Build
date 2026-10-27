#!/usr/bin/env bash
# =============================================================================
#  install-config.sh  -  Stage 2: config files (dotfiles) + their packages
# =============================================================================
#
#  Run as your normal user, after install-base.sh, inside or outside Hyprland:
#
#      ./install-config.sh --dry-run        # print every change, change nothing
#      ./install-config.sh                  # install packages + create links
#      ./install-config.sh uninstall        # remove the links (backups stay)
#      ./install-config.sh restore <time>   # remove the links, put that backup back
#
#  How it works
#    Config lives in this repo under config/. Each entry of LINKS below makes
#    a symlink in ~/.config pointing into the repo, so editing the file in
#    ~/.config edits the repo file and `git diff` shows the change.
#    Anything already at a target is MOVED (never deleted) to
#      ~/.local/state/arch-build/backups/<time>/<same path under ~>
#    and listed in that folder's "manifest", which restore and uninstall read.
#
#  Safe to re-run: links that are already right are skipped.
#  A log of each run is written to ~/.local/state/arch-build/.
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_FILE="$SCRIPT_DIR/packages.txt"

# =============================================================================
#  The link list: one line per config, "repo path|target".
#  Folder link when everything in the folder is config; file links when the
#  app also writes state or temp files next to its config.
#  Each module of docs/config-roadmap.md adds its line here.
# =============================================================================
LINKS=(
    # folder: only config; local.lua (per machine) is in .gitignore
    "config/hypr|$HOME/.config/hypr"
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
        printf '   [dry-run] %s\n' "$*"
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
    #  manifest lines: "link <target> <source>" and "backup <target> <saved copy>"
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
#  1. Packages of "@stage config"
# =============================================================================
step "1/2  Packages"
$DRY_RUN && warn "DRY RUN: nothing will be changed"
info "Log: $LOG_FILE"

mapfile -t PACKAGES < <(list_entries config)
for pkg in "${PACKAGES[@]}"; do
    pacman -Si "$pkg" >/dev/null 2>&1 || die "Not in the repos: $pkg (fix packages.txt)"
done
#  pacman -T prints the ones that are not installed (sudo only if needed).
mapfile -t MISSING < <(pacman -T "${PACKAGES[@]}" || true)
if (( ${#MISSING[@]} > 0 )); then
    run sudo pacman -S --needed --noconfirm "${MISSING[@]}"
    run sudo pacman -D --asexplicit "${MISSING[@]}" >/dev/null
    if $DRY_RUN; then ok "would install: ${MISSING[*]}"; else ok "installed: ${MISSING[*]}"; fi
else
    ok "all ${#PACKAGES[@]} packages already installed"
fi


# =============================================================================
#  2. Links
# =============================================================================
step "2/2  Linking config into ~/.config"
BACKUP_DIR="$BACKUP_ROOT/$STAMP"
MANIFEST="$BACKUP_DIR/manifest"

# Add a line to this run's manifest (the backup folder is made on first use).
record() {
    $DRY_RUN && return
    mkdir -p "$BACKUP_DIR"
    echo "$*" >> "$MANIFEST"
}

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
#  Done
# =============================================================================
step "Done"
[[ -f "$SCRIPT_DIR/config/hypr/local.lua" ]] \
    || info "No config/hypr/local.lua: fine unless this machine needs its own overrides."
if [[ -f "$MANIFEST" ]]; then info "Undo this run: $0 restore $STAMP"; fi
info "Apply: hyprctl reload (inside Hyprland)"
