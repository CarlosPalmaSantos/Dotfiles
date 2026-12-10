-- Claude Code integration (WebSocket bridge, diffs inside Neovim).
-- Loaded after startup so it never delays the first screen.
local function setup()
  if vim.fn.executable "claude" == 0 then
    vim.notify("claudecode.nvim: `claude` CLI not found in PATH", vim.log.levels.WARN)
    return
  end
  require("claudecode").setup {
    terminal = { split_side = "right" },
    auto_start = true,
  }
end

vim.schedule(setup)
