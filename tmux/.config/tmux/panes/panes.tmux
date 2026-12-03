#!/usr/bin/env bash
# tmux's half of the panes plugin, shared with Neovim's (nvim's lua/hyprpunk/panes.lua):
# one set of keys for tmux's panes and Neovim's windows. tmux.conf runs it once the
# keyboard layout's file has set the four Ctrl keys, and again on every reload.
#   Ctrl + left down up right   go to the next pane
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

# The keys the last run bound, freed first so a layout change leaves none behind. Copy
# mode's table needs none of this: the layout's file starts it again from tmux's own.
for key in $(option @hyprpunk-panes-bound ""); do
  tmux unbind-key -q -n "$key"
done

bound=()
nvim_or() {
  tmux bind-key -n "$1" if-shell -F "$NVIM" "send-keys '$1'" "$2"
  bound+=("$1")
}

for index in 0 1 2 3; do
  move="select-pane -${FLAGS[index]} ; set-option -p @hyprpunk_edge ${ARRIVAL_EDGES[index]}"
  nvim_or "${moves[index]}" "$move"
  tmux bind-key -T copy-mode-vi "${moves[index]}" "$move"
  nvim_or "${RESIZES[index]}" "resize-pane -${FLAGS[index]} 2"
done

nvim_or "C-\\" "select-pane -l"
tmux bind-key -T copy-mode-vi "C-\\" "select-pane -l"

tmux bind-key -n F8 run-shell -b "'$here/even.sh'"
bound+=(F8)

tmux set-option -g @hyprpunk-panes-bound "${bound[*]}"
