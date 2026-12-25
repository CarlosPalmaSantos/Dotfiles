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

if [[ -n $checkout ]]; then
  dir=$checkout
  # The package version ends in its commit. Until the checkout has that commit
  # it is older than the package, so pull, and keep trying on later runs.
  commit=${version##*.}
  has_commit() { git -C "$dir" merge-base --is-ancestor "$commit" HEAD 2>/dev/null; }
  if ! has_commit; then
    if [[ -z $(git -C "$dir" status --porcelain --untracked-files=no) ]]; then
      echo ">> $dir is older than the package ($version): pulling"
      git -C "$dir" pull --ff-only || true
    fi
    has_commit || {
      echo ">> $dir could not be updated to $version, running the old files." >&2
      echo ">> See why with: git -C $dir status && git -C $dir pull" >&2
    }
  fi
else
  dir=$data
  if [[ ! -f $seen || $(cat "$seen") != "$version" ]] || [[ ! -x $dir/maginthemer ]]; then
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
