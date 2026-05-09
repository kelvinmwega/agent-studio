#!/usr/bin/env bash
# scripts/setup.sh
#
# Agent-Studio first-run setup. Templates the placeholder values in agent
# prompts and docs with your details, and creates a `.env` from `.env.example`.
#
# Inference order for each value:
#   1. Existing `.env` (if it has the value, reuse)
#   2. Command-line flag (--user-name, --user-email, --user-handle, --studio-name, --studio-handle)
#   3. Environment variables (USER_NAME, USER_EMAIL, ...)
#   4. Git config (user.name, user.email)
#   5. Interactive prompt (only in interactive mode)
#
# The script is idempotent — running it again with different values re-templates.
#
# Modes:
#   ./scripts/setup.sh                        Interactive setup (default).
#   ./scripts/setup.sh --non-interactive      Use inferred / flagged values, fail if any are missing.
#   ./scripts/setup.sh --check                Verify the tree has no unsubstituted placeholders. Exit 1 if any remain.
#   ./scripts/setup.sh --reset                Restore placeholders. Useful before committing template changes.
#   ./scripts/setup.sh --help                 Print this message.
#
# Compatible with bash 3.2+ (ships with macOS).

set -euo pipefail

# ─── Paths ─────────────────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENV_FILE="${REPO_ROOT}/.env"
ENV_EXAMPLE="${REPO_ROOT}/.env.example"
STATE_FILE="${REPO_ROOT}/.artery/.setup-state.json"

# ─── Placeholders (parallel arrays — bash 3.2 compatible) ──────────────────────
# Index N in PH_KEYS corresponds to index N in PH_VALUES, PH_PROMPTS, PH_DEFAULTS.
PH_KEYS=(USER_NAME USER_EMAIL USER_HANDLE STUDIO_NAME STUDIO_HANDLE REPO_HANDLE)
PH_VALUES=("" "" "" "" "" "")
PH_PROMPTS=("Your name" "Your email" "Your GitHub handle" "Studio / project name" "Studio handle (slug)" "Repo handle")

# ─── Defaults ──────────────────────────────────────────────────────────────────
INTERACTIVE=1
MODE="setup"

# ─── Helpers ───────────────────────────────────────────────────────────────────
log()  { printf "▸ %s\n" "$*"; }
warn() { printf "⚠  %s\n" "$*" >&2; }
err()  { printf "✗  %s\n" "$*" >&2; }

ph_index() {
  # Returns the array index for a placeholder key, or empty if not found.
  local key="$1"
  local i=0
  for k in "${PH_KEYS[@]}"; do
    if [[ "${k}" == "${key}" ]]; then echo "${i}"; return; fi
    i=$((i+1))
  done
}

ph_set() {
  local key="$1"; local val="$2"
  local i; i="$(ph_index "${key}")"
  if [[ -n "${i}" ]]; then PH_VALUES[$i]="${val}"; fi
}

ph_get() {
  local key="$1"
  local i; i="$(ph_index "${key}")"
  if [[ -n "${i}" ]]; then echo "${PH_VALUES[$i]}"; fi
}

# Read an existing value from .env if present.
env_get() {
  local key="$1"
  [[ -f "${ENV_FILE}" ]] || { echo ""; return; }
  grep -E "^${key}=" "${ENV_FILE}" 2>/dev/null \
    | tail -1 \
    | sed -E "s/^${key}=//; s/^\"//; s/\"$//"
}

git_config_get() {
  git config --get "$1" 2>/dev/null || echo ""
}

derive_handle_from_email() {
  local email="$1"
  [[ -z "${email}" ]] && { echo ""; return; }
  echo "${email%%@*}" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9-' '-' | sed -E 's/-+/-/g; s/^-//; s/-$//'
}

derive_handle_from_name() {
  local name="$1"
  [[ -z "${name}" ]] && { echo ""; return; }
  echo "${name}" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9-' '-' | sed -E 's/-+/-/g; s/^-//; s/-$//'
}

# Cross-platform sed -i (BSD vs GNU).
sed_inplace() {
  if sed --version >/dev/null 2>&1; then
    sed -i "$@"        # GNU sed
  else
    sed -i '' "$@"     # BSD sed (macOS)
  fi
}

# ─── Argument parsing ──────────────────────────────────────────────────────────
print_help() {
  cat <<'EOF'
Usage: ./scripts/setup.sh [options]

Modes:
  (default)              Interactive setup. Infers values, prompts to confirm.
  --non-interactive      Use inferred / flagged values; fail if any are missing.
  --check                Verify no unsubstituted placeholders remain. Exit 1 if any.
  --reset                Restore placeholders (uses .artery/.setup-state.json).
  --help, -h             Print this message.

Flags (override inference):
  --user-name <name>
  --user-email <email>
  --user-handle <github-handle>
  --studio-name <name>
  --studio-handle <slug>
  --repo-handle <slug>

Inference order per value: existing .env → flag → env var → git config → prompt.
EOF
  exit 0
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --user-name)        ph_set USER_NAME "$2";    shift 2 ;;
    --user-email)       ph_set USER_EMAIL "$2";   shift 2 ;;
    --user-handle)      ph_set USER_HANDLE "$2";  shift 2 ;;
    --studio-name)      ph_set STUDIO_NAME "$2";  shift 2 ;;
    --studio-handle)    ph_set STUDIO_HANDLE "$2"; shift 2 ;;
    --repo-handle)      ph_set REPO_HANDLE "$2";  shift 2 ;;
    --non-interactive)  INTERACTIVE=0;            shift ;;
    --check)            MODE="check";             shift ;;
    --reset)            MODE="reset";             shift ;;
    -h|--help)          print_help ;;
    *) err "Unknown arg: $1"; exit 1 ;;
  esac
done

# ─── Modes ─────────────────────────────────────────────────────────────────────

mode_check() {
  log "Scanning for unsubstituted placeholders..."
  local found=0
  for ph in "${PH_KEYS[@]}"; do
    local hits
    # grep exits 1 on no matches; we don't want pipefail to kill us, so capture
    # the count via wc -l on grep's output and tolerate a zero-match exit.
    # LICENSE is excluded — the copyright holder is hard-coded, not templated.
    hits=$( { grep -rIl --exclude-dir=.git \
              --exclude=".env" --exclude=".env.example" \
              --exclude="setup.sh" --exclude="memory.sh" \
              --exclude="LICENSE" \
              -F "{{${ph}}}" "${REPO_ROOT}" 2>/dev/null || true; } | wc -l | xargs )
    if [[ "${hits}" -gt 0 ]]; then
      err "  {{${ph}}} still present in ${hits} file(s)"
      found=$((found + hits))
    fi
  done
  if [[ "${found}" -eq 0 ]]; then
    log "All placeholders substituted. ✓"
    exit 0
  fi
  err "Run ./scripts/setup.sh to substitute remaining placeholders."
  exit 1
}

mode_reset() {
  log "⚠️  --reset is a BEST-EFFORT tool."
  log "   It greps the tree for the values you substituted at setup time and"
  log "   replaces them with placeholders. If a value is short or coincides with"
  log "   prose elsewhere in the repo (e.g. your studio handle is also a"
  log "   common word), reset will over-substitute."
  log ""
  log "   For accurate restoration before committing template changes, prefer:"
  log "     git checkout HEAD -- .   (if you haven't committed substitutions)"
  log "     git revert <commit>      (if you have)"
  log ""
  if [[ "${INTERACTIVE}" -eq 1 ]]; then
    printf "Continue with best-effort reset? [y/N] " >&2
    read -r confirm
    case "${confirm}" in
      y|Y|yes|YES) ;;
      *) log "Aborted."; exit 0 ;;
    esac
  fi
  log "Resetting templated values back to placeholders..."
  if [[ ! -f "${STATE_FILE}" ]]; then
    err "No setup state file at ${STATE_FILE}. Was setup ever run?"
    exit 1
  fi
  for ph in "${PH_KEYS[@]}"; do
    local val
    val=$(grep -E "\"${ph}\":" "${STATE_FILE}" | sed -E "s/.*\"${ph}\": ?\"([^\"]*)\".*/\1/" || true)
    if [[ -n "${val}" ]]; then
      log "  reverting '${val}' → {{${ph}}}"
      # LICENSE is excluded — the copyright holder is hard-coded, never
      # templated, so reset must not rewrite it.
      { grep -rIlF "${val}" "${REPO_ROOT}" \
          --exclude-dir=.git --exclude=".env" --exclude=".setup-state.json" \
          --exclude="LICENSE" 2>/dev/null || true; } \
        | while read -r f; do
            [[ -z "${f}" ]] && continue
            sed_inplace "s|${val}|{{${ph}}}|g" "${f}"
          done
    fi
  done
  rm -f "${STATE_FILE}"
  log "Reset complete. Run ./scripts/setup.sh again to re-template."
  log "Tip: run \`git status\` and inspect the diff before committing."
  exit 0
}

resolve_one() {
  local key="$1"
  local default="$2"
  local prompt_text="$3"

  # Already set via flag?
  local current; current="$(ph_get "${key}")"
  if [[ -n "${current}" ]]; then return; fi

  # Existing .env?
  local from_env; from_env=$(env_get "${key}")
  if [[ -n "${from_env}" ]]; then
    ph_set "${key}" "${from_env}"; return
  fi

  # Env var?
  local from_envvar; from_envvar="$(eval "echo \"\${$key:-}\"")"
  if [[ -n "${from_envvar}" ]]; then
    ph_set "${key}" "${from_envvar}"; return
  fi

  # Default?
  if [[ -n "${default}" ]]; then
    ph_set "${key}" "${default}"
  fi

  # Interactive prompt?
  if [[ "${INTERACTIVE}" -eq 1 ]]; then
    local input current
    current="$(ph_get "${key}")"
    printf "  %s [%s]: " "${prompt_text}" "${current}" >&2
    read -r input
    if [[ -n "${input}" ]]; then
      ph_set "${key}" "${input}"
    fi
  fi

  if [[ -z "$(ph_get "${key}")" ]]; then
    err "${key} not set (use --$(echo "${key}" | tr '[:upper:]' '[:lower:]' | tr '_' '-') or set in .env)."
    exit 1
  fi
}

mode_setup() {
  log "Agent-Studio setup"
  log ""

  local git_user_name git_user_email
  git_user_name=$(git_config_get user.name)
  git_user_email=$(git_config_get user.email)

  resolve_one USER_NAME      "${git_user_name}"                                            "Your name"
  resolve_one USER_EMAIL     "${git_user_email}"                                           "Your email"
  resolve_one USER_HANDLE    "$(derive_handle_from_email "$(ph_get USER_EMAIL)")"          "Your GitHub handle"
  resolve_one STUDIO_NAME    "$(ph_get USER_NAME) Studio"                                  "Studio / project name"
  resolve_one STUDIO_HANDLE  "$(derive_handle_from_name "$(ph_get STUDIO_NAME)")"          "Studio handle (slug, lowercase)"
  resolve_one REPO_HANDLE    "agent-studio"                                                "Repo handle"

  log ""
  log "Will substitute:"
  for ph in "${PH_KEYS[@]}"; do
    log "  {{${ph}}}  →  $(ph_get "${ph}")"
  done
  log ""

  if [[ "${INTERACTIVE}" -eq 1 ]]; then
    printf "Proceed? [Y/n] " >&2
    read -r confirm
    case "${confirm}" in
      n|N|no|NO) log "Aborted."; exit 0 ;;
    esac
  fi

  # Substitute placeholders across the tree.
  log "Substituting placeholders..."
  cd "${REPO_ROOT}"
  for ph in "${PH_KEYS[@]}"; do
    local val; val="$(ph_get "${ph}")"
    # Tolerate "no match" exit from grep so an unused placeholder doesn't kill us.
    # LICENSE is excluded — the copyright holder is hard-coded, not templated.
    { grep -rIlF "{{${ph}}}" . \
        --exclude-dir=.git --exclude=".env" --exclude="LICENSE" 2>/dev/null || true; } \
      | while read -r f; do
          [[ -z "${f}" ]] && continue
          sed_inplace "s|{{${ph}}}|${val}|g" "${f}"
        done
  done

  # Write .env from .env.example if missing.
  if [[ ! -f "${ENV_FILE}" ]]; then
    if [[ -f "${ENV_EXAMPLE}" ]]; then
      cp "${ENV_EXAMPLE}" "${ENV_FILE}"
      for ph in "${PH_KEYS[@]}"; do
        local val; val="$(ph_get "${ph}")"
        sed_inplace "s|^${ph}=.*|${ph}=\"${val}\"|" "${ENV_FILE}"
      done
      log "Wrote .env"
    else
      warn ".env.example not found — skipping .env creation"
    fi
  else
    log ".env already exists — leaving alone"
  fi

  # Persist substitution state for --reset.
  mkdir -p "$(dirname "${STATE_FILE}")"
  {
    echo "{"
    local first=1
    for ph in "${PH_KEYS[@]}"; do
      if [[ "${first}" -eq 1 ]]; then first=0; else echo ","; fi
      printf "  \"%s\": \"%s\"" "${ph}" "$(ph_get "${ph}")"
    done
    echo ""
    echo "}"
  } > "${STATE_FILE}"

  log ""
  log "Setup complete."
  log ""
  log "Next steps:"
  log "  1. Open the repo in Claude Code (the .claude/agents/ tree is auto-discovered)"
  log "  2. Optional: bring up dev memory backends with"
  log "       docker compose -f docker-compose.dev.yml up -d"
  log "  3. Read docs/ORCHESTRATION-DESIGN.md to learn the engine"
}

# ─── Entrypoint ────────────────────────────────────────────────────────────────
case "${MODE}" in
  setup) mode_setup ;;
  check) mode_check ;;
  reset) mode_reset ;;
  *)     err "Unknown mode: ${MODE}"; exit 1 ;;
esac
