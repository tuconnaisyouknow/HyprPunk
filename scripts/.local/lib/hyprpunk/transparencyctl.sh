#!/usr/bin/env bash
# Picks which windows are see-through, with the wallpaper blurred behind them: all of
# them, the terminal alone or none, and whether they turn opaque while the computer saves
# power. Hyprland reads both (transparency_state.lua) and is reloaded to follow them; the
# shell watches them for its settings window, which comes here like `hyprpunk
# transparency`, and asks for `apply` when the power profile changes.
#   transparencyctl.sh get
#   transparencyctl.sh set <all|terminal|none>
#   transparencyctl.sh saver get
#   transparencyctl.sh saver set <on|off>
#   transparencyctl.sh apply

set -euo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/hyprpunk"
STATE_FILE="$STATE_DIR/transparency"
SAVER_FILE="$STATE_DIR/transparency-saver"

usage() {
  echo "Usage: $0 {get|set <all|terminal|none>|saver get|saver set <on|off>|apply}"
}

# The saved choice, the terminal alone when there's none yet
read_choice() {
  local choice="terminal"
  if [[ -r "$STATE_FILE" ]]; then
    IFS= read -r choice <"$STATE_FILE" || true
  fi
  [[ "$choice" == "all" || "$choice" == "none" ]] && printf '%s\n' "$choice" || printf 'terminal\n'
}

# Opaque while saving power unless turned off, on when there's no choice yet
read_saver() {
  local saver="on"
  if [[ -r "$SAVER_FILE" ]]; then
    IFS= read -r saver <"$SAVER_FILE" || true
  fi
  [[ "$saver" == "off" ]] && printf 'off\n' || printf 'on\n'
}

# Written whole and swapped in, so nothing ever reads half a file
write_state() {
  local temporary
  mkdir -p "$STATE_DIR"
  temporary=$(mktemp --tmpdir="$STATE_DIR" transparency.XXXXXX)
  printf '%s\n' "$2" >"$temporary"
  mv -f "$temporary" "$1"
  hyprctl reload >/dev/null 2>&1 || true
}

case "${1:-}" in
get)
  [[ $# -eq 1 ]] || {
    usage >&2
    exit 1
  }
  read_choice
  ;;
set)
  [[ $# -eq 2 && ("$2" == "all" || "$2" == "terminal" || "$2" == "none") ]] || {
    usage >&2
    exit 1
  }
  write_state "$STATE_FILE" "$2"
  ;;
saver)
  case "${2:-}" in
  get)
    [[ $# -eq 2 ]] || {
      usage >&2
      exit 1
    }
    read_saver
    ;;
  set)
    [[ $# -eq 3 && ("$3" == "on" || "$3" == "off") ]] || {
      usage >&2
      exit 1
    }
    write_state "$SAVER_FILE" "$3"
    ;;
  *)
    usage >&2
    exit 1
    ;;
  esac
  ;;
apply)
  [[ $# -eq 1 ]] || {
    usage >&2
    exit 1
  }
  hyprctl reload >/dev/null 2>&1 || true
  ;;
*)
  usage >&2
  exit 1
  ;;
esac
