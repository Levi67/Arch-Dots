-- Press <leader> (Space) and wait: a popup shows what comes next.
return {
  "folke/which-key.nvim",
  event = "VeryLazy",
  opts = {
    preset = "helix",
    spec = {
      { "<leader>a", group = "ai / claude" },
      { "<leader>b", group = "buffer" },
      { "<leader>c", group = "code" },
      { "<leader>d", group = "debug" },
      { "<leader>f", group = "find" },
      { "<leader>g", group = "git" },
      { "<leader>q", group = "session / quit" },
      { "<leader>r", group = "rust / cargo" },
      { "<leader>s", group = "search" },
      { "<leader>u", group = "ui toggles" },
      { "<leader>x", group = "problems (trouble)" },
      { "[", group = "prev" },
      { "]", group = "next" },
      { "g", group = "goto" },
      { "gs", group = "surround" },
    },
  },
  keys = {
    { "<leader>?", function() require("which-key").show({ global = false }) end, desc = "Buffer keymaps" },
  },
}
