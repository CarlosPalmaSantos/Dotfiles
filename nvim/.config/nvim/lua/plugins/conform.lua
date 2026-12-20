-- Format on save + manual format. Setup is deferred to the first save.
local M = {}

local opts = {
  formatters_by_ft = {
    lua = { "stylua" },
    javascript = { "prettier" },
    javascriptreact = { "prettier" },
    typescript = { "prettier" },
    typescriptreact = { "prettier" },
    html = { "prettier" },
    css = { "prettier" },
    scss = { "prettier" },
    json = { "prettier" },
    jsonc = { "prettier" },
    yaml = { "prettier" },
    markdown = { "prettier" },
    python = { "ruff_fix", "ruff_format" },
    csharp = { "csharpier" },
  },
  format_on_save = {
    timeout_ms = 1000,
    lsp_format = "fallback",
  },
}

local ready = false

local function ensure()
  if ready then
    return
  end
  ready = true
  require("conform").setup(opts)
end

-- conform's format_on_save autocmd is created by setup(). Creating it from
-- inside BufWritePre is too late for that same save (the first save was never
-- formatted), so set up when a file is opened instead.
vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile", "BufWritePre" }, {
  callback = function()
    ensure()
  end,
})

function M.format()
  ensure()
  require("conform").format { lsp_format = "fallback", timeout_ms = 1000 }
end

return M
