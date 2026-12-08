#!/usr/bin/env bash
# tmux's half of the panes plugin, shared with Neovim's (nvim's lua/hyprpunk/panes.lua):
# one set of keys for tmux's panes and Neovim's windows. tmux.conf runs it, and again on
# every reload; run it again after setting @hyprpunk-pane-left, -down, -up or -right to
# move the four keys elsewhere (C-h, or F12 for a key kitty sends instead).
#   Ctrl + h j k l              go to the next pane
#   Ctrl+\                      go back to the last pane
#   Ctrl + the arrows           push the pane's border that way
#   Ctrl+= (F8 from kitty)      give the panes even sizes (even.sh)
#
# The protocol between the halves: in a pane running Neovim, the keys go to Neovim, which
# moves between its own windows first and calls tmux past its edge. Whoever moves the
# focus into a pane leaves it the edge you arrive on (@hyprpunk_edge), for Neovim to land
# on its window there.

set -euo pipefail

option() {
  local value
  value="$(tmux show-option -gqv "$1")"
  printf '%s\n' "${value:-$2}"
}

readonly NVIM='#{==:#{pane_current_command},nvim}'
here="$(dirname "$(readlink -f "$0")")"

# Left, down, up, right: tmux's flag for each way, and the edge it brings you in by
moves=("$(option @hyprpunk-pane-left C-h)" "$(option @hyprpunk-pane-down C-j)"
"$(option @hyprpunk-pane-up C-k)" "$(option @hyprpunk-pane-right C-l)")
readonly -a FLAGS=(L D U R)
readonly -a ARRIVAL_EDGES=(right top bottom left)
readonly -a RESIZES=(C-Left C-Down C-Up C-Right)

# The keys the last run bound, freed first so keys that moved leave none behind
for key in $(option @hyprpunk-panes-bound ""); do
  tmux unbind-key -q -n "$key"
done
for key in $(option @hyprpunk-panes-copy-bound ""); do
  tmux unbind-key -q -T copy-mode-vi "$key"
done

bound=()
copy_bound=()
nvim_or() {
  tmux bind-key -n "$1" if-shell -F "$NVIM" "send-keys '$1'" "$2"
  bound+=("$1")
}

# Copy mode has no Neovim to hand the key to
in_copy_mode() {
  tmux bind-key -T copy-mode-vi "$1" "$2"
  copy_bound+=("$1")
}

for index in 0 1 2 3; do
  move="select-pane -${FLAGS[index]} ; set-option -p @hyprpunk_edge ${ARRIVAL_EDGES[index]}"
  nvim_or "${moves[index]}" "$move"
  in_copy_mode "${moves[index]}" "$move"
  nvim_or "${RESIZES[index]}" "resize-pane -${FLAGS[index]} 2"
done

nvim_or "C-\\" "select-pane -l"
in_copy_mode "C-\\" "select-pane -l"

tmux bind-key -n F8 run-shell -b "'$here/even.sh'"
bound+=(F8)

tmux set-option -g @hyprpunk-panes-bound "${bound[*]}"
tmux set-option -g @hyprpunk-panes-copy-bound "${copy_bound[*]}"
