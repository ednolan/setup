#!/usr/bin/env bash
# tmux_letterbox.sh [--christmas] [WIDTH] - toggle blank side panes so the current pane is a centred column.
#   --christmas  fill the side panes with red and green snowflakes drifting down
set -euo pipefail

# Runs inside each side pane when --christmas is given. awk (which has floats
# and sin()) runs the whole loop, polling the pane size every frame.
snow() {
  printf '\033[?25l\033[2J'                  # hide the cursor, clear
  awk -v seed="$RANDOM" '
    function spawn(i, top) {
      x0[i] = rand() * W
      y[i] = top ? -rand() * 3 : rand() * H  # new flakes start just above the top
      vy[i] = 0.12 + rand() * 0.3            # rows per tick
      amp[i] = 0.5 + rand() * 2              # sideways sway, in columns
      freq[i] = 0.04 + rand() * 0.1          # sway speed, radians per tick
      ph[i] = rand() * 6.283
      col[i] = rand() < 0.5 ? 91 : 92        # bright red / bright green
      g[i] = glyph[1 + int(rand() * ng)]
    }
    BEGIN {
      srand(seed); ng = split("❄ ❅ ❆ *", glyph, " "); n = 0; H = 0; W = 0
      sizecmd = "stty size </dev/tty 2>/dev/null || echo 24 80"
      for (t = 1; ; t++) {
        sizecmd | getline sz; close(sizecmd); split(sz, d, " ")
        if (d[1] != H || d[2] != W) {        # first frame, or the pane was resized
          H = d[1]; W = d[2]
          want = int(H * W / 20) + 1
          for (i = n; i < want; i++) spawn(i, 0)
          n = want
          printf "\033[2J"
        }
        split("", cell)
        for (i = 0; i < n; i++) {
          y[i] += vy[i]
          if (y[i] >= H) spawn(i, 1)
          r = int(y[i]); if (r < 0) continue
          c = int(x0[i] + amp[i] * sin(t * freq[i] + ph[i]) + W) % W
          cell[r "," c] = "\033[" col[i] "m" g[i] "\033[0m"
        }
        out = ""
        for (r = 0; r < H; r++) {
          line = "\033[" (r + 1) ";1H"
          for (c = 0; c < W; c++) { k = r "," c; line = line ((k in cell) ? cell[k] : " ") }
          out = out line
        }
        printf "%s", out; fflush()
        if (system("sleep 0.08") != 0) exit   # stop when the pane is killed
      }
    }'
}

christmas=0
width=100
for arg in "$@"; do
  case "$arg" in
    --snow) snow; exit 0 ;;                  # internal: the side-pane animation
    --christmas) christmas=1 ;;
    *) width="$arg" ;;
  esac
done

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

# '' = a pane with no process in it
cmd=''
if [ "$christmas" -eq 1 ]; then
  self="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
  cmd="bash $(printf '%q' "$self") --snow"
fi

# -f full height, -b before (left), -d keep focus
left=$(tmux split-window -fhbd -l "$pad" -t "$main" -P -F '#{pane_id}' "$cmd")
right=$(tmux split-window -fhd -l "$pad" -t "$main" -P -F '#{pane_id}' "$cmd")
for p in "$left" "$right"; do
  tmux set-option -p -t "$p" @letterbox 1
  tmux resize-pane -t "$p" -x "$pad"       # the second split steals space unevenly; fix it up
done
