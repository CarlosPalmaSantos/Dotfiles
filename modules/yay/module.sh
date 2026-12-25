# shellcheck shell=bash
DESC[yay]="yay AUR helper"
DEFAULT[yay]=0

detect_yay() { command -v yay >/dev/null 2>&1; }

do_yay() {
  if command -v yay >/dev/null 2>&1; then
    if ((UPDATING)); then run yay -Sua --noconfirm; else warn "yay is already installed."; fi
    return 0
  fi
  pkg git base-devel
  local tmp
  tmp="$(mktemp -d)"
  run git clone https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
  if ((DRY_RUN)); then
    run makepkg -si --noconfirm
  else
    (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
  fi
  rm -rf "$tmp"
}
