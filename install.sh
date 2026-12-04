#!/usr/bin/env bash
# Sets up HyprPunk on a fresh minimal Arch install, then keeps it up to date. Every step
# describes a state to reach, so running them again only changes what differs: that's
# both how an update works and how a failed install resumes. Logs go to
# ~/.local/state/hyprpunk.
#   install.sh          installs on a fresh system, or resumes an interrupted install
#   install.sh update   pulls the dotfiles, then applies them with the new installer
#   install.sh apply    applies the repository as it is, without pulling, for when you
#                       edit it yourself
#   install.sh check    exits 0 when an update is waiting (update-notify.sh, at login)
# Once installed, the hyprpunk command runs update, apply and check for you.

set -Eeuo pipefail

DOTFILES_REPO="https://github.com/tuconnaisyouknow/HyprPunk.git"
DOTFILES_DIR="$HOME/.dotfiles"
# The scripts the steps run, linked there by stow from the scripts module
LIB_DIR="$HOME/.local/lib/hyprpunk"
LOG_DIR="$HOME/.local/state/hyprpunk"
LOG_FILE=""
STATE_FILE="$LOG_DIR/install.state"
PACKAGES_FILE="$LOG_DIR/packages"
current_step="Initialisation"
sudo_keepalive_pid=""
keyboard_layout=""
vim_keys=""
locale_regional=""
# A layout as it's typed and saved: XKB's code, then its variant if any ("fr bepo")
readonly KEYBOARD_LAYOUT_FORMAT='^[A-Za-z0-9_/-]+( [A-Za-z0-9_.-]+)?$'
# A locale as glibc names it ("de_DE.UTF-8", "sr_RS@latin")
readonly LOCALE_FORMAT='^[a-z]{2,3}(_[A-Z]{2})?(\.UTF-8)?(@[a-z]+)?$'

# What HyprPunk takes over in your home. Finding any of it means the system isn't fresh.
readonly -a USER_CONFIG_PATHS=(
  ".dotfiles"
  "Pictures/Wallpapers"
  ".local/bin/hyprpunk"
  ".local/lib/hyprpunk"
  ".oh-my-zsh"
  ".config/bat"
  ".config/btop"
  ".config/cava"
  ".config/fastfetch"
  ".config/fontconfig"
  ".config/gtk-3.0"
  ".config/gtk-4.0"
  ".config/hypr"
  ".config/kitty"
  ".config/kdeglobals"
  ".config/Kvantum"
  ".config/matugen"
  ".config/nvim"
  ".config/qt5ct"
  ".config/qt6ct"
  ".config/quickshell"
  ".config/tmux"
  ".config/yazi"
  ".zshrc"
  ".bindingrc"
  ".aliasrc"
  ".functionrc"
)

# Login screens and desktops that would mean someone already set this system up
readonly -a OTHER_DESKTOP_PACKAGES=(
  gdm lightdm lxdm ly greetd sddm
  gnome-shell plasma-workspace xfce4-session cinnamon mate-session-manager
  budgie-desktop lxqt-session i3-wm sway hyprland niri
)

# The folders that aren't linked into your home: installed system-wide by their own
# steps, the README's images, or the page that makes the wallpapers' palettes, which git
# leaves out but stow would link where it's there. Every other folder is a stow module.
readonly -a SYSTEM_MODULES=(assets battery brave frames grub keyboard palette-editor satellite sddm)

# The folders HyprPunk's files share with other programs: pip's packages in ~/.local/lib,
# apps' data and icons in ~/.local/share, Nautilus's other extensions, your screenshots.
# Parents come before what's inside them.
readonly -a SHARED_FOLDERS=(
  .local/bin .local/lib .local/share .local/share/icons
  .local/share/nautilus-python/extensions Pictures
)

# Everything HyprPunk installs, by what it's for
readonly -a PACKAGES=(
  zsh kitty shader-slang starship zoxide
  fzf eza bat fd
  ripgrep fastfetch btop tmux
  yazi cava bc stow brightnessctl jq pacman-contrib xdg-user-dirs glibc-locales
  webp-pixbuf-loader
  neovim lazygit cargo npm

  sddm networkmanager
  bluez bluez-utils power-profiles-daemon upower
  python-dbus python-gobject python-cryptography
  pipewire-pulse wireplumber playerctl
  gnome-keyring seahorse

  hyprland awww hypridle hyprsunset
  grim wf-recorder hyprcursor hyprpicker
  quickshell wl-clipboard libnotify psmisc inotify-tools

  qt5ct-kde qt5-wayland qt5-tools
  qt5-quickcontrols2 layer-shell-qt5
  qt6ct-kde qt6-wayland qt6-tools
  layer-shell-qt kvantum kvantum-qt5

  xdg-desktop-portal
  xdg-desktop-portal-hyprland
  xdg-desktop-portal-gtk
  xorg-xwayland xcb-util-cursor clang

  adw-gtk-theme matugen imagemagick
  papirus-icon-theme
  rose-pine-cursor
  rose-pine-hyprcursor

  python-fonttools
  otf-font-awesome ttf-material-symbols-variable-git
  ttf-apple-emoji noto-fonts-cjk

  nautilus nautilus-python sushi gst-libav loupe papers
  ffmpegthumbnailer libgsf raw-thumbnailer gnome-epub-thumbnailer gnome-font-viewer
  gvfs gvfs-mtp gvfs-afc gvfs-smb
  7zip unrar unzip zip
  ffmpeg mpv celluloid mate-media
  libreoffice-fresh brave-bin

  qt6-multimedia
  qt6-multimedia-ffmpeg
)

############
# PLUMBING #
############

# Everything goes to the screen and to the log, one per run, named after the command
setup_logging() {
  LOG_FILE="$LOG_DIR/$1-$(date +%Y-%m-%d_%H-%M-%S).log"
  mkdir -p "$LOG_DIR"
  exec > >(tee -a "$LOG_FILE") 2>&1
  echo "Log: $LOG_FILE"
}

# The answers, kept until the install is done: the file also says an install is under
# way, so running it again resumes instead of refusing a system that isn't fresh anymore
save_state() {
  local state_tmp

  state_tmp=$(mktemp --tmpdir="$LOG_DIR" install-state.XXXXXX)
  {
    printf 'version=1\n'
    printf 'keyboard_layout=%s\n' "$keyboard_layout"
    printf 'vim_keys=%s\n' "$vim_keys"
    printf 'locale_regional=%s\n' "$locale_regional"
  } >"$state_tmp"
  mv -f "$state_tmp" "$STATE_FILE"
}

load_state() {
  local key value version=""

  while IFS='=' read -r key value; do
    case "$key" in
    version) version="$value" ;;
    keyboard_layout) keyboard_layout="$value" ;;
    vim_keys) vim_keys="$value" ;;
    locale_regional) locale_regional="$value" ;;
    esac
  done <"$STATE_FILE"

  [[ "$version" == "1" ]] || {
    echo "Unsupported installation state version: ${version:-missing}" >&2
    return 1
  }
  [[ -z "$keyboard_layout" || "$keyboard_layout" =~ $KEYBOARD_LAYOUT_FORMAT ]] || {
    echo "Invalid keyboard layout in installation state: $keyboard_layout" >&2
    return 1
  }
  [[ -z "$vim_keys" || "$vim_keys" == "vim" || "$vim_keys" == "home" ]] || {
    echo "Invalid Vim keys in installation state: $vim_keys" >&2
    return 1
  }
  [[ -z "$locale_regional" || "$locale_regional" =~ $LOCALE_FORMAT ]] || {
    echo "Invalid regional locale in installation state: $locale_regional" >&2
    return 1
  }
}

initialize_state() {
  if [[ -f "$STATE_FILE" ]]; then
    load_state
    echo "Resuming the installation that was interrupted."
  else
    require_fresh_system
  fi

  save_state
}

cleanup() {
  if [[ -n "$sudo_keepalive_pid" ]]; then
    kill "$sudo_keepalive_pid" 2>/dev/null || true
  fi
}

# Asks for your password once, then keeps sudo awake in the background, so a long
# package build can't stop the install at a password prompt while you're away
keep_sudo_alive() {
  sudo -v
  while kill -0 "$$" 2>/dev/null; do
    sudo -n true 2>/dev/null || true
    sleep 50
  done &
  sudo_keepalive_pid=$!
}

# On failure, say which step, which line and where the log is
on_error() {
  local exit_code=$?
  local line_number="$1"
  local command="$2"

  if [[ "$BASHPID" != "$$" ]]; then
    return "$exit_code"
  fi

  trap - ERR
  printf '\nStopped on an error.\n' >&2
  printf 'Step    : %s\n' "$current_step" >&2
  printf 'Line    : %s\n' "$line_number" >&2
  printf 'Command : %s\n' "$command" >&2
  printf 'Exit code: %s\n' "$exit_code" >&2
  printf 'Log     : %s\n' "$LOG_FILE" >&2
  exit "$exit_code"
}

# Names the step, for the screen and for the error message if it fails
run_step() {
  current_step="$1"
  shift

  printf '\n==> %s\n' "$current_step"
  "$@"
}

trap 'on_error "$LINENO" "$BASH_COMMAND"' ERR
trap cleanup EXIT

# Clone a repo, or update it if it's already there
clone_or_pull() {
  local repo="$1"
  local dir="$2"

  if [[ -d "$dir/.git" ]]; then
    git -C "$dir" pull
  else
    git clone "$repo" "$dir"
  fi
}

#############
# THE STEPS #
#############

# Your own user, in the wheel group, so the dotfiles land in your home and sudo works
require_regular_user() {
  if ((EUID == 0)); then
    echo "Run the installer as your own user, not as root." >&2
    echo "Create one first with: useradd -m -G wheel <name>, then let the wheel group use sudo with: EDITOR=nano visudo" >&2
    exit 1
  fi
  if ! command -v sudo &>/dev/null; then
    echo "sudo is missing. Install it as root with: pacman -S sudo" >&2
    exit 1
  fi
  if ! id -nG | grep -qw wheel; then
    echo "$USER isn't in the wheel group. Add it as root with: usermod -aG wheel $USER, then log in again." >&2
    exit 1
  fi
}

require_arch() {
  if ! command -v pacman &>/dev/null; then
    echo "This script is only designed for Arch Linux." >&2
    exit 1
  fi
}

# HyprPunk only goes on a fresh minimal Arch. Finding something it would take over, or
# another desktop, means the system is already set up, so it stops before touching it.
require_fresh_system() {
  local path package
  local -a found=()

  for path in "${USER_CONFIG_PATHS[@]}"; do
    if [[ -e "$HOME/$path" || -L "$HOME/$path" ]]; then
      found+=("$HOME/$path")
    fi
  done
  for package in "${OTHER_DESKTOP_PACKAGES[@]}"; do
    if pacman -Q "$package" &>/dev/null; then
      found+=("$package, already installed")
    fi
  done

  if ((${#found[@]})); then
    echo "HyprPunk only installs on a fresh minimal Arch Linux, and this one is already set up:" >&2
    printf '  - %s\n' "${found[@]}" >&2
    exit 1
  fi
}

# update and apply work on an installed HyprPunk, whose install went all the way
require_installed() {
  if [[ ! -d "$DOTFILES_DIR/.git" ]]; then
    echo "HyprPunk isn't installed: $DOTFILES_DIR is missing." >&2
    exit 1
  fi
  if [[ -f "$STATE_FILE" ]]; then
    echo "The installation didn't finish. Run install.sh again, without a command, to resume it." >&2
    exit 1
  fi
}

# The three questions, asked once at the start. The layout is any of XKB's that writes
# the Latin alphabet, by its code and its variant if it has one ("us", "de", "fr bepo"),
# and the one the system already has when you just press Enter. On a system too bare to list them yet, it's only
# checked once the packages are in (see seed_answers).
ask_keyboard_layout() {
  local answer layout variant default="us"

  layout="$(localectl status 2>/dev/null | sed -n 's/^ *X11 Layout: //p')"
  variant="$(localectl status 2>/dev/null | sed -n 's/^ *X11 Variant: //p')"
  [[ "$layout${variant:+ $variant}" =~ $KEYBOARD_LAYOUT_FORMAT ]] && default="$layout${variant:+ $variant}"

  while true; do
    read -rp "Keyboard layout, with its variant if any (default: $default): " answer
    answer="${answer:-$default}"
    read -r layout variant <<<"$answer"
    if [[ "$answer" =~ $KEYBOARD_LAYOUT_FORMAT ]] && known_keyboard_layout "$layout" "$variant"; then
      keyboard_layout="$layout${variant:+ $variant}"
      break
    fi
    echo "Unknown layout, or not a Latin one. Enter its XKB code, like 'us', 'de' or 'fr bepo'."
  done
}

# True too when the system can't list its layouts yet
known_keyboard_layout() {
  local layouts
  layouts="$("$DOTFILES_DIR/scripts/.local/lib/hyprpunk/keyboard-layoutctl.sh" list 2>/dev/null)" || return 0
  [[ -n "$layouts" ]] || return 0
  grep -qxF -- "$1"$'\t'"$2" <(cut -f 1,2 <<<"$layouts")
}

ask_vim_keys() {
  while true; do
    read -rp "Vim keys, on Vim's letters (h j k l) or on the home row, from your right index [vim/home] (default: vim): " vim_keys
    vim_keys="${vim_keys,,}"
    case "$vim_keys" in
    "" | vim)
      vim_keys="vim"
      break
      ;;
    home)
      break
      ;;
    *)
      echo "Invalid answer. Please enter 'vim' or 'home'."
      ;;
    esac
  done
}

# Any UTF-8 locale glibc supports, checked against its list, in any case: glibc-locales
# installs them all later, and the scripts that check what's installed aren't there yet.
# "de_DE" is found as de_DE.UTF-8.
ask_locale_regional() {
  local answer
  while true; do
    read -rp "Regional formats, a locale like en_US, en_GB, fr_FR or de_DE (default: en_US): " answer
    answer="${answer:-en_US}"
    locale_regional=$(awk -v wanted="${answer,,}" '$2 == "UTF-8" && $1 !~ /^C\./ &&
      (tolower($1) == wanted || tolower($1) == wanted ".utf-8") { print $1; exit }' /usr/share/i18n/SUPPORTED)
    [[ -z "$locale_regional" ]] || break
    echo "Unknown locale. Pick one from /usr/share/i18n/SUPPORTED, like de_CH or pt_BR."
  done
}

# Everything else goes through yay, so pacman only brings what builds it, with the
# system up to date first. yay is built in /tmp, which Arch keeps in memory, so nothing
# is left in your home and a build cut short is gone at the next reboot.
install_yay() {
  local build_dir

  if command -v yay &>/dev/null; then
    return
  fi

  sudo pacman -Syu --needed --noconfirm git base-devel

  build_dir=$(mktemp -d "${TMPDIR:-/tmp}/hyprpunk-yay.XXXXXX")
  git clone "https://aur.archlinux.org/yay.git" "$build_dir"
  (
    cd "$build_dir"
    makepkg -si --noconfirm --rmdeps
  )
  rm -rf -- "$build_dir"
}

# The official repositories and the AUR together
update_system() {
  yay -Syu --noconfirm
}

# Arch's gtk4 with one patch, built daily by saneaspect, that makes open GTK 4 apps
# reload ~/.config/gtk-4.0/gtk.css: they follow the wallpaper's colors without a
# restart. It replaces gtk4, so pacman is told to accept the conflict (--ask=4).
# Its repository is new the first time, hence the sync.
install_gtk4_live_css() {
  if ! grep -q '^\[saneaspect\]' /etc/pacman.conf; then
    printf '\n[saneaspect]\nSigLevel = Optional TrustAll\nServer = https://github.com/saneaspect/gtk4-live-css/releases/download/repo\n' |
      sudo tee -a /etc/pacman.conf >/dev/null
  fi
  yay -Syu --needed --noconfirm --ask=4 gtk4-live-css
}

# Only the packages added to the list since the last time get installed, so one you
# removed doesn't come back. One that left the list becomes a dependency: it goes at
# your next orphan cleanup, once nothing needs it. The list is saved once they're all
# in. A machine without a saved list (a new install, or one from before) gets every
# missing package.
install_packages() {
  local -a new_packages=() dropped_packages=()

  if [[ -f "$PACKAGES_FILE" ]]; then
    mapfile -t new_packages < <(comm -23 <(printf '%s\n' "${PACKAGES[@]}" | sort -u) <(sort -u "$PACKAGES_FILE"))
    mapfile -t dropped_packages < <(comm -13 <(printf '%s\n' "${PACKAGES[@]}" | sort -u) <(sort -u "$PACKAGES_FILE") |
      xargs -r pacman -Qq 2>/dev/null)
  else
    new_packages=("${PACKAGES[@]}")
  fi

  if ((${#new_packages[@]})); then
    yay -S --needed --noconfirm --removemake "${new_packages[@]}"
  else
    echo "No new packages."
  fi

  if ((${#dropped_packages[@]})); then
    yay -D --asdeps "${dropped_packages[@]}"
  fi

  printf '%s\n' "${PACKAGES[@]}" | sort -u >"$PACKAGES_FILE.tmp"
  mv -f "$PACKAGES_FILE.tmp" "$PACKAGES_FILE"
}

# Oh My Zsh and its plugins, zsh as your shell. A default .zshrc left behind would stop
# stow from linking ours, so it goes, unless it's already our link.
install_oh_my_zsh() {
  clone_or_pull "https://github.com/ohmyzsh/ohmyzsh.git" "$HOME/.oh-my-zsh"

  clone_or_pull "https://github.com/zsh-users/zsh-autosuggestions" \
    "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions"

  clone_or_pull "https://github.com/zsh-users/zsh-syntax-highlighting.git" \
    "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting"

  clone_or_pull "https://github.com/MichaelAquilina/zsh-you-should-use.git" \
    "$HOME/.oh-my-zsh/custom/plugins/you-should-use"

  clone_or_pull "https://github.com/fdellwing/zsh-bat.git" \
    "$HOME/.oh-my-zsh/custom/plugins/zsh-bat"

  sudo chsh -s "$(command -v zsh)" "$USER"
  [[ -L "$HOME/.zshrc" ]] || rm -f "$HOME/.zshrc"
}

# The dotfiles go straight to ~/.dotfiles, which the fresh system check found empty.
# A clone that got through is kept (an update pulls it instead), one cut short by an
# interruption starts over.
# Only today's files are downloaded: the history comes without the old screenshots,
# which git fetches if you ever go back to an older version.
clone_dotfiles() {
  if [[ -d "$DOTFILES_DIR/.git" ]] && git -C "$DOTFILES_DIR" rev-parse --verify HEAD &>/dev/null; then
    echo "The dotfiles are already downloaded."
    return
  fi

  rm -rf -- "$DOTFILES_DIR"
  git clone --filter=blob:none "$DOTFILES_REPO" "$DOTFILES_DIR"
}

# Puts back in your home what a program wrote into the repository through a link, when
# git doesn't track it: the link's place gets the real file or folder
bring_home() {
  local place="$1" stray="$2"

  [[ "$stray" == "$DOTFILES_DIR"/* && -e "$stray" ]] || return 0
  [[ -z "$(git -C "$DOTFILES_DIR" ls-files -- "$stray")" ]] || return 0
  rm -f -- "$place"
  mv -- "$stray" "$place"
}

# A folder HyprPunk shares with other programs is yours, a real folder: stow would link
# a missing one to the repository as a whole, and what they write there would land in
# the dotfiles. Older versions did, so one linked that way is opened up again, and
# whatever got in comes home. HyprPunk's own files stay, for stow to link one by one.
own_folder() {
  local folder="$1" linked entry

  if [[ -L "$folder" && "$(realpath -m -- "$folder")" == "$DOTFILES_DIR"/* ]]; then
    linked="$(realpath -- "$folder")"
    rm -f -- "$folder"
    mkdir -p -- "$folder"
    while IFS= read -r -d '' entry; do
      bring_home "$folder/$(basename -- "$entry")" "$entry"
    done < <(find "$linked" -mindepth 1 -maxdepth 1 -print0)
  fi
  mkdir -p -- "$folder"

  while IFS= read -r -d '' entry; do
    bring_home "$entry" "$(realpath -m -- "$entry")"
  done < <(find "$folder" -mindepth 1 -maxdepth 1 -type l -print0)
}

# Links every module into your home, a new one included. Links left broken by a file or
# a module that left the repository go first, wherever they are: stow only cleans the
# folders a module still uses.
stow_dotfiles() {
  local link module folder
  local -a modules=()

  while IFS= read -r -d '' link; do
    if [[ "$(realpath -m -- "$link")" == "$DOTFILES_DIR"/* ]]; then
      rm -f -- "$link"
    fi
  done < <(find "$HOME" -xdev -path "$DOTFILES_DIR" -prune -o -xtype l -print0 2>/dev/null)

  for folder in "${SHARED_FOLDERS[@]}"; do
    own_folder "$HOME/$folder"
  done

  for module in "$DOTFILES_DIR"/*/; do
    module=$(basename "$module")
    [[ " ${SYSTEM_MODULES[*]} " == *" $module "* ]] || modules+=("$module")
  done
  stow --dir "$DOTFILES_DIR" --target "$HOME" "${modules[@]}"

  # btop rewrites its settings whenever you change one, so it starts from a copy of
  # ours, kept out of git, and the settings you already have stay. Its theme is
  # HyprPunk's, the wallpaper's colors written by matugen: one an older copy or btop's
  # menu named instead is put back.
  [[ -e "$HOME/.config/btop/btop.conf" ]] ||
    cp "$HOME/.config/btop/btop.default.conf" "$HOME/.config/btop/btop.conf"
  sed -i 's/^color_theme = .*/color_theme = "hyprpunk"/' "$HOME/.config/btop/btop.conf"

  # Your Hyprland tweaks live in a folder of your own, out of git, so a pull never
  # touches them. It starts from the commented examples, which stow leaves out, and
  # files you have stay.
  mkdir -p "$HOME/.config/hypr/personal"
  cp --update=none "$DOTFILES_DIR/hyprland/.config/hypr/personal.example/"*.lua "$HOME/.config/hypr/personal/"

  # Your own apps' colors too, from an example that renders nothing until you add one
  mkdir -p "$HOME/.config/matugen/personal"
  cp --update=none "$DOTFILES_DIR/matugen/.config/matugen/personal.example.toml" "$HOME/.config/matugen/personal.toml"
}

# The shell's text and titles, and the terminal's font, are cuts of Ioskeley Mono and
# Orbitron that fontsctl.py builds under names of their own. The apps write in the text
# one too.
build_fonts() {
  "$LIB_DIR/fontsctl.py" ensure
}

# qt5ct and qt6ct rewrite their file on every change, so they get a copy written by
# qt-configctl.sh instead of a link. Their look is HyprPunk's, so it's written again.
generate_qt_configs() {
  "$LIB_DIR/qt-configctl.sh" restore all
}

# The polkit rule lets the shell send a new layout to the login screen and the TTYs
# without a password. The files generated from your layout and Vim keys are written again.
configure_keyboard() {
  sudo install -Dm644 "$DOTFILES_DIR/keyboard/polkit/50-hyprpunk-keymap.rules" \
    /etc/polkit-1/rules.d/50-hyprpunk-keymap.rules
  "$LIB_DIR/keyboard-layoutctl.sh" ensure
}

# Each script applies what you picked in the shell again, or its default the first time
configure_regional_formats() {
  "$LIB_DIR/locale-profilectl.sh" ensure
}

configure_power() {
  "$LIB_DIR/powerctl.sh" ensure
}

configure_notifications() {
  "$LIB_DIR/notificationctl.sh" ensure
}

configure_capture() {
  "$LIB_DIR/capturectl.sh" ensure
}

configure_history() {
  "$LIB_DIR/historyctl.sh" ensure
}

configure_nightlight() {
  "$LIB_DIR/nightlightctl.sh" ensure
}

configure_sound() {
  "$LIB_DIR/soundctl.sh" ensure
}

configure_input() {
  "$LIB_DIR/inputctl.sh" ensure
}

configure_lock() {
  "$LIB_DIR/lockctl.sh" ensure
}

configure_music() {
  "$LIB_DIR/musicctl.sh" ensure
}

configure_bar() {
  "$LIB_DIR/barctl.sh" ensure
}

configure_osd() {
  "$LIB_DIR/osdctl.sh" ensure
}

configure_weather() {
  "$LIB_DIR/weatherctl.sh" ensure
}

configure_apps() {
  "$LIB_DIR/appsctl.sh" ensure
}

configure_launcher() {
  "$LIB_DIR/launcherctl.sh" ensure
}

configure_battery() {
  "$LIB_DIR/batteryctl.sh" ensure
}

configure_updates() {
  "$LIB_DIR/updatesctl.sh" ensure
}

# Your wallpaper's look (the colors and its login screen) and the pickers' thumbnails,
# the default wallpaper's the first time. It comes after the login screens are installed.
configure_wallpaper() {
  "$LIB_DIR/wallpaperctl.sh" ensure
}

# Your answers, given once: the shell is where you change them afterwards. A layout
# nobody could check when you typed it and that can't be picked leaves you on US.
seed_answers() {
  local layout variant

  read -r layout variant <<<"$keyboard_layout"
  "$LIB_DIR/keyboard-layoutctl.sh" init "$layout" "$variant" "$vim_keys" || {
    echo "Warning: the keyboard layout '$keyboard_layout' couldn't be set, US kept. Pick yours in the settings."
    "$LIB_DIR/keyboard-layoutctl.sh" init us "" "$vim_keys"
  }
  "$LIB_DIR/locale-profilectl.sh" init "$locale_regional"
}

# Which app opens folders, images, PDFs, videos and documents. A type you gave an app
# of your own keeps it; one with none, or whose app is gone, gets ours. So an update
# catches up when HyprPunk swaps an app, and leaves your picks alone.
set_default_apps() {
  echo "Setting default applications..."

  local mimeapps="${XDG_CONFIG_HOME:-$HOME/.config}/mimeapps.list"
  local nautilus="org.gnome.Nautilus.desktop"
  local loupe="org.gnome.Loupe.desktop"
  local papers="org.gnome.Papers.desktop"
  local mpv="mpv.desktop"
  local celluloid="io.github.celluloid_player.Celluloid.desktop"
  local writer="libreoffice-writer.desktop"
  local calc="libreoffice-calc.desktop"
  local impress="libreoffice-impress.desktop"

  installed() {
    [[ -f "/usr/share/applications/$1" || -f "$HOME/.local/share/applications/$1" ]]
  }

  # The app you picked for a type, empty when there's none
  chosen() {
    [[ -f "$mimeapps" ]] || return 0
    awk -F= -v mime="$1" '/^\[/ { section = $0 }
      section == "[Default Applications]" && $1 == mime { split($2, apps, ";"); print apps[1]; exit }' "$mimeapps"
  }

  set_default() {
    local desktop_file="$1" mime current
    shift

    if ! installed "$desktop_file"; then
      echo "Warning: $desktop_file not found, skipping."
      return
    fi

    for mime in "$@"; do
      current="$(chosen "$mime")"
      [[ -n "$current" ]] && installed "$current" && continue
      xdg-mime default "$desktop_file" "$mime"
    done
  }

  set_default "$nautilus" \
    inode/directory

  set_default "$loupe" \
    image/avif image/bmp image/x-dds image/gif image/heif image/vnd.microsoft.icon \
    image/jpeg image/jxl image/x-exr image/png image/x-portable-anymap \
    image/x-portable-bitmap image/x-portable-graymap image/x-portable-pixmap \
    image/qoi image/svg+xml image/x-tga image/tiff image/webp

  set_default "$papers" \
    application/pdf

  set_default "$mpv" \
    video/mp4 video/x-msvideo video/x-matroska video/webm video/ogg \
    video/quicktime video/mpeg video/x-ms-wmv video/x-flv video/3gpp \
    video/3gpp2 video/mp2t video/x-ogm+ogg video/x-theora+ogg \
    video/x-ms-asf video/x-m4v video/x-f4v video/x-fli video/x-mng \
    video/x-nsv video/vnd.rn-realvideo

  set_default "$celluloid" \
    audio/mpeg audio/mp4 audio/aac audio/x-aac audio/flac audio/x-flac \
    audio/ogg audio/opus audio/vorbis audio/webm audio/wav audio/x-wav \
    audio/x-aiff audio/aiff audio/basic audio/midi audio/x-midi \
    audio/x-ms-wma audio/x-m4a audio/x-mpegurl audio/vnd.rn-realaudio

  set_default "$writer" \
    application/vnd.openxmlformats-officedocument.wordprocessingml.document \
    application/msword application/vnd.oasis.opendocument.text \
    application/rtf text/rtf

  set_default "$calc" \
    application/vnd.openxmlformats-officedocument.spreadsheetml.sheet \
    application/vnd.ms-excel application/vnd.oasis.opendocument.spreadsheet

  set_default "$impress" \
    application/vnd.openxmlformats-officedocument.presentationml.presentation \
    application/vnd.ms-powerpoint application/vnd.oasis.opendocument.presentation
}

install_tmux_plugins() {
  local tpm_dir="$HOME/.config/tmux/plugins/tpm"

  clone_or_pull \
    "https://github.com/tmux-plugins/tpm" \
    "$tpm_dir"

  TMUX_PLUGIN_MANAGER_PATH="$HOME/.config/tmux/plugins" \
    "$tpm_dir/bin/install_plugins"
}

# The fonts, the cursor, dark mode and the GTK theme. GTK 4 apps read these rather than
# settings.ini, so they match GTK 3 and Qt. The look is HyprPunk's, so anything changed
# here is put back. The colors inside the GTK theme come with the wallpaper, and so does
# the icon theme, whose folders take its accent (foldersctl.sh).
apply_themes() {
  gsettings set org.gnome.desktop.interface font-name 'HyprPunk Text 10'
  gsettings set org.gnome.desktop.interface monospace-font-name 'HyprPunk Text 10'
  gsettings set org.gnome.desktop.interface document-font-name 'HyprPunk Text 10'
  gsettings set org.gnome.desktop.interface cursor-theme 'BreezeX-RosePine-Linux'
  gsettings set org.gnome.desktop.interface cursor-size 24
  gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
  gsettings set org.gnome.desktop.interface gtk-theme 'HyprPunk'
}

# The login screens, one per subtheme. The wallpaper picks among them.
install_sddm_theme() {
  "$LIB_DIR/sddm.sh" install
}

# The boot menu theme, when GRUB is the bootloader
install_grub_theme() {
  local grub_theme_dir="$DOTFILES_DIR/grub/themes/CyberEXS"
  local grub_theme_target="/boot/grub/themes/CyberEXS"
  local grub_theme_config="$grub_theme_target/theme.txt"

  if ! command -v grub-mkconfig >/dev/null 2>&1; then
    echo "grub-mkconfig not found, skipping GRUB theme."
    return
  fi

  if [[ ! -f "$grub_theme_dir/theme.txt" ]]; then
    echo "GRUB theme not found: $grub_theme_dir/theme.txt"
    exit 1
  fi

  sudo mkdir -p /boot/grub/themes
  sudo cp -ru "$grub_theme_dir" /boot/grub/themes/

  # A broken GRUB config means a machine that won't boot, so its original is kept aside
  [[ -e /etc/default/grub.bak ]] || sudo cp /etc/default/grub /etc/default/grub.bak

  if grep -q '^#GRUB_THEME=' /etc/default/grub; then
    sudo sed -i "s|^#GRUB_THEME=.*|GRUB_THEME=$grub_theme_config|" /etc/default/grub
  elif grep -q '^GRUB_THEME=' /etc/default/grub; then
    sudo sed -i "s|^GRUB_THEME=.*|GRUB_THEME=$grub_theme_config|" /etc/default/grub
  else
    echo "GRUB_THEME=$grub_theme_config" | sudo tee -a /etc/default/grub >/dev/null
  fi

  sudo grub-mkconfig -o /boot/grub/grub.cfg
}

# Brave's managed settings, when Brave is installed. Copied rather than linked, so only
# root can change what applies to every account, like the rest of /etc. wallpaperctl.sh
# gives its theme the wallpaper's accent through the tool and its polkit rule.
# The policy's extension is Brave's own copy of uBlock Origin (jcokkipk…), which Brave
# keeps running on Manifest V2 and serves through the Web Store's update URL.
install_brave_policy() {
  local policy_src="$DOTFILES_DIR/brave/policies/managed/policy.json"
  local policy_target_dir="/etc/brave/policies/managed"

  if ! command -v brave >/dev/null 2>&1; then
    echo "Brave not found, skipping policy installation."
    return
  fi

  sudo install -Dm644 "$policy_src" "$policy_target_dir/policy.json"
  sudo install -Dm755 "$DOTFILES_DIR/brave/hyprpunk-brave-color" /usr/local/bin/hyprpunk-brave-color
  sudo install -Dm644 "$DOTFILES_DIR/brave/polkit/50-hyprpunk-brave-color.rules" \
    /etc/polkit-1/rules.d/50-hyprpunk-brave-color.rules
}

# The shell's animation clock, a QML plugin that lets every screen animate at its own
# refresh rate. The shell needs it, so it goes in before the links reach the shell. It
# reaches into Qt's private API, so it's rebuilt for each new Qt: until then, the shell
# keeps Qt's own clock.
install_frame_clock() {
  make -C "$DOTFILES_DIR/frames"
  sudo make -C "$DOTFILES_DIR/frames" install
}

# xwayland-satellite, which runs the X11 apps, built with HyprPunk's patch: an X11 app
# can't resize its window once Hyprland has sized it, like a virtual machine's window
# shrinking to fit its guest.
# Installed in /usr/local/bin, so it goes before any packaged one.
install_x11_apps() {
  make -C "$DOTFILES_DIR/satellite"
  sudo make -C "$DOTFILES_DIR/satellite" install
}

# The battery charge limit you set in the settings, on laptops that support one.
# The service puts it back at boot and after sleep, and lets the wheel group change it.
install_battery_limit() {
  local battery_dir="$DOTFILES_DIR/battery"

  if ! compgen -G "/sys/class/power_supply/*/charge_control_end_threshold" >/dev/null; then
    echo "No battery charge limit on this computer, skipping."
    return
  fi

  sudo install -Dm755 "$battery_dir/battery-limit" /usr/local/bin/battery-limit
  sudo install -Dm644 "$battery_dir/battery-limit.service" /etc/systemd/system/battery-limit.service
  sudo install -Dm644 "$battery_dir/battery-limit.tmpfiles" /etc/tmpfiles.d/battery-limit.conf
  sudo systemd-tmpfiles --create battery-limit.conf
  sudo systemctl daemon-reload
  sudo systemctl enable --now battery-limit.service
}

enable_services() {
  sudo systemctl enable NetworkManager
  sudo systemctl enable sddm
  sudo systemctl enable bluetooth
  sudo systemctl enable power-profiles-daemon
}

ask_reboot() {
  local answer

  read -rp "Do you want to reboot now ? [y/n]: " answer

  case "$answer" in
  y | Y)
    sudo reboot
    ;;
  n | N | *)
    echo "Install complete. Please reboot manually."
    return 0
    ;;
  esac
}

########
# MAIN #
########

# Everything HyprPunk owns, in the order each step needs the previous ones. All of it is
# safe to run again: an update and a resumed install go through the same list.
converge() {
  run_step "Installing yay" install_yay
  run_step "Updating the system" update_system
  run_step "Installing GTK 4 with live colors" install_gtk4_live_css
  run_step "Installing packages" install_packages
  run_step "Installing Oh My Zsh" install_oh_my_zsh
  run_step "Downloading the dotfiles" clone_dotfiles
  run_step "Installing the shell's animation clock" install_frame_clock
  run_step "Building the X11 apps' server" install_x11_apps
  run_step "Linking dotfiles" stow_dotfiles
  run_step "Building the shell's fonts" build_fonts
  run_step "Generating Qt configuration" generate_qt_configs
  run_step "Configuring the keyboard" configure_keyboard
  run_step "Configuring the regional formats" configure_regional_formats
  run_step "Configuring idle and sleep" configure_power
  run_step "Configuring notifications" configure_notifications
  run_step "Configuring screenshots and recordings" configure_capture
  run_step "Configuring the clipboard history" configure_history
  run_step "Configuring the night light" configure_nightlight
  run_step "Configuring the volume keys" configure_sound
  run_step "Configuring the battery warnings" configure_battery
  run_step "Configuring the mouse and touchpad" configure_input
  run_step "Configuring the lock screen" configure_lock
  run_step "Configuring the music's players, equalizer and wave" configure_music
  run_step "Configuring the bar's layout and pills" configure_bar
  run_step "Configuring the island's OSD" configure_osd
  run_step "Configuring the weather's place" configure_weather
  run_step "Configuring the default apps" configure_apps
  run_step "Configuring the launcher" configure_launcher
  run_step "Configuring the update checks" configure_updates
  run_step "Installing tmux plugins" install_tmux_plugins
  run_step "Applying themes" apply_themes
  run_step "Installing the SDDM theme" install_sddm_theme
  run_step "Installing the Brave policy" install_brave_policy
  run_step "Configuring the wallpaper" configure_wallpaper
  run_step "Installing the GRUB theme" install_grub_theme
  run_step "Installing the battery charge limit" install_battery_limit
  run_step "Enabling services" enable_services
  run_step "Setting default applications" set_default_apps
}

# The questions come first, then everything runs on its own until the reboot question.
# Answers are saved as they're given, so a resumed install only asks the missing ones.
install_hyprpunk() {
  require_regular_user
  require_arch
  setup_logging install
  initialize_state

  [[ -n "$keyboard_layout" ]] || run_step "Selecting the keyboard layout" ask_keyboard_layout
  save_state
  [[ -n "$vim_keys" ]] || run_step "Placing the Vim keys" ask_vim_keys
  save_state
  [[ -n "$locale_regional" ]] || run_step "Selecting regional formats" ask_locale_regional
  save_state

  run_step "Asking for your password" keep_sudo_alive
  converge
  run_step "Applying your answers" seed_answers

  rm -f -- "$STATE_FILE"
  run_step "Finishing installation" ask_reboot
}

# Pulls, then hands over to the installer it just pulled, so the new steps are the ones
# that run. A pull that isn't a fast-forward stops here, before anything changes.
update_hyprpunk() {
  require_regular_user
  require_installed
  run_step "Downloading the update" git -C "$DOTFILES_DIR" pull --ff-only
  exec "$DOTFILES_DIR/install.sh" apply
}

apply_hyprpunk() {
  require_regular_user
  require_arch
  require_installed
  setup_logging apply
  run_step "Asking for your password" keep_sudo_alive
  converge
  printf '\nHyprPunk is up to date.\n'
}

# Fetches without changing anything: an update waits when your branch on GitHub has
# commits you don't. No answer (offline, no upstream) counts as nothing new.
check_hyprpunk() {
  local behind

  require_installed
  if git -C "$DOTFILES_DIR" fetch -q &&
    behind=$(git -C "$DOTFILES_DIR" rev-list --count 'HEAD..@{upstream}') && ((behind > 0)); then
    echo "A HyprPunk update is waiting: run install.sh update."
    exit 0
  fi
  echo "No HyprPunk update found."
  exit 1
}

case "${1:-}" in
"") install_hyprpunk ;;
update) update_hyprpunk ;;
apply) apply_hyprpunk ;;
check) check_hyprpunk ;;
*)
  echo "Usage: install.sh [update|apply|check]" >&2
  exit 1
  ;;
esac
