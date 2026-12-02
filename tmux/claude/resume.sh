#!/usr/bin/env bash
# Open `claude --resume` (old-session picker) in the Claude popup for a directory.
# If a session for the directory already runs, the picker opens in a NEW window of
# that session; when claude exits without a session being picked, the window closes.
# Inside the popup it just opens the picker in a new window of the current session.
# Args: <dir> <origin-window-id> [current-session-name]
set -uo pipefail
path="${1:-$PWD}"
window="${2:-}"
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
launch="$dir/launch.sh"

# shellcheck source=/dev/null
. "$dir/helpers.sh"
prefix="$(get_tmux_option @claude_session_prefix 'claude-')"
cmd="$(get_tmux_option @claude_command 'claude') --resume"
session="${prefix}$(session_hash "$path")"

# Already inside the popup: just open the picker in a new window of this session.
# Use the session name the key binding passes: an untargeted lookup can return the claude-* session.
current="${3:-$(tmux display-message -p '#S')}"
if [[ "$current" == "$prefix"* ]]; then
  tmux new-window -t "$current:" -c "$path" -n resume "$cmd"
  exit 0
fi

[ -d "$path" ] || { tmux display-message "resume: $path no longer exists"; exit 0; }

if tmux has-session -t "$session" 2>/dev/null; then
  # A resume picker is already waiting in this session: show it, never add a second one.
  existing="$(tmux list-windows -t "$session" -F '#{window_id} #{pane_start_command}' | awk '/--resume/ {print $1; exit}')"
  if [ -n "$existing" ]; then
    tmux select-window -t "$existing"
  else
    # Selected as the active window; it disappears when claude --resume exits.
    tmux new-window -t "$session:" -c "$path" -n resume "$cmd"
  fi
else
  tmux new-session -d -s "$session" -c "$path" "$cmd"
fi

# claude --resume exits at once when there is nothing to resume: fall back to the normal launch.
tmux has-session -t "$session" 2>/dev/null || exec "$launch" "$path" "$window"

# Open the popup here, not via launch.sh: its "popup already open" check can swallow the first press.
w="$(get_tmux_option @claude_popup_width '90%')"
h="$(get_tmux_option @claude_popup_height '90%')"
tmux set-option -t "$session" detach-on-destroy on
[ -n "$window" ] && tmux set-option -t "$session" @claude_origin "$window"
tmux display-popup -w "$w" -h "$h" -b rounded -T " Agent " -E "tmux attach-session -t '$session'"
