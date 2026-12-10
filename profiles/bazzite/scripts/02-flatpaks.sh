#!/usr/bin/env bash
# ==============================================================================
# Stage 02 (Bazzite): Install Flathub Flatpak Applications (Zero Sudo / No Snap)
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

log_info "Stage 02 (Bazzite): Installing Flathub Flatpak applications..."

if [[ "${DRY_RUN}" == "false" ]] && ! check_cmd flatpak; then
    log_warn "Flatpak is not installed. Skipping Flatpak packages."
    exit 0
fi

spin_task "Configuring Flathub remote repository" \
    flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

FLATPAK_LIST="${REPO_ROOT}/manifests/flatpaks.list"
if [[ -f "${FLATPAK_LIST}" ]]; then
    mapfile -t FLATPAKS < <(grep -vE '^\s*(#|$)' "${FLATPAK_LIST}" || true)
    for app in "${FLATPAKS[@]}"; do
        if check_cmd flatpak && flatpak info "${app}" >/dev/null 2>&1; then
            log_success "Flatpak ${app} is already installed."
        else
            spin_task "Installing Flatpak: ${app}" \
                flatpak install -y --non-interactive flathub "${app}"
        fi
    done
else
    log_warn "No Flatpak manifest found at ${FLATPAK_LIST}."
fi

log_success "Stage 02 complete."
