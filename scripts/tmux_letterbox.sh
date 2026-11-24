#!/usr/bin/env bash
# tmux_letterbox.sh [WIDTH] - toggle blank side panes so the current pane is a centred column.
set -euo pipefail
width="${1:-100}"

pads=$(tmux list-panes -F '#{pane_id} #{@letterbox}' | awk '$2 == "1" { print $1 }')
if [ -n "$pads" ]; then
  for p in $pads; do tmux kill-pane -t "$p"; done
  exit 0
fi

main=$(tmux display-message -p '#{pane_id}')
total=$(tmux display-message -p '#{window_width}')
pad=$(( (total - width - 2) / 2 ))          # 2 columns go to the borders
if [ "$pad" -lt 1 ]; then
  tmux display-message "letterbox: window is only $total columns wide"
  exit 0
fi

# '' = a pane with no process in it; -f full height, -b before (left), -d keep focus
left=$(tmux split-window -fhbd -l "$pad" -t "$main" -P -F '#{pane_id}' '')
right=$(tmux split-window -fhd -l "$pad" -t "$main" -P -F '#{pane_id}' '')
for p in "$left" "$right"; do
  tmux set-option -p -t "$p" @letterbox 1
  tmux resize-pane -t "$p" -x "$pad"       # the second split steals space unevenly; fix it up
done
