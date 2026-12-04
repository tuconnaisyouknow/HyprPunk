#!/usr/bin/env bash
# Remembers the wallpaper and hands it to awww, which starts without one (autostart.lua).
# Wallpapers live in ~/Pictures/Wallpapers/<theme>/<subtheme>/, and the one you pick
# decides the whole look: the theme, the colors, Brave's and the login screen. Each
# theme remembers its last wallpaper, starts on the one defaults.conf names, and lists them
# in the order its order.conf gives.
#   wallpaperctl.sh apply          puts the saved one back, fading in (login, new screen)
#   wallpaperctl.sh set <image>    saves it and shows it with a transition (the shell's selector)
#   wallpaperctl.sh theme <theme>  switches to the theme's last wallpaper, or its default one
#   wallpaperctl.sh themes         prints each theme, the wallpaper it would switch to and its thumbnail (the theme picker)
#   wallpaperctl.sh list [theme]   prints each wallpaper's theme, then the wallpapers in order, their thumbnails and
#                                  their palette's accent, secondary and surface (every theme's by default)
#   wallpaperctl.sh reset          back to the current theme's default wallpaper
#   wallpaperctl.sh login          gives the login screens the saved one's video and your desktop's look again
#                                  (a new glass or regional format)
#   wallpaperctl.sh ensure         gives the saved one's look again without showing it (the default one's the
#                                  first time), and makes every thumbnail (install.sh)
#   wallpaperctl.sh status         prints the saved one and its theme
set -euo pipefail

STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
STATE_DIR="$STATE_HOME/hyprpunk"
STATE_FILE="$STATE_DIR/wallpaper.conf"
LOCK_FILE="${STATE_FILE}.lock"
WALLPAPER_DIR="$HOME/Pictures/Wallpapers"
DEFAULTS="$WALLPAPER_DIR/defaults.conf"
DEFAULT_THEME="neon"
MATUGEN_DIR="$HOME/.config/matugen"
PALETTES="$MATUGEN_DIR/palettes.conf"
PERSONAL_COLORS="$MATUGEN_DIR/personal.toml"
PERSONAL_LOG="$STATE_DIR/personal-colors.log"
THUMBNAIL_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/hyprpunk/thumbnails"
LIB_DIR="$HOME/.local/lib/hyprpunk"
LOGIN_SCREEN="/usr/local/bin/hyprpunk-login-screen"
LOGIN_COLORS="$STATE_DIR/login-colors.conf"
# The new wallpaper grows as a circle out of the island, where the selector opens
TRANSITION=(--transition-type grow --transition-pos top --transition-duration 1.2 --transition-fps 60)
# The saved one comes back out of the background Hyprland shows before it, the login
# screen's own color, rather than appearing at once
ARRIVAL=(--transition-type fade --transition-duration 1 --transition-fps 60)

usage() {
  cat <<EOF
Usage:
  $(basename "$0") apply
  $(basename "$0") set <image>
  $(basename "$0") theme <theme>
  $(basename "$0") themes
  $(basename "$0") list [theme]
  $(basename "$0") reset
  $(basename "$0") login
  $(basename "$0") ensure
  $(basename "$0") status
EOF
}

# One change at a time, even when the selector and a new screen ask together
acquire_lock() {
  command -v flock >/dev/null 2>&1 || {
    echo "flock is required to update the wallpaper state." >&2
    exit 3
  }
  mkdir -p "$STATE_DIR"
  exec 9>"$LOCK_FILE"
  flock -w 10 -x 9 || {
    echo "Timed out waiting for the wallpaper state lock." >&2
    exit 3
  }
}

# The value of a key=value line, empty when the file or the key is missing
conf_value() {
  [[ -f "$1" ]] || return 0
  awk -F= -v key="$2" '$1 == key { print substr($0, length($1) + 2); exit }' "$1"
}

# The state holds the wallpaper, and each theme's last one under the theme's name
read_key() {
  conf_value "$STATE_FILE" "$1"
}

# The theme is the wallpaper's first folder under ~/Pictures/Wallpapers
theme_of() {
  local relative="${1#"$WALLPAPER_DIR"/}"
  printf '%s\n' "${relative%%/*}"
}

# Its subtheme is the folder below, and names its login screen
subtheme_of() {
  local relative="${1#"$WALLPAPER_DIR"/*/}"
  printf '%s\n' "${relative%%/*}"
}

validate_theme() {
  [[ "$1" != */* && "$1" != .* && -d "$WALLPAPER_DIR/$1" ]] || {
    echo "Theme not found: $1" >&2
    return 1
  }
}

# A wallpaper only counts inside <theme>/<subtheme>/, where its theme can be read
validate_wallpaper() {
  local path="$1" relative
  [[ "$path" != *$'\n'* && -f "$path" ]] || {
    echo "Wallpaper not found: $path" >&2
    return 1
  }
  relative="${path#"$WALLPAPER_DIR"/}"
  [[ "$relative" != "$path" && "$relative" == */*/* && "$relative" != */*/*/* ]] || {
    echo "Wallpaper outside $WALLPAPER_DIR/<theme>/<subtheme>/: $path" >&2
    return 1
  }
  case "${path,,}" in
  *.jpg | *.jpeg | *.png | *.webp) ;;
  *)
    echo "Unsupported wallpaper format: $path" >&2
    return 1
    ;;
  esac
}

# Every theme with a wallpaper, as theme<tab>wallpaper: the default one first, the others
# in their folders' order
list_themes() {
  local theme wallpaper
  {
    printf '%s\n' "$DEFAULT_THEME"
    find -L "$WALLPAPER_DIR" -mindepth 1 -maxdepth 1 -type d ! -name '.*' ! -name "$DEFAULT_THEME" -printf '%f\n' |
      LC_ALL=C sort
  } | while IFS= read -r theme; do
    wallpaper="$(theme_wallpaper "$theme" 2>/dev/null)" || continue
    printf '%s\t%s\n' "$theme" "$wallpaper"
  done
}

# The pickers show thumbnails: Qt decodes the whole picture to shrink it, which takes up
# to a second for a 4K wallpaper and a few milliseconds for a thumbnail. Each one is made
# once, and again only when its wallpaper changes.
thumbnail_of() {
  printf '%s/%s.jpg\n' "$THUMBNAIL_DIR" "${1#"$WALLPAPER_DIR"/}"
}

make_thumbnail() {
  local thumbnail
  thumbnail="$(thumbnail_of "$1")"
  [[ "$thumbnail" -nt "$1" ]] && return 0
  mkdir -p "${thumbnail%/*}"
  if magick "$1[0]" -thumbnail 640x360 -quality 85 "$thumbnail.tmp.jpg"; then
    mv -f "$thumbnail.tmp.jpg" "$thumbnail"
  else
    rm -f "$thumbnail.tmp.jpg"
    echo "Unable to make a thumbnail of $1" >&2
  fi
}

# Adds the thumbnail to lines ending with a wallpaper, making the missing ones side by side
with_thumbnails() {
  local lines=() line running=0 cores
  cores="$(nproc)"
  mapfile -t lines
  for line in "${lines[@]}"; do
    make_thumbnail "${line##*$'\t'}" &
    running=$((running + 1))
    if ((running >= cores)); then
      wait -n || true
      running=$((running - 1))
    fi
  done
  wait
  for line in "${lines[@]}"; do
    printf '%s\t%s\n' "$line" "$(thumbnail_of "${line##*$'\t'}")"
  done
}

# Adds the palette's accent, secondary and surface to lines starting with a wallpaper,
# so the selector shows the colors before you pick. A wallpaper without a palette gets
# none, and setting it says why.
with_colors() {
  local line palette
  while IFS= read -r line; do
    if palette="$(palette_of "${line%%$'\t'*}" 2>/dev/null)"; then
      printf '%s\t%s\n' "$line" "$(jq -r '.colors | [.primary, .secondary, .surface] | map(.default.color) | join("\t")' "$palette")"
    else
      printf '%s\n' "$line"
    fi
  done
}

# Puts the theme before lines starting with a wallpaper, so the shell holds every theme's
# list and shows a new theme's at once, before its look is in place
with_themes() {
  local line
  while IFS= read -r line; do
    printf '%s\t%s\n' "$(theme_of "${line%%$'\t'*}")" "$line"
  done
}

# Subthemes in their folders' order, then the wallpapers by name
# A theme's wallpapers in the order its order.conf gives, one <subtheme>/<file> per line.
# The ones it doesn't name come after, alphabetically, so a new one shows up at once.
list_wallpapers() {
  validate_theme "$1"
  local order="$WALLPAPER_DIR/$1/order.conf"
  [[ -f "$order" ]] || order=/dev/null
  find -L "$WALLPAPER_DIR/$1" -mindepth 2 -maxdepth 2 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) |
    LC_ALL=C sort |
    awk -v dir="$WALLPAPER_DIR/$1/" -v order="$order" '
      FILENAME == order {
        sub(/[ \t\r]+$/, "")
        if ($0 != "" && $0 !~ /^#/ && !($0 in rank)) rank[$0] = ++named
        next
      }
      {
        relative = substr($0, length(dir) + 1)
        if (relative in rank) found[rank[relative]] = $0
        else rest[++others] = $0
      }
      END {
        for (i = 1; i <= named; i++) if (i in found) print found[i]
        for (i = 1; i <= others; i++) print rest[i]
      }
    ' "$order" -
}

# Every theme's wallpapers, the themes in their own order
every_wallpaper() {
  list_themes | cut -f1 | while IFS= read -r theme; do list_wallpapers "$theme"; done
}

# The theme's wallpaper before you've picked one there: the one defaults.conf names,
# its first one when it names none that exists
default_wallpaper() {
  local default
  default="$(conf_value "$DEFAULTS" "$1")"
  if [[ -n "$default" ]] && validate_wallpaper "$WALLPAPER_DIR/$1/$default" 2>/dev/null; then
    printf '%s\n' "$WALLPAPER_DIR/$1/$default"
    return 0
  fi
  default="$(list_wallpapers "$1" | head -n 1)"
  [[ -n "$default" ]] || {
    echo "No wallpaper in theme: $1" >&2
    return 1
  }
  printf '%s\n' "$default"
}

# The theme's last wallpaper while it still exists, its default one otherwise
theme_wallpaper() {
  local last
  last="$(read_key "$1")"
  if [[ -n "$last" ]] && validate_wallpaper "$last" 2>/dev/null && [[ "$(theme_of "$last")" == "$1" ]]; then
    printf '%s\n' "$last"
  else
    default_wallpaper "$1"
  fi
}

# Saves the wallpaper and remembers it as its theme's last one, keeping the others'
write_state() {
  local wallpaper="$1" theme tmp
  theme="$(theme_of "$wallpaper")"
  mkdir -p "$STATE_DIR"
  tmp="$(mktemp --tmpdir="$STATE_DIR" wallpaper-state.XXXXXX)"
  {
    printf 'wallpaper=%s\n' "$wallpaper"
    printf '%s=%s\n' "$theme" "$wallpaper"
    if [[ -f "$STATE_FILE" ]]; then
      awk -F= -v theme="$theme" '$1 != "wallpaper" && $1 != theme' "$STATE_FILE"
    fi
  } >"$tmp"
  mv -f "$tmp" "$STATE_FILE"
}

# The saved wallpaper, or the default theme's when it's missing or moved
saved_wallpaper() {
  local wallpaper
  wallpaper="$(read_key wallpaper)"
  if validate_wallpaper "$wallpaper" 2>/dev/null; then
    printf '%s\n' "$wallpaper"
  else
    theme_wallpaper "$DEFAULT_THEME"
  fi
}

# Shows the wallpaper, the other arguments go to awww img (the transition)
show_wallpaper() {
  local wallpaper="$1" attempts=0
  shift

  # awww-daemon starts alongside us at login, give it up to 5 seconds
  until awww query >/dev/null 2>&1; do
    attempts=$((attempts + 1))
    if ((attempts >= 50)); then
      echo "Unable to apply wallpaper: awww-daemon is not ready." >&2
      return 2
    fi
    sleep 0.1
  done
  awww img "$@" -- "$wallpaper"
}

# Every wallpaper has its own palette, picked by hand and named in palettes.conf
palette_of() {
  local name
  name="$(conf_value "$PALETTES" "${1#"$WALLPAPER_DIR"/}")"
  [[ -n "$name" && -f "$MATUGEN_DIR/palettes/$name.json" ]] || {
    echo "No palette for this wallpaper: $1" >&2
    return 1
  }
  printf '%s\n' "$MATUGEN_DIR/palettes/$name.json"
}

# matugen fills the templates from it, with the colors that mean something
# (meanings.json), which no palette holds. They also get the palette's name, for what's
# kept ready for each palette (bat's theme), and the wallpaper's theme, which the shell
# takes with its colors: neon emits its light. matugen's own config by default, every
# app's colors, Brave's included, kept between sessions. The other arguments go to matugen.
render_colors() {
  local palette
  palette="$(palette_of "$1")"
  matugen -q "${@:2}" --import-json "$MATUGEN_DIR/meanings.json" \
    --import-json-string "{\"palette\": \"$(basename "$palette" .json)\", \"theme\": \"$(theme_of "$1")\"}" json "$palette"
}

# Your own apps' colors (personal.toml), after HyprPunk's and at the same low priority:
# their post_hooks tell them in turn. A broken template stops only yours, none of them
# written, and personal-colors.log says why.
render_personal() {
  [[ -f "$PERSONAL_COLORS" ]] || return 0
  (
    renice -n 19 -p "$BASHPID" >/dev/null
    render_colors "$1" -c "$PERSONAL_COLORS"
  ) >"$PERSONAL_LOG" 2>&1 || true
}

# The open apps take the colors matugen wrote, one after another, in the order you'd
# notice them: told all at once, they redraw together and the screens miss frames in the
# middle of the transition. At the lowest priority, for what a step has to build.
tell_apps() {
  nice -n 19 bash -s <<'TELL' >/dev/null 2>&1 || true
# The borders, without reloading Hyprland, which freezes every screen for a few frames
hyprctl eval 'dofile(os.getenv("HOME") .. "/.config/hypr/accent.lua")'
# kitty reads its colors again on SIGUSR1
pkill -USR1 -x kitty
# Open GTK 3 apps only read the theme anew when its name changes
gsettings set org.gnome.desktop.interface gtk-theme '' && gsettings set org.gnome.desktop.interface gtk-theme HyprPunk
# The folders' icon theme, built if it's a new accent
~/.local/lib/hyprpunk/foldersctl.sh apply
# Brave's color, through its root tool, which polkit lets through. Skipped without Brave.
[ -x /usr/local/bin/hyprpunk-brave-color ] && pkexec /usr/local/bin/hyprpunk-brave-color "$(cat ~/.local/state/hyprpunk/brave-color)"
# A running tmux, the prompts on screen (.zshrc draws them again on SIGURG, which every
# other program ignores), open btops and cavas (SIGUSR2)
tmux source-file ~/.local/state/hyprpunk/tmux-colors.conf
pkill -URG -x zsh
pkill -USR2 -x btop
pkill -USR2 -x cava
# bat's themes, built again if a palette changed
~/.local/lib/hyprpunk/batctl.sh ensure
TELL
}

# pkexec, since the login screen is the system's, and polkit lets this tool through. It
# gets the desktop's look on its input: the colors matugen wrote for it, the glass and
# the regional formats its clock follows.
set_login_screen() {
  {
    cat "$LOGIN_COLORS"
    printf 'glass=%s\n' "$("$LIB_DIR/glassctl.sh" get)"
    printf 'region=%s\n' "$("$LIB_DIR/locale-profilectl.sh" get)"
  } | pkexec "$LOGIN_SCREEN" "$(subtheme_of "$1")"
}

# A new wallpaper and its look. A wallpaper without a palette stops here, before
# anything changes. Then the transition starts as soon as you pick it, since awww doesn't
# wait for it to end, and the colors, which take matugen a moment, land during it: the
# shell's as soon as they're written, the apps' one after another, yours last. It's
# saved only once both are in place, so a failure leaves the old one to come back at
# login. The login screen comes last, since you only see it at the next login. Without
# awww arguments the wallpaper isn't shown (install.sh).
switch_to() {
  local wallpaper="$1"
  shift
  palette_of "$wallpaper" >/dev/null
  if (($#)); then
    show_wallpaper "$wallpaper" "$@"
  fi
  render_colors "$wallpaper"
  tell_apps
  render_personal "$wallpaper"
  write_state "$wallpaper"
  set_login_screen "$wallpaper"
}

command="${1:-}"
case "$command:$#" in
apply:1)
  acquire_lock
  wallpaper="$(saved_wallpaper)"
  # Its look is already in place, unless the saved one is gone and the default replaces it
  if [[ "$wallpaper" == "$(read_key wallpaper)" ]]; then
    show_wallpaper "$wallpaper" "${ARRIVAL[@]}"
  else
    switch_to "$wallpaper" "${ARRIVAL[@]}"
  fi
  ;;
set:2)
  acquire_lock
  wallpaper="$(realpath -m -s -- "$2")"
  validate_wallpaper "$wallpaper"
  switch_to "$wallpaper" "${TRANSITION[@]}"
  ;;
theme:2)
  acquire_lock
  validate_theme "$2"
  switch_to "$(theme_wallpaper "$2")" "${TRANSITION[@]}"
  ;;
themes:1)
  list_themes | with_thumbnails
  ;;
list:1)
  every_wallpaper | with_thumbnails | with_colors | with_themes
  ;;
list:2)
  list_wallpapers "$2" | with_thumbnails | with_colors | with_themes
  ;;
reset:1)
  acquire_lock
  switch_to "$(default_wallpaper "$(theme_of "$(saved_wallpaper)")")" "${TRANSITION[@]}"
  ;;
login:1)
  acquire_lock
  set_login_screen "$(saved_wallpaper)"
  ;;
ensure:1)
  acquire_lock
  switch_to "$(saved_wallpaper)"
  # Every thumbnail, so the pickers open at once the first time too
  every_wallpaper | with_thumbnails >/dev/null
  ;;
status:1)
  wallpaper="$(saved_wallpaper)"
  printf 'wallpaper=%s\ntheme=%s\n' "$wallpaper" "$(theme_of "$wallpaper")"
  ;;
*)
  usage >&2
  exit 1
  ;;
esac
