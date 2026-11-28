-- Fixed syntax colors. Transparent bg so kitty's blur shows through;
-- UI accents are overridden by config/theme.lua (wallust / winter).
return {
  "folke/tokyonight.nvim",
  lazy = false,
  priority = 1000,
  opts = {
    style = "moon",
    transparent = true,
    styles = {
      sidebars = "transparent",
      floats = "dark", -- floats keep a solid bg (see theme.float_bg)
    },
    -- tokyonight's dim colors are tuned for a solid dark bg and vanish on
    -- kitty's blurred wallpaper. Raise them, keeping the same blue-gray hue.
    on_colors = function(c)
      c.comment = "#a3acd8" -- was #636da6
      c.fg_gutter = "#8189b3" -- line numbers, was #3b4261
      c.dark3 = "#8189b3" -- whitespace/nontext, was #545c7e
      c.dark5 = "#9aa2cc" -- misc dim text, was #737aa2
    end,
  },
  config = function(_, opts)
    require("tokyonight").setup(opts)
    vim.cmd.colorscheme("tokyonight")
  end,
}
