#!/usr/bin/env bash
# ==============================================================================
# Stage 05 (Bazzite): Developer Ecosystem Verification & Guidance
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

# Ensure common user and Linuxbrew binary paths are visible during checks
if [[ -d "${HOME}/.local/bin" && ":${PATH}:" != *":${HOME}/.local/bin:"* ]]; then
    export PATH="${HOME}/.local/bin:${PATH}"
fi
if [[ -d "/home/linuxbrew/.linuxbrew/bin" && ":${PATH}:" != *":/home/linuxbrew/.linuxbrew/bin:"* ]]; then
    export PATH="/home/linuxbrew/.linuxbrew/bin:${PATH}"
fi

log_info "Stage 05 (Bazzite): Checking developer ecosystem tools..."

if [[ "${DRY_RUN}" == "true" ]]; then
    log_dry "Verify availability of agy, agentkit, repokit, workstation-setup, and VS Code"
fi

# 1. Antigravity CLI (agy)
if check_cmd agy; then
    log_success "Antigravity CLI (agy) is installed: $(command -v agy)"
else
    log_warn "Antigravity CLI (agy) not found in PATH."
    log_info "  -> Install Antigravity or link the binary into ~/.local/bin/agy."
fi

# 2. agentkit
if check_cmd agentkit; then
    log_success "agentkit CLI is installed: $(command -v agentkit)"
elif [[ -d "${HOME}/Projects/agentkit" ]]; then
    log_warn "agentkit repo found at ${HOME}/Projects/agentkit, but 'agentkit' CLI is not on PATH."
    log_info "  -> Install via: uv tool install --editable \"${HOME}/Projects/agentkit\""
else
    log_warn "agentkit CLI not found."
    log_info "  -> Clone into ${HOME}/Projects/agentkit and run: uv tool install --editable \"${HOME}/Projects/agentkit\""
fi

# 3. repokit
if check_cmd repokit; then
    log_success "repokit CLI is installed: $(command -v repokit)"
elif [[ -d "${HOME}/Projects/repokit" ]]; then
    log_warn "repokit repo found at ${HOME}/Projects/repokit, but 'repokit' CLI is not on PATH."
    log_info "  -> Install via: uv tool install --editable \"${HOME}/Projects/repokit\""
else
    log_warn "repokit CLI not found."
    log_info "  -> Clone into ${HOME}/Projects/repokit and run: uv tool install --editable \"${HOME}/Projects/repokit\""
fi

# 4. workstation-setup
if check_cmd workstation-setup; then
    log_success "workstation-setup CLI is installed: $(command -v workstation-setup)"
elif [[ -d "${HOME}/Projects/workstation-setup" ]]; then
    log_success "workstation-setup repository is present at ${HOME}/Projects/workstation-setup."
else
    log_warn "workstation-setup not found in PATH or ${HOME}/Projects/workstation-setup."
    log_info "  -> Clone workstation-setup into ${HOME}/Projects/workstation-setup to manage cross-machine setup."
fi

# 5. Visual Studio Code (native host, Flatpak, Distrobox, or Bazzite ujust)
if check_cmd code; then
    log_success "VS Code CLI ('code') is available: $(command -v code)"
elif check_cmd flatpak && flatpak info com.visualstudio.code >/dev/null 2>&1; then
    log_success "VS Code Flatpak (com.visualstudio.code) is installed."
else
    log_warn "VS Code was not detected on the host or via Flatpak."
    log_info "  -> Bazzite options for VS Code:"
    log_info "     - Flatpak:   flatpak install -y flathub com.visualstudio.code"
    log_info "     - ujust:     ujust --choose (check Bazzite developer/IDE recipes)"
    log_info "     - Distrobox: install 'code' inside a Fedora/Ubuntu dev container and run 'distrobox-export --app code'"
fi

log_success "Stage 05 complete."
