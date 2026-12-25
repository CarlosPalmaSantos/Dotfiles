# shellcheck shell=bash
DESC[tmux]="tmux, its plugin manager and config"
DEFAULT[tmux]=1
TMUX_LOCAL="$HOME/.config/maginthemer/tmux.conf" # sourced last by tmux.conf

detect_tmux() { [[ $HOME/.config/tmux/tmux.conf -ef $ROOT_DIR/modules/tmux/files/tmux.conf ]]; }

do_tmux() {
  pkg git tmux
  clone https://github.com/tmux-plugins/tpm.git "$HOME/.tmux/plugins/tpm"
  link modules/tmux/files/tmux.conf "$HOME/.config/tmux/tmux.conf"
  info "In tmux, press the prefix then Shift+I to install the plugins."
}

files_tmux() { echo "$ROOT_DIR/modules/tmux/files/tmux.conf"; }

settings_tmux() {
  echo "prefix|Prefix key"
  echo "mouse|Mouse"
  echo "status|Status bar position"
}

choices_tmux() {
  case $1 in
    prefix) printf '%s\n' C-s C-a C-b C-Space ;;
    mouse) printf '%s\n' on off ;;
    status) printf '%s\n' bottom top ;;
  esac
}

get_tmux() {
  case $1 in
    prefix) conf_get tmux prefix C-s ;;
    mouse) conf_get tmux mouse on ;;
    status) conf_get tmux status bottom ;;
  esac
}

set_tmux() {
  conf_set tmux "$1" "$2"
  local prefix
  prefix=$(get_tmux prefix)
  write_file "$TMUX_LOCAL" "# Written by maginthemer
set -g prefix $prefix
bind-key $prefix send-prefix
set -g mouse $(get_tmux mouse)
set-option -g status-position $(get_tmux status)"
  if tmux list-sessions >/dev/null 2>&1; then run tmux source-file "$TMUX_LOCAL"; fi
}
