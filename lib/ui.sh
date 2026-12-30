# The terminal menu.
# shellcheck shell=bash

# ─── Menu ────────────────────────────────────────────────────────────────────
restore_screen() { printf '\e[?25h\e[?1049l'; }

C_TITLE=$'\e[1;38;5;176m' C_SEL=$'\e[1;38;5;117m' C_OK=$'\e[38;5;114m'
C_DIM=$'\e[38;5;244m' C_OFF=$'\e[0m'
C_RED=$'\e[38;5;210m' C_YEL=$'\e[38;5;222m' C_PEACH=$'\e[38;5;216m'
C_TEAL=$'\e[38;5;116m' C_BLUE=$'\e[38;5;111m'

# ─── Icons ───────────────────────────────────────────────────────────────────
# Nerd Font glyphs, "icon colour" by menu text. MAGINCONFIG_ICONS=0 hides them
# (the Linux console cannot draw them).
declare -gA STYLE=(
  [Install]="\uf12e $C_BLUE" [Update]="\uf021 $C_OK" [Reinstall]="\uf01e $C_YEL"
  [Config]="\uf013 $C_TITLE" [Quit]="\uf08b $C_RED" [Back]="\uf060 $C_DIM"
  [yay]="\uf187 $C_PEACH" [zsh]="\uf120 $C_OK" [node]="\ue718 $C_OK" [nvim]="\ue62b $C_TEAL"
  [kitty]="\U000f011b $C_PEACH" [tmux]="\uf0db $C_YEL" [lazygit]="\ue702 $C_RED"
  [bun]="\uf0e7 $C_YEL" [kde]="\uf332 $C_BLUE"
  ["Colour theme"]="\uf1fc $C_TITLE" [Font]="\uf031 $C_BLUE" ["Font size"]="\uf034 $C_TEAL"
  ["Background opacity"]="\uf042 $C_DIM" ["Cursor shape"]="\uf246 $C_PEACH"
  ["Notify when a command finishes"]="\uf0f3 $C_YEL" ["Notify after long commands"]="\uf0f3 $C_YEL"
  [Notifications]="\uf0f3 $C_YEL" ["Starship prompt"]="\uf135 $C_RED" [Edit]="\uf044 $C_TEAL"
)

icons_on() {
  [[ ${MAGINCONFIG_ICONS:-${MAGINTHEMER_ICONS:-1}} != 0 && ${TERM:-} != linux && ${LC_ALL:-${LC_CTYPE:-${LANG:-}}} == *[Uu][Tt][Ff]* ]]
}

# Coloured icon followed by a space, for a menu text
icon() {
  local key=$1 style glyph
  [[ $key != "Edit "* ]] || key=Edit
  style=${STYLE[$key]:-"\uf013 $C_DIM"}
  icons_on || return 0
  glyph=${style%% *}
  printf '%s%b%s  ' "${style#* }" "$glyph" "$C_OFF"
}

# One line of a menu: icon, label, and the current value or a note
menu_line() { # text selected
  local text=$1 label=$1 extra="" colour="" mark="    "
  case $text in
    *" (not set up)") label=${text% (not set up)} extra=" (not set up)" colour=$C_DIM ;;
    Quit) colour=$C_RED ;;
    Back) colour=$C_DIM ;;
    "Edit "*) ;;
    ?????????????????????????????????*) # a setting: label padded to 32, then its value
      label=${text:0:32} label=${label%"${label##*[! ]}"}
      extra="$(printf '%*s' $((33 - ${#label})) '')${text:33}" ;;
  esac
  if (($2)); then
    mark="  ${C_SEL}❯${C_OFF} " colour=$'\e[1m'${colour:-$C_SEL}
  fi
  printf '%s%s%s%s%s' "$mark" "$(icon "$label")" "$colour" "$label" "$C_OFF"
  if [[ $extra == " (not set up)" ]]; then
    printf '%s%s%s\n' "$C_DIM" "$extra" "$C_OFF"
  else
    printf '%s%s%s\n' "$C_OK" "$extra" "$C_OFF"
  fi
}

rule() { printf '    %s────────────────────────────%s\n' "$C_DIM" "$C_OFF"; }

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
  local note="v$VERSION" line pad
  ((!DRY_RUN)) || note+=" (dry run)"
  printf -v line '%48s' ''
  line=${line// /─}
  pad=$((48 - 17 - ${#note}))
  printf '\n  %s╭%s╮%s\n' "$C_TITLE" "$line" "$C_OFF"
  printf '  %s│  ◆ MaginConfig  %s%s%*s%s│%s\n' "$C_TITLE" "$C_DIM" "$note" $((pad > 0 ? pad : 0)) "" "$C_TITLE" "$C_OFF"
  printf '  %s╰%s╯%s\n' "$C_TITLE" "$line" "$C_OFF"
  printf '  %s%s%s  %s\n\n' "$C_YEL" "$1" "$C_OFF" "$2"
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

# Tick any number of things. Reads and changes ON (modules) or TICK (packages).
page_tick() { # step title map-name note-function item...
  local step=$1 title=$2 note=$4 cur=0 i id mark first
  local -n ticked=$3
  shift 4
  local items=("$@") n=$#
  while true; do
    draw "$(
      header "$step" "$title"
      first=0
      ((cur < 12)) || first=$((cur - 11))
      for ((i = first; i < n && i < first + 12; i++)); do
        id=${items[i]}
        mark="${C_DIM}○"
        ((${ticked[$id]:-0})) && mark="${C_OK}●"
        if ((i == cur)); then printf '  %s❯%s ' "$C_SEL" "$C_OFF"; else printf '    '; fi
        printf '%s%s %s%-10s %s%s%s\n' "$mark" "$C_OFF" "$(icon "$id")" "$id" "$C_DIM" "$("$note" "$id")" "$C_OFF"
      done
      ((n <= 12)) || printf '\n    %s%d of %d%s' "$C_DIM" $((cur + 1)) "$n" "$C_OFF"
      printf '\n  %s↑↓ move · space tick · a all/none · enter next · ← back · q quit%s' "$C_DIM" "$C_OFF"
    )"
    read_key
    case $KEY in
      up) cur=$(((cur - 1 + n) % n)) ;;
      down) cur=$(((cur + 1) % n)) ;;
      space) id=${items[cur]}; ticked[$id]=$((1 - ${ticked[$id]:-0})) ;;
      a)
        local value=0
        for id in "${items[@]}"; do ((${ticked[$id]:-0})) || value=1; done
        for id in "${items[@]}"; do ticked[$id]=$value; done
        ;;
      next) return 0 ;;
      back) return 1 ;;
    esac
  done
}

module_note() { echo "${DESC[$1]}"; }

# Single choice. Returns 1 to go back. Sets PICK.
page_choose() { # step title current preview-function option...
  local step=$1 title=$2 current=$3 show=$4
  shift 4
  local options=("$@") cur=0 i n=$#
  for i in "${!options[@]}"; do [[ ${options[i]} != "$current" ]] || cur=$i; done
  while true; do
    draw "$(
      header "$step" "$title"
      local first=0
      ((cur < 12)) || first=$((cur - 11))
      for ((i = first; i < n && i < first + 12; i++)); do
        if ((MENU)); then
          # A line apart: the way out, and the files you can edit
          if [[ ${options[i]} == @(Back|Quit) ]] ||
            { [[ ${options[i]} == "Edit "* ]] && ((i > 0)) && [[ ${options[i - 1]} != "Edit "* ]]; }; then
            rule
          fi
          menu_line "${options[i]}" $((i == cur))
        elif ((i == cur)); then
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

# Ticked modules of one category, or "-"
chosen_in() { # category
  local id out=()
  for id in "${IDS[@]}"; do
    [[ ${CAT[$id]} != "$1" ]] || ((!ON[$id])) || out+=("$id")
  done
  echo "${out[*]:--}"
}

page_confirm() {
  while true; do
    draw "$(
      header "Last step" "Ready?"
      printf '    programming   %s\n' "$(chosen_in dev)"
      printf '    terminal      %s\n' "$(chosen_in terminal)"
      printf '    shell         %s\n' "$(chosen_in shell)"
      [[ -z $LOGIN ]] || printf '    login shell   %s\n' "$LOGIN"
      printf '    tools         %s\n' "$(chosen_in tool)"
      printf '    magin         %s\n' "${MAGIN_PICK[*]:--}"
      if ((ON[kitty])); then
        printf '\n    theme %s · font %s · size %s · opacity %s\n\n' "$THEME" "$FONT" "$SIZE" "$OPACITY"
        preview "$THEME"
      fi
      printf '\n  %sUnticked things are not uninstalled, only no longer updated.%s' "$C_DIM" "$C_OFF"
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

category_ids() { # category
  local id
  for id in "${IDS[@]}"; do [[ ${CAT[$id]} != "$1" ]] || echo "$id"; done
}

pick_category() { # step title category
  local ids
  mapfile -t ids < <(category_ids "$3")
  ((${#ids[@]})) || return 0 # everything in it was skipped
  page_tick "$1" "$2" ON module_note "${ids[@]}"
}

# "Do you want programming tools?" and, if so, which ones
dev_pages() {
  local ids id answer=No
  mapfile -t ids < <(category_ids dev)
  ((${#ids[@]})) || return 0
  [[ $(chosen_in dev) == - ]] || answer=Yes
  while true; do
    page_choose "Programming" "Do you want programming tools?" "$answer" "" Yes No || return 1
    answer=$PICK
    if [[ $answer == No ]]; then
      for id in "${ids[@]}"; do ON[$id]=0; done
      return 0
    fi
    pick_category "Programming" "Which ones? (node, bun, .NET...)" dev && return 0
  done
}

# Which shells, then which of them greets you when you log in
shell_pages() {
  local ids id options
  while true; do
    pick_category "Shell" "Which shells? zsh comes with these dotfiles" shell || return 1
    mapfile -t ids < <(category_ids shell)
    options=(keep)
    for id in "${ids[@]}"; do ((!ON[$id])) || options+=("$id"); done
    LOGIN=""
    ((${#options[@]} > 1)) || return 0
    local current
    current=$(conf_get shell login "${options[1]}")
    page_choose "Shell" "Login shell ('keep' leaves it as it is)" "$current" "" "${options[@]}" || continue
    LOGIN=$PICK
    return 0
  done
}

magin_note() {
  local state=""
  ! pacman -Qq "$1" >/dev/null 2>&1 || state="(installed) "
  echo "$state${MAGIN_DESC[$1]}"
}

magin_page() {
  local names p
  mapfile -t names < <(magin_packages)
  if ((!${#names[@]})); then
    page_choose "Magin" "No [magin] packages found: is the repository in pacman.conf?" "" "" "Continue"
    return
  fi
  for p in "${names[@]}"; do
    [[ -n ${MAGIN_DESC[$p]+set} ]] || MAGIN_DESC[$p]=$(package_description "$p")
  done
  page_tick "Magin" "Anything from the magin repository?" TICK magin_note "${names[@]}" || return 1
  MAGIN_PICK=()
  for p in "${names[@]}"; do ((!${TICK[$p]:-0})) || MAGIN_PICK+=("$p"); done
}

# One question per screen, then confirm. Returns 1 to go back to the main menu.
install_pages() {
  local page=0 id step=1 saved
  declare -gA TICK=() MAGIN_DESC=()
  MAGIN_PICK=() LOGIN=""
  saved=" $(saved_modules | tr '\n' ' ') "
  for id in "${IDS[@]}"; do
    ON[$id]=0
    [[ $saved != *" $id "* ]] || ON[$id]=1
  done
  # step remembers the direction, so a page with nothing to ask is passed over
  while true; do
    case $page in
      0) if dev_pages; then step=1; else step=-1; fi ;;
      1)
        if [[ -z $(category_ids terminal) ]]; then
          : # all skipped
        elif pick_category "Terminal" "Which terminal emulator?" terminal; then step=1; else step=-1; fi
        ;;
      2)
        if ((!ON[kitty])); then
          : # keep going the way we were
        elif look_pages; then step=1; else step=-1; fi
        ;;
      3)
        if [[ -z $(category_ids shell) ]]; then :; elif shell_pages; then step=1; else step=-1; fi
        ;;
      4)
        if [[ -z $(category_ids tool) ]]; then :; elif pick_category "Tools" "Editor and terminal tools?" tool; then step=1; else step=-1; fi
        ;;
      5) if magin_page; then step=1; else step=-1; fi ;;
      6) if page_confirm; then return 0; fi; step=-1 ;;
    esac
    page=$((page + step))
    ((page >= 0)) || return 1
  done
}

about_main() {
  case $1 in
    Install*) printf '  %sChoose what this device has, one question at a time.%s\n' "$C_DIM" "$C_OFF" ;;
    Update*) printf '  %sPull this repo, upgrade packages and refresh your modules.%s\n' "$C_DIM" "$C_OFF" ;;
    Reinstall*) printf '  %sReinstall packages, plugins and links from scratch.%s\n' "$C_DIM" "$C_OFF" ;;
    Config*) printf '  %sSettings for each module, on this device.%s\n' "$C_DIM" "$C_OFF" ;;
  esac
}

# Sample shown under the highlighted value of a setting
about_value() {
  case $PAGE_SETTING in
    kitty.theme) preview "$1" ;;
    zsh.prompt) prompt_preview "$1" ;;
  esac
}

config_setting() { # module key label
  local id=$1 key=$2 label=$3 now values
  now=$("get_$id" "$key")
  mapfile -t values < <("choices_$id" "$key")
  PAGE_SETTING="$id.$key"
  page_choose "Config › $id" "$label (now: $now)" "$now" about_value "${values[@]}" || return 0
  # Outside the menu screen: a font install may ask for the sudo password
  close_screen
  if ! ("set_$id" "$key" "$PICK"); then
    printf '\nPress enter to go back.'
    read -r
  fi
  open_screen
}

config_module() { # module
  local id=$1 entries keys labels key label entry file i
  while true; do
    entries=() keys=() labels=()
    if declare -F "settings_$id" >/dev/null; then
      while IFS='|' read -r key label; do
        keys+=("$key") labels+=("$label")
        entries+=("$(printf '%-32s %s' "$label" "$("get_$id" "$key")")")
      done < <("settings_$id")
    fi
    if declare -F "files_$id" >/dev/null; then
      while read -r file; do
        entries+=("Edit ${file##*/}")
      done < <("files_$id")
    fi
    ((${#entries[@]})) || entries=("Nothing to configure")
    MENU=1 page_choose "Config" "$id" "" "" "${entries[@]}" "Back" || return 0
    entry=$PICK
    case $entry in
      Back | "Nothing to configure") return 0 ;;
      "Edit "*)
        while read -r file; do
          [[ ${file##*/} == "${entry#Edit }" ]] || continue
          close_screen
          run ${EDITOR:-nvim} "$file"
          open_screen
        done < <("files_$id")
        ;;
      *)
        for i in "${!keys[@]}"; do
          [[ $entry == "$(printf '%-32s' "${labels[i]}") "* ]] || continue
          config_setting "$id" "${keys[i]}" "${labels[i]}"
        done
        ;;
    esac
  done
}

config_menu() {
  local id entries saved
  while true; do
    saved=" $(saved_modules | tr '\n' ' ') "
    entries=()
    for id in "${IDS[@]}"; do
      declare -F "settings_$id" >/dev/null || declare -F "files_$id" >/dev/null || continue
      if [[ $saved == *" $id "* ]]; then entries+=("$id"); else entries+=("$id (not set up)"); fi
    done
    MENU=1 page_choose "Config" "Pick a module" "" "" "${entries[@]}" "Back" || return 0
    case $PICK in
      Back) return 0 ;;
      *"(not set up)") ;;
      *) config_module "$PICK" ;;
    esac
  done
}

reinstall_pages() {
  local id saved
  saved=" $(saved_modules | tr '\n' ' ') "
  for id in "${IDS[@]}"; do
    ON[$id]=0
    [[ $saved != *" $id "* || $id == kde ]] || ON[$id]=1
  done
  while true; do
    page_tick "Reinstall" "Ticked ones are reinstalled" ON module_note "${IDS[@]}" || return 1
    page_choose "Reinstall" "Reinstall the ticked modules? Old copies are kept as *.bak" "No" "" "No" "Yes" || continue
    [[ $PICK != Yes ]] || return 0
  done
}

# Sets ACTION to install or update; Config changes things right away
main_menu() {
  open_screen
  while true; do
    MENU=1 page_choose "Menu" "What now?" "" about_main "Install" "Update" "Reinstall" "Config" "Quit" || continue
    case $PICK in
      Install) if install_pages; then ACTION=install; break; fi ;;
      Update) ACTION=update; break ;;
      Reinstall) if reinstall_pages; then ACTION=reinstall; break; fi ;;
      Config) config_menu ;;
      Quit) exit 0 ;;
    esac
  done
  close_screen
}
