#!/usr/bin/env bash
# The keyboard layout, any of XKB's that writes the Latin alphabet, for Hyprland, the
# login screen and the TTYs. The choice, with its name for the settings to show, is kept
# in $XDG_STATE_HOME/hyprpunk/keyboard-layout (~/.local/state by default).
#   keyboard-layoutctl.sh get                       the layout and its variant
#   keyboard-layoutctl.sh list                      the layouts: code, variant, name
#   keyboard-layoutctl.sh set <layout> [variant]    from the shell
#   keyboard-layoutctl.sh init <layout> [variant]   from install.sh, through sudo
#   keyboard-layoutctl.sh ensure                    writes the choice again, after an update

set -euo pipefail

STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
STATE_DIR="$STATE_HOME/hyprpunk"
STATE_FILE="$STATE_DIR/keyboard-layout"
LAYOUTS_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/hyprpunk/keyboard-layouts"
# XKB's own list of layouts: the one kept here is read again when this one changes
XKB_RULES="/usr/share/X11/xkb/rules/evdev.xml"

layout="us"
variant=""

usage() {
  echo "Usage: $0 {get|list|set <layout> [variant]|init <layout> [variant]|ensure}"
}

###########
# CHOICES #
###########

# The file used to hold one word, fr or us. Lines it no longer writes are left behind.
read_state() {
  local line
  [[ -r "$STATE_FILE" ]] || return 0
  while IFS= read -r line; do
    case "$line" in
    layout=*) layout="${line#layout=}" ;;
    variant=*) variant="${line#variant=}" ;;
    fr) layout="fr" ;;
    esac
  done <"$STATE_FILE"
}

write_state() {
  printf 'layout=%s\nvariant=%s\nname=%s\n' "$layout" "$variant" "$(layout_name)" >"$STATE_FILE.tmp.$$"
  mv -f "$STATE_FILE.tmp.$$" "$STATE_FILE"
}

# Every layout and variant XKB knows: code, variant, name, split by tabs
all_layouts() {
  xkbcli list 2>/dev/null | awk -F"'" '
    /^layouts:/ { inside = 1; next }
    /^[a-z_]+:/ { inside = 0 }
    !inside { next }
    /^- layout:/ { code = $2 }
    /^  variant:/ { variant = $2 }
    /^  description:/ { sub(/^  description: /, ""); print code "\t" variant "\t" $0 }
  '
}

# A layout that writes the Latin alphabet: at least half of a to z on its plain keys.
# The others have no h j k l, and none of the letters the shortcuts are named after.
writes_latin() {
  local letters
  letters="$(xkbcli compile-keymap --layout "$1" --variant "$2" 2>/dev/null |
    sed -nE '/^[[:space:]]*key <A[B-E][0-9]+>/{s/symbols\[[^]]*\]//; s/^[^[]*\[[[:space:]]*([^], ]+).*/\1/p}' |
    grep -cx '[a-z]')" || true
  ((letters >= 13))
}

# The layouts you can pick, the Latin ones. Reading each takes a few seconds in all, so
# the list is kept until XKB's changes.
list_layouts() {
  local line code rest
  if [[ ! -s "$LAYOUTS_FILE" || "$XKB_RULES" -nt "$LAYOUTS_FILE" ]]; then
    mkdir -p "${LAYOUTS_FILE%/*}"
    all_layouts | while IFS= read -r line; do
      code="${line%%$'\t'*}"
      rest="${line#*$'\t'}"
      if writes_latin "$code" "${rest%%$'\t'*}"; then
        printf '%s\n' "$line"
      fi
    done >"$LAYOUTS_FILE.tmp.$$"
    if [[ -s "$LAYOUTS_FILE.tmp.$$" ]]; then
      mv -f "$LAYOUTS_FILE.tmp.$$" "$LAYOUTS_FILE"
    else
      rm -f "$LAYOUTS_FILE.tmp.$$"
    fi
  fi
  [[ -r "$LAYOUTS_FILE" ]] && cat "$LAYOUTS_FILE"
  return 0
}

# The layout as you'd read it ("French (BEPO)"), or its code when XKB can't be asked
layout_name() {
  local name
  name="$(list_layouts | awk -F'\t' -v code="$layout" -v variant="$variant" \
    '$1 == code && $2 == variant { print $3; exit }')"
  printf '%s\n' "${name:-$layout${variant:+ ($variant)}}"
}

require_layout() {
  list_layouts | awk -F'\t' -v code="$1" -v variant="$2" \
    '$1 == code && $2 == variant { found = 1 } END { exit !found }' || {
    echo "Unknown keyboard layout, or not a Latin one: $1${2:+ ($2)}. See: $0 list" >&2
    exit 2
  }
}

############
# APPLYING #
############

system_field() {
  localectl status 2>/dev/null | sed -n "s/^ *X11 $1: //p"
}

# The same layout for the login screen and the TTYs, keeping the keyboard's model and
# options. No password thanks to the polkit rule in keyboard/polkit, or through sudo
# when the installer asks ($1 = sudo).
apply_system_layout() {
  local prefix=() model options
  [[ "${1:-}" == sudo ]] && prefix=(sudo)
  command -v localectl >/dev/null 2>&1 || return 0
  [[ "$(system_field Layout)" == "$layout" && "$(system_field Variant)" == "$variant" ]] && return 0
  model="$(system_field Model)"
  options="$(system_field Options)"
  if ! "${prefix[@]}" localectl set-x11-keymap "$layout" "${model:-pc105}" "$variant" "$options"; then
    echo "Warning: the login screen and TTY keymap was not changed." >&2
  fi
}

# Hyprland reads the layout again when it reloads (keyboard_state.lua)
apply() {
  mkdir -p "$STATE_DIR"
  write_state
  if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null 2>&1; then
    if ! timeout 2s hyprctl reload >/dev/null 2>&1; then
      echo "Warning: Hyprland did not reload in time." >&2
    fi
  fi
  printf 'Keyboard layout: %s%s\n' "$layout" "${variant:+ ($variant)}"
}

case "${1:-}" in
get)
  read_state
  printf 'layout=%s\nvariant=%s\n' "$layout" "$variant"
  ;;
list) list_layouts ;;
set | init)
  [[ $# -eq 2 || $# -eq 3 ]] || {
    usage >&2
    exit 2
  }
  require_layout "$2" "${3:-}"
  layout="$2"
  variant="${3:-}"
  apply
  if [[ "$1" == init ]]; then
    apply_system_layout sudo
  else
    apply_system_layout
  fi
  ;;
ensure)
  read_state
  apply
  ;;
*)
  usage >&2
  exit 2
  ;;
esac
