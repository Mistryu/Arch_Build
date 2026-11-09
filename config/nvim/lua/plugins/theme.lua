-- Colour scheme from the active desktop theme (modules/theme).
--
-- `themectl` writes ~/.local/state/theme/current/neovim.lua. It returns the
-- colour scheme to use: a name (presets ship their own neovim.lua) or, for
-- the theme generated from the wallpaper, a function that builds a scheme
-- from the palette (mini.base16). LazyVim applies it at start; a theme
-- switch shows in Neovim windows opened after it.
--
-- Every scheme plugin is always listed (lazy = true: only the active one is
-- loaded), so switching themes never adds or removes plugins and
-- lazy-lock.json stays the same.

local state = vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")
local ok, colorscheme = pcall(dofile, state .. "/theme/current/neovim.lua")
if not ok or (type(colorscheme) ~= "string" and type(colorscheme) ~= "function") then
  colorscheme = "tokyonight-night" -- no theme rendered yet: LazyVim's default
end

return {
  { "LazyVim/LazyVim", opts = { colorscheme = colorscheme } },

  -- tokyonight and catppuccin already come with LazyVim.
  { "neanias/everforest-nvim", lazy = true }, -- "everforest"
  { "gbprod/nord.nvim", lazy = true }, -- "nord"
  { "rose-pine/neovim", name = "rose-pine", lazy = true }, -- "rose-pine-main"
  { "rebelot/kanagawa.nvim", lazy = true }, -- "kanagawa-wave"
  { "nvim-mini/mini.base16", lazy = true }, -- theme from the wallpaper
}
