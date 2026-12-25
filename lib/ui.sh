# The terminal menu.
# shellcheck shell=bash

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
  printf '  %s│  ◆ MaginThemer %-33s│%s\n' "$C_TITLE" "$( ((DRY_RUN)) && echo '(dry run)')" "$C_OFF"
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
      header "Modules" "Ticked ones are installed and kept up to date"
      for i in "${!IDS[@]}"; do
        id=${IDS[i]}
        mark="${C_DIM}○"
        ((ON[$id])) && mark="${C_OK}●"
        if ((i == cur)); then printf '  %s❯%s ' "$C_SEL" "$C_OFF"; else printf '    '; fi
        printf '%s%s %-8s %s%s%s\n' "$mark" "$C_OFF" "$id" "$C_DIM" "${DESC[$id]}" "$C_OFF"
      done
      printf '\n  %s↑↓ move · space tick · a all/none · enter next · ← menu · q quit%s' "$C_DIM" "$C_OFF"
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
      back) return 1 ;;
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

open_screen() {
  printf '\e[?1049h\e[?25l'
  trap restore_screen EXIT
  trap 'exit 130' INT TERM
}

close_screen() {
  restore_screen
  trap - EXIT INT TERM
}

# The four kitty pages. Returns 1 when backing out of the first one.
look_pages() {
  local page=1 themes
  mapfile -t themes < <(theme_names)
  current_look
  while ((page >= 1 && page <= 4)); do
    case $page in
      1) if page_choose "Kitty 1/4" "Colour theme (now: $CUR_THEME)" "$THEME" preview keep "${themes[@]}"; then THEME=$PICK; page=2; else page=0; fi ;;
      2) if page_choose "Kitty 2/4" "Font (now: $CUR_FONT)" "$FONT" "" keep "${FONTS[@]}"; then FONT=$PICK; page=3; else page=1; fi ;;
      3) if page_choose "Kitty 3/4" "Font size (now: $CUR_SIZE)" "$SIZE" "" keep 10 11 12 13 14 16; then SIZE=$PICK; page=4; else page=2; fi ;;
      4) if page_choose "Kitty 4/4" "Background opacity (now: $CUR_OPACITY)" "$OPACITY" "" keep 1.0 0.95 0.9 0.84 0.75; then OPACITY=$PICK; page=5; else page=3; fi ;;
    esac
  done
  ((page == 5))
}

# Modules, then the look, then confirm. Returns 1 to go back to the main menu.
install_pages() {
  local page=0 id
  local saved
  saved=" $(saved_modules | tr '\n' ' ') "
  for id in "${IDS[@]}"; do
    ON[$id]=0
    [[ $saved != *" $id "* ]] || ON[$id]=1
  done
  while true; do
    case $page in
      0) page_modules || return 1; page=1 ;;
      1) if ((!ON[kitty])); then page=2; elif look_pages; then page=2; else page=0; fi ;;
      2) if page_confirm; then return 0; fi; page=0 ;;
    esac
  done
}

about_main() {
  case $1 in
    Modules*) printf '  %sChoose what this device has. Installed: %s%s\n' "$C_DIM" "$(saved_modules | tr '\n' ' ')" "$C_OFF" ;;
    Update*) printf '  %sPull this repo, upgrade packages and refresh your modules.%s\n' "$C_DIM" "$C_OFF" ;;
    Prompt*) printf '  %sPick a starship preset or edit it. Now: %s%s\n' "$C_DIM" "$(current_prompt)" "$C_OFF" ;;
    Theme*) current_look; preview "$CUR_THEME" ;;
  esac
}

prompt_page() {
  local names
  mapfile -t names < <(prompt_names)
  page_choose "Prompt" "Starship prompt (now: $(current_prompt))" "" prompt_preview "${names[@]}" || return 1
  PROMPT=$PICK
}

# Sets ACTION to install, update, theme or prompt
main_menu() {
  open_screen
  while true; do
    page_choose "Menu" "What now?" "" about_main "Modules" "Update" "Theme" "Prompt" "Quit" || continue
    case $PICK in
      Modules) if install_pages; then ACTION=install; break; fi ;;
      Update) ACTION=update; break ;;
      Theme)
        THEME=keep FONT=keep SIZE=keep OPACITY=keep
        if look_pages; then ACTION=theme; break; fi
        ;;
      Prompt) if prompt_page; then ACTION=prompt; break; fi ;;
      Quit) exit 0 ;;
    esac
  done
  close_screen
}
