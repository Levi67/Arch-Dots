-- Claude Code IDE integration. Claude runs in its own kitty window; type
-- /ide there to connect to this nvim. Claude then sees your file/selection,
-- and proposed edits open here as a diff to accept or deny before writing.
return {
  "coder/claudecode.nvim",
  dependencies = { "folke/snacks.nvim" },
  event = "VeryLazy", -- start the server early so /ide can find this nvim
  opts = {
    terminal = { provider = "none" }, -- Claude lives in a Hyprland window, not here
  },
  keys = {
    { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send selection to Claude" },
    { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add file to Claude context" },
    { "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept Claude diff" },
    { "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny Claude diff" },
  },
}
