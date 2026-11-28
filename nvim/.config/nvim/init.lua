-- Entry point. Order matters: options + leader first (plugins read them),
-- then lazy.nvim loads everything in lua/plugins/.
require("config.options")
require("config.keymaps")
require("config.autocmds")
require("config.lazy")
require("config.theme").setup()
