# shellcheck shell=bash
DESC[bun]="Bun runtime"
DEFAULT[bun]=0

detect_bun() { command -v bun >/dev/null 2>&1; }
do_bun() { pkg bun; }
