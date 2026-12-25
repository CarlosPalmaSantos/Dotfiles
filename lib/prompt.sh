# Starship prompt: a preset for this device only, or edit the config.
# shellcheck shell=bash

SHARED_PROMPT="$ROOT_DIR/starship/.config/starship.toml"
LOCAL_PROMPT="$HOME/.config/starship.local.toml" # .zshrc prefers this one

prompt_names() {
  echo shared
  if command -v starship >/dev/null 2>&1; then starship preset --list | grep .; fi
  echo edit
}

current_prompt() {
  if [[ -f $LOCAL_PROMPT ]]; then
    sed -n '1s/^# maginthemer preset: //p' "$LOCAL_PROMPT" | grep . || echo "custom (this device)"
  else
    echo shared
  fi
}

prompt_preview() {
  local tmp
  case $1 in
    edit) printf '  %sOpens the active starship config in your editor.%s\n' "$C_DIM" "$C_OFF" ;;
    shared) printf '  %sThe prompt from this repo, the same on every device.%s\n' "$C_DIM" "$C_OFF" ;;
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

apply_prompt() { # shared | edit | preset name
  local choice=$1 file
  [[ $HOME/.config/zsh/.zshrc -ef $ROOT_DIR/zsh/.config/zsh/.zshrc ]] ||
    die "Zsh is not set up from this repo: run 'maginthemer install --only zsh' first."
  case $choice in
    edit)
      file=$SHARED_PROMPT
      [[ ! -f $LOCAL_PROMPT ]] || file=$LOCAL_PROMPT
      info "Editing $file"
      run ${EDITOR:-nvim} "$file"
      ;;
    shared)
      if [[ -f $LOCAL_PROMPT ]]; then run mv "$LOCAL_PROMPT" "$LOCAL_PROMPT.bak-$STAMP"; fi
      info "Using the shared prompt. Open a new terminal."
      ;;
    *)
      command -v starship >/dev/null 2>&1 || die "starship is not installed."
      starship preset --list | grep -qx -- "$choice" || die "Unknown preset: $choice (see --list)"
      # Keep a hand-edited file before overwriting it
      if [[ -f $LOCAL_PROMPT ]]; then run cp "$LOCAL_PROMPT" "$LOCAL_PROMPT.bak-$STAMP"; fi
      if ((DRY_RUN)); then
        info "would write preset $choice to $LOCAL_PROMPT"
      else
        { echo "# maginthemer preset: $choice"; starship preset "$choice"; } >"$LOCAL_PROMPT"
      fi
      info "Prompt set to $choice. Open a new terminal."
      ;;
  esac
}
