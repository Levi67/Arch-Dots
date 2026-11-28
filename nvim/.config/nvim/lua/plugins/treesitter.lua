-- Treesitter: syntax-aware highlighting, indentation and text objects.
-- (main branch: parsers are compiled with tree-sitter-cli)
local parsers = {
  "bash", "c", "cpp", "css", "diff", "fish", "gitcommit", "go", "gomod", "html",
  "hyprlang", "javascript", "jsdoc", "json", "lua", "luadoc", "markdown",
  "markdown_inline", "python", "qmljs", "regex", "rust", "astro", "toml", "tsx",
  "typescript", "vim", "vimdoc", "yaml",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").install(parsers)
      vim.treesitter.language.register("qmljs", "qml")

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
        callback = function(ev)
          if pcall(vim.treesitter.start, ev.buf) then
            vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },
  {
    -- vaf = select function, cif = change inside function, ]f = next function
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    event = "VeryLazy",
    config = function()
      require("nvim-treesitter-textobjects").setup({
        select = { lookahead = true },
        move = { set_jumps = true },
      })
      local sel = require("nvim-treesitter-textobjects.select")
      local move = require("nvim-treesitter-textobjects.move")
      local objs = { f = "function", c = "class", a = "parameter" }
      for key, obj in pairs(objs) do
        vim.keymap.set({ "x", "o" }, "a" .. key, function() sel.select_textobject("@" .. obj .. ".outer", "textobjects") end, { desc = "around " .. obj })
        vim.keymap.set({ "x", "o" }, "i" .. key, function() sel.select_textobject("@" .. obj .. ".inner", "textobjects") end, { desc = "inside " .. obj })
      end
      for key, obj in pairs({ f = "function", c = "class" }) do
        vim.keymap.set({ "n", "x", "o" }, "]" .. key, function() move.goto_next_start("@" .. obj .. ".outer", "textobjects") end, { desc = "Next " .. obj })
        vim.keymap.set({ "n", "x", "o" }, "[" .. key, function() move.goto_previous_start("@" .. obj .. ".outer", "textobjects") end, { desc = "Prev " .. obj })
      end
    end,
  },
  {
    -- sticky function/class header at the top while scrolling
    "nvim-treesitter/nvim-treesitter-context",
    event = "VeryLazy",
    opts = { max_lines = 3 },
  },
}
