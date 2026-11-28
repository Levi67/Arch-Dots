-- Desktop-palette integration.
--
-- Syntax colors come from tokyonight (fixed). The UI chrome (statusline,
-- borders, selection, cursor line nr, dashboard) follows the desktop palette:
--   winter mode on -> icy palette, otherwise wallust.
-- ~/.config/scripts/term-theme decides which and writes
-- ~/.cache/term-theme/nvim.lua; we watch that directory and re-apply live.
local M = {}

M.dir = vim.fn.expand("~/.cache/term-theme")
M.file = M.dir .. "/nvim.lua"

-- Float background. Must equal `transparent_background_colors` in kitty.conf,
-- so kitty draws floats slightly see-through instead of opaque.
M.float_bg = "#1e2030"

-- term-theme defaults (slate blue), used when the file is missing/broken
local defaults = { accent = "#7c839e", branch = "#a6adc8", status = "#e5c07b", muted = "#6c7086" }

local function valid(c) return type(c) == "string" and c:match("^#%x%x%x%x%x%x$") ~= nil end

local function load_palette()
  local ok, p = pcall(dofile, M.file)
  local out = {}
  for k, v in pairs(defaults) do
    out[k] = (ok and type(p) == "table" and valid(p[k])) and p[k] or v
  end
  return out
end

-- mix color a toward b by t (0..1)
local function blend(a, b, t)
  local function ch(hex, i) return tonumber(hex:sub(i, i + 1), 16) end
  local r = {}
  for _, i in ipairs({ 2, 4, 6 }) do
    r[#r + 1] = math.floor(ch(a, i) * (1 - t) + ch(b, i) * t + 0.5)
  end
  return string.format("#%02x%02x%02x", r[1], r[2], r[3])
end

M.palette = load_palette()

-- highlight overrides ------------------------------------------------------
function M.apply()
  local p = M.palette
  local sel = blend(p.accent, "#000000", 0.55) -- selection bg
  local search = blend(p.accent, "#000000", 0.35)
  local set = function(name, val) vim.api.nvim_set_hl(0, name, val) end

  -- floats: solid dark bg + palette border
  set("NormalFloat", { bg = M.float_bg })
  set("FloatBorder", { fg = p.accent, bg = M.float_bg })
  set("FloatTitle", { fg = p.branch, bg = M.float_bg, bold = true })
  set("Pmenu", { bg = M.float_bg })
  set("WinSeparator", { fg = p.muted })

  -- cursor line nr / selection / search
  set("CursorLineNr", { fg = p.accent, bold = true })
  set("Visual", { bg = sel })
  set("Search", { bg = search, fg = "#ffffff" })
  set("IncSearch", { bg = p.accent, fg = "#1b1d2b", bold = true })
  set("CurSearch", { link = "IncSearch" })

  -- plugin borders/titles
  for _, g in ipairs({ "SnacksPickerBorder", "SnacksInputBorder", "BlinkCmpMenuBorder",
    "BlinkCmpDocBorder", "BlinkCmpSignatureHelpBorder", "WhichKeyBorder", "LazyBorder" }) do
    set(g, { link = "FloatBorder" })
  end
  for _, g in ipairs({ "SnacksPickerTitle", "SnacksInputTitle", "WhichKeyTitle" }) do
    set(g, { link = "FloatTitle" })
  end
  set("SnacksPickerMatch", { fg = p.branch, bold = true })
  set("SnacksIndentScope", { fg = p.accent })

  -- dashboard
  set("SnacksDashboardHeader", { fg = p.accent })
  set("SnacksDashboardIcon", { fg = p.branch })
  set("SnacksDashboardKey", { fg = p.status })
  set("SnacksDashboardDesc", { fg = p.branch })
  set("SnacksDashboardFooter", { fg = p.muted, italic = true })
end

-- lualine theme from the palette (transparent middle section)
function M.lualine_theme()
  local p = M.palette
  local dark = "#1b1d2b"
  local mode = function(c)
    return {
      a = { fg = dark, bg = c, gui = "bold" },
      b = { fg = c, bg = M.float_bg },
      c = { fg = p.branch, bg = "NONE" },
    }
  end
  return {
    normal = mode(p.accent),
    insert = mode(p.branch),
    visual = mode(p.status),
    replace = mode(p.status),
    command = mode(p.branch),
    inactive = { a = { fg = p.muted, bg = "NONE" }, b = { fg = p.muted, bg = "NONE" }, c = { fg = p.muted, bg = "NONE" } },
  }
end

local function refresh_lualine()
  local ok, lualine = pcall(require, "lualine")
  if ok then
    local cfg = lualine.get_config()
    cfg.options.theme = M.lualine_theme()
    lualine.setup(cfg)
  end
end

function M.reload()
  M.palette = load_palette()
  M.apply()
  refresh_lualine()
end

-- live reload ----------------------------------------------------------------
-- Watch the directory (term-theme replaces the file with `mv`, new inode).
local function watch()
  vim.fn.mkdir(M.dir, "p")
  local handle = vim.uv.new_fs_event()
  if not handle then return end
  local timer = vim.uv.new_timer()
  handle:start(M.dir, {}, function(err, fname)
    if err or (fname and fname ~= "nvim.lua") then return end
    timer:stop()
    timer:start(100, 0, vim.schedule_wrap(M.reload)) -- debounce
  end)
end

function M.setup()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("user_theme", { clear = true }),
    callback = M.apply,
  })
  M.apply()
  watch()
end

return M
