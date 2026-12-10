-- LSP via the native API. Servers come from the system (pacman/AUR/npm), not Mason.
local capabilities = require("plugins.completion").capabilities()

local function exe(names)
  for _, name in ipairs(names) do
    local path = vim.fn.exepath(name)
    if path ~= "" then
      return path
    end
  end
end

vim.lsp.config("*", {
  capabilities = capabilities,
})

-- Shared server settings.
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      diagnostics = { globals = { "vim" } },
      workspace = { checkThirdParty = false },
      telemetry = { enable = false },
    },
  },
})

vim.lsp.config("pyright", {
  settings = {
    python = {
      analysis = {
        autoSearchPaths = true,
        useLibraryCodeForTypes = true,
        diagnosticMode = "openFilesOnly",
      },
    },
  },
})

-- C#: OmniSharp for Unity/Godot projects, csharp-ls as fallback.
local omnisharp = exe { "OmniSharp", "/opt/omnisharp-roslyn/OmniSharp", "/usr/lib/omnisharp-roslyn/OmniSharp" }
if omnisharp then
  vim.lsp.config("omnisharp", {
    cmd = { omnisharp, "--languageserver", "--hostPID", tostring(vim.fn.getpid()) },
    settings = {
      RoslynExtensionsOptions = {
        EnableAnalyzersSupport = true,
        EnableImportCompletion = true,
        AnalyzeOpenDocumentsOnly = true,
      },
      FormattingOptions = { EnableEditorConfigSupport = true },
    },
  })
end

-- Angular needs the project's own TypeScript install plus its templates.
local ngserver = exe { "ngserver" }
if ngserver then
  vim.lsp.config("angularls", {
    cmd = {
      ngserver,
      "--stdio",
      "--tsProbeLocations",
      vim.fn.getcwd() .. "/node_modules",
      "--ngProbeLocations",
      vim.fn.getcwd() .. "/node_modules",
    },
    root_markers = { "angular.json", "nx.json", "project.json", "package.json", ".git" },
  })
end

-- Server name -> executable it needs. Missing servers stay off, so a half
-- installed machine never spams spawn errors.
local servers = {
  lua_ls = "lua-language-server",
  ts_ls = "typescript-language-server",
  eslint = "vscode-eslint-language-server",
  html = "vscode-html-language-server",
  cssls = "vscode-css-language-server",
  jsonls = "vscode-json-language-server",
  tailwindcss = "tailwindcss-language-server",
  pyright = "pyright-langserver",
  ruff = "ruff",
  clangd = "clangd",
  zls = "zls",
}

local enabled = {}
for name, binary in pairs(servers) do
  if exe { binary } then
    table.insert(enabled, name)
  end
end

if omnisharp then
  table.insert(enabled, "omnisharp")
end
if exe { "csharp-ls" } then
  table.insert(enabled, "csharp_ls")
end
if ngserver then
  table.insert(enabled, "angularls")
end

vim.lsp.enable(enabled)
