# Neovim config: spec

Target: **Neovim 0.12+**, stowed from `~/Arch-Dots/nvim/.config/nvim`.
User: coming from VSCodium, new to Neovim. The config must be **readable and
discoverable**, written by hand so every line is understood (kickstart-style),
not a distro.

---

## 1. Foundation

| Decision | Choice |
|---|---|
| Base | Own config, kickstart-style, no distro |
| Plugin manager | **lazy.nvim** (bootstrapped in `lua/config/lazy.lua`) |
| Lockfile | `lazy-lock.json` **committed** to Arch-Dots |
| Leader | `<Space>` (localleader `\`) |

### File layout (one file per plugin)

```
init.lua                      -- requires config.* in order, nothing else
lua/config/
  options.lua                 -- vim.opt settings
  keymaps.lua                 -- non-plugin keymaps
  autocmds.lua                -- yank highlight, checktime, etc.
  lazy.lua                    -- lazy.nvim bootstrap + setup({ import = "plugins" })
  theme.lua                   -- wallust/winter palette loader + highlight overrides + file watch
lua/plugins/
  tokyonight.lua  lualine.lua  bufferline.lua  snacks.lua  which-key.lua
  treesitter.lua  lsp.lua      mason.lua       conform.lua blink.lua
  gitsigns.lua    diffview.lua claudecode.lua  flash.lua   mini.lua
  todo-comments.lua trouble.lua persistence.lua guess-indent.lua
```

Each plugin file returns a lazy spec, uses lazy-loading (`event`/`cmd`/`keys`)
where sensible, and declares its keymaps in the spec's `keys = {}` with a
`desc` so which-key shows them.

---

## 2. Theming

### Principle
- **Syntax colors are fixed**: tokyonight (`moon` style). They never change with the wallpaper.
- **The background is transparent**, so kitty's frosted blur (`background_opacity 0.4` + Hyprland blur) shows through.
- **UI chrome follows the desktop palette** (wallust, or winter mode's icy palette when that's on).

### Tokyonight setup
- `style = "moon"`, `transparent = true`
- `styles.sidebars = "transparent"`, `styles.floats = "dark"` (see Floats below)
- `on_highlights` hook calls into `config.theme` to apply the wallust overrides, so they survive `:colorscheme` reloads.

### Palette source: `term-theme`
`~/.config/scripts/term-theme` already resolves **winter on → icy palette,
else wallust palette**, and both `wallpaper-theme` and `winterctl` call it.
It gets extended to also write:

```
~/.cache/term-theme/nvim.lua
  return { accent = "#…", branch = "#…", status = "#…", muted = "#…" }
```

(written atomically: tmp file + `mv`, same as the starship file).

`lua/config/theme.lua`:
- `dofile`s that file (falls back to the term-theme defaults `#7c839e/#a6adc8/#e5c07b/#6c7086` if it's missing or broken).
- Derives extra shades in Lua (e.g. a selection bg = accent blended toward black at ~30%).
- **Live reload**: watches `~/.cache/term-theme/` with `vim.uv.new_fs_event` (the directory, not the file, because `mv` replaces the inode), debounced ~100 ms, then re-applies the highlights and calls `require("lualine").refresh()`. Wallpaper or winter-mode changes recolor every open nvim.

### Which groups wallust/winter recolors
| Area | Groups |
|---|---|
| Statusline / modes | lualine theme built from palette (normal = accent, insert = branch, visual = status, inactive = muted) |
| Borders & floats | `FloatBorder`, `FloatTitle`, `WinSeparator`, snacks picker/explorer borders & titles, `BlinkCmpMenuBorder`, which-key border |
| Cursor line nr / selection | `CursorLineNr` (accent, bold), `Visual` (derived selection bg), `Search`/`IncSearch`/`CurSearch` (accent-tinted) |
| Dashboard | `SnacksDashboardHeader` (accent), keys/icons (branch) |

Everything else (syntax, diagnostics, git signs, diff) stays tokyonight.

### Floats over transparency
- Main editor: fully transparent.
- Floats (completion, picker, hover, which-key, lazygit): solid dark tokyonight bg (`#1e2030`-ish) with wallust-colored rounded borders.
- **kitty change**: add `transparent_background_colors #1e2030@0.85` to `kitty.conf`, so floats stay slightly frosty instead of fully opaque. The float bg in nvim must exactly match this color.

### Font
JetBrainsMono Nerd Font comes from kitty. `vim.g.have_nerd_font = true`.

---

## 3. Languages & tooling

All servers/formatters/linters are installed by **mason.nvim +
mason-tool-installer** on first start (`ensure_installed`). LSP is configured
with the native 0.12 API (`vim.lsp.config()` / `vim.lsp.enable()`), with
**nvim-lspconfig** providing the default server configs and
**mason-lspconfig** bridging names.

| Language | LSP | Formatter (conform) | Lint |
|---|---|---|---|
| TS / JS | `vtsls` | `prettierd` | `eslint` LSP |
| Astro | `astro` | `prettierd` | eslint |
| HTML / CSS | `html`, `cssls` | `prettierd` | — |
| Tailwind | `tailwindcss` | — | — |
| JSON | `jsonls` (+ SchemaStore.nvim) | `prettierd` | — |
| Python | `basedpyright` + `ruff` | `ruff_format`, `ruff_organize_imports` | ruff LSP |
| C / C++ | `clangd` | `clang-format` | clangd |
| Go | `gopls` | `goimports`, `gofumpt` | gopls |
| Rust | `rust-analyzer` | `rustfmt` (from rustup toolchain) | rust-analyzer (clippy on save) |
| Lua | `lua_ls` (+ `lazydev.nvim` for nvim API) | `stylua` | — |
| Bash | `bashls` | `shfmt` | shellcheck (via bashls) |
| Fish | `fish_lsp` | `fish_indent` (ships with fish) | — |
| TOML | `taplo` | `taplo` | — |
| YAML | `yamlls` (+ SchemaStore) | `prettierd` | — |
| Markdown | `marksman` | `prettierd` | — |
| Hyprlang | `hyprls` | — | — |
| QML | `qmlls` **(system, not Mason)** | `~/.local/bin/qmlformat-stdin` (custom conform formatter) | qmlls |

Exceptions to Mason:
- `qmlls` comes from `qt6-declarative`, with lspconfig pointed at `/usr/lib/qt6/bin/qmlls`. Verify the path during implementation.
- `rustfmt` and `fish_indent` come from their toolchains.

### Treesitter
`nvim-treesitter` (main branch, needs `tree-sitter-cli`) with parsers for
all languages above plus `qmljs`, `hyprlang`, `regex`, `vim`, `vimdoc`,
`gitcommit`, `diff`. Highlight and indent on.
Plus `nvim-treesitter-textobjects` (`af/if` function, `ac/ic` class, `aa/ia`
argument, `]f [f` / `]c [c` motions) and `nvim-treesitter-context` (sticky header, max 3 lines).

### Formatting
- **conform.nvim**, **format on save** (timeout 1000 ms, `lsp_format = "fallback"`).
- prettierd respects each project's own `prettier.config.js` / `.prettierrc`.
- `<leader>uf` toggles format-on-save (global), `<leader>uF` toggles it for the current buffer; `<leader>cf` formats manually.

### Completion
- **blink.cmp**: sources LSP, path, snippets (friendly-snippets), buffer; signature help on; ghost text off; docs popup auto-shows.
- **VSCode-style keys**: `<Tab>` / `<CR>` accept, `<C-n>/<C-p>` or arrows to select, `<C-Space>` to open, `<C-e>` to close. `<Tab>` falls back to snippet jump / normal tab.

### Diagnostics
Virtual text on (current line only), rounded float on `<leader>cd`, signs with
nerd-font icons, `]d [d` to navigate.

---

## 4. Git & Claude Code review

Claude Code runs in a **separate kitty window** (Hyprland tiled next to nvim).

| Piece | Purpose |
|---|---|
| **autoread + checktime** | `autoread` on; `checktime` on `FocusGained`, `BufEnter`, `CursorHold`, so files Claude writes reload automatically |
| **gitsigns.nvim** | gutter marks for changed lines; `]h [h` next/prev hunk; `<leader>gs/gr/gp` stage/reset/preview hunk; `<leader>gb` blame line |
| **diffview.nvim** | `<leader>gd` = "what changed since last commit" (side-by-side, file list); `<leader>gh` file history; `q` closes |
| **claudecode.nvim** | IDE mode: Claude (connected via `/ide` from the other window) sees current file/selection; proposed edits open as a **diff in nvim to accept/reject before writing**. Keys: `<leader>as` send selection, `<leader>aa` accept diff, `<leader>ad` deny diff. Terminal provider disabled/external, since Claude stays in its own kitty window |
| **lazygit** (snacks.lazygit) | `<leader>gg` full git TUI in a float |

---

## 5. UI & navigation

| Plugin | Role / config |
|---|---|
| **snacks.nvim** | `picker`, `explorer`, `dashboard`, `notifier`, `lazygit`, `bigfile`, `quickfile`, `indent` (scope guides), `input`, `words` (highlight references). No noice, no snacks.terminal |
| **lualine** | mode, branch, diff, diagnostics, filename, filetype, LSP name, location; wallust theme (§2); globalstatus |
| **bufferline** | buffer tabs on top, LSP diagnostic badges, offset for explorer sidebar; `<S-h>/<S-l>` prev/next, `<leader>bd` close |
| **which-key** | `helix` preset, group names for every `<leader>` prefix |
| **dashboard** | logo header (wallust accent), actions: find file, recent, grep, restore session, lazy, config, quit |
| **snacks.explorer** | left sidebar tree, `<leader>e` toggle, git status icons, follows current file |
| **flash.nvim** | `s` jump, `S` treesitter select; `f/t` enhanced |
| **mini.pairs**, **mini.surround** | autopairs; `sa/sd/sr` surround (flash takes `s` in normal mode, mini.surround uses `gs` prefix: `gsa/gsd/gsr`) |
| **mini.ai** | extra textobjects (quotes, brackets) |
| **todo-comments** | highlight TODO/FIXME/HACK/NOTE, `<leader>st` search |
| **trouble.nvim** | `<leader>xx` diagnostics panel (VSCode "Problems"), `<leader>xt` todos |
| **persistence.nvim** | auto-save session per cwd; **manual** restore: `<leader>qs` / dashboard entry |
| **guess-indent.nvim** | detect indent per file |
| **lazydev.nvim** | Lua LSP knows the nvim API (editing this config) |

No terminal plugin in v1. DAP: nvim-dap + dap-ui + codelldb for Rust/C/C++ (`lua/plugins/dap.lua`); other adapters later.

---

## 6. Options (`lua/config/options.lua`)

- `number`, `relativenumber`, `signcolumn = "yes"`, `cursorline`
- `mouse = "a"`
- `clipboard = "unnamedplus"` (Wayland via `wl-clipboard`)
- `expandtab`, `shiftwidth = 2`, `tabstop = 2` (overridden by guess-indent / filetype)
- `undofile = true`, `swapfile = false`
- `scrolloff = 8`, `sidescrolloff = 8`, `wrap = false`
- `ignorecase`, `smartcase`, `inccommand = "split"`
- `splitright`, `splitbelow`
- `termguicolors`, `winborder = "rounded"` (0.12 global float border)
- `updatetime = 250`, `timeoutlen = 300`
- `confirm = true`, `autoread = true`
- `laststatus = 3`, `showmode = false`
- `list` with subtle `listchars` (tab `» `, trail `·`, nbsp `␣`)

---

## 7. Keymaps

### VSCode crutches
| Key | Action |
|---|---|
| `<C-s>` | save (n/i/v) |
| `<C-p>` | find files |
| `<C-S-f>` | live grep (**requires kitty unmap**, see §8) |

### Core
| Key | Action |
|---|---|
| `<C-h/j/k/l>` | move between nvim splits (Hyprland keeps SUPER binds; no cross-nav) |
| `<Esc>` | clear search highlight |
| `<A-j>/<A-k>` | move line/selection |
| `<` / `>` in visual | indent and keep selection |
| `<leader>w` / `<leader>qq` | save / quit all |

### Leader groups (which-key)
| Prefix | Group |
|---|---|
| `<leader>f` | **find**: `ff` files, `fr` recent, `fb` buffers, `fc` config files, `fp` projects |
| `<leader>s` | **search**: `sg` grep, `sw` word, `ss` symbols, `sh` help, `sk` keymaps, `st` todos, `sd` diagnostics |
| `<leader>c` | **code**: `ca` action, `cr` rename, `cf` format, `cd` line diagnostic |
| `g` (LSP) | `gd` definition, `gr` references, `gI` impl, `gy` type def, `K` hover |
| `<leader>g` | **git**: `gg` lazygit, `gd` diffview, `gh` file history, `gs/gr/gp` hunk, `gb` blame |
| `<leader>a` | **AI / Claude**: `as` send selection, `ab` add file, `aa` accept, `ad` deny |
| `<leader>b` | **buffers**: `bd` delete, `bo` close others |
| `<leader>x` | **trouble**: `xx` diagnostics, `xt` todos, `xq` quickfix |
| `<leader>u` | **ui toggles**: `uf/uF` format-on-save, `uw` wrap, `ud` diagnostics, `un` dismiss notifications |
| `<leader><space>` | smart file find |
| `]h [h` `]t [t` `]d [d` | next/prev git hunk, todo, diagnostic |
| `<leader>q` | **session / quit**: `qs` restore, `ql` restore last, `qd` don't save, `qq` quit all |
| `<leader>e` | explorer |
| `<leader>l` | Lazy, `<leader>m` Mason |

---

## 8. Changes outside this directory

| File | Change |
|---|---|
| `scripts/.config/scripts/term-theme` | also write `~/.cache/term-theme/nvim.lua` (atomic) |
| `kitty/.config/kitty/kitty.conf` | `map ctrl+shift+f no_op`; `transparent_background_colors #1e2030@0.85` |
| `fish/…/config.fish` | `set -gx EDITOR nvim`, `set -gx VISUAL nvim` |
| `~/.gitconfig` (not in dots) | `core.editor = nvim` |
| `mimeapps/.config/mimeapps.list` + `nvim/.local/share/applications/nvim-kitty.desktop` (`kitty -e nvim %F`) | `text/plain`, `text/x-*`, `application/json`, `application/x-shellscript`, etc. → nvim |
| `install-packages.sh` | `neovim tree-sitter-cli ripgrep fd lazygit wl-clipboard unzip npm go rustup qt6-declarative` (Mason needs npm, go, cargo, unzip; node comes from the installed `nodejs-lts-*`; `rustup` with stable + `rust-src clippy rustfmt`, decided 2026-12-25) |

---

## 9. Out of scope (v1)
- DAP for Python/Go/JS (debugpy, delve, js-debug). Rust/C/C++ debugging with codelldb is done (dap.lua, 2026-12-25)
- Terminal inside nvim
- Inline AI ghost-text completion
- noice.nvim
- Seamless nvim↔Hyprland window navigation
- oil.nvim

## 10. Acceptance checks
1. Fresh clone + stow + `nvim` → lazy installs plugins, Mason installs all tools, no errors in `:checkhealth`.
2. Background is transparent; kitty blur visible behind code; floats readable.
3. Change wallpaper → open nvim's borders/statusline/selection recolor within ~1 s; syntax unchanged.
4. Toggle winter mode → nvim UI switches to icy palette live.
5. Save a `.ts` file in RepairHub → formatted with the project's prettier config.
6. Claude edits a file in the other window → buffer reloads, gitsigns marks it, `<leader>gd` shows the diff; with `/ide` connected, edits appear as accept/reject diffs.
7. `<C-S-f>` opens grep (kitty no longer swallows it).
8. QML file: qmlls diagnostics + qmlformat on save.
