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

## Kitty themes

The menu asks for theme, font, size and opacity when `kitty` is ticked. The
choice goes to `kitty/.config/kitty/local.conf`, which git ignores, so each
device can look different. Without the menu:

```sh
./install.sh --only kitty --theme yami-blood --font monocraft
./install.sh --list
```

The `yami-*` themes use the palettes of [YAMI](https://github.com/Trendorin/yami)
and work without it. `yami-live` appears when YAMI is installed and follows its
current palette. Add your own theme by dropping a `.conf` file in
`kitty/.config/kitty/themes/`.
