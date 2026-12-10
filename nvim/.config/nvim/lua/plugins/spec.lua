-- Every plugin in the config, installed by vim.pack on first run.
-- Versions are pinned in nvim-pack-lock.json (commit that file).
local gh = function(repo)
  return "https://github.com/" .. repo
end

local specs = {
  { src = gh "catppuccin/nvim", name = "catppuccin" },
  gh "nvim-lualine/lualine.nvim",
  gh "nvim-mini/mini.icons",
  gh "folke/which-key.nvim",
  gh "folke/snacks.nvim",
  gh "lewis6991/gitsigns.nvim",
  gh "nvim-treesitter/nvim-treesitter",
  { src = gh "saghen/blink.cmp", version = vim.version.range "1" },
  gh "neovim/nvim-lspconfig",
  gh "stevearc/conform.nvim",
  gh "coder/claudecode.nvim",
}

-- blink.cmp's fuzzy matcher is a Rust module: compile it after install/update.
-- With a checked out release tag blink.cmp can also fetch a prebuilt binary.
local hooks = function(ev)
  local name, kind = ev.data.spec.name, ev.data.kind
  if name == "blink.cmp" and (kind == "install" or kind == "update") then
    if vim.fn.executable "cargo" == 1 then
      vim.system({ "cargo", "build", "--release" }, { cwd = ev.data.path }, function(res)
        if res.code ~= 0 then
          vim.notify("blink.cmp: cargo build failed\n" .. (res.stderr or ""), vim.log.levels.ERROR)
        end
      end)
    else
      vim.notify("blink.cmp: no cargo found, falling back to the Lua fuzzy matcher", vim.log.levels.WARN)
    end
  end
end

vim.api.nvim_create_autocmd("PackChanged", { callback = hooks })

vim.pack.add(specs, { confirm = false })
