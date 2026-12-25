# Dotfiles

These are my configurations for common tools I use in Linux.

## Supported Tools

- kitty
- lazygit
- nvim
- tmux
- zsh
- starship

## Install

For Arch-based systems:

```sh
./install.sh            # menu, nothing ticked: pick what you want
./install.sh --dry-run  # show what it would do, change nothing
./install.sh --only zsh,nvim
./install.sh --all --skip tmux,kde
./install.sh --all
```

The KDE option only appears on machines with
KDE Plasma. Existing files are renamed to `*.bak-<date>` before a link replaces them.
