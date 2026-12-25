-- Rust extras on top of rust-analyzer (lsp.lua) and rustfmt (conform.lua):
-- crate versions/features in Cargo.toml, and cargo commands under <leader>r.
-- Debugging is in dap.lua (codelldb).

-- run a cargo command in a bottom terminal at the crate root; stays open after exit
local function cargo(args)
  return function()
    local root = vim.fs.root(0, "Cargo.toml")
    if not root then return vim.notify("No Cargo.toml above this file", vim.log.levels.WARN) end
    Snacks.terminal.open("cargo " .. args, {
      cwd = root,
      auto_close = false,
      win = { position = "bottom", height = 0.3 },
    })
  end
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("user_rust", { clear = true }),
  pattern = { "rust", "toml" },
  callback = function(ev)
    if vim.bo[ev.buf].filetype == "toml" and vim.fs.basename(ev.file) ~= "Cargo.toml" then return end
    local map = function(keys, fn, desc) vim.keymap.set("n", keys, fn, { buffer = ev.buf, desc = desc }) end
    map("<leader>rr", cargo("run"), "cargo run")
    map("<leader>rt", cargo("test"), "cargo test")
    map("<leader>rb", cargo("build"), "cargo build")
    map("<leader>rc", cargo("clippy"), "cargo clippy")
    map("<leader>rd", cargo("doc --open"), "cargo doc --open")
    -- rust-analyzer extras
    map("<leader>rm", function()
      local ra = vim.lsp.get_clients({ bufnr = 0, name = "rust_analyzer" })[1]
      if not ra then return vim.notify("rust-analyzer is not attached", vim.log.levels.WARN) end
      ra:request("rust-analyzer/expandMacro", vim.lsp.util.make_position_params(0, ra.offset_encoding), function(_, res)
        if not res then return vim.notify("No macro under cursor") end
        local lines = vim.split("// " .. res.name .. "\n" .. res.expansion, "\n")
        vim.lsp.util.open_floating_preview(lines, "rust", { border = "rounded" })
      end)
    end, "Expand macro")
  end,
})

return {
  {
    -- Cargo.toml: latest versions inline, completion for crates/versions/features,
    -- code actions (<leader>ca) to upgrade, K for crate info
    "saecki/crates.nvim",
    tag = "stable",
    event = { "BufRead Cargo.toml" },
    opts = {
      lsp = { enabled = true, actions = true, completion = true, hover = true },
      completion = { crates = { enabled = true } },
      popup = { border = "rounded" },
    },
  },
}
