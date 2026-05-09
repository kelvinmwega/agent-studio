#!/usr/bin/env bash
# Hook: format-on-save.sh
# Event:   PostToolUse
# Matcher: Edit|Write
# Purpose: Auto-format edited files using Prettier (TS/JS/TSX/JSX) or terraform fmt (.tf)
#
# Claude Code passes JSON context on stdin. We extract the file path with jq.
# Prerequisites: jq, npx (Prettier), terraform

set -euo pipefail

# Read JSON input from stdin
INPUT=$(cat)

# Extract the file path — Claude Code uses tool_input.file_path for Edit/Write tools
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

if [[ -z "$FILE_PATH" ]]; then
  # Nothing to format
  exit 0
fi

# Resolve extension
EXT="${FILE_PATH##*.}"

case "$EXT" in
  ts|tsx|js|jsx|mjs|cjs|json|css|md)
    if ! command -v npx &>/dev/null; then
      echo "⚠️  format-on-save: npx not found, skipping Prettier" >&2
      exit 0
    fi
    # Run Prettier silently — only report errors
    if npx prettier --write "$FILE_PATH" 2>/dev/null; then
      echo "✅ Prettier: formatted $FILE_PATH"
    else
      echo "⚠️  Prettier: failed on $FILE_PATH (non-fatal)" >&2
    fi
    ;;
  tf|tfvars)
    if ! command -v terraform &>/dev/null; then
      echo "⚠️  format-on-save: terraform not found, skipping terraform fmt" >&2
      exit 0
    fi
    DIR=$(dirname "$FILE_PATH")
    if terraform fmt "$DIR" 2>/dev/null; then
      echo "✅ terraform fmt: formatted $DIR"
    else
      echo "⚠️  terraform fmt: failed on $DIR (non-fatal)" >&2
    fi
    ;;
  *)
    # File type not handled — exit silently
    exit 0
    ;;
esac
