# shellcheck shell=bash
DESC[kde]="KDE: kitty as default terminal, Ctrl+Alt+T"
DEFAULT[kde]=1 # only offered when Plasma is installed

detect_kde() { false; }

do_kde() {
  if ! command -v kitty >/dev/null 2>&1 && ((!DRY_RUN)); then
    die "kitty is not installed: select it too, or leave kde out."
  fi
  run kwriteconfig6 --file kdeglobals --group General --key TerminalApplication kitty
  run kwriteconfig6 --file kdeglobals --group General --key TerminalService kitty.desktop
  run kwriteconfig6 --file kglobalshortcutsrc --group org.kde.konsole.desktop --key _launch "none,none,Konsole"
  run kwriteconfig6 --file kglobalshortcutsrc --group kitty-shortcut.desktop --key _launch "Ctrl+Alt+T,none,Kitty Terminal"
  if ((DRY_RUN)); then
    run kquitapp6 kglobalaccel
  else
    kquitapp6 kglobalaccel || true
    kglobalaccel6 >/dev/null 2>&1 &
  fi
}
