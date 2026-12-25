# Kitty themes, fonts and per-device choices.
# shellcheck shell=bash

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

# What local.conf says now, as short names
current_look() {
  CUR_THEME=catppuccin-mocha CUR_FONT=jetbrains CUR_SIZE=12.0 CUR_OPACITY=1.0
  local file="$KITTY_DIR/local.conf" line name
  [[ -f $file ]] || return 0
  while IFS= read -r line; do
    case $line in
      "include themes/"*) CUR_THEME=${line#include themes/}; CUR_THEME=${CUR_THEME%.conf} ;;
      "include yami.conf") CUR_THEME=yami-live ;;
      "font_family "*)
        for name in "${FONTS[@]}"; do
          [[ $line != *"\"${FONT_INFO[$name]%%|*}\""* ]] || CUR_FONT=$name
        done
        ;;
      "font_size "*) CUR_SIZE=${line#font_size } ;;
      "background_opacity "*) CUR_OPACITY=${line#background_opacity } ;;
    esac
  done <"$file"
}

# Make running kitty windows re-read their config
reload_kitty() {
  if pgrep -x kitty >/dev/null 2>&1; then run pkill -USR1 -x kitty || true; fi
}

check_look() {
  [[ $THEME == keep || " $(theme_names | tr '\n' ' ') " == *" $THEME "* ]] || die "Unknown theme: $THEME (see --list)"
  [[ $FONT == keep || " ${FONTS[*]} " == *" $FONT "* ]] || die "Unknown font: $FONT (see --list)"
  [[ $SIZE == keep || $SIZE =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "--size must be a number"
  [[ $OPACITY == keep || $OPACITY =~ ^(0(\.[0-9]+)?|1(\.0+)?)$ ]] || die "--opacity must be between 0 and 1"
}

# Change only the look: no system upgrade, no relinking
apply_look() {
  [[ $HOME/.config/kitty -ef $KITTY_DIR ]] || die "Kitty is not set up from this repo: run 'maginthemer install --only kitty' first."
  install_font
  write_look
  if [[ $THEME == yami-live && ! -f $KITTY_DIR/yami.conf ]]; then
    warn "Run 'yami recolor' so YAMI writes its kitty files."
  fi
  reload_kitty
  info "Kitty look applied."
}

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
  local out=("# Written by maginthemer; this device only")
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
