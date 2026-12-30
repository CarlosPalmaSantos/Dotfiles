# Modules, settings, helpers and the saved module list.
# shellcheck shell=bash

# ─── Modules ─────────────────────────────────────────────────────────────────
# A module is modules/<id>/module.sh, which sets DESC and DEFAULT and defines
# do_<id> and detect_<id> (settings_, choices_, get_, set_ and files_ are
# optional), or a one-line entry in lib/catalog.sh when it is only packages.
IDS=(yay # first: others may use it
  node bun dotnet java rust go python deno pnpm zig cpp
  kitty ghostty alacritty wezterm foot konsole kde
  zsh fish nushell
  nvim tmux lazygit)
declare -A DESC=() DEFAULT=() ON=()
# Which question of the install menu each module belongs to
declare -A CAT=([yay]=tool [node]=dev [bun]=dev [kitty]=terminal [kde]=terminal
  [zsh]=shell [nvim]=tool [tmux]=tool [lazygit]=tool)

load_modules() {
  local id kept=()
  load_catalog
  for id in "${IDS[@]}"; do
    [[ ! -f $ROOT_DIR/modules/$id/module.sh ]] || source "$ROOT_DIR/modules/$id/module.sh"
    ON[$id]=${DEFAULT[$id]}
    # The KDE entry only exists on machines that have KDE Plasma
    if [[ $id == kde ]] && { ! command -v plasmashell >/dev/null 2>&1 || ! command -v kwriteconfig6 >/dev/null 2>&1; }; then
      ON[kde]=0
      continue
    fi
    kept+=("$id")
  done
  IDS=("${kept[@]}")
}

# ─── Per-device settings ─────────────────────────────────────────────────────
CONF_DIR="$HOME/.config/maginconfig"

conf_get() { # module key default
  local value=""
  [[ ! -f $CONF_DIR/$1.settings ]] || value=$(sed -n "s/^$2=//p" "$CONF_DIR/$1.settings")
  echo "${value:-$3}"
}

# A dry run only says what it would save
conf_set() { # module key value
  local file="$CONF_DIR/$1.settings" rest=""
  if ((DRY_RUN)); then
    info "would set $1 $2 = $3"
    return 0
  fi
  mkdir -p "$CONF_DIR"
  [[ ! -f $file ]] || rest=$(grep -v "^$2=" "$file" || true)
  printf '%s\n' ${rest:+"$rest"} "$2=$3" >"$file"
}

write_file() { # path content
  if ((DRY_RUN)); then
    info "would write $1"
  else
    mkdir -p "$(dirname "$1")"
    printf '%s\n' "$2" >"$1"
  fi
}

# Same number as the package: 1.0.r<commits>.<hash>, "+" with local changes
app_version() {
  local n hash
  if [[ -e $ROOT_DIR/.git ]] && n=$(git -C "$ROOT_DIR" rev-list --count HEAD 2>/dev/null); then
    hash=$(git -C "$ROOT_DIR" rev-parse --short HEAD)
    [[ -z $(git -C "$ROOT_DIR" status --porcelain --untracked-files=no) ]] || hash+="+"
    echo "1.0.r$n.$hash"
  elif [[ -f $ROOT_DIR/VERSION ]]; then
    cat "$ROOT_DIR/VERSION"
  else
    echo "?"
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
  local needed=(--needed)
  if ((REINSTALL)); then
    missing=("$@")
    needed=()
  fi
  ((${#missing[@]})) || return 0
  if [[ ! -e $SYNC_FLAG ]]; then
    run sudo pacman -Syu --noconfirm
    : >"$SYNC_FLAG" # a file, because each component runs in a subshell
  fi
  run sudo pacman -S "${needed[@]}" --noconfirm "${missing[@]}"
}

clone() { # url destination
  if [[ -d $2 ]] && ((REINSTALL)); then
    # Set the old copy aside; your own files in oh-my-zsh/custom come back
    run mv "$2" "$2.bak-$STAMP"
    run git clone --depth=1 "$1" "$2"
    if [[ -d $2.bak-$STAMP/custom ]]; then run cp -a "$2.bak-$STAMP/custom/." "$2/custom/"; fi
  elif [[ -d $2/.git ]] && ((UPDATING)); then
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
  if [[ $dest -ef $src ]] && ((REINSTALL)) && [[ -L $dest ]]; then
    run ln -sfn "$src" "$dest"
    return 0
  elif [[ $dest -ef $src ]]; then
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
STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/maginconfig/modules"

# Without a saved list (first run), recognise what is already set up from the links
detect_modules() {
  local id
  for id in "${IDS[@]}"; do
    if "detect_$id"; then echo "$id"; fi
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

# ─── Old name ────────────────────────────────────────────────────────────────
# This was "maginthemer". Settings move to the new folders, and the old paths
# stay as links because configs and checkouts may still point at them.
migrate_name() {
  local old new
  for new in "$CONF_DIR" "$(dirname "$STATE_FILE")"; do
    old=${new%/*}/maginthemer
    [[ -d $old && ! -L $old && ! -e $new ]] || continue
    info "Moving $old to $new"
    run mv "$old" "$new"
    run ln -s "$new" "$old"
    # A dry run moved nothing, so keep reading the old place
    if ((DRY_RUN)); then
      [[ $new != "$CONF_DIR" ]] || CONF_DIR=$old
      [[ $new != "${STATE_FILE%/*}" ]] || STATE_FILE=$old/${STATE_FILE##*/}
    fi
  done
}

# ─── Old layout ──────────────────────────────────────────────────────────────
# Repoint links made before the configs moved into modules/
migrate_one() { # home-path old-repo-path new-repo-path
  local dest=$1 old="$ROOT_DIR/$2" new="$ROOT_DIR/$3" f
  [[ -L $dest && $(readlink -m "$dest") == "$old" ]] || return 0
  info "Moving $dest to the new layout"
  run rm "$dest"
  run ln -s "$new" "$dest"
  # Untracked files (local.conf, lazy-lock.json...) stay behind after a pull
  if [[ -d $old && -d $new ]]; then
    for f in "$old"/* "$old"/.[!.]*; do
      [[ ! -e $f ]] || run mv -n "$f" "$new/"
    done
  fi
}

migrate_layout() {
  # A whole ~/.config/zsh link (from stow) becomes a real folder
  local zdir="$HOME/.config/zsh" old="$ROOT_DIR/zsh/.config/zsh" f
  if [[ -L $zdir && $(readlink -m "$zdir") == "$old" ]]; then
    info "Turning $zdir into a real folder"
    run rm "$zdir"
    run mkdir -p "$zdir"
    for f in "$old"/* "$old"/.[!.]*; do
      [[ ! -e $f ]] || run mv -n "$f" "$zdir/"
    done
    for f in .zshrc .zprofile; do run ln -sfn "$ROOT_DIR/modules/zsh/files/$f" "$zdir/$f"; done
  fi
  migrate_one "$HOME/.config/nvim" nvim/.config/nvim modules/nvim/files
  migrate_one "$HOME/.config/kitty" kitty/.config/kitty modules/kitty/files
  migrate_one "$HOME/.zshenv" zsh/.config/zsh/.zshenv modules/zsh/files/.zshenv
  migrate_one "$zdir/.zshrc" zsh/.config/zsh/.zshrc modules/zsh/files/.zshrc
  migrate_one "$zdir/.zprofile" zsh/.config/zsh/.zprofile modules/zsh/files/.zprofile
  migrate_one "$HOME/.config/starship.toml" starship/.config/starship.toml modules/zsh/files/starship.toml
  migrate_one "$HOME/.config/tmux/tmux.conf" tmux/tmux.conf modules/tmux/files/tmux.conf
  migrate_one "$HOME/.config/lazygit/config.yml" lazygit/config.yml modules/lazygit/files/config.yml
}
