# Shared settings, helpers and the saved module list.
# shellcheck shell=bash

# ─── Components ──────────────────────────────────────────────────────────────
IDS=(yay zsh node nvim kitty tmux lazygit bun kde)
declare -A DESC=(
  [zsh]="Zsh, Oh My Zsh, plugins, starship, fzf, eza, bat"
  [node]="nvm and Node LTS"
  [nvim]="Neovim and its config"
  [kitty]="Kitty terminal and its config"
  [tmux]="tmux, its plugin manager and config"
  [lazygit]="lazygit and its config"
  [bun]="Bun runtime"
  [yay]="yay AUR helper"
  [kde]="KDE: kitty as default terminal, Ctrl+Alt+T"
)
# DEFAULT is the --all set; ON is what is ticked right now
declare -A ON=([zsh]=1 [node]=1 [nvim]=1 [kitty]=1 [tmux]=1 [lazygit]=1 [bun]=0 [yay]=0 [kde]=0)
# The KDE entry only exists on machines that have KDE Plasma
if command -v plasmashell >/dev/null 2>&1 && command -v kwriteconfig6 >/dev/null 2>&1; then
  ON[kde]=1
else
  unset 'IDS[-1]' # kde is last in the list
fi

# ─── Helpers ─────────────────────────────────────────────────────────────────
info() { printf '\e[34m>> %s\e[0m\n' "$*"; }
warn() { printf '\e[33m>> %s\e[0m\n' "$*"; }
die() { printf '\e[31m>> ERROR: %s\e[0m\n' "$*" >&2; exit 1; }

run() {
  if ((DRY_RUN)); then printf '   would run: %s\n' "$*"; else "$@"; fi
}

# Install the packages that are missing. Upgrades the system first, once,
# because Arch does not support partial upgrades.
pkg() {
  local missing=() p
  for p in "$@"; do
    pacman -Qq "$p" >/dev/null 2>&1 || missing+=("$p")
  done
  ((${#missing[@]})) || return 0
  if [[ ! -e $SYNC_FLAG ]]; then
    run sudo pacman -Syu --noconfirm
    : >"$SYNC_FLAG" # a file, because each component runs in a subshell
  fi
  run sudo pacman -S --needed --noconfirm "${missing[@]}"
}

clone() { # url destination
  if [[ -d $2/.git ]] && ((UPDATING)); then
    info "Updating $2"
    run git -C "$2" pull --ff-only --quiet
  elif [[ -d $2 ]]; then
    warn "Already there: $2"
  else
    run git clone --depth=1 "$1" "$2"
  fi
}

# Symlink a repo file or folder into place, backing up whatever is there.
link() { # path-in-repo destination
  local src="$ROOT_DIR/$1" dest="$2"
  if [[ $dest -ef $src ]]; then
    warn "Already linked: $dest"
    return 0
  fi
  if [[ -e $dest || -L $dest ]]; then
    warn "Backing up $dest to $dest.bak-$STAMP"
    run mv "$dest" "$dest.bak-$STAMP"
  fi
  run mkdir -p "$(dirname "$dest")"
  run ln -s "$src" "$dest"
}

# ─── Saved modules ───────────────────────────────────────────────────────────
STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/maginthemer/modules"

# Without a saved list (first run), recognise what is already set up from the links
detect_modules() {
  local id
  for id in "${IDS[@]}"; do
    case $id in
      zsh) [[ $HOME/.config/zsh/.zshrc -ef $ROOT_DIR/zsh/.config/zsh/.zshrc ]] ;;
      nvim) [[ $HOME/.config/nvim -ef $ROOT_DIR/nvim/.config/nvim ]] ;;
      kitty) [[ $HOME/.config/kitty -ef $KITTY_DIR ]] ;;
      tmux) [[ $HOME/.config/tmux/tmux.conf -ef $ROOT_DIR/tmux/tmux.conf ]] ;;
      lazygit) [[ $HOME/.config/lazygit/config.yml -ef $ROOT_DIR/lazygit/config.yml ]] ;;
      node) [[ -r /usr/share/nvm/init-nvm.sh ]] ;;
      bun | yay) command -v "$id" >/dev/null 2>&1 ;;
      *) false ;;
    esac && echo "$id"
  done
  return 0
}

saved_modules() {
  if [[ -f $STATE_FILE ]]; then cat "$STATE_FILE"; else detect_modules; fi
}

save_modules() { # id...
  ((!DRY_RUN)) || return 0
  mkdir -p "$(dirname "$STATE_FILE")"
  if (($#)); then printf '%s\n' "$@" | sort -u >"$STATE_FILE"; else : >"$STATE_FILE"; fi
}
