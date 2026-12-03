#!/usr/bin/env bash
# Bootstrap a new Mac with the same tools used on this machine.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ZPROFILE="${HOME}/.zprofile"
NO_DOCKER_FLAG=0

usage() {
  cat <<'HELP'
Usage: ./setup.sh [--no-docker]

Idempotent Mac setup: Xcode Command Line Tools, Homebrew, and the
packages in Brewfile. Rancher Desktop (Docker, for `openhands serve`)
is installed from Brewfile.docker unless skipped.

Options:
  --no-docker   Skip Rancher Desktop (same as NO_DOCKER=1)
  -h, --help    Show this help

Environment:
  NO_DOCKER=1   Skip Rancher Desktop
HELP
}

is_truthy() {
  case "${1:-}" in
    1|true|TRUE|yes|YES|on|ON) return 0 ;;
    *) return 1 ;;
  esac
}

log() {
  printf '==> %s\n' "$*"
}

if is_truthy "${NO_DOCKER:-}"; then
  NO_DOCKER_FLAG=1
fi

for arg in "$@"; do
  case "$arg" in
    --no-docker)
      NO_DOCKER_FLAG=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n\n' "$arg" >&2
      usage >&2
      exit 1
      ;;
  esac
done

xcode_tools_ready() {
  local prefix
  prefix="$(xcode-select -p 2>/dev/null)" || return 1
  if [[ -x "${prefix}/usr/bin/git" || -x "${prefix}/usr/bin/clang" ]]; then
    return 0
  fi
  return 1
}

install_xcode_clt() {
  if xcode_tools_ready; then
    log "Xcode Command Line Tools already installed"
    return 0
  fi

  log "Installing Xcode Command Line Tools"
  log "A macOS dialog may appear — click Install and wait for it to finish."
  # --install always exits non-zero because it only launches the GUI installer.
  # It also errors if an installer is already in progress; either way, wait.
  xcode-select --install >/dev/null 2>&1 || true

  local waited=0
  local interval=5
  while ! xcode_tools_ready; do
    if (( waited == 0 || waited % 30 == 0 )); then
      log "Waiting for Command Line Tools to finish installing… (${waited}s)"
    fi
    sleep "${interval}"
    waited=$((waited + interval))
  done
  log "Xcode Command Line Tools are ready"
}

detect_brew() {
  if [[ -x /opt/homebrew/bin/brew ]]; then
    printf '%s\n' /opt/homebrew/bin/brew
    return 0
  fi
  if [[ -x /usr/local/bin/brew ]]; then
    printf '%s\n' /usr/local/bin/brew
    return 0
  fi
  if command -v brew >/dev/null 2>&1; then
    command -v brew
    return 0
  fi
  return 1
}

ensure_brew_shellenv() {
  local brew_bin="$1"
  local line="eval \"\$(${brew_bin} shellenv)\""

  if [[ -f "${ZPROFILE}" ]] && grep -q 'brew shellenv' "${ZPROFILE}"; then
    log "Homebrew shellenv already present in ${ZPROFILE}"
  else
    log "Adding Homebrew shellenv to ${ZPROFILE}"
    mkdir -p "$(dirname "${ZPROFILE}")"
    if [[ -s "${ZPROFILE}" ]] && [[ -n "$(tail -c 1 "${ZPROFILE}" 2>/dev/null || true)" ]]; then
      printf '\n' >> "${ZPROFILE}"
    fi
    printf '%s\n' "${line}" >> "${ZPROFILE}"
  fi

  # shellcheck disable=SC1090
  eval "$("${brew_bin}" shellenv)"
}

install_homebrew() {
  local brew_bin
  local arch
  arch="$(uname -m)"

  if brew_bin="$(detect_brew)"; then
    log "Homebrew already installed (${brew_bin}, ${arch})"
    ensure_brew_shellenv "${brew_bin}"
    return 0
  fi

  log "Installing Homebrew for ${arch} (NONINTERACTIVE)"
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

  if ! brew_bin="$(detect_brew)"; then
    printf 'Homebrew installed, but brew was not found on this architecture (%s).\n' "${arch}" >&2
    exit 1
  fi

  ensure_brew_shellenv "${brew_bin}"
  log "Homebrew is ready (${brew_bin})"
}

brew_bundle_file() {
  local file="$1"
  if [[ ! -f "${file}" ]]; then
    printf 'Missing Brewfile: %s\n' "${file}" >&2
    exit 1
  fi
  log "Installing packages from $(basename "${file}")"
  brew bundle --file="${file}"
}

openhands_installed() {
  if command -v openhands >/dev/null 2>&1; then
    return 0
  fi
  if command -v uv >/dev/null 2>&1 && uv tool list 2>/dev/null | grep -Eq '^openhands([[:space:]]|$)'; then
    return 0
  fi
  return 1
}

install_openhands() {
  # uv tools land in ~/.local/bin; make them visible in this session.
  export PATH="${HOME}/.local/bin:${PATH}"

  if openhands_installed; then
    log "OpenHands CLI already installed"
  else
    log "Installing OpenHands CLI (Python 3.12, with authlib)"
    uv tool install openhands --python 3.12 --with authlib
  fi

  log "Updating shell PATH for uv tools"
  uv tool update-shell
}

print_next_steps() {
  cat <<'NEXT'

Setup finished.

Next steps:
  1. Sign in to an AI provider for OpenCode:
       opencode auth login
  2. Run OpenHands once to pick a provider, model, and API key:
       openhands
  3. If Rancher Desktop was installed, open it once so Docker is ready
     for `openhands serve`:
       open -a "Rancher Desktop"

If this is a new terminal session, open a new window (or `source ~/.zprofile`)
so brew and uv tools are on your PATH.
NEXT

  if (( NO_DOCKER_FLAG == 1 )); then
    cat <<'NEXT'

Rancher Desktop was skipped (--no-docker / NO_DOCKER). To install it later:
  brew bundle --file Brewfile.docker
NEXT
  fi
}

log "Starting Mac setup (arch: $(uname -m))"
install_xcode_clt
install_homebrew
brew_bundle_file "${SCRIPT_DIR}/Brewfile"

if (( NO_DOCKER_FLAG == 1 )); then
  log "Skipping Rancher Desktop (--no-docker / NO_DOCKER)"
else
  brew_bundle_file "${SCRIPT_DIR}/Brewfile.docker"
fi

install_openhands
print_next_steps