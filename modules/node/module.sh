# shellcheck shell=bash
DESC[node]="nvm and Node LTS"
DEFAULT[node]=1

detect_node() { [[ -r /usr/share/nvm/init-nvm.sh ]]; }

do_node() {
  pkg nvm
  if ((DRY_RUN)); then
    run nvm install --lts
    return 0
  fi
  # nvm is not written for "set -eu"
  set +eu
  source /usr/share/nvm/init-nvm.sh
  local rc=0
  if [[ "$(nvm version node)" == "N/A" ]]; then
    nvm install --lts
    rc=$?
  else
    warn "Node $(nvm version node) is already installed."
  fi
  set -eu
  return $rc
}
