#!/usr/bin/env bash
# Dotfiles installer for Arch-based systems, with a small terminal menu.
#   ./install.sh                 menu, nothing ticked: pick what you want
#   ./install.sh --all           everything that is on by default
#   ./install.sh --only zsh,nvim just those components
#   ./install.sh --all --skip tmux  everything except some
#   ./install.sh --dry-run       print what would be done, change nothing
#   ./install.sh --only kitty --theme yami-blood --font monocraft
#   Kitty look: --theme NAME --font NAME --size N --opacity 0..1 (--list lists names)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
DRY_RUN=0
SYNC_FLAG="${TMPDIR:-/tmp}/dotfiles-synced.$$"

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
declare -A ON=([zsh]=1 [node]=1 [nvim]=1 [kitty]=1 [tmux]=1 [lazygit]=1 [bun]=0 [yay]=0 [kde]=0)
# The KDE entry only exists on machines that have KDE Plasma
if command -v plasmashell >/dev/null 2>&1 && command -v kwriteconfig6 >/dev/null 2>&1; then
  ON[kde]=1
else
  unset 'IDS[-1]' # kde is last in the list
fi

# ─── Kitty look ──────────────────────────────────────────────────────────────
KITTY_DIR="$ROOT_DIR/kitty/.config/kitty"
# Choices; "keep" leaves whatever is configured now
THEME=keep FONT=keep SIZE=keep OPACITY=keep

# name -> "family|package|source" (aur packages need yay)
FONTS=(jetbrains cascadia fantasque terminus monocraft)
declare -A FONT_INFO=(
  [jetbrains]="JetBrainsMono Nerd Font Mono|ttf-jetbrains-mono-nerd|repo"
  [cascadia]="CaskaydiaCove Nerd Font Mono|ttf-cascadia-code-nerd|repo"
  [fantasque]="FantasqueSansM Nerd Font Mono|ttf-fantasque-nerd|repo"
  [terminus]="Terminess Nerd Font Mono|ttf-terminus-nerd|repo"
  [monocraft]="Monocraft|ttf-monocraft-git|aur"
)

# Every file in themes/ is a theme, so adding one is just dropping it there
theme_names() {
  local f
  for f in "$KITTY_DIR"/themes/*.conf; do
    f=${f##*/}
    echo "${f%.conf}"
  done
  if command -v yami >/dev/null 2>&1; then echo yami-live; fi
}

# Choices are stored in local.conf, which git ignores: each device has its own
write_look() {
  [[ "$THEME$FONT$SIZE$OPACITY" != keepkeepkeepkeep ]] || return 0
  local file="$KITTY_DIR/local.conf" line theme="" font="" size="" opacity="" other=()
  if [[ -f $file ]]; then
    while IFS= read -r line; do
      case $line in
        "include themes/"* | "include yami.conf") theme=$line ;;
        "font_family "*) font=$line ;;
        "font_size "*) size=$line ;;
        "background_opacity "*) opacity=$line ;;
        "# Written by"*) ;;
        *) other+=("$line") ;;
      esac
    done <"$file"
  fi
  case $THEME in
    keep) ;;
    yami-live) theme="include yami.conf" ;;
    *) theme="include themes/$THEME.conf" ;;
  esac
  if [[ $FONT != keep ]]; then font="font_family family=\"${FONT_INFO[$FONT]%%|*}\""; fi
  if [[ $SIZE != keep ]]; then size="font_size $SIZE"; fi
  if [[ $OPACITY != keep ]]; then opacity="background_opacity $OPACITY"; fi
  local out=("# Written by install.sh; this device only")
  for line in "$theme" "$font" "$size" "$opacity" "${other[@]}"; do
    [[ -z $line ]] || out+=("$line")
  done
  if ((DRY_RUN)); then
    info "would write $file:"
    printf '     %s\n' "${out[@]}"
  else
    printf '%s\n' "${out[@]}" >"$file"
  fi
}

install_font() {
  [[ $FONT != keep ]] || return 0
  local family package source
  IFS='|' read -r family package source <<<"${FONT_INFO[$FONT]}"
  if [[ -n "$(fc-list ":family=$family" 2>/dev/null)" ]]; then
    warn "Font already installed: $family"
  elif [[ $source == repo ]]; then
    pkg "$package"
  elif command -v yay >/dev/null 2>&1; then
    run yay -S --needed --noconfirm "$package"
  else
    die "$family comes from the AUR: tick the yay module too."
  fi
}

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
  info "Press Ctrl+Shift+F5 in kitty to reload."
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

C_TITLE=$'\e[1;38;5;176m' C_SEL=$'\e[1;38;5;117m' C_OK=$'\e[38;5;114m'
C_DIM=$'\e[38;5;244m' C_OFF=$'\e[0m'

rgb() { # "#rrggbb" 38|48
  local h=${1#\#}
  printf '\e[%s;2;%d;%d;%dm' "$2" "0x${h:0:2}" "0x${h:2:2}" "0x${h:4:2}"
}

# Colour sample of a theme file
preview() {
  local file="$KITTY_DIR/themes/$1.conf" key value rest
  if [[ ! -f $file ]]; then
    case $1 in
      keep) printf '  %sLeaves your current colours alone.%s\n' "$C_DIM" "$C_OFF" ;;
      yami-live) printf '  %sFollows the palette set in YAMI, with its fonts and tabs.%s\n' "$C_DIM" "$C_OFF" ;;
    esac
    return 0
  fi
  local -A c=()
  while read -r key value rest; do
    [[ $value == \#?????? ]] && c[$key]=$value
  done <"$file"
  local bg fg i
  bg=$(rgb "${c[background]:-#000000}" 48)
  fg=$(rgb "${c[foreground]:-#ffffff}" 38)
  printf '  %s%s %-46s %s\n' "$bg" "$fg" "" "$C_OFF"
  printf '  %s %s~/dotfiles %s❯ %sgit status%-23s %s\n' "$bg" \
    "$(rgb "${c[color4]:-#5555ff}" 38)" "$(rgb "${c[cursor]:-#ffffff}" 38)" "$fg" "" "$C_OFF"
  for i in 0 8; do
    printf '  %s ' "$bg"
    local j
    for ((j = i; j < i + 8; j++)); do
      printf '%s████ ' "$(rgb "${c[color$j]:-#888888}" 38)"
    done
    printf '%6s %s\n' "" "$C_OFF"
  done
  printf '  %s%-48s%s\n' "$bg" "" "$C_OFF"
}

header() { # step title
  printf '\n  %s╭────────────────────────────────────────────────╮%s\n' "$C_TITLE" "$C_OFF"
  printf '  %s│  ◆ dotfiles installer %-25s│%s\n' "$C_TITLE" "$( ((DRY_RUN)) && echo '(dry run)')" "$C_OFF"
  printf '  %s╰────────────────────────────────────────────────╯%s\n' "$C_TITLE" "$C_OFF"
  printf '  %s%s%s  %s\n\n' "$C_DIM" "$1" "$C_OFF" "$2"
}

read_key() { # sets KEY
  local rest=''
  IFS= read -rsn1 KEY || exit 1
  if [[ $KEY == $'\e' ]]; then
    read -rsn2 -t 0.1 rest || true
    KEY+=$rest
  fi
  case $KEY in
    $'\e[A' | k) KEY=up ;;
    $'\e[B' | j) KEY=down ;;
    $'\e[C' | l | '') KEY=next ;;
    $'\e[D' | h | b | $'\e') KEY=back ;;
    ' ') KEY=space ;;
    q) exit 0 ;;
  esac
}

draw() { printf '\e[H\e[2J%s' "$1"; }

page_modules() {
  local cur=0 i id mark n=${#IDS[@]}
  while true; do
    draw "$(
      header "Step 1" "What do you want to install?"
      for i in "${!IDS[@]}"; do
        id=${IDS[i]}
        mark="${C_DIM}○"
        ((ON[$id])) && mark="${C_OK}●"
        if ((i == cur)); then printf '  %s❯%s ' "$C_SEL" "$C_OFF"; else printf '    '; fi
        printf '%s%s %-8s %s%s%s\n' "$mark" "$C_OFF" "$id" "$C_DIM" "${DESC[$id]}" "$C_OFF"
      done
      printf '\n  %s↑↓ move · space tick · a all/none · enter next · q quit%s' "$C_DIM" "$C_OFF"
    )"
    read_key
    case $KEY in
      up) cur=$(((cur - 1 + n) % n)) ;;
      down) cur=$(((cur + 1) % n)) ;;
      space) id=${IDS[cur]}; ON[$id]=$((1 - ON[$id])) ;;
      a)
        local value=0
        for id in "${IDS[@]}"; do ((ON[$id])) || value=1; done
        for id in "${IDS[@]}"; do ON[$id]=$value; done
        ;;
      next) return 0 ;;
    esac
  done
}

# Single choice. Returns 1 to go back. Sets PICK.
page_choose() { # step title current preview-function option...
  local step=$1 title=$2 current=$3 show=$4
  shift 4
  local options=("$@") cur=0 i n=$#
  for i in "${!options[@]}"; do [[ ${options[i]} != "$current" ]] || cur=$i; done
  while true; do
    draw "$(
      header "$step" "$title"
      for i in "${!options[@]}"; do
        if ((i == cur)); then
          printf '  %s❯ %s%s\n' "$C_SEL" "${options[i]}" "$C_OFF"
        else
          printf '    %s\n' "${options[i]}"
        fi
      done
      echo
      [[ -z $show ]] || "$show" "${options[cur]}"
      printf '\n  %s↑↓ move · enter next · ← back · q quit%s' "$C_DIM" "$C_OFF"
    )"
    read_key
    case $KEY in
      up) cur=$(((cur - 1 + n) % n)) ;;
      down) cur=$(((cur + 1) % n)) ;;
      next) PICK=${options[cur]}; return 0 ;;
      back) return 1 ;;
    esac
  done
}

page_confirm() {
  local id chosen=()
  for id in "${IDS[@]}"; do ((ON[$id])) && chosen+=("$id"); done
  while true; do
    draw "$(
      header "Last step" "Ready?"
      printf '    modules   %s\n' "${chosen[*]:-nothing}"
      if ((${ON[kitty]})); then
        printf '    theme     %s\n    font      %s\n    size      %s\n    opacity   %s\n\n' "$THEME" "$FONT" "$SIZE" "$OPACITY"
        preview "$THEME"
      fi
      printf '\n  %senter install · ← back · q quit%s' "$C_DIM" "$C_OFF"
    )"
    read_key
    case $KEY in
      next) return 0 ;;
      back) return 1 ;;
    esac
  done
}

menu() {
  local page=0 themes
  mapfile -t themes < <(theme_names)
  printf '\e[?1049h\e[?25l'
  trap restore_screen EXIT
  trap 'exit 130' INT TERM
  while ((page < 6)); do
    # The look pages only make sense when kitty is selected
    if ((page >= 1 && page <= 4 && !ON[kitty])); then page=5; fi
    case $page in
      0) page_modules; page=1 ;;
      1) if page_choose "Kitty 1/4" "Colour theme" "$THEME" preview keep "${themes[@]}"; then THEME=$PICK; page=2; else page=0; fi ;;
      2) if page_choose "Kitty 2/4" "Font" "$FONT" "" keep "${FONTS[@]}"; then FONT=$PICK; page=3; else page=1; fi ;;
      3) if page_choose "Kitty 3/4" "Font size" "$SIZE" "" keep 10 11 12 13 14 16; then SIZE=$PICK; page=4; else page=2; fi ;;
      4) if page_choose "Kitty 4/4" "Background opacity" "$OPACITY" "" keep 1.0 0.95 0.9 0.84 0.75; then OPACITY=$PICK; page=5; else page=3; fi ;;
      5) if page_confirm; then page=6; elif ((ON[kitty])); then page=4; else page=0; fi ;;
    esac
  done
  restore_screen
  trap - EXIT INT TERM
}

# ─── Main ────────────────────────────────────────────────────────────────────
usage() { sed -n '2,10s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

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
      --theme | --font | --size | --opacity)
        [[ -n ${2:-} ]] || die "$1 needs a value"
        local var=${1#--}
        printf -v "${var^^}" '%s' "$2"
        shift
        ;;
      --list)
        echo "themes: $(theme_names | tr '\n' ' ')"
        echo "fonts:  ${FONTS[*]}"
        return 0
        ;;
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

  [[ $THEME == keep || " $(theme_names | tr '\n' ' ') " == *" $THEME "* ]] || die "Unknown theme: $THEME (see --list)"
  [[ $FONT == keep || " ${FONTS[*]} " == *" $FONT "* ]] || die "Unknown font: $FONT (see --list)"
  [[ $SIZE == keep || $SIZE =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "--size must be a number"
  [[ $OPACITY == keep || $OPACITY =~ ^(0(\.[0-9]+)?|1(\.0+)?)$ ]] || die "--opacity must be between 0 and 1"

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
