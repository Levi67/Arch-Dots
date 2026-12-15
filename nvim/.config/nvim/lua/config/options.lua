-- Editor options. `:help 'optionname'` explains any of these.
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.have_nerd_font = true

local opt = vim.opt

-- line numbers & gutter
opt.number = true
opt.relativenumber = true -- "5j" style jumps become easy to read off
opt.signcolumn = "yes" -- always show, so text doesn't jump when git/diagnostics appear
opt.cursorline = true

-- mouse & clipboard (VSCode habits)
opt.mouse = "a"
opt.clipboard = "unnamedplus" -- y/p use the Wayland clipboard (wl-clipboard)

-- indentation (guess-indent.nvim overrides per file)
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.smartindent = true

-- files
opt.undofile = true -- undo history survives closing the file
opt.swapfile = false
opt.autoread = true -- reload files changed outside nvim (e.g. by Claude), see autocmds.lua
opt.confirm = true -- ask instead of failing on :q with unsaved changes

-- scrolling & wrapping
opt.scrolloff = 8
opt.sidescrolloff = 8
opt.wrap = false -- on for markdown/text only, see autocmds.lua
-- how wrapped lines look when wrap is on (md/txt, or <leader>uw)
opt.linebreak = true -- break at word boundaries, not mid-word
opt.breakindent = true -- wrapped lines keep the indent
opt.showbreak = "↪ "

-- search
opt.ignorecase = true
opt.smartcase = true -- case-sensitive as soon as you type a capital letter
opt.inccommand = "split" -- live preview of :s/foo/bar

-- splits
opt.splitright = true
opt.splitbelow = true

-- look
opt.termguicolors = true
opt.winborder = "rounded" -- default border for all floating windows (0.11+)
opt.laststatus = 3 -- one statusline for all splits
opt.showmode = false -- lualine shows the mode
opt.list = true
opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
opt.fillchars = { eob = " " } -- no ~ on empty lines
opt.pumheight = 12

-- timing
opt.updatetime = 250
opt.timeoutlen = 300
