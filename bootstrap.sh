#!/usr/bin/env bash
# ==============================================================================
# bootstrap.sh - Master Orchestrator for riced-linux
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh disable=SC1091
source "${SCRIPT_DIR}/scripts/lib/common.sh"

DRY_RUN=false
VERBOSE=false
TARGET_STAGE=""
PROFILE=""

print_usage() {
    echo -e "${BOLD}Usage:${NC} ./bootstrap.sh [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -p, --profile <kubuntu|bazzite>  Target distro profile (auto-detected if omitted)"
    echo "  -n, --dry-run                    Simulate execution without modifying the host"
    echo "  -v, --verbose                    Stream full command outputs live (instead of suppressing to log)"
    echo "  -s, --stage <ID>                 Run only a specific stage (e.g. 01, 03)"
    echo "  -h, --help                       Show this help message"
    echo ""
    echo "Kubuntu Profile Stages:"
    echo "  00 : Configure repositories & PPAs (scripts/00-repositories.sh)"
    echo "  01 : Install base APT packages (scripts/01-apt-core.sh)"
    echo "  02 : Install Flatpaks & Snaps (scripts/02-snaps-flatpaks.sh)"
    echo "  03 : Deploy dotfiles (scripts/03-dotfiles.sh)"
    echo "  04 : Apply KDE Plasma 6 configurations (scripts/04-plasma-theming.sh)"
    echo ""
    echo "Bazzite Profile Stages:"
    echo "  01 : Install CLI packages via Brewfile (profiles/bazzite/scripts/01-brew-packages.sh)"
    echo "  02 : Install Flathub Flatpaks (profiles/bazzite/scripts/02-flatpaks.sh)"
    echo "  03 : Deploy dotfiles (scripts/03-dotfiles.sh)"
    echo "  04 : Apply KDE Plasma 6 configurations (scripts/04-plasma-theming.sh)"
    echo "  05 : Check developer ecosystem tools (profiles/bazzite/scripts/05-dev-ecosystem.sh)"
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -p|--profile)
            if [[ $# -lt 2 ]]; then
                log_error "Option $1 requires a profile argument (<kubuntu|bazzite>)."
                exit 1
            fi
            PROFILE="$2"
            shift 2
            ;;
        --profile=*)
            PROFILE="${1#*=}"
            shift
            ;;
        -n|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -s|--stage)
            if [[ $# -lt 2 ]]; then
                log_error "Option $1 requires a stage ID argument."
                exit 1
            fi
            TARGET_STAGE="$2"
            shift 2
            ;;
        --stage=*)
            TARGET_STAGE="${1#*=}"
            shift
            ;;
        -h|--help)
            print_usage
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            print_usage
            exit 1
            ;;
    esac
done

if [[ -z "${PROFILE}" ]]; then
    PROFILE="$(detect_distro_profile)"
fi

case "${PROFILE}" in
    kubuntu|bazzite)
        ;;
    *)
        log_error "Invalid or unsupported distro profile: '${PROFILE}'. Expected 'kubuntu' or 'bazzite' (pass --profile <kubuntu|bazzite>)."
        exit 1
        ;;
esac

export DRY_RUN VERBOSE PROFILE

if [[ "${PROFILE}" == "kubuntu" ]]; then
    STAGES=(
        "00:Software Repositories & PPAs:${SCRIPT_DIR}/scripts/00-repositories.sh"
        "01:Core APT Packages & Tools:${SCRIPT_DIR}/scripts/01-apt-core.sh"
        "02:Flatpak & Snap Applications:${SCRIPT_DIR}/scripts/02-snaps-flatpaks.sh"
        "03:Dotfiles, Shell & Font Stack:${SCRIPT_DIR}/scripts/03-dotfiles.sh"
        "04:KDE Plasma 6 Theming & Shortcuts:${SCRIPT_DIR}/scripts/04-plasma-theming.sh"
    )
    MAX_STAGE="04"
else
    STAGES=(
        "01:Homebrew CLI Toolchain:${SCRIPT_DIR}/profiles/bazzite/scripts/01-brew-packages.sh"
        "02:Flathub Flatpak Applications:${SCRIPT_DIR}/profiles/bazzite/scripts/02-flatpaks.sh"
        "03:Dotfiles, Shell & Font Stack:${SCRIPT_DIR}/scripts/03-dotfiles.sh"
        "04:KDE Plasma 6 Theming & Shortcuts:${SCRIPT_DIR}/scripts/04-plasma-theming.sh"
        "05:Developer Ecosystem Verification:${SCRIPT_DIR}/profiles/bazzite/scripts/05-dev-ecosystem.sh"
    )
    MAX_STAGE="05"
fi

if [[ -n "${TARGET_STAGE}" ]]; then
    stage_matched=false
    for item in "${STAGES[@]}"; do
        stage_id="${item%%:*}"
        if [[ "${TARGET_STAGE}" == "${stage_id}" ]]; then
            stage_matched=true
            break
        fi
    done
    if [[ "${stage_matched}" == "false" ]]; then
        log_error "Stage '${TARGET_STAGE}' is not valid for profile '${PROFILE}'."
        print_usage
        exit 1
    fi
fi

# Configure central log destination
LOG_DIR="${SCRIPT_DIR}/logs"
mkdir -p "${LOG_DIR}"
LOG_FILE="${LOG_DIR}/bootstrap-$(date +%Y%m%d-%H%M%S).log"
ln -sf "$(basename "${LOG_FILE}")" "${LOG_DIR}/latest.log"
export LOG_FILE

# Terminal hygiene and cleanup handler
cleanup() {
    local exit_code=$?
    if [[ -n "${SUDO_PID:-}" ]]; then
        kill "${SUDO_PID}" 2>/dev/null || true
    fi
    # Restore cursor visibility and terminal mode
    printf '\033[?25h\033[0m'
    stty echo 2>/dev/null || true
    # Drain any queued terminal escape sequence responses (such as ANSI CPR \e[<row>;<col>R)
    while read -r -t 0.05 -n 10000 _discard 2>/dev/null; do :; done
    exit "${exit_code}"
}
trap cleanup EXIT INT TERM

# Pre-flight sudo authentication for privileged Kubuntu stages only (never on Bazzite)
needs_sudo=false
if [[ "${PROFILE}" == "kubuntu" ]]; then
    if [[ -z "${TARGET_STAGE}" ]] || [[ "${TARGET_STAGE}" =~ ^(00|01|02)$ ]]; then
        needs_sudo=true
    fi
fi

if [[ "${DRY_RUN}" == "false" && "${needs_sudo}" == "true" ]]; then
    echo -e "${ARROW} Administrative privileges required. Authenticating with sudo..."
    sudo -v || { log_error "Sudo authentication failed. Aborting."; exit 1; }
    # Keep sudo timestamp alive in background while script executes
    (while true; do sudo -n -v; sleep 50; done 2>/dev/null) &
    SUDO_PID=$!
fi

echo -e "${BOLD}${BLUE}=====================================================${NC}"
echo -e "${BOLD}${BLUE}   riced-linux Bootstrap Provisioner                 ${NC}"
echo -e "${BOLD}${BLUE}=====================================================${NC}"
echo -e "  ${CYAN}PROFILE:${NC} ${PROFILE}"
if [[ "${DRY_RUN}" == "true" ]]; then
    echo -e "  ${YELLOW}MODE:${NC}    Dry-Run (simulating execution)"
else
    echo -e "  ${GREEN}MODE:${NC}    Live Installation"
fi
echo -e "  ${DIM}Log File:   ${LOG_FILE}${NC}"
echo -e "  ${DIM}Stream Log: tail -f logs/latest.log${NC}"
echo -e "${BOLD}${BLUE}=====================================================${NC}"

for item in "${STAGES[@]}"; do
    IFS=':' read -r stage_id stage_name script_path <<< "${item}"

    if [[ -n "${TARGET_STAGE}" && "${TARGET_STAGE}" != "${stage_id}" ]]; then
        continue
    fi

    echo -e "\n${BOLD}${BLUE}[${stage_id}/${MAX_STAGE}] ${stage_name}${NC}"
    extra_args=("--profile" "${PROFILE}")
    [[ "${DRY_RUN}" == "true" ]] && extra_args+=("--dry-run")
    [[ "${VERBOSE}" == "true" ]] && extra_args+=("--verbose")

    bash "${script_path}" "${extra_args[@]}"
done

echo -e "\n${BOLD}${GREEN}=====================================================${NC}"
echo -e "${BOLD}${GREEN}   ✔ riced-linux Provisioning Finished Successfully! ${NC}"
echo -e "${BOLD}${GREEN}=====================================================${NC}"
if [[ "${DRY_RUN}" == "false" ]]; then
    echo -e "Detailed logs saved to: ${LOG_FILE}"
    echo -e "Remember to restart your KDE Plasma session or log out/in to apply all desktop changes."
fi
