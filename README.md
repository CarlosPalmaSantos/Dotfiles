# MaginThemer

Install, update and theme my Linux dotfiles (Arch-based systems): zsh, nvim,
kitty, tmux, lazygit and starship.

## Use

```sh
./maginthemer        # menu: Modules, Update, Config
```

The first install also links `maginthemer` into `~/.local/bin`.

| Command | What it does |
|---|---|
| `maginthemer install` | pick modules (or `--all`, `--only zsh,nvim`) |
| `maginthemer update` | pull the repo, upgrade packages, refresh saved modules |
| `maginthemer theme [NAME]` | change kitty theme, `--font`, `--size`, `--opacity` |
| `maginthemer prompt [NAME]` | starship preset, `shared` or `edit` |
| `maginthemer config [MODULE [KEY VALUE]]` | settings per module, or edit its files |
| `maginthemer status` | saved modules, prompt and look |

Add `--dry-run` to see what would happen, `--skip tmux,kde` to leave modules
out, and `--list` for theme, font and prompt names.

Modules are remembered per device in `~/.local/state/maginthemer`. Unticking one
stops updating it; nothing is uninstalled. Existing files are renamed to
`*.bak-<date>` before a link replaces them.

## Themes

Settings are per device: `~/.config/maginthemer/`, plus kitty's `local.conf` and
`~/.config/starship.local.toml`.

The `yami-*` themes use the palettes of [YAMI](https://github.com/Trendorin/yami)
and work without it. `yami-live` appears when YAMI is installed. Add your own
theme by dropping a `.conf` file in `modules/kitty/files/themes/`.

## Notifications

Off by default: Neovim (errors still show), long commands in the prompt, and
kitty. Turn each on in `maginthemer config`.

## Layout

```
maginthemer              the command
lib/                     common helpers and the menu
modules/<name>/module.sh install and settings for one module
modules/<name>/files/    its config files
```
