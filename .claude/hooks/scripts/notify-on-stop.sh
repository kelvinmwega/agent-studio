#!/usr/bin/env bash
# Hook: notify-on-stop.sh
# Event:   Stop
# Matcher: (none — fires whenever Claude finishes responding)
# Purpose: Send a native macOS notification when Claude completes a task,
#          so you can step away and get pinged rather than watching the terminal.
#
# Falls back to a plain echo if osascript (macOS) is not available.

set -euo pipefail

# Extract a brief summary from the stop event if available (advisory)
INPUT=$(cat 2>/dev/null || true)
SUMMARY=$(echo "$INPUT" | jq -r '.stop_reason // "Task complete"' 2>/dev/null || echo "Task complete")

MESSAGE="Claude Code finished: $SUMMARY"

if command -v osascript &>/dev/null; then
  osascript -e "display notification \"$MESSAGE\" with title \"Claude Code\" sound name \"Glass\""
else
  # Non-macOS fallback — try notify-send (Linux), otherwise just echo
  if command -v notify-send &>/dev/null; then
    notify-send "Claude Code" "$MESSAGE"
  else
    echo "🔔 $MESSAGE"
  fi
fi
