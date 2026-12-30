# shellcheck shell=bash
DESC[zsh]="Zsh, Oh My Zsh, plugins, starship, fzf, eza, bat"
DEFAULT[zsh]=1
ZSH_FILES="$ROOT_DIR/modules/zsh/files"
ZSH_LOCAL="$HOME/.config/maginconfig/zsh.zsh"    # sourced by .zshrc
LOCAL_PROMPT="$HOME/.config/starship.local.toml" # .zshrc prefers this one

detect_zsh() { [[ $HOME/.config/zsh/.zshrc -ef $ZSH_FILES/.zshrc ]]; }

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
  link modules/zsh/files/.zshenv "$HOME/.zshenv"
  link modules/zsh/files/.zshrc "$HOME/.config/zsh/.zshrc"
  link modules/zsh/files/.zprofile "$HOME/.config/zsh/.zprofile"
  link modules/zsh/files/starship.toml "$HOME/.config/starship.toml"
  write_prompt # a local prompt built from the shared one follows its updates

  # Only while zsh is the login shell you want
  if [[ $(login_shell) == zsh && "$(getent passwd "$(id -un)" | cut -d: -f7)" != */zsh ]]; then
    run chsh -s "$(command -v zsh || echo /usr/bin/zsh)"
  fi
}

files_zsh() {
  echo "$ZSH_FILES/.zshrc"
  if [[ -f $LOCAL_PROMPT && $(get_zsh prompt) == custom ]]; then
    echo "$LOCAL_PROMPT"
  else
    echo "$ZSH_FILES/starship.toml"
  fi
}

settings_zsh() {
  echo "prompt|Starship prompt"
  echo "notify|Notify after long commands"
  echo "autosuggestions|Autosuggestions"
  echo "highlighting|Syntax highlighting"
  echo "fzftab|fzf tab completion"
  echo "eza|eza instead of ls"
  echo "bat|bat instead of cat"
  echo "editor|Editor"
}

choices_zsh() {
  case $1 in
    prompt)
      echo shared
      if command -v starship >/dev/null 2>&1; then starship preset --list | grep .; fi
      echo custom
      ;;
    notify) printf '%s\n' off on ;;
    editor) printf '%s\n' nvim vim nano ;;
    *) printf '%s\n' on off ;;
  esac
}

get_zsh() {
  case $1 in
    prompt)
      # A local prompt made by an earlier version has no saved setting
      local found=shared
      if [[ -f $LOCAL_PROMPT ]]; then
        found=$(sed -nE '1s/^# magin(config|themer) preset: //p' "$LOCAL_PROMPT")
        found=${found:-custom}
      fi
      conf_get zsh prompt "$found"
      ;;
    notify) conf_get zsh notify off ;;
    editor) conf_get zsh editor nvim ;;
    *) conf_get zsh "$1" on ;;
  esac
}

# Set or clear starship's long-command notification in a config read from stdin
with_notify() { # true|false
  awk -v value="$1" '
    /^(show_notifications|min_time_to_notify)[[:space:]]*=/ { next }
    { print }
    /^\[cmd_duration\]/ { print "show_notifications = " value; print "min_time_to_notify = 45000"; done = 1 }
    END { if (!done) { print "[cmd_duration]"; print "show_notifications = " value; print "min_time_to_notify = 45000" } }
  '
}

# Build the device's own starship config, or remove it when the shared one will do
write_prompt() { # [preset] [on|off]
  local preset=${1:-$(get_zsh prompt)} notify=${2:-$(get_zsh notify)} flag=false base
  [[ $notify != on ]] || flag=true
  if [[ $preset == custom ]]; then
    # Hand-made: only the notification switch is changed
    if [[ -f $LOCAL_PROMPT ]]; then base=$(cat "$LOCAL_PROMPT"); else base=$(cat "$ZSH_FILES/starship.toml"); fi
    write_file "$LOCAL_PROMPT" "$(with_notify $flag <<<"$base")"
    return 0
  fi
  # Keep a hand-made file before replacing it
  if [[ -f $LOCAL_PROMPT ]] && ! head -1 "$LOCAL_PROMPT" | grep -qE '^# magin(config|themer) preset: '; then
    run cp "$LOCAL_PROMPT" "$LOCAL_PROMPT.bak-$STAMP"
  fi
  if [[ $preset == shared && $notify == off ]]; then
    if [[ -f $LOCAL_PROMPT ]]; then run rm "$LOCAL_PROMPT"; fi
    return 0
  fi
  if [[ $preset == shared ]]; then
    base=$(cat "$ZSH_FILES/starship.toml")
  else
    base=$(starship preset "$preset")
  fi
  write_file "$LOCAL_PROMPT" "# maginconfig preset: $preset
$(with_notify $flag <<<"$base")"
}

prompt_preview() {
  local tmp
  case $1 in
    shared) printf '  %sThe prompt from this repo, the same on every device.%s\n' "$C_DIM" "$C_OFF" ;;
    custom) printf '  %sYour own file: pick this, then edit it from the module page.%s\n' "$C_DIM" "$C_OFF" ;;
    *)
      tmp=$(mktemp)
      starship preset "$1" >"$tmp" 2>/dev/null
      echo "  Sample:"
      STARSHIP_CONFIG=$tmp STARSHIP_SHELL='' starship prompt 2>/dev/null | sed 's/^/  /'
      echo
      rm -f "$tmp"
      ;;
  esac
}

flag() { [[ $(get_zsh "$1") == on ]] && echo 1 || echo 0; }

set_zsh() {
  detect_zsh || die "Zsh is not set up from this repo: run 'maginconfig install --only zsh' first."
  # Before saving, so an old hand-made file is still recognised
  case $1 in
    prompt) write_prompt "$2" ;;
    notify) write_prompt "$(get_zsh prompt)" "$2" ;;
  esac
  conf_set zsh "$1" "$2"
  write_file "$ZSH_LOCAL" "# Written by maginconfig
MT_AUTOSUGGESTIONS=$(flag autosuggestions)
MT_HIGHLIGHTING=$(flag highlighting)
MT_FZFTAB=$(flag fzftab)
MT_EZA=$(flag eza)
MT_BAT=$(flag bat)
export EDITOR=$(get_zsh editor) VISUAL=$(get_zsh editor)"
  info "Open a new terminal to see it."
}
