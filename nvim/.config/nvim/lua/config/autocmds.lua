local au = vim.api.nvim_create_autocmd
local group = vim.api.nvim_create_augroup("user_config", { clear = true })

-- briefly highlight yanked text
au("TextYankPost", {
  group = group,
  callback = function() vim.hl.on_yank() end,
})

-- reload files changed on disk (Claude Code / git in another window)
au({ "FocusGained", "BufEnter", "CursorHold", "TermClose", "TermLeave" }, {
  group = group,
  callback = function()
    if vim.o.buftype ~= "nofile" then vim.cmd("checktime") end
  end,
})
au("FileChangedShellPost", {
  group = group,
  callback = function(ev)
    vim.notify("Reloaded " .. vim.fn.fnamemodify(ev.file, ":~:."), vim.log.levels.INFO)
  end,
})

-- keep splits equal when the window (Hyprland tile) is resized
au("VimResized", { group = group, command = "tabdo wincmd =" })

-- reopen files at the last cursor position
au("BufReadPost", {
  group = group,
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    local lines = vim.api.nvim_buf_line_count(ev.buf)
    if mark[1] > 0 and mark[1] <= lines and vim.bo[ev.buf].filetype ~= "gitcommit" then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- close helper windows with q
au("FileType", {
  group = group,
  pattern = { "help", "qf", "man", "checkhealth", "lspinfo", "notify" },
  callback = function(ev)
    vim.bo[ev.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = ev.buf, silent = true })
  end,
})

-- soft-wrap prose (.md, .txt) at word boundaries; code stays unwrapped
au("FileType", {
  group = group,
  pattern = { "markdown", "text" },
  callback = function() vim.opt_local.wrap = true end,
})
