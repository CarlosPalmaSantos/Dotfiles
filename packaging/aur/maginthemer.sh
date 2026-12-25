#!/usr/bin/env bash
# Launcher installed by the package. MaginThemer links its config files into
# your home and writes settings, so it runs from a copy you own, refreshed
# whenever pacman/yay installs a new version.
set -euo pipefail

share=${MAGINTHEMER_SHARE:-/usr/share/maginthemer}
data=${XDG_DATA_HOME:-$HOME/.local/share}/maginthemer
seen=${XDG_STATE_HOME:-$HOME/.local/state}/maginthemer/package-version
version=$(cat "$share/VERSION")

# A git checkout (MAGINTHEMER_DIR or ~/dotfiles) wins over the packaged copy
checkout=${MAGINTHEMER_DIR:-}
[[ -n $checkout || ! -x $HOME/dotfiles/maginthemer ]] || checkout=$HOME/dotfiles

changed=0
[[ -f $seen && $(cat "$seen") == "$version" ]] || changed=1

if [[ -n $checkout ]]; then
  dir=$checkout
  if ((changed)) && [[ -z $(git -C "$dir" status --porcelain --untracked-files=no) ]]; then
    echo ">> Package updated to $version: pulling $dir"
    git -C "$dir" pull --ff-only || echo ">> Pull failed, using the current files" >&2
  fi
else
  dir=$data
  if ((changed)) || [[ ! -x $dir/maginthemer ]]; then
    echo ">> Installing MaginThemer $version into $dir"
    # Keep the previous version, in case you had edited a file
    if [[ -d $dir ]]; then
      rm -rf "$dir.previous"
      cp -a "$dir" "$dir.previous"
    fi
    mkdir -p "$dir"
    # Copies over the old files; local.conf and other extras stay
    cp -a "$share/." "$dir/"
  fi
fi

mkdir -p "$(dirname "$seen")"
echo "$version" >"$seen"
exec "$dir/maginthemer" "$@"
