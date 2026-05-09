#!/usr/bin/env bash
# Hook: notify-on-notification.sh
# Event:   Notification
# Matcher: (none — fires on all subtypes: idle_prompt, permission_prompt,
#           elicitation_dialog, auth_success)
# Purpose: Send a native desktop notification when Claude needs your attention,
#          so you can step away and get pinged rather than watching the terminal.
#
# Falls back gracefully: osascript (macOS) → notify-send (Linux) → echo

set -euo pipefail

# Read the notification payload from stdin
INPUT=$(cat 2>/dev/null || true)

# Extract subtype and message from the event payload
SUBTYPE=$(echo "$INPUT" | jq -r '.hook_event_name // "Notification"' 2>/dev/null || echo "Notification")
MESSAGE=$(echo "$INPUT" | jq -r '.message // empty' 2>/dev/null || true)

# Map subtypes to human-readable titles and urgency hints
case "$(echo "$INPUT" | jq -r '.notification_type // ""' 2>/dev/null || true)" in
  permission_prompt)
    TITLE="Claude Code — Permission Required"
    SOUND="Basso"
    URGENCY="critical"
    MESSAGE="${MESSAGE:-Claude is waiting for your approval to proceed.}"
    ;;
  idle_prompt)
    TITLE="Claude Code — Ready for Input"
    SOUND="Glass"
    URGENCY="normal"
    MESSAGE="${MESSAGE:-Claude finished working and is waiting for your next instruction.}"
    ;;
  elicitation_dialog)
    TITLE="Claude Code — Question"
    SOUND="Ping"
    URGENCY="normal"
    MESSAGE="${MESSAGE:-Claude is asking you a clarifying question.}"
    ;;
  auth_success)
    TITLE="Claude Code — Authenticated"
    SOUND="Purr"
    URGENCY="low"
    MESSAGE="${MESSAGE:-Authentication completed successfully.}"
    ;;
  *)
    TITLE="Claude Code"
    SOUND="Glass"
    URGENCY="normal"
    MESSAGE="${MESSAGE:-Claude needs your attention.}"
    ;;
esac

# ── Delivery ──────────────────────────────────────────────────────────────────

if command -v osascript &>/dev/null; then
  # macOS — native notification via Script Editor
  # One-time setup required: run this script manually once so macOS registers
  # Script Editor in System Settings → Notifications and you can enable alerts.
  osascript -e "display notification \"$MESSAGE\" with title \"$TITLE\" sound name \"$SOUND\""

elif command -v notify-send &>/dev/null; then
  # Linux — libnotify (sudo apt install libnotify-bin / dnf install libnotify)
  notify-send --urgency="$URGENCY" --app-name="Claude Code" "$TITLE" "$MESSAGE"

else
  # Universal fallback — plain terminal output
  echo "🔔 [$TITLE] $MESSAGE"
fi
