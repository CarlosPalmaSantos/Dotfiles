return {
  "stevearc/conform.nvim",
  -- Without an event the plugin stays lazy forever and format_on_save never runs.
  event = "BufWritePre",
  cmd = "ConformInfo",
  opts = require "configs.conform",
}
