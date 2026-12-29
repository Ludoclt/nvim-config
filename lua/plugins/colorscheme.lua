-- Colorscheme: Dracula (dark grey background, purple and pink accents).
-- This port also themes the plugins LazyVim uses (snacks, blink, noice...).
-- Try others with <leader>uC; the choice there lasts until Neovim is closed.
return {
  {
    "binhtran432k/dracula.nvim",
    lazy = true, -- loaded by LazyVim when it applies the colorscheme
    opts = {},
  },
  {
    "LazyVim/LazyVim",
    opts = { colorscheme = "dracula" },
  },
}
