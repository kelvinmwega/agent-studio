#!/usr/bin/env bash
# install.sh — wire {{REPO_HANDLE}} as the source of truth for ~/.claude config
#
# What this does:
#   Removes the real directories in ~/.claude and replaces them with symlinks
#   pointing to this repo. After running, editing files in the repo immediately
#   reflects in Claude Code — no copy-paste, no manual sync.
#
# Safe to re-run: existing symlinks are skipped with a notice.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLAUDE_DIR="$HOME/.claude"

DIRS=(agents commands hooks rules skills)

echo "Repo : $REPO_DIR"
echo "Target: $CLAUDE_DIR"
echo ""

# Ensure the Claude config root exists. First-time installs (or a freshly
# uninstalled Claude Code) won't have ~/.claude yet, and ln -s will fail if
# the parent doesn't exist — set -e then leaves the install half-done.
mkdir -p "$CLAUDE_DIR"

# .claude subdirectories — source is $REPO_DIR/.claude/<dir>
for dir in "${DIRS[@]}"; do
  src="$REPO_DIR/.claude/$dir"
  dest="$CLAUDE_DIR/$dir"

  if [ ! -d "$src" ]; then
    echo "  SKIP  $dir — source not found in repo (.claude/$dir)"
    continue
  fi

  if [ -L "$dest" ]; then
    echo "  SKIP  $dir — already a symlink ($(readlink "$dest"))"
    continue
  fi

  if [ -d "$dest" ]; then
    echo "  RM    $dest"
    rm -rf "$dest"
  elif [ -e "$dest" ]; then
    # Regular file (or other non-directory) at the target path. Refuse to
    # silently delete — surface the conflict so the user can back it up.
    echo "  ERROR $dir — $dest exists as a non-directory file" >&2
    echo "        Move or remove it manually, then re-run this script." >&2
    exit 1
  fi

  echo "  LINK  $dest → $src"
  ln -s "$src" "$dest"
done

# .artery — source is $REPO_DIR/.artery (repo root, not inside .claude)
artery_src="$REPO_DIR/.artery"
artery_dest="$CLAUDE_DIR/.artery"

if [ -L "$artery_dest" ]; then
  echo "  SKIP  .artery — already a symlink ($(readlink "$artery_dest"))"
elif [ -d "$artery_src" ]; then
  if [ -d "$artery_dest" ]; then
    echo "  RM    $artery_dest"
    rm -rf "$artery_dest"
  elif [ -e "$artery_dest" ]; then
    echo "  ERROR .artery — $artery_dest exists as a non-directory file" >&2
    echo "        Move or remove it manually, then re-run this script." >&2
    exit 1
  fi
  echo "  LINK  $artery_dest → $artery_src"
  ln -s "$artery_src" "$artery_dest"
else
  echo "  SKIP  .artery — source not found in repo"
fi

# Symlink into target projects — optional convenience
# Usage: bash scripts/install.sh --link-project /path/to/project
if [[ "${1:-}" == "--link-project" ]]; then
  if [ -z "${2:-}" ]; then
    echo "ERROR: --link-project requires a project directory path." >&2
    echo "Usage: bash scripts/install.sh --link-project /path/to/project" >&2
    exit 1
  fi

  PROJECT_DIR="${2}"
  if [ ! -d "$PROJECT_DIR" ]; then
    echo "ERROR: Project directory does not exist or is not a directory: $PROJECT_DIR" >&2
    echo "Usage: bash scripts/install.sh --link-project /path/to/project" >&2
    exit 1
  fi

  echo ""
  echo "Linking into project: $PROJECT_DIR"

  # .github/prompts/ symlink for Copilot prompt files (narrow — doesn't affect CI/workflows)
  prompts_src="$REPO_DIR/.github/prompts"
  github_dest="$PROJECT_DIR/.github"
  prompts_dest="$github_dest/prompts"

  # Create .github/ if it doesn't exist
  if [ ! -d "$github_dest" ]; then
    echo "  MKDIR $github_dest"
    mkdir -p "$github_dest"
  fi

  if [ -L "$prompts_dest" ]; then
    echo "  SKIP  .github/prompts — already a symlink ($(readlink "$prompts_dest"))"
  elif [ -d "$prompts_dest" ]; then
    echo "  WARN  .github/prompts/ exists as a real directory in $PROJECT_DIR — skipping (merge manually)"
  else
    echo "  LINK  $prompts_dest → $prompts_src"
    ln -s "$prompts_src" "$prompts_dest"
  fi

  # .github/copilot-instructions.md symlink
  copilot_src="$REPO_DIR/.github/copilot-instructions.md"
  copilot_dest="$github_dest/copilot-instructions.md"
  if [ -L "$copilot_dest" ]; then
    echo "  SKIP  .github/copilot-instructions.md — already a symlink ($(readlink "$copilot_dest"))"
  elif [ -f "$copilot_dest" ]; then
    echo "  WARN  .github/copilot-instructions.md exists in $PROJECT_DIR — skipping (merge manually)"
  elif [ -f "$copilot_src" ]; then
    echo "  LINK  $copilot_dest → $copilot_src"
    ln -s "$copilot_src" "$copilot_dest"
  fi
fi

echo ""
echo "Done. Verify with: ls -la $CLAUDE_DIR"
