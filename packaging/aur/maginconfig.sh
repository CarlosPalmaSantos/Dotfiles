#!/usr/bin/env bash
# Launcher installed by the package. MaginConfig links its config files into
# your home and writes settings, so it runs from a copy you own, refreshed
# whenever pacman/yay installs a new version.
set -euo pipefail

share=${MAGINCONFIG_SHARE:-/usr/share/maginconfig}
data_home=${XDG_DATA_HOME:-$HOME/.local/share}
state_home=${XDG_STATE_HOME:-$HOME/.local/state}
data=$data_home/maginconfig
seen=$state_home/maginconfig/package-version
version=$(cat "$share/VERSION")

# A git checkout (MAGINCONFIG_DIR or ~/dotfiles) wins over the packaged copy.
# It may still be from before the rename from maginthemer.
checkout=${MAGINCONFIG_DIR:-${MAGINTHEMER_DIR:-}}
if [[ -z $checkout ]] && [[ -x $HOME/dotfiles/maginconfig || -x $HOME/dotfiles/maginthemer ]]; then
  checkout=$HOME/dotfiles
fi

# Move what maginthemer left, keeping the old path as a link: configs in your
# home point into the data folder
adopt() { # base-folder
  local old=$1/maginthemer new=$1/maginconfig
  [[ -d $old && ! -L $old && ! -e $new ]] || return 0
  echo ">> Moving $old to $new"
  mv "$old" "$new"
  ln -s "$new" "$old"
}
adopt "$state_home"
[[ -n $checkout ]] || adopt "$data_home"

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
  if [[ ! -f $seen || $(cat "$seen") != "$version" ]] || [[ ! -x $dir/maginconfig ]]; then
    echo ">> Installing MaginConfig $version into $dir"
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
cmd=$dir/maginconfig
[[ -x $cmd ]] || cmd=$dir/maginthemer # a checkout that could not be pulled
exec "$cmd" "$@"
