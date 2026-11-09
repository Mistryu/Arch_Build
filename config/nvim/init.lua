-- Neovim config: LazyVim (https://www.lazyvim.org), from LazyVim's starter
-- (github.com/LazyVim/starter, commit 803bc18), copied 2026-11-09.
-- Linked to ~/.config/nvim by install-config.sh. Plugins are downloaded into
-- ~/.local/share/nvim; lazy-lock.json (here, in git) pins their versions.
-- My changes: lua/config/*.lua (options, keymaps), lua/plugins/*.lua,
-- lazyvim.json (enabled extras). LazyVim's own keys stay default.
-- bootstrap lazy.nvim, LazyVim and your plugins
require("config.lazy")
