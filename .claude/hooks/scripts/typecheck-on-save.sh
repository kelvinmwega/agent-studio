#!/usr/bin/env bash
# Hook: typecheck-on-save.sh
# Event:   PostToolUse
# Matcher: Edit|Write
# Purpose: Run `tsc --noEmit` after editing TypeScript files to catch type errors early
#
# Prerequisites: jq, tsc (TypeScript compiler)

set -euo pipefail

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

if [[ -z "$FILE_PATH" ]]; then
  exit 0
fi

EXT="${FILE_PATH##*.}"

# Only process TypeScript files
if [[ "$EXT" != "ts" && "$EXT" != "tsx" ]]; then
  exit 0
fi

if ! command -v tsc &>/dev/null && ! command -v npx &>/dev/null; then
  echo "⚠️  typecheck-on-save: tsc/npx not found, skipping typecheck" >&2
  exit 0
fi

# Walk up from the file's directory to find the nearest tsconfig.json
DIR=$(dirname "$FILE_PATH")
TSCONFIG=""

while [[ "$DIR" != "/" && "$DIR" != "." ]]; do
  if [[ -f "$DIR/tsconfig.json" ]]; then
    TSCONFIG="$DIR/tsconfig.json"
    break
  fi
  DIR=$(dirname "$DIR")
done

if [[ -z "$TSCONFIG" ]]; then
  echo "⚠️  typecheck-on-save: no tsconfig.json found above $FILE_PATH, skipping" >&2
  exit 0
fi

TSCONFIG_DIR=$(dirname "$TSCONFIG")
echo "🔍 Type-checking from $TSCONFIG_DIR..."

# Run tsc --noEmit; output errors but don't block (exit 0 always — advisory only)
if command -v tsc &>/dev/null; then
  tsc --noEmit --project "$TSCONFIG" 2>&1 || echo "⚠️  TypeScript errors found — review before committing"
else
  npx tsc --noEmit --project "$TSCONFIG" 2>&1 || echo "⚠️  TypeScript errors found — review before committing"
fi

exit 0
