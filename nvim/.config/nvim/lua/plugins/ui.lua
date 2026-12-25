return {
  {
    "folke/noice.nvim",
    event = "VeryLazy",
    dependencies = { "MunifTanjim/nui.nvim", "rcarriga/nvim-notify" },
    opts = {
      -- Notifications as small text in the bottom-right corner, not boxes.
      -- Full history stays available with :Noice.
      notify = { view = "mini" },
      messages = { view = "mini", view_warn = "mini", view_error = "mini" },
      lsp = {
        message = { view = "mini" },
        progress = { enabled = false },
        signature = { enabled = false },
        hover = {
          enabled = true,
          opts = { border = "rounded" },
        },
        override = {
          ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
          ["vim.lsp.util.set_editing_helper"] = true,
          ["toml.lsp.util.stylize_markdown"] = true,
        },
      },
      presets = {
        command_palette = true,
        long_message_to_split = true,
        lsp_doc_border = true,
      },
    },
  },
  {
    "NvChad/nvim-colorizer.lua",
    opts = {
      user_default_options = {
        tailwind = true,
        mode = "background",
      },
    },
  },
  {
    "nvim-telescope/telescope-ui-select.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-telescope/telescope.nvim" },
    config = function()
      -- Le decimos a telescope que cargue la extensión una vez instalado
      require("telescope").load_extension "ui-select"
    end,
  },
}
