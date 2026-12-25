#!/usr/bin/env bash
# Dotfiles installer for Arch-based systems, with a small terminal menu.
#   ./install.sh                 menu, nothing ticked: pick what you want
#   ./install.sh --all           everything that is on by default
#   ./install.sh --only zsh,nvim just those components
#   ./install.sh --all --skip tmux  everything except some
#   ./install.sh --dry-run       print what would be done, change nothing
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
DRY_RUN=0
SYNC_FLAG="${TMPDIR:-/tmp}/dotfiles-synced.$$"

# ─── Components ──────────────────────────────────────────────────────────────
IDS=(zsh node nvim kitty tmux lazygit bun yay kde)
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
  if [[ -d $2 ]]; then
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
}

do_kitty() {
  pkg kitty
  link kitty/.config/kitty "$HOME/.config/kitty"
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
    warn "yay is already installed."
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

# ─── Menu ────────────────────────────────────────────────────────────────────
restore_screen() { printf '\e[?25h\e[?1049l'; }

menu() {
  local cur=0 key rest i id mark n=${#IDS[@]}
  printf '\e[?1049h\e[?25l'
  trap restore_screen EXIT
  trap 'exit 130' INT TERM
  while true; do
    printf '\e[H\e[2J\e[1;35m  Dotfiles installer\e[0m'
    ((DRY_RUN)) && printf ' \e[33m(dry run)\e[0m'
    printf '\n\n'
    for i in "${!IDS[@]}"; do
      id=${IDS[i]}
      mark=' '
      ((ON[$id])) && mark=$'\e[32mx\e[0m'
      if ((i == cur)); then printf ' \e[36m>\e[0m '; else printf '   '; fi
      printf '[%s] %-8s \e[2m%s\e[0m\n' "$mark" "$id" "${DESC[$id]}"
    done
    printf '\n\e[2m  ↑/↓ or j/k move · space toggle · a all/none · enter install · q quit\e[0m\n'

    IFS= read -rsn1 key || exit 1
    if [[ $key == $'\e' ]]; then
      rest=''
      read -rsn2 -t 0.1 rest || true
      key+=$rest
    fi
    case $key in
      $'\e[A' | k) cur=$(((cur - 1 + n) % n)) ;;
      $'\e[B' | j) cur=$(((cur + 1) % n)) ;;
      ' ') id=${IDS[cur]}; ON[$id]=$((1 - ON[$id])) ;;
      a)
        local value=0
        for id in "${IDS[@]}"; do ((ON[$id])) || value=1; done
        for id in "${IDS[@]}"; do ON[$id]=$value; done
        ;;
      '') break ;;
      q) exit 0 ;;
    esac
  done
  restore_screen
  trap - EXIT INT TERM
}

# ─── Main ────────────────────────────────────────────────────────────────────
usage() { sed -n '2,7s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

main() {
  local interactive=1 id skipped=()
  while (($#)); do
    case $1 in
      --all) interactive=0 ;;
      --only)
        [[ -n ${2:-} ]] || die "--only needs a list, e.g. --only zsh,nvim"
        interactive=0
        for id in "${IDS[@]}"; do ON[$id]=0; done
        local wanted
        IFS=, read -ra wanted <<<"$2"
        for id in "${wanted[@]}"; do
          [[ " ${IDS[*]} " == *" $id "* ]] || die "Unknown component: $id (available: ${IDS[*]})"
          ON[$id]=1
        done
        shift
        ;;
      --skip)
        [[ -n ${2:-} ]] || die "--skip needs a list, e.g. --skip kde,tmux"
        local unwanted
        IFS=, read -ra unwanted <<<"$2"
        skipped+=("${unwanted[@]}")
        shift
        ;;
      --dry-run) DRY_RUN=1 ;;
      -h | --help) usage; return 0 ;;
      *) die "Unknown option: $1 (see --help)" ;;
    esac
    shift
  done

  # Applied last, so it works whatever the order of the options. Skipping
  # something this machine does not offer (kde) is fine.
  for id in "${skipped[@]}"; do
    [[ " ${IDS[*]} kde " == *" $id "* ]] || die "Unknown component: $id"
    ON[$id]=0
    local kept=() other
    for other in "${IDS[@]}"; do [[ $other == "$id" ]] || kept+=("$other"); done
    IDS=("${kept[@]}")
  done

  ((EUID != 0)) || die "Run as your own user, not root."
  command -v pacman >/dev/null 2>&1 || die "This installer needs pacman (Arch-based systems)."

  if ((interactive)); then
    # In the menu you opt in: nothing starts ticked (ON holds the --all set)
    for id in "${IDS[@]}"; do ON[$id]=0; done
    [[ -t 0 && -t 1 ]] || die "No terminal for the menu: use --all or --only."
    menu
  fi

  local done_ids=() failed=() rc
  rm -f "$SYNC_FLAG"
  for id in "${IDS[@]}"; do
    ((ON[$id])) || continue
    info "── $id ──"
    # A subshell keeps one failing component from stopping the rest
    set +e
    (
      set -e
      "do_$id"
    )
    rc=$?
    set -e
    if ((rc == 0)); then done_ids+=("$id"); else failed+=("$id"); fi
  done

  rm -f "$SYNC_FLAG"

  echo
  if ((${#done_ids[@]} + ${#failed[@]} == 0)); then
    warn "Nothing selected."
    return 0
  fi
  ((${#done_ids[@]} == 0)) || info "Done: ${done_ids[*]}"
  if ((${#failed[@]})); then
    die "Failed: ${failed[*]}"
  fi
}

main "$@"
