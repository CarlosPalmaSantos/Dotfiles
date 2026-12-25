# shellcheck shell=bash
DESC[lazygit]="lazygit and its config"
DEFAULT[lazygit]=1

detect_lazygit() { [[ $HOME/.config/lazygit/config.yml -ef $ROOT_DIR/modules/lazygit/files/config.yml ]]; }

do_lazygit() {
  pkg lazygit
  link modules/lazygit/files/config.yml "$HOME/.config/lazygit/config.yml"
}

files_lazygit() { echo "$ROOT_DIR/modules/lazygit/files/config.yml"; }
