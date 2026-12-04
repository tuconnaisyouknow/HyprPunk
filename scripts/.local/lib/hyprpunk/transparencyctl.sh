#!/usr/bin/env bash
# Picks which windows are see-through, with the wallpaper blurred behind them: all of
# them, the terminal alone or none, and whether they turn opaque while the computer saves
# power. Hyprland reads them (transparency_state.lua) and is reloaded to follow them; the
# shell watches them for its settings window, which comes here like `hyprpunk
# transparency`, and tells `saving` whether the power profile saves power.
#   transparencyctl.sh get
#   transparencyctl.sh set <all|terminal|none>
#   transparencyctl.sh saver get
#   transparencyctl.sh saver set <on|off>
#   transparencyctl.sh saving <on|off>

set -euo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/hyprpunk"
STATE_FILE="$STATE_DIR/transparency"
SAVER_FILE="$STATE_DIR/transparency-saver"
SAVING_FILE="$STATE_DIR/power-saving"

usage() {
  echo "Usage: $0 {get|set <all|terminal|none>|saver get|saver set <on|off>|saving <on|off>}"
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

# Whether the power profile saves power, as the shell last saw it: off when it hasn't
# said yet, like a computer without power-profiles-daemon
read_saving() {
  local saving="off"
  if [[ -r "$SAVING_FILE" ]]; then
    IFS= read -r saving <"$SAVING_FILE" || true
  fi
  [[ "$saving" == "on" ]] && printf 'on\n' || printf 'off\n'
}

# Written whole and swapped in, so nothing ever reads half a file
write_state() {
  local temporary
  mkdir -p "$STATE_DIR"
  temporary=$(mktemp --tmpdir="$STATE_DIR" transparency.XXXXXX)
  printf '%s\n' "$2" >"$temporary"
  mv -f "$temporary" "$1"
}

reload() {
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
  reload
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
    reload
    ;;
  *)
    usage >&2
    exit 1
    ;;
  esac
  ;;
saving)
  [[ $# -eq 2 && ("$2" == "on" || "$2" == "off") ]] || {
    usage >&2
    exit 1
  }
  # The shell says it at every start: Hyprland is reloaded only when it changed and the
  # windows would look different
  if [[ "$(read_saving)" != "$2" ]]; then
    write_state "$SAVING_FILE" "$2"
    if [[ "$(read_saver)" == "on" && "$(read_choice)" != "none" ]]; then
      reload
    fi
  fi
  ;;
*)
  usage >&2
  exit 1
  ;;
esac
