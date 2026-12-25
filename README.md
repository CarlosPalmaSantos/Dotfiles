# MaginThemer

Install, update and theme my Linux dotfiles (Arch-based systems): zsh, nvim,
kitty, tmux, lazygit and starship.

## Use

```sh
./maginthemer        # menu: Modules, Update, Theme, Prompt
```

The first install also links `maginthemer` into `~/.local/bin`.

| Command | What it does |
|---|---|
| `maginthemer install` | pick modules (or `--all`, `--only zsh,nvim`) |
| `maginthemer update` | pull the repo, upgrade packages, refresh saved modules |
| `maginthemer theme [NAME]` | change kitty theme, `--font`, `--size`, `--opacity` |
| `maginthemer prompt [NAME]` | starship preset, `shared` or `edit` |
| `maginthemer status` | saved modules, prompt and look |

Add `--dry-run` to see what would happen, `--skip tmux,kde` to leave modules
out, and `--list` for theme, font and prompt names.

Modules are remembered per device in `~/.local/state/maginthemer`. Unticking one
stops updating it; nothing is uninstalled. Existing files are renamed to
`*.bak-<date>` before a link replaces them.

## Themes

Kitty choices go to `kitty/.config/kitty/local.conf` and prompt presets to
`~/.config/starship.local.toml`, so each device can look different.

The `yami-*` themes use the palettes of [YAMI](https://github.com/Trendorin/yami)
and work without it. `yami-live` appears when YAMI is installed. Add your own
theme by dropping a `.conf` file in `kitty/.config/kitty/themes/`.

## Neovim

Notifications are off by default (errors still show). `<leader>un` toggles them.

## Layout

```
maginthemer   the command
lib/          common, look, prompt, modules, ui
kitty/ nvim/ zsh/ starship/ tmux/ lazygit/   the configs
```
