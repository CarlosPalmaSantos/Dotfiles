# One do_<name> function per module.
# shellcheck shell=bash

# ─── Installers ──────────────────────────────────────────────────────────────
do_zsh() {
  pkg git zsh fzf bat eza starship

  # .zshrc looks in $ZDOTDIR first, then ~/.oh-my-zsh
  local omz="$HOME/.config/zsh/ohmyzsh"
  [[ -d $omz ]] || omz="$HOME/.oh-my-zsh"
  clone https://github.com/ohmyzsh/ohmyzsh.git "$omz"
  local p
  for p in zsh-users/zsh-autosuggestions zsh-users/zsh-syntax-highlighting Aloxaf/fzf-tab; do
    clone "https://github.com/$p.git" "$omz/custom/plugins/${p##*/}"
  done

  # zsh only reads ~/.zshenv until ZDOTDIR is set, so that is where it goes
  link zsh/.config/zsh/.zshenv "$HOME/.zshenv"
  link zsh/.config/zsh/.zshrc "$HOME/.config/zsh/.zshrc"
  link zsh/.config/zsh/.zprofile "$HOME/.config/zsh/.zprofile"
  link starship/.config/starship.toml "$HOME/.config/starship.toml"

  local zsh_path
  zsh_path="$(command -v zsh || echo /usr/bin/zsh)"
  if [[ "$(getent passwd "$(id -un)" | cut -d: -f7)" != */zsh ]]; then
    run chsh -s "$zsh_path"
  fi
}

do_node() {
  pkg nvm
  if ((DRY_RUN)); then
    run nvm install --lts
    return 0
  fi
  # nvm is not written for "set -eu"
  set +eu
  source /usr/share/nvm/init-nvm.sh
  if [[ "$(nvm version node)" == "N/A" ]]; then
    nvm install --lts
  else
    warn "Node $(nvm version node) is already installed."
  fi
  local rc=$?
  set -eu
  return $rc
}

do_nvim() {
  pkg git neovim ripgrep unzip base-devel
  link nvim/.config/nvim "$HOME/.config/nvim"
  if ((UPDATING)); then
    info "Updating Neovim plugins"
    run nvim --headless "+Lazy! sync" +qa
  fi
}

do_kitty() {
  pkg kitty ttf-jetbrains-mono-nerd
  install_font
  local old="$HOME/.config/kitty.bak-$STAMP" f
  link kitty/.config/kitty "$HOME/.config/kitty"
  # Files YAMI generated in the old folder move along with the new one
  for f in "$old"/yami*.conf; do
    [[ ! -f $f ]] || run cp -n "$f" "$KITTY_DIR/"
  done
  write_look
  if [[ $THEME == yami-live && ! -f $KITTY_DIR/yami.conf ]]; then
    warn "Run 'yami recolor' so YAMI writes its kitty files."
  fi
  reload_kitty
}

do_tmux() {
  pkg git tmux
  clone https://github.com/tmux-plugins/tpm.git "$HOME/.tmux/plugins/tpm"
  link tmux/tmux.conf "$HOME/.config/tmux/tmux.conf"
  info "In tmux, press Ctrl+S then Shift+I to install the plugins."
}

do_lazygit() {
  pkg lazygit
  link lazygit/config.yml "$HOME/.config/lazygit/config.yml"
}

do_bun() { pkg bun; }

do_yay() {
  if command -v yay >/dev/null 2>&1; then
    if ((UPDATING)); then run yay -Sua --noconfirm; else warn "yay is already installed."; fi
    return 0
  fi
  pkg git base-devel
  local tmp
  tmp="$(mktemp -d)"
  run git clone https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
  if ((DRY_RUN)); then
    run makepkg -si --noconfirm
  else
    (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
  fi
  rm -rf "$tmp"
}

do_kde() {
  if ! command -v kitty >/dev/null 2>&1 && ((!DRY_RUN)); then
    die "kitty is not installed: select it too, or leave kde out."
  fi
  run kwriteconfig6 --file kdeglobals --group General --key TerminalApplication kitty
  run kwriteconfig6 --file kdeglobals --group General --key TerminalService kitty.desktop
  run kwriteconfig6 --file kglobalshortcutsrc --group org.kde.konsole.desktop --key _launch "none,none,Konsole"
  run kwriteconfig6 --file kglobalshortcutsrc --group kitty-shortcut.desktop --key _launch "Ctrl+Alt+T,none,Kitty Terminal"
  if ((DRY_RUN)); then
    run kquitapp6 kglobalaccel
  else
    kquitapp6 kglobalaccel || true
    kglobalaccel6 >/dev/null 2>&1 &
  fi
}
