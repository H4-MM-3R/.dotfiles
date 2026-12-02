#!/usr/bin/env bash
# Status-line segment: count of running Claude agents per state, e.g. "● 1 ● 2".
# Only non-zero states are shown; prints nothing when no agent is running.
# Cached for a few seconds because status-interval is 1s and agents.sh is heavy.
cache="${TMPDIR:-/tmp}/tmux-claude-status-$(id -u).cache"
ttl=5
now=$(date +%s)
mtime=$(stat -c %Y "$cache" 2>/dev/null || echo 0)
if [ $((now - mtime)) -ge "$ttl" ]; then
  ~/.config/tmux/claude/agents.sh 2>/dev/null |
    awk -F'\t' '
      $5 ~ /waiting/ { y++ } $5 ~ /idle/ { g++ } $5 ~ /working/ { r++ } $5 ~ /\?/ { n++ }
      END {
        if (g) printf "#[fg=#849900,bg=#001419]● %d ", g
        if (r) printf "#[fg=#c94c16,bg=#001419]● %d ", r
        if (y) printf "#[fg=#b58900,bg=#001419]● %d ", y
        if (n) printf "#[fg=#808080,bg=#001419]● %d ", n
      }' >"$cache.$$" && mv -f "$cache.$$" "$cache"
fi
cat "$cache" 2>/dev/null
