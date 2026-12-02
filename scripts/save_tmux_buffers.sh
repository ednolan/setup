#!/usr/bin/env bash
# save_tmux_buffers.sh - save the scrollback of every tmux pane to ~/tmux-bufs.
#
# Reads each pane directly with `capture-pane -t`, so nothing gets attached,
# selected or focused: session activity times (and so the activity-sorted
# session list on prefix-h) are left untouched. Safe to run inside or outside tmux.
set -euo pipefail

outdir="$HOME/tmux-bufs"
skip_sessions=(pw)   # never save these

tmux list-sessions >/dev/null 2>&1 || { echo "No tmux server running." >&2; exit 1; }
mkdir -p "$outdir"

# "<session id>\t<session name>" for every session not in skip_sessions.
# Panes are looked up by session id, so odd characters in names can't confuse targeting.
sessions=()
while IFS= read -r line; do
  name=${line#*$'\t'}
  for s in "${skip_sessions[@]}"; do
    [[ $name == "$s" ]] && continue 2
  done
  sessions+=("$line")
done < <(tmux list-sessions -F $'#{session_id}\t#{session_name}')

total=${#sessions[@]}
n=0
for line in "${sessions[@]}"; do
  n=$((n + 1))
  sid=${line%%$'\t'*}
  session=${line#*$'\t'}
  panes=0
  while IFS=$'\t' read -r window pane pane_id; do
    # -p print to stdout (no paste buffer left behind), -S -50000 include 50000 lines of history
    tmux capture-pane -p -S -50000 -t "$pane_id" > "$outdir/${session}-${window}-${pane}.txt"
    panes=$((panes + 1))
  done < <(tmux list-panes -s -t "$sid" -F $'#{window_index}\t#{pane_index}\t#{pane_id}')
  printf '[%*d/%d] %s (%d pane%s)\n' "${#total}" "$n" "$total" "$session" "$panes" "$([[ $panes == 1 ]] || echo s)"
done

echo "Saved $total session(s) to $outdir"
