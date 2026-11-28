-- Formatting. Format on save; toggle with <leader>uf (global) / <leader>uF (buffer).
-- prettierd uses each project's own prettier config.
return {
  "stevearc/conform.nvim",
  event = "BufWritePre",
  cmd = "ConformInfo",
  keys = {
    { "<leader>cf", function() require("conform").format({ async = true }) end, mode = { "n", "x" }, desc = "Format" },
    {
      "<leader>uf",
      function()
        vim.g.disable_autoformat = not vim.g.disable_autoformat
        vim.notify("Format on save: " .. (vim.g.disable_autoformat and "off" or "on"))
      end,
      desc = "Toggle format on save",
    },
    {
      "<leader>uF",
      function()
        vim.b.disable_autoformat = not vim.b.disable_autoformat
        vim.notify("Format on save (buffer): " .. (vim.b.disable_autoformat and "off" or "on"))
      end,
      desc = "Toggle format on save (buffer)",
    },
  },
  opts = {
    formatters_by_ft = {
      javascript = { "prettierd" },
      javascriptreact = { "prettierd" },
      typescript = { "prettierd" },
      typescriptreact = { "prettierd" },
      astro = { "prettierd" },
      html = { "prettierd" },
      css = { "prettierd" },
      scss = { "prettierd" },
      json = { "prettierd" },
      jsonc = { "prettierd" },
      yaml = { "prettierd" },
      markdown = { "prettierd" },
      python = { "ruff_organize_imports", "ruff_format" },
      c = { "clang-format" },
      cpp = { "clang-format" },
      go = { "goimports", "gofumpt" },
      rust = { "rustfmt" },
      lua = { "stylua" },
      sh = { "shfmt" },
      bash = { "shfmt" },
      fish = { "fish_indent" },
      toml = { "taplo" },
      qml = { "qmlformat_stdin" },
    },
    formatters = {
      -- same wrapper VSCodium uses (qmlformat can't read stdin itself)
      qmlformat_stdin = {
        command = vim.fn.expand("~/.local/bin/qmlformat-stdin"),
        stdin = true,
      },
    },
    format_on_save = function(buf)
      if vim.g.disable_autoformat or vim.b[buf].disable_autoformat then return end
      return { timeout_ms = 1000, lsp_format = "fallback" }
    end,
  },
}
