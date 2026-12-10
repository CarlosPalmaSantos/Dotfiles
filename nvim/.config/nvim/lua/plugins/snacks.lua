-- Explorer, picker, terminal and lazygit in one plugin.
require("snacks").setup {
  image = { enabled = false },
  notifier = { enabled = false },
  input = { enabled = true },
  bigfile = { enabled = true },
  quickfile = { enabled = true },
  statusline = { enabled = false },
  picker = {
    enabled = true,
    sources = {
      explorer = { hidden = true, ignored = true },
    },
  },
  explorer = { enabled = true },
  terminal = { enabled = true },
  lazygit = { enabled = true },
}

local snacks = require "snacks"
local map = vim.keymap.set

local function picker(name)
  return function()
    snacks.picker[name]()
  end
end

map("n", "<leader>e", function()
  snacks.explorer()
end, { desc = "File explorer" })
map("n", "<leader>ff", picker "files", { desc = "Find files" })
map("n", "<leader>fg", picker "grep", { desc = "Grep" })
map("n", "<leader>fb", picker "buffers", { desc = "Buffers" })
map("n", "<leader>fr", picker "recent", { desc = "Recent files" })
map("n", "<leader>fd", picker "diagnostics", { desc = "Diagnostics" })
map("n", "<leader>fs", function()
  snacks.picker.lsp_symbols()
end, { desc = "Document symbols" })
map("n", "<leader>gg", function()
  snacks.lazygit()
end, { desc = "Lazygit" })
map("n", "<leader>tt", function()
  snacks.terminal()
end, { desc = "Terminal" })
