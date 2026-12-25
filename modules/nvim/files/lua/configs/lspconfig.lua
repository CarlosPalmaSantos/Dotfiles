local nv_configs = require "nvchad.configs.lspconfig"

-- 1. Servidores genéricos
local servers = {
  "html",
  "cssls",
  "tailwindcss",
  "eslint",
  "dockerls",
  "docker_compose_language_service",
  "jsonls",
  "clangd",
}

for _, lsp in ipairs(servers) do
  vim.lsp.config[lsp] = {
    on_attach = nv_configs.on_attach,
    on_init = nv_configs.on_init,
    capabilities = nv_configs.capabilities,
  }
end

vim.lsp.config["csharp_ls"] = {
  on_attach = nv_configs.on_attach,
  on_init = nv_configs.on_init,
  capabilities = nv_configs.capabilities,
  -- Reemplaza a lspconfig.util.root_pattern:
  root_markers = { "*.sln", "*.csproj", ".git" },
  init_options = {
    AutomaticWorkspaceInit = true,
  },
}

vim.lsp.config["zls"] = {
  on_attach = nv_configs.on_attach,
  on_init = nv_configs.on_init,
  capabilities = nv_configs.capabilities,
  settings = {
    zls = {
      enable_build_on_save = true,
      build_on_save_step = "check",
    },
  },
}

-- TypeScript: TS 7 (native compiler) has no tsserver.js, so ts_ls cannot start
-- with it. Use `tsc --lsp` when a TS >= 7 is on PATH, ts_ls otherwise.
local function tsc_has_lsp()
  local bin = vim.fn.exepath "tsc"
  if bin == "" then
    return false
  end
  local ok, out = pcall(function()
    return vim.system({ bin, "--version" }, { text = true }):wait()
  end)
  local v = ok and out.code == 0 and vim.version.parse(out.stdout or "") or nil
  return v ~= nil and v.major >= 7
end

local ts_server = tsc_has_lsp() and "tsc" or "ts_ls"
local ts_filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" }
if ts_server == "tsc" then
  -- Defined here because older nvim-lspconfig checkouts ship no lsp/tsc.lua.
  vim.lsp.config["tsc"] = {
    cmd = { "tsc", "--lsp", "--stdio" },
    filetypes = ts_filetypes,
    -- Lock files (any package manager, bun included) mark the project root.
    root_markers = { { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock" }, { "tsconfig.json", "jsconfig.json", "package.json", ".git" } },
    workspace_required = false,
    on_attach = nv_configs.on_attach,
    on_init = nv_configs.on_init,
    capabilities = nv_configs.capabilities,
  }
else
  vim.lsp.config["ts_ls"] = {
    on_attach = nv_configs.on_attach,
    on_init = nv_configs.on_init,
    capabilities = nv_configs.capabilities,
  }
end

local all_servers = vim.list_extend({}, servers)
table.insert(all_servers, ts_server)
table.insert(all_servers, "csharp_ls")
table.insert(all_servers, "zls")

vim.lsp.enable(all_servers)
