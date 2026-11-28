-- Open buffers as tabs on top (like VSCode). <S-h>/<S-l> to switch.
return {
  "akinsho/bufferline.nvim",
  event = "VeryLazy",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  keys = {
    { "<leader>bd", function() Snacks.bufdelete() end, desc = "Delete buffer" },
    { "<leader>bo", function() Snacks.bufdelete.other() end, desc = "Delete other buffers" },
    { "<leader>bp", "<cmd>BufferLineTogglePin<cr>", desc = "Pin buffer" },
  },
  opts = {
    options = {
      close_command = function(n) Snacks.bufdelete(n) end,
      diagnostics = "nvim_lsp",
      always_show_bufferline = false,
      separator_style = "thin",
      offsets = {
        { filetype = "snacks_layout_box", text = "Explorer", highlight = "Directory", separator = true },
      },
    },
  },
}
