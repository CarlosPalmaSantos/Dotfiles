# MaginConfig

Install, update and theme my Linux dotfiles (Arch-based systems): zsh, nvim,
kitty, tmux, lazygit and starship.

## Use

```sh
./maginconfig        # menu: Install, Update, Reinstall, Config
```

The first install also links `maginconfig` into `~/.local/bin`.

| Command | What it does |
|---|---|
| `maginconfig install` | answer one screen per category (or `--all`, `--only zsh,rust`) |
| `maginconfig update` | pull the repo, upgrade packages, refresh saved modules |
| `maginconfig reinstall` | reinstall packages, plugins and links of saved modules |
| `maginconfig theme [NAME]` | change kitty theme, `--font`, `--size`, `--opacity` |
| `maginconfig prompt [NAME]` | starship preset, `shared` or `edit` |
| `maginconfig config [MODULE [KEY VALUE]]` | settings per module, or edit its files |
| `maginconfig status` | saved modules, prompt and look |
| `maginconfig --version` | version, also shown in the menu header |

`install` asks, in order:

1. Programming tools? If yes, which: node, bun, .NET, Java, Rust, Go, Python,
   Deno, pnpm, Zig, C/C++.
2. Terminal emulator: kitty (with its config and look), Ghostty, Alacritty,
   WezTerm, foot, Konsole.
3. Shells: zsh (with its config), fish, Nushell, and which one is your login shell.
4. Tools: yay, Neovim, tmux, lazygit.
5. Packages from the `[magin]` repository, as `pacman` lists them.

Only kitty, zsh, nvim, tmux and lazygit come with configuration; the rest are
just installed.

Add `--dry-run` to see what would happen, `--skip tmux,kde` to leave modules
out, and `--list` for theme, font and prompt names.

The menu icons need a Nerd Font; `MAGINCONFIG_ICONS=0` hides them.

Modules are remembered per device in `~/.local/state/maginconfig`. Unticking one
stops updating it; nothing is uninstalled. Existing files are renamed to
`*.bak-<date>` before a link replaces them.

## Install as a package

The package is built and published by
[magin-repos](https://github.com/CarlosPalmaSantos/magin-repos). Once per device:

```sh
./packaging/add-repo.sh
```

It adds the `[magin]` repository to `/etc/pacman.conf` and installs the
package. From then on `yay -S maginconfig` (or `yay -Syu`) updates it; run
`maginconfig` once afterwards to apply the new version. magin-repos checks for
new commits on `main` every 6 hours; run its `build` workflow to publish sooner.

The package runs from `~/dotfiles` when that checkout exists (and pulls it after
a package update), otherwise from a copy in `~/.local/share/maginconfig`.
`MAGINCONFIG_DIR` picks another checkout. The repository is unsigned.

## Coming from maginthemer

`yay -Syu` offers to replace the `maginthemer` package with `maginconfig`. On
the next run your settings move to `~/.config/maginconfig` and
`~/.local/state/maginconfig`; the old paths stay as links, and the
`maginthemer` command still works.

## Themes

Settings are per device: `~/.config/maginconfig/`, plus kitty's `local.conf` and
`~/.config/starship.local.toml`.

The `yami-*` themes use the palettes of [YAMI](https://github.com/Trendorin/yami)
and work without it. `yami-live` appears when YAMI is installed. Add your own
theme by dropping a `.conf` file in `modules/kitty/files/themes/`.

## Notifications

Off by default: Neovim (errors still show), long commands in the prompt, and
kitty. Turn each on in `maginconfig config`.

## Layout

```
maginconfig              the command
lib/                     common helpers and the menu
modules/<name>/module.sh install and settings for one module
modules/<name>/files/    its config files
lib/catalog.sh           modules that are only packages, one line each
```
