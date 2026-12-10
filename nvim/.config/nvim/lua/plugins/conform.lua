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

-- conform's own format_on_save autocmd only exists after setup, so trigger the
-- first save manually and let conform handle the rest.
vim.api.nvim_create_autocmd("BufWritePre", {
  callback = function()
    ensure()
  end,
})

function M.format()
  ensure()
  require("conform").format { lsp_format = "fallback", timeout_ms = 1000 }
end

return M
