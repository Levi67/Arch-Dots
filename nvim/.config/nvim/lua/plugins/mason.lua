-- Mason installs language servers, formatters and linters into
-- ~/.local/share/nvim/mason (on first start, then keeps them updated).
-- Exceptions (from the system): qmlls/qmlformat (qt6-declarative),
-- rustfmt/cargo/clippy (rustup toolchain), fish_indent (fish).
return {
  {
    "mason-org/mason.nvim",
    lazy = false, -- cheap; must run early so Mason's bin dir is on PATH
    build = ":MasonUpdate",
    opts = { ui = { border = "rounded" } },
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    event = "VeryLazy",
    opts = {
      ensure_installed = {
        -- language servers
        "vtsls", "astro-language-server", "html-lsp", "css-lsp",
        "tailwindcss-language-server", "json-lsp", "eslint-lsp",
        "basedpyright", "ruff",
        "clangd", "gopls", "rust-analyzer",
        "lua-language-server", "bash-language-server", "fish-lsp",
        "taplo", "yaml-language-server", "marksman", "hyprls",
        -- formatters / linters
        "prettierd", "stylua", "shfmt", "shellcheck", "clang-format",
        "goimports", "gofumpt",
        -- debug adapters
        "codelldb",
      },
      run_on_start = false, -- we trigger it below (it's lazy-loaded after VimEnter)
    },
    config = function(_, opts)
      require("mason-tool-installer").setup(opts)
      vim.cmd("MasonToolsInstall") -- skips what's already installed
    end,
  },
}
