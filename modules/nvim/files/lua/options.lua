require "nvchad.options"

-- add yours here!

-- local o = vim.o
-- o.cursorlineopt ='both' -- to enable cursorline!
-- kj

vim.diagnostic.config({
  float = { border = "rounded" },
})

vim.api.nvim_set_hl(0, "DapBreakpoint", {
  fg = "#f38ba8",
})

vim.api.nvim_set_hl(0, "DapBreakpointRejected", {
  fg = "#f38ba8",
})

vim.api.nvim_set_hl(0, "DapStopped", {
  fg = "#a6e3a1",
})

vim.fn.sign_define("DapBreakpoint", {
  text = "●",
  texthl = "DapBreakpoint",
})

vim.fn.sign_define("DapBreakpointRejected", {
  text = "R",
  texthl = "DapBreakpointRejected",
})

vim.fn.sign_define("DapStopped", {
  text = "▶",
  texthl = "DapStopped",
})

local mt = require "mt"
vim.g.notifications = mt.notifications == true
vim.o.relativenumber = mt.relativenumber ~= false
