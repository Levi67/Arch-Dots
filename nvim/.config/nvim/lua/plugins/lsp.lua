-- Language servers via the native 0.11+ API (vim.lsp.config / vim.lsp.enable).
-- nvim-lspconfig ships the default config for each server; we only add tweaks.
local servers = {
  -- web
  "vtsls", "astro", "html", "cssls", "tailwindcss", "jsonls", "eslint",
  -- python
  "basedpyright", "ruff",
  -- systems
  "clangd", "gopls", "rust_analyzer",
  -- shell / config
  "lua_ls", "bashls", "fish_lsp", "taplo", "yamlls", "marksman", "hyprls",
  -- qml (system binary, not Mason)
  "qmlls",
}

return {
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "mason-org/mason.nvim", -- puts Mason's bin dir on PATH
      "saghen/blink.cmp",
      "b0o/SchemaStore.nvim",
    },
    config = function()
      vim.lsp.config("*", {
        capabilities = require("blink.cmp").get_lsp_capabilities(),
      })

      vim.lsp.config("qmlls", { cmd = { "/usr/lib/qt6/bin/qmlls" } })
      vim.lsp.config("jsonls", {
        settings = { json = { schemas = require("schemastore").json.schemas(), validate = { enable = true } } },
      })
      vim.lsp.config("yamlls", {
        settings = {
          yaml = {
            schemaStore = { enable = false, url = "" },
            schemas = require("schemastore").yaml.schemas(),
          },
        },
      })
      vim.lsp.config("rust_analyzer", {
        settings = {
          ["rust-analyzer"] = {
            check = { command = "clippy" }, -- clippy lints on save
            cargo = { allFeatures = true, buildScripts = { enable = true } },
            procMacro = { enable = true },
            inlayHints = {
              closingBraceHints = { minLines = 25 },
              lifetimeElisionHints = { enable = "skip_trivial" },
            },
          },
        },
      })
      -- let ruff handle hover-free linting, basedpyright does types
      vim.lsp.config("ruff", {
        on_attach = function(client) client.server_capabilities.hoverProvider = false end,
      })

      vim.lsp.enable(servers)

      -- diagnostics look
      vim.diagnostic.config({
        severity_sort = true,
        virtual_text = { current_line = true },
        float = { border = "rounded", source = "if_many" },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = " ",
            [vim.diagnostic.severity.WARN] = " ",
            [vim.diagnostic.severity.INFO] = " ",
            [vim.diagnostic.severity.HINT] = "󰌵 ",
          },
        },
      })

      -- keymaps, only in buffers with an LSP attached
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("user_lsp", { clear = true }),
        callback = function(ev)
          local map = function(keys, fn, desc, mode)
            vim.keymap.set(mode or "n", keys, fn, { buffer = ev.buf, desc = desc, nowait = true })
          end
          -- fall back to Vim's builtin gd when no attached server can do definitions
          -- (e.g. only ruff/eslint/tailwindcss attached)
          map("gd", function()
            if #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/definition" }) > 0 then
              Snacks.picker.lsp_definitions()
            else
              vim.cmd("normal! gd")
            end
          end, "Goto definition")
          map("gr", function() Snacks.picker.lsp_references() end, "References")
          map("gI", function() Snacks.picker.lsp_implementations() end, "Goto implementation")
          map("gy", function() Snacks.picker.lsp_type_definitions() end, "Goto type definition")
          map("gD", vim.lsp.buf.declaration, "Goto declaration")
          map("K", function() vim.lsp.buf.hover() end, "Hover docs")
          map("<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "x" })
          map("<leader>cr", vim.lsp.buf.rename, "Rename symbol")
          -- inlay hints (types, parameter names): on by default, <leader>uh toggles
          local client = vim.lsp.get_client_by_id(ev.data.client_id)
          if client and client:supports_method("textDocument/inlayHint") then
            vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
            map("<leader>uh", function()
              vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }), { bufnr = 0 })
            end, "Toggle inlay hints")
          end
        end,
      })
    end,
  },
  {
    -- lua_ls knows the Neovim API while editing this config
    "folke/lazydev.nvim",
    ft = "lua",
    opts = {
      library = {
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
        { path = "snacks.nvim", words = { "Snacks" } },
      },
    },
  },
}
