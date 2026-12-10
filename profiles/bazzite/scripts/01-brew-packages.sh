#!/usr/bin/env bash
# ==============================================================================
# Stage 01 (Bazzite): Install Homebrew CLI Packages via Brewfile
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." && pwd)"
# shellcheck source=scripts/lib/common.sh disable=SC1091
source "${REPO_ROOT}/scripts/lib/common.sh"

DRY_RUN=false
VERBOSE=false
while [[ $# -gt 0 ]]; do
    case "$1" in
        -n|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        --profile)
            shift $(( $# >= 2 ? 2 : 1 ))
            ;;
        --profile=*)
            shift
            ;;
        *)
            shift
            ;;
    esac
done
export DRY_RUN VERBOSE

log_info "Stage 01 (Bazzite): Installing Homebrew CLI packages..."

# Support standard Linuxbrew installation path if not already in PATH
if ! check_cmd brew && [[ -x "/home/linuxbrew/.linuxbrew/bin/brew" ]]; then
    export PATH="/home/linuxbrew/.linuxbrew/bin:/home/linuxbrew/.linuxbrew/sbin:${PATH}"
fi

BREWFILE="${REPO_ROOT}/profiles/bazzite/Brewfile"
if [[ ! -f "${BREWFILE}" ]]; then
    log_error "Brewfile not found at ${BREWFILE}"
    exit 1
fi

if [[ "${DRY_RUN}" == "true" ]]; then
    log_dry "brew bundle --file=\"${BREWFILE}\" --no-lock"
    log_success "Stage 01 complete."
    exit 0
fi

if ! check_cmd brew; then
    log_error "Homebrew ('brew') not found in PATH or /home/linuxbrew/.linuxbrew/bin/brew."
    log_error "Install or enable Linuxbrew on Bazzite (e.g. 'ujust brew') and re-run."
    exit 1
fi

spin_task "Installing CLI toolchain from Brewfile" \
    brew bundle --file="${BREWFILE}" --no-lock

log_success "Stage 01 complete."
