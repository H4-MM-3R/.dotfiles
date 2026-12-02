#!/usr/bin/env bash
# Switch to next/prev tmux session, skipping claude-* popup sessions.
# When triggered from inside the claude-* popup, it switches the OUTER (main) client
# instead and closes the popup, rather than cycling inside the popup.
# Usage: cycle-session.sh next|prev
set -uo pipefail
dir="${1:-next}"
here="$(tmux display-message -p '#{client_name}')"
cur="$(tmux display-message -p '#S')"
client="$here"

if [[ "$cur" == claude-* ]]; then
  # Find the main client: attached to a non-claude session.
  client="$(tmux list-clients -F '#{client_name} #{session_name}' | awk '$2 !~ /^claude-/ {print $1; exit}')"
  [ -n "$client" ] || exit 0
  cur="$(tmux display-message -p -c "$client" '#S')"
fi

mapfile -t list < <(tmux list-sessions -f '#{==:#{m:claude-*,#{session_name}},0}' -F '#{session_name}')
n=${#list[@]}
[ "$n" -gt 0 ] || exit 0
idx=-1
for i in "${!list[@]}"; do [ "${list[$i]}" = "$cur" ] && idx=$i; done
if [ "$idx" -lt 0 ]; then target="${list[0]}"
elif [ "$dir" = prev ]; then target="${list[$(( (idx - 1 + n) % n ))]}"
else target="${list[$(( (idx + 1) % n ))]}"; fi

tmux switch-client -c "$client" -t "$target"
# Close the popup (the inner client) so the new main view is visible.
[ "$client" != "$here" ] && tmux detach-client -t "$here"
exit 0
