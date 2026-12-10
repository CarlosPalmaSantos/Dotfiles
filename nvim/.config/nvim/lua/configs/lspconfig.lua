local nv_configs = require "nvchad.configs.lspconfig"

-- 1. Servidores genéricos
local servers = {
  "html",
  "cssls",
  "tailwindcss",
  "ts_ls",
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

local all_servers = vim.list_extend({}, servers)
table.insert(all_servers, "csharp_ls")
table.insert(all_servers, "zls")

vim.lsp.enable(all_servers)
