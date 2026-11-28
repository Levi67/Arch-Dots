-- Small editing helpers from mini.nvim.
return {
  { "nvim-mini/mini.pairs", event = "InsertEnter", opts = {} }, -- auto-close brackets/quotes
  {
    -- gsa"  add quotes around motion,  gsd" delete,  gsr"' replace " with '
    "nvim-mini/mini.surround",
    keys = { { "gs", mode = { "n", "x" } } },
    opts = {
      mappings = {
        add = "gsa", delete = "gsd", find = "gsf", find_left = "gsF",
        highlight = "gsh", replace = "gsr", update_n_lines = "gsn",
      },
    },
  },
  { "nvim-mini/mini.ai", event = "VeryLazy", opts = { n_lines = 500 } }, -- better a/i textobjects
}
