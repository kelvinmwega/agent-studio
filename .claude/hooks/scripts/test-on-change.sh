#!/usr/bin/env bash
# Hook: test-on-change.sh
# Event:   PostToolUse
# Matcher: Edit|Write
# Purpose: Automatically run Vitest for the edited test file when a *.test.ts
#          or *.spec.ts file is saved, giving immediate feedback on test state.
#
# Prerequisites: jq, npx (Vitest)

set -euo pipefail

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

if [[ -z "$FILE_PATH" ]]; then
  exit 0
fi

BASENAME=$(basename "$FILE_PATH")

# Only run for test / spec files
if [[ "$BASENAME" != *.test.ts && "$BASENAME" != *.test.tsx && \
      "$BASENAME" != *.spec.ts && "$BASENAME" != *.spec.tsx ]]; then
  exit 0
fi

if ! command -v npx &>/dev/null; then
  echo "⚠️  test-on-change: npx not found, skipping Vitest" >&2
  exit 0
fi

echo "🧪 Running tests for $FILE_PATH..."

# Run Vitest scoped to this file; advisory only — don't block on failure
npx vitest run "$FILE_PATH" 2>&1 || {
  echo "⚠️  Tests failed — review output above before committing" >&2
  exit 0
}
