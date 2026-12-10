-- Theme, statusline and key hints. Cheap enough for startup.
require("catppuccin").setup {
  flavour = "mocha",
  transparent_background = false,
  styles = {
    comments = { "italic" },
    conditionals = { "italic" },
  },
  integrations = {
    blink_cmp = true,
    gitsigns = true,
    lualine = false, -- lualine's own theme is used below
    native_lsp = { enabled = true },
    snacks = true,
    treesitter = true,
    which_key = true,
  },
}
vim.cmd.colorscheme "catppuccin"

-- Icons (filetypes, files, diagnostics) for snacks, lualine and friends.
require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()

require("lualine").setup {
  options = {
    theme = "auto",
    globalstatus = true,
    section_separators = "",
    component_separators = "",
  },
  sections = {
    lualine_a = { "mode" },
    lualine_b = { "branch", "diff" },
    lualine_c = { { "diagnostics" }, { "filename", path = 1 } },
    lualine_x = { "filetype" },
    lualine_y = { "progress" },
    lualine_z = { "location" },
  },
}

require("which-key").setup {
  preset = "classic",
  delay = 300,
}
require("which-key").add {
  { "<leader>b", group = "Buffers" },
  { "<leader>c", group = "Code" },
  { "<leader>f", group = "Find" },
  { "<leader>g", group = "Git" },
  { "<leader>t", group = "Terminal" },
}
