local options = {
  formatters_by_ft = {
    lua = { "stylua" },
    javascript = { "prettier" },
    typescript = { "prettier" },
    javascriptreact = { "prettier" },
    typescriptreact = { "prettier" },
    json = { "jq" },
    css = { "prettier" },
    scss = { "prettier" },
    jsonc = { "prettier" },
    yaml = { "prettier" },
    markdown = { "prettier" },
    html = { "prettier" },
    csharp = { "csharpier" },
    zig = { "zigfmt" },
  },

  -- "maginthemer config nvim" can turn this off
  format_on_save = require("mt").format_on_save ~= false and {
    -- These options will be passed to conform.format()
    timeout_ms = 1000,
    lsp_fallback = true,
  } or nil,
}

return options
