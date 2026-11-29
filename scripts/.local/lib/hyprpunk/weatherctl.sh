#!/usr/bin/env bash
# The calendar's weather: where it's for, and the forecast itself. The place is the city
# you typed, or where your connection comes from when you left it empty. The forecast
# comes from Open-Meteo, in metric (the shell converts it), and lands in a cache the
# shell watches (Weather.qml), so the last one shows at once after a restart.
#   weatherctl.sh get                   every setting, as key=value
#   weatherctl.sh set city <name|"">    finds the city and fetches its weather, "" follows your connection
#   weatherctl.sh fetch                 the forecast, into ~/.cache/hyprpunk/weather.json
#   weatherctl.sh ensure                fills in what's missing (install.sh)
set -euo pipefail

script_dir=$(dirname "$(readlink -f "$0")")
# shellcheck source=lib/settings.sh
source "$script_dir/lib/settings.sh"

STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/hyprpunk/weather.conf"
CACHE_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/hyprpunk/weather.json"

# Empty: where your connection comes from
declare -A DEFAULTS=(
  [city]=""
  [latitude]=""
  [longitude]=""
)
KEYS=(city latitude longitude)

valid() {
  case "$1" in
  city) [[ "$2" != *$'\n'* ]] ;;
  latitude | longitude) [[ -z "$2" || "$2" =~ ^-?[0-9]+(\.[0-9]+)?$ ]] ;;
  esac
}

# A slow network gives up rather than leaving the shell waiting
get() {
  curl -fsS --max-time 10 "$@"
}

# The city's name as Open-Meteo knows it and where it is. Fails with 1 when there's no
# such place, 2 when Open-Meteo can't be reached.
set_city() {
  settings_load
  if [[ -z "$1" ]]; then
    SETTINGS[city]="" SETTINGS[latitude]="" SETTINGS[longitude]=""
  else
    local found place name latitude longitude
    found=$(get -G https://geocoding-api.open-meteo.com/v1/search \
      --data-urlencode "name=$1" -d count=1 -d language=en -d format=json) || {
      echo "Can't reach Open-Meteo" >&2
      return 2
    }
    place=$(jq -r '.results[0] // empty | [.name, .latitude, .longitude] | @tsv' <<<"$found")
    if [[ -z "$place" ]]; then
      echo "No place called $1" >&2
      return 1
    fi
    IFS=$'\t' read -r name latitude longitude <<<"$place"
    SETTINGS[city]="$name" SETTINGS[latitude]="$latitude" SETTINGS[longitude]="$longitude"
  fi
  settings_save
}

fetch() {
  settings_load
  local city="${SETTINGS[city]}" latitude="${SETTINGS[latitude]}" longitude="${SETTINGS[longitude]}"
  if [[ -z "$latitude" ]]; then
    local located location
    located=$(get https://ipinfo.io/json | jq -r '[.city // "", .loc // ""] | @tsv')
    IFS=$'\t' read -r city location <<<"$located"
    latitude="${location%,*}" longitude="${location#*,}"
    [[ -n "$location" ]] || return 1
  fi

  # Unix times, so the shell lays the hours out in your own time zone. The days follow
  # the place's, so today's low and high are its own.
  local forecast
  forecast=$(get -G https://api.open-meteo.com/v1/forecast \
    -d "latitude=$latitude" -d "longitude=$longitude" \
    -d current=temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m \
    -d hourly=temperature_2m,weather_code,is_day,precipitation_probability \
    -d daily=temperature_2m_min,temperature_2m_max \
    -d forecast_days=2 -d timezone=auto -d timeformat=unixtime)

  # Written whole and swapped in, so the shell never reads half a file
  local temporary
  mkdir -p "$(dirname "$CACHE_FILE")"
  temporary=$(mktemp --tmpdir="$(dirname "$CACHE_FILE")" weather.json.XXXXXX)
  jq --arg place "$city" '{
    place: $place,
    fetched: now | floor,
    current: {
      temperature: .current.temperature_2m,
      feels: .current.apparent_temperature,
      code: .current.weather_code,
      day: (.current.is_day == 1),
      wind: .current.wind_speed_10m
    },
    low: .daily.temperature_2m_min[0],
    high: .daily.temperature_2m_max[0],
    hours: [.hourly as $h | range($h.time | length) | {
      time: $h.time[.],
      temperature: $h.temperature_2m[.],
      code: $h.weather_code[.],
      day: ($h.is_day[.] == 1),
      rain: $h.precipitation_probability[.]
    }]
  }' <<<"$forecast" >"$temporary"
  mv -f "$temporary" "$CACHE_FILE"
}

case "${1:-}" in
set)
  if [[ $# -eq 3 && "$2" == "city" ]] && valid city "$3"; then
    set_city "$3"
    # Saved either way: offline, the shell fetches it once the network is back
    fetch || true
  else
    settings_usage >&2
    exit 1
  fi
  ;;
fetch) fetch ;;
*) settings_main "$@" ;;
esac
