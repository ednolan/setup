#!/usr/bin/env bash
# save_tmux_buffers.sh - save the scrollback of every tmux pane to ~/tmux-bufs.
#
# Reads each pane directly with `capture-pane -t`, so nothing gets attached,
# selected or focused: session activity times (and so the activity-sorted
# session list on prefix-h) are left untouched. Safe to run inside or outside tmux.
set -euo pipefail

outdir="$HOME/tmux-bufs"
skip_sessions=(pw)   # never save these

mkdir -p "$outdir"

# One line per pane across all sessions: "<session>\t<window index>\t<pane index>\t<pane id>"
tmux list-panes -a -F $'#{session_name}\t#{window_index}\t#{pane_index}\t#{pane_id}' |
while IFS=$'\t' read -r session window pane pane_id; do
  for s in "${skip_sessions[@]}"; do
    [[ $session == "$s" ]] && continue 2
  done
  # -p print to stdout (no paste buffer left behind), -S -50000 include 50000 lines of history
  tmux capture-pane -p -S -50000 -t "$pane_id" > "$outdir/${session}-${window}-${pane}.txt"
done
