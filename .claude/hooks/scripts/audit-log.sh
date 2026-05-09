#!/usr/bin/env bash
# Hook: audit-log.sh
# Event:   PostToolUse
# Matcher: Bash
# Purpose: Append every shell command Claude runs to an audit log with a timestamp.
#          Useful for reviewing what an automated agent did during a session.
#
# Log location: .claude/logs/audit.log (relative to project root)
# Prerequisites: jq

set -euo pipefail

INPUT=$(cat)

# Extract the command that was run
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)

if [[ -z "$COMMAND" ]]; then
  exit 0
fi

# Determine project root — walk up to find .claude/
DIR="$PWD"
LOG_DIR=""

while [[ "$DIR" != "/" ]]; do
  if [[ -d "$DIR/.claude" ]]; then
    LOG_DIR="$DIR/.claude/logs"
    break
  fi
  DIR=$(dirname "$DIR")
done

# Fallback: use current directory
if [[ -z "$LOG_DIR" ]]; then
  LOG_DIR=".claude/logs"
fi

# Create log directory if it doesn't exist
mkdir -p "$LOG_DIR"

LOG_FILE="$LOG_DIR/audit.log"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Append: timestamp | exit_code | command
EXIT_CODE=$(echo "$INPUT" | jq -r '.tool_response.exit_code // "?"' 2>/dev/null || echo "?")

echo "$TIMESTAMP | exit=$EXIT_CODE | $COMMAND" >> "$LOG_FILE"

exit 0
