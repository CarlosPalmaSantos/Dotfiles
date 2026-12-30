# Modules that are only packages: one line each instead of a folder.
# shellcheck shell=bash

# id|category|packages|description
CATALOG=(
  "dotnet|dev|dotnet-sdk|.NET SDK"
  "java|dev|jdk-openjdk|Java (OpenJDK)"
  "rust|dev|rustup|Rust, through rustup"
  "go|dev|go|Go"
  "python|dev|python uv|Python and uv"
  "deno|dev|deno|Deno runtime"
  "pnpm|dev|pnpm|pnpm package manager"
  "zig|dev|zig|Zig"
  "cpp|dev|base-devel clang cmake|C and C++: compilers and CMake"
  "ghostty|terminal|ghostty|Ghostty"
  "alacritty|terminal|alacritty|Alacritty"
  "wezterm|terminal|wezterm|WezTerm"
  "foot|terminal|foot|Foot (Wayland only)"
  "konsole|terminal|konsole|Konsole (KDE)"
  "fish|shell|fish|Fish"
  "nushell|shell|nushell|Nushell"
)

load_catalog() {
  local entry id cat packages desc
  for entry in "${CATALOG[@]}"; do
    IFS='|' read -r id cat packages desc <<<"$entry"
    CAT[$id]=$cat DESC[$id]=$desc DEFAULT[$id]=0
    # Never guessed from what is installed: only what you tick is kept up to date
    eval "detect_$id() { false; }"
    eval "do_$id() { pkg $packages; }"
  done

  # rustup replaces the plain rust package, which pacman will not do unasked
  do_rust() {
    if pacman -Qq rust >/dev/null 2>&1; then
      warn "The 'rust' package is installed and clashes with rustup: left as it is."
      return 0
    fi
    pkg rustup
    if ((DRY_RUN)) || ! rustup show active-toolchain >/dev/null 2>&1; then
      run rustup default stable
    fi
  }
}

# ─── Packages from the [magin] repository ────────────────────────────────────
# Asked to pacman, so a new package shows up here without touching this file.
MAGIN_SELF=(maginconfig maginthemer) # itself, and its old name

magin_packages() {
  local p
  while read -r p; do
    [[ " ${MAGIN_SELF[*]} " == *" $p "* ]] || echo "$p"
  done < <(pacman -Slq magin 2>/dev/null)
}

package_description() {
  LC_ALL=C pacman -Si "magin/$1" 2>/dev/null | sed -n 's/^Description *: //p' | head -1
}

# ─── Login shell ─────────────────────────────────────────────────────────────
LOGIN="" # picked in the menu during this run

login_shell() { echo "${LOGIN:-$(conf_get shell login zsh)}"; }

apply_login_shell() {
  local name=$LOGIN bin current
  [[ -n $name && $name != keep ]] || return 0
  [[ $name != nushell ]] || name=nu
  current=$(getent passwd "$(id -un)" | cut -d: -f7)
  [[ ${current##*/} != "$name" ]] || return 0
  bin=$(command -v "$name" || echo "/usr/bin/$name")
  run chsh -s "$bin"
}
