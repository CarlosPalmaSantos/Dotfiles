local opt = vim.opt

-- Providers we do not use.
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_node_provider = 0
vim.g.loaded_python3_provider = 0

-- Built-in plugins we do not use.
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
vim.g.loaded_gzip = 1
vim.g.loaded_tar = 1
vim.g.loaded_tarPlugin = 1
vim.g.loaded_zip = 1
vim.g.loaded_zipPlugin = 1
vim.g.loaded_tohtml = 1
vim.g.loaded_2html_plugin = 1

-- dotnet global tools (csharpier) are often missing from PATH when Neovim is
-- started outside a login shell.
local dotnet_tools = vim.fs.joinpath(vim.env.HOME, ".dotnet/tools")
if vim.fn.isdirectory(dotnet_tools) == 1 and not vim.env.PATH:find(dotnet_tools, 1, true) then
  vim.env.PATH = dotnet_tools .. ":" .. vim.env.PATH
end

opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.cursorline = true
opt.termguicolors = true
opt.mouse = "a"
opt.clipboard = "unnamedplus"

opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.softtabstop = 2
opt.smartindent = true
opt.breakindent = true

opt.wrap = false
opt.scrolloff = 4
opt.sidescrolloff = 8
opt.splitright = true
opt.splitbelow = true

opt.ignorecase = true
opt.smartcase = true
opt.incsearch = true
opt.hlsearch = false

opt.updatetime = 250
opt.timeoutlen = 400
opt.undofile = true
opt.swapfile = false
opt.backup = false

opt.laststatus = 3
opt.showmode = false
opt.pumheight = 12
opt.completeopt = { "menuone", "noselect" }
opt.winborder = "rounded"
opt.fillchars = { eob = " " }

vim.diagnostic.config {
  virtual_text = { spacing = 2, source = "if_many" },
  severity_sort = true,
  float = { border = "rounded", source = true },
  jump = { float = true },
  signs = {
    text = {
      -- Nerd Font glyphs (nf-fa-*), built from codepoints so they survive any editor.
      [vim.diagnostic.severity.ERROR] = vim.fn.nr2char(0xf057),
      [vim.diagnostic.severity.WARN] = vim.fn.nr2char(0xf071),
      [vim.diagnostic.severity.INFO] = vim.fn.nr2char(0xf05a),
      [vim.diagnostic.severity.HINT] = vim.fn.nr2char(0xf0eb),
    },
  },
}
