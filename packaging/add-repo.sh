#!/usr/bin/env bash
# Run once per device: adds the repository to pacman and installs maginthemer.
set -euo pipefail

if ! grep -q '^\[maginthemer\]' /etc/pacman.conf; then
  sudo tee -a /etc/pacman.conf >/dev/null <<'CONF'

[maginthemer]
# Unsigned: trusts whoever can publish releases in this GitHub repository
SigLevel = Optional TrustAll
Server = https://github.com/CarlosPalmaSantos/Dotfiles/releases/download/repo
CONF
fi
sudo pacman -Syu maginthemer
