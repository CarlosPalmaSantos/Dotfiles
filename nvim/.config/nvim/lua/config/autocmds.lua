local group = vim.api.nvim_create_augroup("user_autocmds", { clear = true })

-- Briefly highlight yanked text.
vim.api.nvim_create_autocmd("TextYankPost", {
  group = group,
  callback = function()
    vim.hl.on_yank { timeout = 120 }
  end,
})

-- Reload files changed outside Neovim (opencode/claude edits them).
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold" }, {
  group = group,
  command = "checktime",
})

-- Restore the last cursor position.
vim.api.nvim_create_autocmd("BufReadPost", {
  group = group,
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    local line_count = vim.api.nvim_buf_line_count(ev.buf)
    if mark[1] > 0 and mark[1] <= line_count then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Godot scene/resource files share the C# toolchain.
vim.filetype.add {
  extension = {
    tscn = "gdresource",
    tres = "gdresource",
    gd = "gdscript",
  },
}
