local map = vim.keymap.set

-- Muscle memory from the old config.
map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>", { desc = "Exit insert mode" })

-- Buffers
map("n", "<leader>bn", "<cmd>bnext<cr>", { desc = "Buffer next" })
map("n", "<leader>bp", "<cmd>bprevious<cr>", { desc = "Buffer prev" })
map("n", "<leader>bd", "<cmd>bdelete<cr>", { desc = "Buffer delete" })
map("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Buffer next" })
map("n", "<S-h>", "<cmd>bprevious<cr>", { desc = "Buffer prev" })

-- Windows
map("n", "<C-h>", "<C-w>h", { desc = "Window left" })
map("n", "<C-j>", "<C-w>j", { desc = "Window down" })
map("n", "<C-k>", "<C-w>k", { desc = "Window up" })
map("n", "<C-l>", "<C-w>l", { desc = "Window right" })
map("n", "<C-Up>", "<cmd>resize +2<cr>", { desc = "Grow window" })
map("n", "<C-Down>", "<cmd>resize -2<cr>", { desc = "Shrink window" })

-- Move lines / keep selection
map("v", "J", ":m '>+1<cr>gv=gv", { desc = "Move selection down" })
map("v", "K", ":m '<-2<cr>gv=gv", { desc = "Move selection up" })

-- Saves
map("n", "<leader>w", "<cmd>write<cr>", { desc = "Save" })
map("n", "<leader>q", "<cmd>quit<cr>", { desc = "Quit" })

-- Diagnostics
map("n", "gl", vim.diagnostic.open_float, { desc = "Line diagnostics" })
map("n", "[d", function()
  vim.diagnostic.jump { count = -1 }
end, { desc = "Prev diagnostic" })
map("n", "]d", function()
  vim.diagnostic.jump { count = 1 }
end, { desc = "Next diagnostic" })

-- LSP (buffer-local maps are set in plugins/lsp.lua on_attach)
map("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "Code action" })
map("n", "<leader>rn", vim.lsp.buf.rename, { desc = "Rename symbol" })
map("n", "<leader>cf", function()
  require("plugins.conform").format()
end, { desc = "Format buffer" })
