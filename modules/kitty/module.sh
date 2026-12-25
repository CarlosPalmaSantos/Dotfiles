# Kitty: themes, fonts and per-device choices.
# shellcheck shell=bash
DESC[kitty]="Kitty terminal and its config"
DEFAULT[kitty]=1

# ─── Kitty look ──────────────────────────────────────────────────────────────
KITTY_DIR="$ROOT_DIR/modules/kitty/files"
# Choices; "keep" leaves whatever is configured now
THEME=keep FONT=keep SIZE=keep OPACITY=keep CURSOR=keep NOTIFY=keep

# name -> "family|package|source" (aur packages need yay)
FONTS=(jetbrains cascadia fantasque terminus monocraft)
declare -gA FONT_INFO=( # -g: this file is sourced inside a function
  [jetbrains]="JetBrainsMono Nerd Font Mono|ttf-jetbrains-mono-nerd|repo"
  [cascadia]="CaskaydiaCove Nerd Font Mono|ttf-cascadia-code-nerd|repo"
  [fantasque]="FantasqueSansM Nerd Font Mono|ttf-fantasque-nerd|repo"
  [terminus]="Terminess Nerd Font Mono|ttf-terminus-nerd|repo"
  [monocraft]="Monocraft|ttf-monocraft-git|aur"
)

# What local.conf says now, as short names
current_look() {
  CUR_THEME=catppuccin-mocha CUR_FONT=jetbrains CUR_SIZE=12.0 CUR_OPACITY=1.0 CUR_CURSOR=block CUR_NOTIFY=off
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
      "cursor_shape "*) CUR_CURSOR=${line#cursor_shape } ;;
      "notify_on_cmd_finish never") CUR_NOTIFY=off ;;
      "notify_on_cmd_finish "*) CUR_NOTIFY=on ;;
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
  [[ "$THEME$FONT$SIZE$OPACITY$CURSOR$NOTIFY" != keepkeepkeepkeepkeepkeep ]] || return 0
  local file="$KITTY_DIR/local.conf" line theme="" font="" size="" opacity="" cursor="" notify="" other=()
  if [[ -f $file ]]; then
    while IFS= read -r line; do
      case $line in
        "include themes/"* | "include yami.conf") theme=$line ;;
        "font_family "*) font=$line ;;
        "font_size "*) size=$line ;;
        "background_opacity "*) opacity=$line ;;
        "cursor_shape "*) cursor=$line ;;
        "notify_on_cmd_finish "*) notify=$line ;;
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
  if [[ $CURSOR != keep ]]; then cursor="cursor_shape $CURSOR"; fi
  case $NOTIFY in
    on) notify="notify_on_cmd_finish unfocused 30.0" ;;
    off) notify="notify_on_cmd_finish never" ;;
  esac
  local out=("# Written by maginthemer; this device only")
  for line in "$theme" "$font" "$size" "$opacity" "$cursor" "$notify" "${other[@]}"; do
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

detect_kitty() { [[ $HOME/.config/kitty -ef $KITTY_DIR ]]; }

do_kitty() {
  pkg kitty ttf-jetbrains-mono-nerd
  install_font
  local old="$HOME/.config/kitty.bak-$STAMP" f
  link modules/kitty/files "$HOME/.config/kitty"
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

files_kitty() { echo "$KITTY_DIR/kitty.conf"; }

settings_kitty() {
  echo "theme|Colour theme"
  echo "font|Font"
  echo "size|Font size"
  echo "opacity|Background opacity"
  echo "cursor|Cursor shape"
  echo "notify|Notify when a command finishes"
}

choices_kitty() {
  case $1 in
    theme) theme_names ;;
    font) printf '%s\n' "${FONTS[@]}" ;;
    size) printf '%s\n' 10 11 12 13 14 16 ;;
    opacity) printf '%s\n' 1.0 0.95 0.9 0.84 0.75 ;;
    cursor) printf '%s\n' block beam underline ;;
    notify) printf '%s\n' off on ;;
  esac
}

get_kitty() {
  current_look
  local var="CUR_${1^^}"
  echo "${!var}"
}

set_kitty() {
  THEME=keep FONT=keep SIZE=keep OPACITY=keep CURSOR=keep NOTIFY=keep
  printf -v "${1^^}" '%s' "$2"
  check_look
  apply_look
}
