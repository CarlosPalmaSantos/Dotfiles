-- Git signs in the gutter. Setup waits for the first buffer read.
local ready = false

local function setup()
  if ready then
    return
  end
  ready = true
  require("gitsigns").setup {
    signs = {
      add = { text = "│" },
      change = { text = "│" },
      delete = { text = "_" },
      topdelete = { text = "‾" },
      changedelete = { text = "~" },
      untracked = { text = "┆" },
    },
    signcolumn = true,
    current_line_blame = false,
    preview_config = { border = "rounded" },
  }

  local map = vim.keymap.set
  map("n", "]h", function()
    require("gitsigns").nav_hunk "next"
  end, { desc = "Next hunk" })
  map("n", "[h", function()
    require("gitsigns").nav_hunk "prev"
  end, { desc = "Prev hunk" })
  map("n", "<leader>gp", function()
    require("gitsigns").preview_hunk()
  end, { desc = "Preview hunk" })
  map("n", "<leader>gr", function()
    require("gitsigns").reset_hunk()
  end, { desc = "Reset hunk" })
  map("n", "<leader>gs", function()
    require("gitsigns").stage_hunk()
  end, { desc = "Stage hunk" })
  map("n", "<leader>gB", function()
    require("gitsigns").blame_line { full = true }
  end, { desc = "Blame line" })
end

vim.api.nvim_create_autocmd("BufReadPost", { callback = setup })
