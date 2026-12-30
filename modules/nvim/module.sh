# shellcheck shell=bash
DESC[nvim]="Neovim and its config"
DEFAULT[nvim]=1
NVIM_LOCAL="$HOME/.config/maginconfig/nvim.lua" # read by lua/mt.lua

detect_nvim() { [[ $HOME/.config/nvim -ef $ROOT_DIR/modules/nvim/files ]]; }

do_nvim() {
  pkg git neovim ripgrep unzip base-devel
  link modules/nvim/files "$HOME/.config/nvim"
  local plugins="$HOME/.local/share/nvim/lazy"
  if ((REINSTALL)) && [[ -d $plugins ]]; then
    run mv "$plugins" "$plugins.bak-$STAMP"
  fi
  if ((UPDATING || REINSTALL)); then
    info "Installing and updating Neovim plugins"
    run nvim --headless "+Lazy! sync" +qa
  fi
  install_servers
}

# The language servers and debuggers the config turns on, installed with Mason
install_servers() {
  local want=(html-lsp css-lsp json-lsp eslint-lsp tailwindcss-language-server
    typescript-language-server dockerfile-language-server
    docker-compose-language-service clangd js-debug-adapter)
  if command -v dotnet >/dev/null 2>&1; then want+=(csharp-language-server netcoredbg); fi
  if command -v zig >/dev/null 2>&1; then want+=(zls); fi

  local missing=() p
  for p in "${want[@]}"; do
    [[ -d $HOME/.local/share/nvim/mason/packages/$p ]] || missing+=("$p")
  done
  ((${#missing[@]})) || return 0

  # Most of them come from npm, which may only exist through nvm
  if ! command -v npm >/dev/null 2>&1 && [[ -r /usr/share/nvm/init-nvm.sh ]]; then
    set +eu # nvm is not written for "set -eu"
    source /usr/share/nvm/init-nvm.sh
    set -eu
  fi
  command -v npm >/dev/null 2>&1 || warn "No npm: tick the node module to get the web servers."

  info "Installing language servers: ${missing[*]}"
  run nvim --headless "+Lazy! install" +qa
  run nvim --headless "+MasonInstall ${missing[*]}" +qa ||
    warn "Some servers failed: open nvim and look at :MasonLog"
}

files_nvim() {
  echo "$ROOT_DIR/modules/nvim/files/lua/options.lua"
  echo "$ROOT_DIR/modules/nvim/files/lua/mappings.lua"
  echo "$ROOT_DIR/modules/nvim/files/lua/chadrc.lua"
}

settings_nvim() {
  echo "theme|Colour theme"
  echo "notifications|Notifications"
  echo "format_on_save|Format on save"
  echo "relativenumber|Relative line numbers"
}

choices_nvim() {
  case $1 in
    theme)
      local dir="$HOME/.local/share/nvim/lazy/base46/lua/base46/themes" f
      if [[ -d $dir ]]; then
        for f in "$dir"/*.lua; do
          f=${f##*/}
          echo "${f%.lua}"
        done
      else
        echo catppuccin
      fi
      ;;
    notifications) printf '%s\n' off on ;;
    *) printf '%s\n' on off ;;
  esac
}

get_nvim() {
  case $1 in
    theme) conf_get nvim theme catppuccin ;;
    notifications) conf_get nvim notifications off ;;
    *) conf_get nvim "$1" on ;;
  esac
}

lua_bool() { [[ $1 == on ]] && echo true || echo false; }

set_nvim() {
  conf_set nvim "$1" "$2"
  write_file "$NVIM_LOCAL" "-- Written by maginconfig
return {
  theme = \"$(get_nvim theme)\",
  notifications = $(lua_bool "$(get_nvim notifications)"),
  format_on_save = $(lua_bool "$(get_nvim format_on_save)"),
  relativenumber = $(lua_bool "$(get_nvim relativenumber)"),
}"
  # NvChad caches the compiled colours
  if [[ $1 == theme ]]; then
    run nvim --headless -c 'lua require("base46").load_all_highlights()' -c qa
  fi
  info "Restart nvim to see it."
}
