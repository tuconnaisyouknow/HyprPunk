#!/usr/bin/env bash
# Part of the panes plugin: gives the panes of tmux's current window even sizes at
# every level, as Neovim's Ctrl+W = does for its windows. panes.tmux runs it on Ctrl+=.
#   even.sh
#
# tmux's own select-layout -E only spreads the panes beside the active one, and crashes
# the server on some nested layouts, so this walks the layout itself: the first group
# whose sizes aren't even yet gets one pane resized, then the layout is read again.

set -euo pipefail

# The first resize the layout still needs, parents before their children: the pane
# that gives a child its size, the flag for that size, and the size. The $ are jq's.
# shellcheck disable=SC2016
readonly NEXT_RESIZE='
  def pane: if .t == "p" then .I else (.c[0] | pane) end;
  def uneven:
    if .t == "p" then empty else
      .t as $type
      | (.c | length) as $count
      | (if $type == "h" then .w else .h end) as $size
      | ((($size - ($count - 1)) / $count) | floor) as $each
      | (first(.c[0:-1][]
          | select((if $type == "h" then .w else .h end) != $each)
          | "\(pane) \(if $type == "h" then "-x" else "-y" end) \($each)")
        // first(.c[] | uneven))
    end;
  .L | uneven
'

# A pane can't always take its share (too small a window): stop once nothing moves
for _ in $(seq 64); do
  layout="$(tmux display-message -p '#{window_layout}')"
  read -r pane flag size < <(jq -r "$NEXT_RESIZE // empty" <<<"$layout") || break
  tmux resize-pane -t "$pane" "$flag" "$size"
  [[ "$(tmux display-message -p '#{window_layout}')" == "$layout" ]] && break
done
