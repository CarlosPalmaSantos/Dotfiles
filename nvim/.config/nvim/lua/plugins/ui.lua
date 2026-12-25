local function quiet()
  return not vim.g.notifications
end

return {
  {
    "folke/noice.nvim",
    keys = {
      { "<leader>un", "<cmd>NotificationsToggle<cr>", desc = "Toggle notifications" },
    },
    init = function()
      vim.api.nvim_create_user_command("NotificationsToggle", function()
        vim.g.notifications = not vim.g.notifications
        vim.api.nvim_echo({ { "Notifications " .. (vim.g.notifications and "on" or "off") } }, false, {})
      end, {})
    end,
    event = "VeryLazy",
    dependencies = { "MunifTanjim/nui.nvim", "rcarriga/nvim-notify" },
    opts = {
      -- Notifications are off by default (errors still show); <leader>un or
      -- :NotificationsToggle turns them on. When on, they are small text in the
      -- bottom-right corner.
      routes = {
        {
          filter = { event = "notify", ["not"] = { kind = "error" }, cond = quiet },
          opts = { skip = true },
        },
        { filter = { event = "lsp", kind = "message", cond = quiet }, opts = { skip = true } },
        {
          -- "file written" and similar; command output is left alone
          filter = { event = "msg_show", any = { { kind = "bufwrite" }, { kind = "wmsg" } }, cond = quiet },
          opts = { skip = true },
        },
      },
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
