-- nvim-treesitter (main branch). Parsers compile with tree-sitter-cli + gcc.
local ts = require "nvim-treesitter"

ts.setup {
  install_dir = vim.fn.stdpath "data" .. "/site",
}

local ensure = {
  "bash",
  "c",
  "c_sharp",
  "css",
  "gdscript",
  "godot_resource",
  "html",
  "javascript",
  "json",
  "lua",
  "markdown",
  "python",
  "regex",
  "scss",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "yaml",
}

-- No-op for parsers already installed; asynchronous otherwise.
vim.schedule(function()
  ts.install(ensure)
end)

-- Treesitter highlighting is not enabled automatically by Neovim.
vim.api.nvim_create_autocmd("FileType", {
  callback = function(ev)
    pcall(vim.treesitter.start, ev.buf)
  end,
})

vim.treesitter.language.register("bash", "zsh")
vim.treesitter.language.register("gdscript", "gdscript3")
