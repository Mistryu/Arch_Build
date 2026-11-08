# Module: shell

zsh with the usual helpers: suggestions and colours while typing, a
starship prompt, fzf search keys, `cd` with memory (zoxide), `ls` → eza,
`cat` → bat, yazi.

| File | Linked to | What |
|---|---|---|
| `zshenv` | `~/.zshenv` | environment for every zsh: `ZDOTDIR`, `EDITOR=nvim`, `~/.local/bin` in PATH |
| `zsh/.zshrc` | `~/.config/zsh/.zshrc` (folder link) | interactive shell: history, Tab menu, keys, tools, plugins |
| `tealdeer/config.toml` | `~/.config/tealdeer/` (folder link) | `tldr` pages update themselves (every 30 days) |
| `git/config` | `~/.config/git/config` | delta as git's diff viewer; your name / email stay in `~/.gitconfig` |
| `yazi/keymap.toml` | `~/.config/yazi/` (folder link) | four extra yazi keys so it matches LazyVim's explorer: `H` hidden, `Tab` select, `?` help, `Backspace` parent (yazi's Tab → `i`) |
| `setup` | run by `install-config.sh` (`MODULE_SETUP`) | login shell -> zsh (`chsh`), enables `plocate-updatedb.timer` |

Packages: `@stage shell` (zsh + plugins, starship, eza, bat, zoxide,
tealdeer, plocate, git-delta, github-cli, yazi) and `@stage lazyvim`
(fd, fzf, ripgrep, lazygit, ...).

Not in the repo: history (`~/.local/state/zsh/history`), completion cache
(`~/.cache/zsh/`). bash stays installed; scripts keep `#!/usr/bin/env bash`.

## Daily use

| Type | Does |
|---|---|
| (grey text appears) | suggestion from history: **→** or **End** accepts it |
| **Tab**, Tab again | complete; second Tab opens a menu (arrows, Enter) |
| **Ctrl+R** | search history (fzf) |
| **Ctrl+T** | pick a file, its path is inserted (preview with bat) |
| **Alt+C** | pick a folder and cd into it |
| `cd name` / `cdi` | zoxide: jump to a folder you've visited by part of its name / pick from a list (real paths work as usual) |
| `ls`, `ll`, `la`, `lt` | eza: plain, long + git, with hidden, tree |
| `cat file` | bat: syntax colours and line numbers (no pager; `bat file` pages) |
| `y` | yazi; quit with `q` and the shell is in yazi's folder |
| `tldr cmd` | short examples |
| `locate name` | find a file anywhere (index rebuilt daily) |
| ` command` (leading space) | not saved in history: use for anything secret |

## Security notes

- Plugins come from the official repos (pacman verifies and updates them);
  no plugin manager that downloads code from GitHub.
- `~/.local/bin` is **appended** to PATH, so a file placed there can't
  replace a system command like `sudo`.
- plocate only lists files your user is allowed to read.

## Later

Look (starship and bat themes: theming step), own aliases and functions
(compress / extract, `n` = nvim, ...), vi mode.
