# Neovim config (vim.pack)

Config for Neovim 0.12+ built on the native plugin manager: no lazy.nvim, no
Mason, no external bootstrap. Plugins are installed by `vim.pack.add()` on first
run and pinned in `nvim-pack-lock.json` (commit that file).

```
init.lua
lua/config/options.lua     editor options, providers off
lua/config/keymaps.lua     global mappings
lua/config/cheatsheet.lua  floating keyboard shortcuts reference
lua/config/autocmds.lua    yank highlight, autoread, cursor restore, filetypes
lua/plugins/spec.lua       every plugin + build hooks (vim.pack)
lua/plugins/ui.lua         catppuccin mocha, lualine, which-key
lua/plugins/snacks.lua     explorer, picker, terminal, lazygit
lua/plugins/treesitter.lua nvim-treesitter main + parsers
lua/plugins/lsp.lua        native vim.lsp.config / vim.lsp.enable
lua/plugins/completion.lua blink.cmp (setup on InsertEnter)
lua/plugins/conform.lua    format on save (setup on first save)
lua/plugins/gitsigns.lua   hunk signs (setup on first buffer read)
lua/plugins/claude.lua     claudecode.nvim (after startup)
```

## Requirements

- Neovim 0.12+ (`vim.pack` is native there)
- `git`, `ripgrep`, `fd`, `lazygit`, `gcc`, `make`, `nodejs`, `npm`
- `tree-sitter-cli` (0.26.1+), `tar`, `curl`
- Rust toolchain (`cargo`) to build blink.cmp's fuzzy matcher
- `claude` CLI for the Claude Code integration (optional)
- A Nerd Font

### System packages

```
sudo pacman -S --needed git ripgrep fd lazygit gcc make nodejs npm \
  rust tree-sitter-cli jq unzip \
  lua-language-server typescript-language-server pyright ruff stylua \
  prettier tailwindcss-language-server zls
```

AUR:

```
yay -S --needed vscode-langservers-extracted omnisharp-roslyn csharpier csharp-ls
```

Angular:

```
npm install -g @angular/language-server @angular/language-service
```

Claude Code: https://docs.claude.com/en/docs/claude-code/setup

## First run

```
nvim
```

`vim.pack.add()` clones anything missing. Then:

- `:checkhealth` — sanity check
- `:TSUpdate` — (re)build tree-sitter parsers
- `vim.pack.update()` — review and apply plugin updates

### Rebuild blink.cmp's fuzzy matcher

The `PackChanged` hook only runs on install/update. After installing `rust`:

```
cd ~/.local/share/nvim/site/pack/core/opt/blink.cmp && cargo build --release
```

Until then blink.cmp silently uses its Lua matcher.

## Notes

- LSP servers are detected at startup; if a binary is missing it is simply not
  enabled (OmniSharp falls back to `csharp-ls`).
- `angularls` uses `node_modules` under the current working directory, so start
  Neovim from the project root.
- blink.cmp is pinned to `1.*`; `cargo build --release` runs from the
  `PackChanged` hook after install/update.

## Atajos de teclado

- `Espacio + ?` — abrir la chuleta flotante de atajos.
- `:Cheatsheet` — abrir la misma chuleta desde el modo comando.
- `q` o `Esc` — cerrar la chuleta.
