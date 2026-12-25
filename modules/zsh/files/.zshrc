# ── Oh My Zsh ────────────────────────────────────────────────────────────────
# Prefer the copy next to this file, fall back to the one maginthemer creates.
if [[ -d "$ZDOTDIR/ohmyzsh" ]]; then
  export ZSH="$ZDOTDIR/ohmyzsh"
else
  export ZSH="$HOME/.oh-my-zsh"
fi

ZSH_THEME="" # prompt comes from starship (see bottom)

# Only load plugins that are actually installed, so a missing one does not
# print "plugin not found" on startup. Order matters: syntax-highlighting last.
_zsh_custom="${ZSH_CUSTOM:-$ZSH/custom}"
plugins=(git sudo archlinux)
# Per-device switches from "maginthemer config zsh" (all on when unset)
MT_AUTOSUGGESTIONS=1 MT_HIGHLIGHTING=1 MT_FZFTAB=1 MT_EZA=1 MT_BAT=1
[[ -r $HOME/.config/maginthemer/zsh.zsh ]] && source $HOME/.config/maginthemer/zsh.zsh
for _p _on in fzf-tab $MT_FZFTAB zsh-autosuggestions $MT_AUTOSUGGESTIONS zsh-syntax-highlighting $MT_HIGHLIGHTING; do
  (( _on )) && [[ -d "$_zsh_custom/plugins/$_p" ]] && plugins+=($_p)
done
unset _p _on _zsh_custom

zstyle ':fzf-tab:*' fzf-flags --height=50% --layout=reverse --border
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls -1 --color=always $realpath'

source $ZSH/oh-my-zsh.sh

# ── Environment ──────────────────────────────────────────────────────────────
export EDITOR=${EDITOR:-nvim}
export VISUAL=${VISUAL:-nvim}
export BIZHAWK_DIR=/usr/bin/bizhawk

# PATH (typeset -U keeps it free of duplicates).
export PNPM_HOME="$HOME/.local/share/pnpm"
typeset -U path PATH
path=(
  $HOME/.local/bin
  $HOME/.bun/bin
  $PNPM_HOME/bin
  $path
  $HOME/.dotnet/tools
)
export PATH

[[ -r "$HOME/.local/bin/env" ]] && . "$HOME/.local/bin/env"

# ── fzf (Catppuccin Mocha) ───────────────────────────────────────────────────
export FZF_DEFAULT_OPTS=" \
--color=bg+:#313244,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8 \
--color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc \
--color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 \
--color=selected-bg:#45475a \
--multi --height 40% --layout=reverse --border"

if (( $+commands[fzf] )); then
  source <(fzf --zsh) # key bindings (Ctrl-R, Ctrl-T, Alt-C) and completion
fi

# ── Node (nvm) ───────────────────────────────────────────────────────────────
[[ -r /usr/share/nvm/init-nvm.sh ]] && source /usr/share/nvm/init-nvm.sh

# ── Aliases ──────────────────────────────────────────────────────────────────
alias v=nvim
if (( MT_EZA && $+commands[eza] )); then
  alias ls='eza --icons --group-directories-first'
  alias ll='eza -l --icons --group-directories-first --git'
  alias la='eza -la --icons --group-directories-first --git'
  alias lt='eza --tree --level=2 --icons'
fi
(( MT_BAT && $+commands[bat] )) && alias cat='bat --paging=never'
alias zshrc='$EDITOR $ZDOTDIR/.zshrc'

# ── Prompt ───────────────────────────────────────────────────────────────────
# A prompt chosen with "maginthemer prompt" for this device wins
if [[ -r $HOME/.config/starship.local.toml ]]; then
  export STARSHIP_CONFIG=$HOME/.config/starship.local.toml
elif [[ $STARSHIP_CONFIG == */starship.local.toml ]]; then
  unset STARSHIP_CONFIG
fi
(( $+commands[starship] )) && eval "$(starship init zsh)"

# ── Machine-specific overrides (not tracked in git) ──────────────────────────
[[ -r "$ZDOTDIR/local.zsh" ]] && source "$ZDOTDIR/local.zsh"
