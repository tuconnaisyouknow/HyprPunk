#!/usr/bin/env bash
# The calendar's weather: where it's for, and the forecast itself. The place is where
# your connection comes from, or the city you typed, kept while you follow your
# connection so it's there when you come back to it. The forecast comes from Open-Meteo,
# in metric (the shell converts it), and lands in a cache the shell watches
# (Weather.qml), so the last one shows at once after a restart.
#   weatherctl.sh get                    every setting, as key=value
#   weatherctl.sh set mode <auto|city>   follows your connection or the city, and fetches its weather
#   weatherctl.sh search <name>          the towns called that, as name, region, country, lat, lon
#   weatherctl.sh set city <name> [<region> <country> <lat> <lon>]
#                                        keeps the weather in that town (a line of the search, or its first), and fetches it
#   weatherctl.sh fetch                  the forecast, into ~/.cache/hyprpunk/weather.json
#   weatherctl.sh ensure                 fills in what's missing (install.sh)
set -euo pipefail

script_dir=$(dirname "$(readlink -f "$0")")
# shellcheck source=lib/settings.sh
source "$script_dir/lib/settings.sh"

STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/hyprpunk/weather.conf"
CACHE_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/hyprpunk/weather.json"

# Where your connection comes from, until you choose a city
declare -A DEFAULTS=(
  [mode]=auto
  [city]=""
  [region]=""
  [country]=""
  [latitude]=""
  [longitude]=""
)
KEYS=(mode city region country latitude longitude)

valid() {
  case "$1" in
  mode) [[ "$2" == auto || "$2" == city ]] ;;
  city | region | country) [[ "$2" != *$'\n'* && "$2" != *$'\t'* ]] ;;
  latitude | longitude) [[ -z "$2" || "$2" =~ ^-?[0-9]+(\.[0-9]+)?$ ]] ;;
  esac
}

# A slow network gives up rather than leaving the shell waiting
get() {
  curl -fsS --max-time 10 "$@"
}

# The towns called that, as name, region, country, latitude and longitude, those in the
# country you connect from first, then by size: from France, Laval is Mayenne's before
# Quebec's. Fails with 1 when there's no such place, 2 when Open-Meteo can't be reached.
search() {
  local found country places
  found=$(get -G https://geocoding-api.open-meteo.com/v1/search \
    --data-urlencode "name=$1" -d count=10 -d language=en -d format=json) || {
    echo "Can't reach Open-Meteo" >&2
    return 2
  }
  country=$(get https://ipinfo.io/json | jq -r '.country // ""') || country=""
  places=$(jq -r --arg country "$country" '.results // [] |
    map(select(.country_code == $country)) + map(select(.country_code != $country)) | .[] |
    [.name, .admin1 // "", .country // "", .latitude, .longitude] | @tsv' <<<"$found")
  if [[ -z "$places" ]]; then
    echo "No place called $1" >&2
    return 1
  fi
  printf '%s\n' "$places"
}

# The town you picked from the search, or its first match, said so you know which. Its
# region and country are kept to tell it from the others with its name.
set_city() {
  local name="$1" region="${2:-}" country="${3:-}" latitude="${4:-}" longitude="${5:-}" places
  if [[ -z "$latitude" ]]; then
    places=$(search "$1") || return
    IFS=$'\t' read -r name region country latitude longitude <<<"${places%%$'\n'*}"
    echo "$name, $region, $country"
  fi
  settings_load
  SETTINGS[mode]=city SETTINGS[city]="$name" SETTINGS[region]="$region" SETTINGS[country]="$country"
  SETTINGS[latitude]="$latitude" SETTINGS[longitude]="$longitude"
  settings_save
}

fetch() {
  settings_load
  local city="${SETTINGS[city]}" latitude="${SETTINGS[latitude]}" longitude="${SETTINGS[longitude]}"
  # A city chosen before any was typed has nowhere to go yet: your connection meanwhile
  if [[ "${SETTINGS[mode]}" == auto || -z "$latitude" ]]; then
    local located location
    located=$(get https://ipinfo.io/json | jq -r '[.city // "", .loc // ""] | @tsv') || return 1
    IFS=$'\t' read -r city location <<<"$located"
    latitude="${location%,*}" longitude="${location#*,}"
    [[ -n "$location" ]] || return 1
  fi

  # Unix times, so the shell lays the hours out in your own time zone. The days follow
  # the place's, so today's low and high are its own. Offline, the last forecast stays:
  # this runs under `|| true` from set, where a failure wouldn't stop it by itself.
  local forecast
  forecast=$(get -G https://api.open-meteo.com/v1/forecast \
    -d "latitude=$latitude" -d "longitude=$longitude" \
    -d current=temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m \
    -d hourly=temperature_2m,weather_code,is_day,precipitation_probability \
    -d daily=temperature_2m_min,temperature_2m_max \
    -d forecast_days=2 -d timezone=auto -d timeformat=unixtime) || return 1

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
  }' <<<"$forecast" >"$temporary" || {
    rm -f "$temporary"
    return 1
  }
  mv -f "$temporary" "$CACHE_FILE"
}

case "${1:-}" in
set)
  if [[ "${2:-}" == city ]]; then
    if ! [[ ($# -eq 3 || $# -eq 7) && -n "$3" ]] || ! valid city "$3" ||
      { [[ $# -eq 7 ]] && ! { valid region "$4" && valid country "$5" && [[ -n "$6" ]] &&
        valid latitude "$6" && valid longitude "$7"; }; }; then
      settings_usage >&2
      exit 1
    fi
    set_city "${@:3}"
  else
    settings_main "$@"
  fi
  # Saved either way: offline, the shell fetches it once the network is back
  fetch || true
  ;;
search)
  if [[ $# -ne 2 || -z "$2" ]]; then
    settings_usage >&2
    exit 1
  fi
  search "$2"
  ;;
fetch) fetch ;;
*) settings_main "$@" ;;
esac
