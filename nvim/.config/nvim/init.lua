-- Neovim 0.12+ config: vim.pack (native plugin manager), no external deps.
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Cache compiled Lua modules on startup.
vim.loader.enable()

require "config.options"
require "config.keymaps"
require "config.cheatsheet"
require "config.autocmds"

-- Installs (or loads from disk) every plugin and registers build hooks.
require "plugins.spec"

-- Startup cost is kept low: only what the first screen needs is set up here.
require "plugins.ui"
require "plugins.snacks"
require "plugins.treesitter"
require "plugins.lsp"

-- Deferred: blink.cmp (InsertEnter), conform (BufWritePre), gitsigns
-- (BufReadPost), claudecode (after startup). See each module.
require "plugins.completion"
require "plugins.conform"
require "plugins.gitsigns"
require "plugins.claude"
