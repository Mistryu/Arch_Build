# ~/.config/zsh/.zshrc: interactive zsh. Part of modules/shell (README.md).
# Order matters: options, completion, keys, tools, plugins (highlighting last).

# --- History -----------------------------------------------------------------
# Kept out of the repo: ~/.local/state/zsh/history.
HISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history"
[[ -d ${HISTFILE:h} ]] || mkdir -p "${HISTFILE:h}"
HISTSIZE=10000
SAVEHIST=10000
setopt HIST_IGNORE_ALL_DUPS   # a repeated command replaces its older copy
setopt HIST_IGNORE_SPACE      # a command starting with a space isn't saved (secrets)
setopt HIST_REDUCE_BLANKS
setopt SHARE_HISTORY          # all open terminals share one history
setopt EXTENDED_HISTORY       # store when each command ran
setopt INTERACTIVE_COMMENTS   # allow "# comments" on the command line

# --- Completion (Tab) --------------------------------------------------------
# Its cache goes to ~/.cache/zsh, not next to this file.
autoload -Uz compinit
[[ -d ${XDG_CACHE_HOME:-$HOME/.cache}/zsh ]] || mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
compinit -d "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"
zstyle ':completion:*' menu select                 # Tab twice: a menu to move through with arrows
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# --- Keys (emacs style, like bash) -------------------------------------------
bindkey -e
bindkey '^[[H'    beginning-of-line    # Home
bindkey '^[[F'    end-of-line          # End
bindkey '^[[3~'   delete-char          # Delete
bindkey '^[[1;5D' backward-word        # Ctrl+Left
bindkey '^[[1;5C' forward-word         # Ctrl+Right
bindkey '^H'      backward-kill-word   # Ctrl+Backspace

# --- Tools -------------------------------------------------------------------
# Prompt: starship (default look until the theming step).
eval "$(starship init zsh)"

# zoxide replaces cd (decided 2026-11-08): `cd part-of-name` jumps to a
# folder you've been in, `cdi` picks from a list. Real paths, `cd -` and
# plain `cd` work as before. `--cmd cd` is zoxide's own way to do this
# (better than an alias). Scripts keep the builtin cd.
eval "$(zoxide init zsh --cmd cd)"

# fzf: Ctrl+R history, Ctrl+T insert a file, Alt+C cd into a folder.
# fd lists the files (hidden ones too, not .git); bat / eza preview them.
export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:200 {}'"
export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --icons --color=always {}'"
source <(fzf --zsh)

# eza instead of ls (only here: scripts keep the real ls).
alias ls='eza --icons --group-directories-first'
alias ll='eza -l --icons --group-directories-first --git'
alias la='eza -la --icons --group-directories-first --git'
alias lt='eza --tree --level=2 --icons'

# bat instead of cat: colours and line numbers, no pager (prints like cat).
# Piped or redirected (cat a | grep, cat a > b) bat prints plain text.
alias cat='bat --paging=never'

# yazi: `y` opens it; quitting with q leaves you in the folder you were in
# (Q quits without changing folder). From yazi's docs.
y() {
    local tmp="$(mktemp -t yazi-cwd.XXXXXX)" cwd
    yazi "$@" --cwd-file="$tmp"
    IFS= read -r -d '' cwd < "$tmp"
    [[ -n $cwd && $cwd != "$PWD" ]] && builtin cd -- "$cwd"
    rm -f -- "$tmp"
}

# --- Plugins (official repos, updated by pacman) -----------------------------
# Grey suggestion from history as you type: → or End accepts it.
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
# Colours the command line while typing; must be sourced last.
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
