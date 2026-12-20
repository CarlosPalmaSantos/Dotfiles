-- Autocompletion. Module is required early only to hand LSP its capabilities;
-- the heavy setup runs on first insert/cmdline entry.
local M = {}

function M.capabilities()
  return require("blink.cmp").get_lsp_capabilities()
end

local function setup()
  require("blink.cmp").setup {
    keymap = {
      preset = "default",
      ["<C-y>"] = { "accept", "fallback" },
      ["<C-n>"] = { "select_next", "fallback" },
      ["<C-p>"] = { "select_prev", "fallback" },
      ["<C-d>"] = { "show", "hide" },
    },
    appearance = { nerd_font_variant = "mono" },
    -- Use the Rust matcher when built, otherwise the Lua one without warning.
    fuzzy = { implementation = "prefer_rust" },
    completion = {
      documentation = { auto_show = true, auto_show_delay_ms = 300 },
      ghost_text = { enabled = true },
      menu = { border = "rounded" },
    },
    signature = { enabled = true, window = { border = "rounded" } },
    sources = { default = { "lsp", "path", "buffer" } },
  }
end

vim.api.nvim_create_autocmd({ "InsertEnter", "CmdlineEnter" }, {
  once = true,
  callback = setup,
})

return M
