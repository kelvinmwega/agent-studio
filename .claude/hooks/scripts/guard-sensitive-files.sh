#!/usr/bin/env bash
# Hook: guard-sensitive-files.sh
# Event:   PreToolUse
# Matcher: Edit|Write
# Purpose: Block Claude from editing sensitive files — secrets, certs, Terraform vars
#
# Exit code 2 blocks the tool call and surfaces the error message to Claude.
# Prerequisites: jq

set -euo pipefail

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

if [[ -z "$FILE_PATH" ]]; then
  exit 0
fi

BASENAME=$(basename "$FILE_PATH")

# Patterns to block
BLOCKED=false
REASON=""

# .env and .env.* variants — allow .env.example / .env.sample / .env.template (no secrets)
if [[ "$BASENAME" == ".env" || "$BASENAME" == .env.* ]] \
   && [[ "$BASENAME" != ".env.example" && "$BASENAME" != ".env.sample" && "$BASENAME" != ".env.template" ]]; then
  BLOCKED=true
  REASON=".env files contain secrets and must not be modified by automated agents (.env.example is allowed)"
fi

# Private key / certificate files
if [[ "$BASENAME" == *.pem || "$BASENAME" == *.key || "$BASENAME" == *.p12 || "$BASENAME" == *.pfx ]]; then
  BLOCKED=true
  REASON="Certificate and key files must not be touched by automated agents"
fi

# Terraform sensitive files
if [[ "$BASENAME" == "terraform.tfvars" || "$BASENAME" == "terraform.tfvars.json" || "$BASENAME" == "secrets.tf" ]]; then
  BLOCKED=true
  REASON="Terraform variable files may contain sensitive values — edit manually"
fi

# AWS credentials / config
if [[ "$BASENAME" == "credentials" || "$BASENAME" == "config" ]] && echo "$FILE_PATH" | grep -q "\.aws"; then
  BLOCKED=true
  REASON="AWS credential files must not be modified by automated agents"
fi

if [[ "$BLOCKED" == "true" ]]; then
  echo "🚫 BLOCKED: Attempted edit to sensitive file: $FILE_PATH" >&2
  echo "   Reason: $REASON" >&2
  echo "   If you need to update this file, edit it manually." >&2
  # Exit code 2 sends the stderr message back to Claude as a tool error
  exit 2
fi

exit 0
