#!/usr/bin/env bash
# Run once per device: adds the [magin] repository to pacman and installs maginconfig.
set -euo pipefail

# Drop the old [maginthemer] repository, published from this repository before
sudo sed -i '/^\[maginthemer\]/,/^Server/d' /etc/pacman.conf

if ! grep -q '^\[magin\]' /etc/pacman.conf; then
  sudo tee -a /etc/pacman.conf >/dev/null <<'CONF'

[magin]
# Unsigned: trusts whoever can publish releases in magin-repos
SigLevel = Optional TrustAll
Server = https://github.com/CarlosPalmaSantos/magin-repos/releases/download/repo
CONF
fi
sudo pacman -Syu maginconfig
