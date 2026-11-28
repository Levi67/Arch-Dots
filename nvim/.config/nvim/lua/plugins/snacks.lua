-- snacks.nvim: picker (fuzzy find), explorer, dashboard, notifications,
-- lazygit float, indent guides and a few small QoL modules.
local header = [[
███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗
████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║
██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║
██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║
██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║
╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝]]

return {
  "folke/snacks.nvim",
  priority = 1000,
  lazy = false,
  opts = {
    bigfile = { enabled = true },
    quickfile = { enabled = true },
    notifier = { enabled = true, style = "compact" },
    input = { enabled = true },
    indent = { enabled = true, animate = { enabled = false } },
    scope = { enabled = true },
    words = { enabled = true },
    lazygit = { enabled = true },
    explorer = { enabled = true, replace_netrw = true },
    picker = {
      enabled = true,
      sources = {
        explorer = { hidden = true, follow_file = true },
        files = { hidden = true },
        grep = { hidden = true },
      },
    },
    dashboard = {
      enabled = true,
      preset = {
        header = header,
        keys = {
          { icon = " ", key = "f", desc = "Find file", action = ":lua Snacks.picker.files()" },
          { icon = " ", key = "r", desc = "Recent files", action = ":lua Snacks.picker.recent()" },
          { icon = " ", key = "g", desc = "Grep text", action = ":lua Snacks.picker.grep()" },
          { icon = " ", key = "s", desc = "Restore session", section = "session" },
          { icon = " ", key = "c", desc = "Config", action = ":lua Snacks.picker.files({ cwd = vim.fn.stdpath('config') })" },
          { icon = "󰒲 ", key = "l", desc = "Lazy", action = ":Lazy" },
          { icon = " ", key = "q", desc = "Quit", action = ":qa" },
        },
      },
      sections = {
        { section = "header" },
        { section = "keys", gap = 1, padding = 1 },
        { section = "startup" },
      },
    },
  },
  keys = {
    -- VSCode habits
    { "<C-p>", function() Snacks.picker.files() end, desc = "Find files" },
    { "<C-S-f>", function() Snacks.picker.grep() end, desc = "Grep" },
    -- explorer
    { "<leader>e", function() Snacks.explorer() end, desc = "File explorer" },
    -- find
    { "<leader><space>", function() Snacks.picker.smart() end, desc = "Smart find files" },
    { "<leader>ff", function() Snacks.picker.files() end, desc = "Files" },
    { "<leader>fr", function() Snacks.picker.recent() end, desc = "Recent" },
    { "<leader>fb", function() Snacks.picker.buffers() end, desc = "Buffers" },
    { "<leader>fc", function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end, desc = "Config files" },
    { "<leader>fp", function() Snacks.picker.projects() end, desc = "Projects" },
    -- search
    { "<leader>sg", function() Snacks.picker.grep() end, desc = "Grep" },
    { "<leader>sw", function() Snacks.picker.grep_word() end, desc = "Word under cursor", mode = { "n", "x" } },
    { "<leader>ss", function() Snacks.picker.lsp_symbols() end, desc = "Symbols (file)" },
    { "<leader>sS", function() Snacks.picker.lsp_workspace_symbols() end, desc = "Symbols (workspace)" },
    { "<leader>sh", function() Snacks.picker.help() end, desc = "Help pages" },
    { "<leader>sk", function() Snacks.picker.keymaps() end, desc = "Keymaps" },
    { "<leader>sd", function() Snacks.picker.diagnostics() end, desc = "Diagnostics" },
    { "<leader>sr", function() Snacks.picker.resume() end, desc = "Resume last search" },
    { "<leader>s/", function() Snacks.picker.lines() end, desc = "Lines in buffer" },
    -- git
    { "<leader>gg", function() Snacks.lazygit() end, desc = "Lazygit" },
    { "<leader>gl", function() Snacks.picker.git_log() end, desc = "Git log" },
    -- notifications
    { "<leader>un", function() Snacks.notifier.hide() end, desc = "Dismiss notifications" },
    { "<leader>sn", function() Snacks.notifier.show_history() end, desc = "Notification history" },
  },
}
