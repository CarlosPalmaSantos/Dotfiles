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

-- Buffer-local maps and per-client tweaks. (keymaps.lua expects this block.)
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("user_lsp_attach", { clear = true }),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if not client then
      return
    end

    local function bmap(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
    end
    -- Neovim 0.11+ already gives: K (hover), grr/gri/grt/gra/grn, gO, <C-s>.
    bmap("gd", vim.lsp.buf.definition, "Go to definition")
    bmap("gD", vim.lsp.buf.declaration, "Go to declaration")
    if client:supports_method "textDocument/inlayHint" then
      bmap("<leader>ch", function()
        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = ev.buf }, { bufnr = ev.buf })
      end, "Toggle inlay hints")
    end

    -- Two servers answering the same request gives duplicated popups/renames.
    if client.name == "ruff" then
      client.server_capabilities.hoverProvider = false -- pyright owns hover
    elseif client.name == "angularls" then
      client.server_capabilities.renameProvider = false -- tsc/ts_ls owns rename
    end
  end,
})

-- Shared server settings.
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      diagnostics = { globals = { "vim" } },
      workspace = {
        checkThirdParty = false,
        -- Gives lua_ls the Neovim API (completion, hover, no "undefined field").
        library = { vim.env.VIMRUNTIME, "${3rd}/luv/library" },
      },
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

-- C#: OmniSharp for Unity/Godot projects, csharp-ls only as a fallback.
-- (Both at once means duplicated diagnostics and completions.)
local omnisharp = exe { "OmniSharp", "omnisharp", "/opt/omnisharp-roslyn/OmniSharp", "/usr/lib/omnisharp-roslyn/OmniSharp" }
if omnisharp then
  vim.lsp.config("omnisharp", {
    -- Same flags as nvim-lspconfig's default, with the binary we found.
    cmd = {
      omnisharp,
      "-z",
      "--hostPID",
      tostring(vim.fn.getpid()),
      "DotNet:enablePackageRestore=false",
      "--encoding",
      "utf-8",
      "--languageserver",
    },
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

-- Angular: use lspconfig's own config. It probes the project's node_modules and
-- only starts in real Angular workspaces (angular.json / nx.json), so it will
-- not hijack plain Node/NestJS projects.
local ngserver = exe { "ngserver" }
if ngserver then
  vim.lsp.config("angularls", {
    workspace_required = true,
  })
end

-- TypeScript: TS 7 (native compiler) ships its own server (`tsc --lsp`) and no
-- longer has tsserver.js, so typescript-language-server (ts_ls) cannot start
-- with it ("Could not find a valid TypeScript installation"). Prefer `tsc` when
-- a TS >= 7 is on PATH, otherwise fall back to ts_ls (needs typescript < 7).
local function tsc_has_lsp()
  local bin = exe { "tsc" }
  if not bin then
    return false
  end
  local out = vim.system({ bin, "--version" }, { text = true }):wait()
  local v = vim.version.parse(out.stdout or "")
  return out.code == 0 and v ~= nil and v.major >= 7
end

-- Server name -> executable it needs. Missing servers stay off, so a half
-- installed machine never spams spawn errors.
local servers = {
  lua_ls = "lua-language-server",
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
elseif exe { "csharp-ls" } then
  table.insert(enabled, "csharp_ls")
end
if ngserver then
  table.insert(enabled, "angularls")
end
if tsc_has_lsp() then
  table.insert(enabled, "tsc")
elseif exe { "typescript-language-server" } then
  table.insert(enabled, "ts_ls")
end

vim.lsp.enable(enabled)

-- :LspStatus -> what is enabled, what is running here, and what is missing.
vim.api.nvim_create_user_command("LspStatus", function()
  local lines = { "Enabled: " .. table.concat(vim.list_extend({}, enabled), ", ") }
  for _, c in ipairs(vim.lsp.get_clients { bufnr = 0 }) do
    table.insert(lines, ("Attached: %s (root: %s)"):format(c.name, c.root_dir or "none"))
  end
  for name, binary in pairs(servers) do
    if not exe { binary } then
      table.insert(lines, ("Missing binary: %s (%s)"):format(binary, name))
    end
  end
  vim.notify(table.concat(lines, "\n"))
end, { desc = "LSP summary for the current buffer" })
