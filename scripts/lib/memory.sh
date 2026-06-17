#!/usr/bin/env bash
# scripts/lib/memory.sh
#
# Memory-provider shell helpers. The unified interface that all Agent-Studio
# skills use to read and write orchestration state, plans, patterns, and
# retrospectives. Shell skills go through these helpers and never hard-code
# .artery/ paths. LLM agents (the Delivery Orchestrator, execute-task) may read
# and write the artefacts directly, but MUST follow the layout this provider
# defines below so both access paths resolve to the same files. The layout is
# the contract; this script is its single source of truth.
#
# Source this from a skill:
#   source "$(dirname "$0")/lib/memory.sh"   # or wherever the lib lives
#
# Or invoke as a CLI:
#   ./scripts/lib/memory.sh get plans my-feature
#   ./scripts/lib/memory.sh put plans my-feature ./plan.json
#   ./scripts/lib/memory.sh list patterns
#   ./scripts/lib/memory.sh delete plans my-feature
#
# v1 ships a single backend: filesystem. Selection via $MEMORY_BACKEND.
# See docs/MEMORY-PROVIDERS.md for the full interface contract.
#
# Exit codes:
#   0  — success
#   1  — generic error (bad args, IO failure, etc.)
#   2  — not found (get of a missing key, delete of a missing key)
#   3  — unsupported backend
#   4  — namespace not allowed for this backend

set -euo pipefail

# ─── Config ────────────────────────────────────────────────────────────────────

# Load .env if present so users don't need to export every var manually.
_memory_load_env() {
  local env_file="${AGENT_STUDIO_ENV_FILE:-${PWD}/.env}"
  if [[ -f "${env_file}" ]]; then
    # shellcheck disable=SC1090
    set -a; source "${env_file}"; set +a
  fi
}

_memory_backend() {
  echo "${MEMORY_BACKEND:-filesystem}"
}

_memory_root() {
  echo "${AGENT_STUDIO_MEMORY_ROOT:-.artery}"
}

# Allowed namespaces. Extending the framework? Add to this list and (if needed)
# document the new namespace in docs/MEMORY-PROVIDERS.md.
_memory_namespaces=(state plans patterns recommendations retrospectives features intake archive)

_memory_namespace_allowed() {
  local ns="$1"
  for allowed in "${_memory_namespaces[@]}"; do
    [[ "${ns}" == "${allowed}" ]] && return 0
  done
  return 1
}

# ─── File-system provider ──────────────────────────────────────────────────────
#
# Layout under $AGENT_STUDIO_MEMORY_ROOT (default .artery/):
#   state-<slug>.json                   namespace=state  (multi-feature)
#   state.json                          namespace=state, key 'default' (single-feature)
#   plans/<key>.json                    namespace=plans
#   patterns/<key>.json                 namespace=patterns
#   recommendations/<key>.md            namespace=recommendations
#   retrospectives/<key>.md             namespace=retrospectives
#   archive/<slug>-<timestamp>.json     namespace=archive  (completed-feature snapshots)
#
# Two extra namespaces map outside .artery/ because they are committed studio
# IP rather than runtime artefacts:
#   docs/features/<key>/                namespace=features  (DESIGN.md, PLAN.md)
#   docs/intake/<key>/                  namespace=intake    (DISCOVERY-BRIEF.md, etc.)
#
# Default file extensions per namespace:
_memory_fs_ext() {
  case "$1" in
    state|plans|patterns|archive) echo ".json" ;;
    recommendations|retrospectives) echo ".md" ;;
    features|intake) echo "" ;;  # directory-based, key includes the inner path
    *) echo "" ;;
  esac
}

_memory_fs_path() {
  local ns="$1"
  local key="$2"
  local root
  root="$(_memory_root)"
  local ext
  ext="$(_memory_fs_ext "${ns}")"
  case "${ns}" in
    state)
      # Single-feature (legacy) mode lives at .artery/state.json; multi-feature
      # mode at .artery/state-<slug>.json. The canonical single-feature key is the
      # sentinel 'default' (an explicitly-empty key is also accepted); any other
      # key is treated as a feature slug.
      if [[ -z "${key}" || "${key}" == "default" ]]; then
        echo "${root}/state${ext}"
      else
        echo "${root}/state-${key}${ext}"
      fi
      ;;
    features)
      echo "docs/features/${key}"
      ;;
    intake)
      echo "docs/intake/${key}"
      ;;
    *)
      echo "${root}/${ns}/${key}${ext}"
      ;;
  esac
}

_memory_fs_get() {
  local ns="$1"; local key="$2"
  local path
  path="$(_memory_fs_path "${ns}" "${key}")"
  if [[ ! -e "${path}" ]]; then
    return 2
  fi
  if [[ -d "${path}" ]]; then
    # For directory-based namespaces (features, intake), get returns a
    # newline-separated list of files inside. Callers can stream-read each.
    find "${path}" -type f | sort
  else
    cat "${path}"
  fi
}

_memory_fs_put() {
  local ns="$1"; local key="$2"; local source="$3"
  local path
  path="$(_memory_fs_path "${ns}" "${key}")"
  if [[ -d "${source}" ]]; then
    # Directory-based namespace put: copy tree.
    mkdir -p "${path}"
    cp -R "${source}/." "${path}/"
  else
    mkdir -p "$(dirname "${path}")"
    if [[ "${source}" == "-" ]]; then
      cat > "${path}"
    else
      cp "${source}" "${path}"
    fi
  fi
}

_memory_fs_delete() {
  local ns="$1"; local key="$2"
  local path
  path="$(_memory_fs_path "${ns}" "${key}")"
  if [[ ! -e "${path}" ]]; then
    return 2
  fi
  rm -rf "${path}"
}

_memory_fs_list() {
  local ns="$1"; local prefix="${2:-}"
  local root
  root="$(_memory_root)"
  local dir
  case "${ns}" in
    state) dir="${root}" ;;
    features) dir="docs/features" ;;
    intake) dir="docs/intake" ;;
    *) dir="${root}/${ns}" ;;
  esac
  if [[ ! -d "${dir}" ]]; then
    return 0  # empty list, not an error
  fi
  case "${ns}" in
    state)
      # Multi-feature files are flat: state-<slug>.json. The single-feature file
      # state.json surfaces under the sentinel key 'default'.
      if [[ -f "${dir}/state.json" && "default" == "${prefix}"* ]]; then
        echo "default"
      fi
      find "${dir}" -maxdepth 1 -type f -name "state-${prefix}*.json" 2>/dev/null \
        | sed -E "s|${dir}/state-(.+)\.json|\1|" \
        | sort
      ;;
    features|intake)
      # directory-based: list direct children (each is a feature slug)
      find "${dir}" -maxdepth 1 -mindepth 1 -type d -name "${prefix}*" 2>/dev/null \
        | sed "s|${dir}/||" \
        | sort
      ;;
    *)
      local ext
      ext="$(_memory_fs_ext "${ns}")"
      find "${dir}" -maxdepth 1 -type f -name "${prefix}*${ext}" 2>/dev/null \
        | sed -E "s|${dir}/(.+)${ext//./\\.}|\1|" \
        | sort
      ;;
  esac
}

# ─── Dispatcher ────────────────────────────────────────────────────────────────

_memory_dispatch() {
  local op="$1"; shift
  local backend
  backend="$(_memory_backend)"
  case "${backend}" in
    filesystem)
      "_memory_fs_${op}" "$@"
      ;;
    sqlite|redis|postgres)
      echo "Memory backend '${backend}' is not yet implemented. See docs/MEMORY-PROVIDERS.md to contribute one." >&2
      return 3
      ;;
    *)
      echo "Unknown MEMORY_BACKEND: ${backend}. Set MEMORY_BACKEND=filesystem (or implement a provider)." >&2
      return 3
      ;;
  esac
}

# ─── Public API ────────────────────────────────────────────────────────────────

memory_get() {
  local ns="$1"; local key="$2"
  if ! _memory_namespace_allowed "${ns}"; then
    echo "memory_get: unknown namespace '${ns}'. Allowed: ${_memory_namespaces[*]}" >&2
    return 4
  fi
  _memory_dispatch get "${ns}" "${key}"
}

memory_put() {
  local ns="$1"; local key="$2"; local source="${3:-/dev/stdin}"
  if ! _memory_namespace_allowed "${ns}"; then
    echo "memory_put: unknown namespace '${ns}'. Allowed: ${_memory_namespaces[*]}" >&2
    return 4
  fi
  if [[ "${source}" == "/dev/stdin" ]]; then
    source="-"  # marker for "read stdin"
  fi
  _memory_dispatch put "${ns}" "${key}" "${source}"
}

memory_delete() {
  local ns="$1"; local key="$2"
  if ! _memory_namespace_allowed "${ns}"; then
    echo "memory_delete: unknown namespace '${ns}'. Allowed: ${_memory_namespaces[*]}" >&2
    return 4
  fi
  _memory_dispatch delete "${ns}" "${key}"
}

memory_list() {
  local ns="$1"; local prefix="${2:-}"
  if ! _memory_namespace_allowed "${ns}"; then
    echo "memory_list: unknown namespace '${ns}'. Allowed: ${_memory_namespaces[*]}" >&2
    return 4
  fi
  _memory_dispatch list "${ns}" "${prefix}"
}

memory_path() {
  # Convenience: where would this key live on disk under the active provider?
  # Useful for skills that need to give an agent an explicit path. Only meaningful
  # for the file-system provider; non-fs providers should return a URI-style ref.
  local ns="$1"; local key="$2"
  local backend
  backend="$(_memory_backend)"
  case "${backend}" in
    filesystem) _memory_fs_path "${ns}" "${key}" ;;
    *) echo "memory://${backend}/${ns}/${key}" ;;
  esac
}

# ─── CLI mode ──────────────────────────────────────────────────────────────────
# When this file is invoked directly (not sourced), expose the operations as a CLI.

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  _memory_load_env
  if [[ $# -lt 1 ]]; then
    cat <<EOF >&2
Usage: $(basename "$0") <operation> <namespace> [args...]

Operations:
  get <namespace> <key>                 Read a value to stdout. Exit 2 if missing.
  put <namespace> <key> [<source>]      Write a value. Source is a file path or
                                        '-' (or omitted) for stdin.
  delete <namespace> <key>              Remove a value. Exit 2 if missing.
  list <namespace> [<prefix>]           List keys (one per line, sorted).
  path <namespace> <key>                Print the on-disk path (fs provider) or
                                        URI ref (non-fs provider).

Allowed namespaces: ${_memory_namespaces[*]}

Backend selected via \$MEMORY_BACKEND (default: filesystem).
File-system root via \$AGENT_STUDIO_MEMORY_ROOT (default: .artery).

See docs/MEMORY-PROVIDERS.md for the full interface contract.
EOF
    exit 1
  fi

  op="$1"; shift
  case "${op}" in
    get)    memory_get "$@" ;;
    put)    memory_put "$@" ;;
    delete) memory_delete "$@" ;;
    list)   memory_list "$@" ;;
    path)   memory_path "$@" ;;
    *)
      echo "Unknown operation: ${op}" >&2
      exit 1
      ;;
  esac
fi
