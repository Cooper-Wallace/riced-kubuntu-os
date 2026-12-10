# ADR-002: Evolution to `riced-linux` Multi-Distro Desktop Provisioner and `server-setup` Split

- **Status**: Accepted
- **Date**: 2026-12-10
- **Supersedes / Extends**: [ADR-001](ADR-001-directory-structure.md)

---

## Context

`riced-kubuntu-os` (RKO) began as a single-distribution automation suite targeting Kubuntu 26.04 LTS. As workstation and gaming environments expanded to include **Bazzite Desktop (KDE Plasma 6)**—an immutable Fedora Atomic (`ostree` / Universal Blue) image—alongside headless Ubuntu server infrastructure, two architectural tensions emerged:

1. **Mutable vs. Immutable Desktop Ecosystems**: Kubuntu relies on traditional privileged package management (`apt`, PPAs, `snap`, system `flatpak`), whereas Bazzite enforces an immutable root filesystem where `rpm-ostree` package layering introduces rebase friction and defeats image-based reliability.
2. **Desktop Workstations vs. Headless Servers**: Interactive user machines share a rich user-space layer (shell, prompt, terminal profiles, fonts, Rclone mount services, and KDE Plasma 6 Wayland rice), whereas headless Ubuntu servers require zero GUI/Wayland/Plasma tooling and instead focus on SSH hardening, firewalls, container runtimes, and daemon telemetry.

---

## Decision

### 1. Evolve RKO into `riced-linux` (Layer 0 User Desktop Provisioner)
- Reposition the repository as **`riced-linux`** (planned GitHub rename from `riced-kubuntu-os` to `riced-linux`), serving as the **Layer 0** multi-distro user desktop provisioner for:
  - **Kubuntu LTS** (`--profile kubuntu`)
  - **Bazzite Desktop (KDE Plasma 6)** (`--profile bazzite`)
- Auto-detect the target distribution profile in `scripts/lib/common.sh` (`detect_distro_profile`) via `/etc/os-release` (overridable via `RICED_OS_RELEASE` for deterministic testing and `--profile <name>` on `bootstrap.sh`).

### 2. Two-Repository Split (`riced-linux` vs. `server-setup`)
- **`riced-linux`** owns interactive user desktops (workstations, laptops, and gaming desktops running KDE Plasma 6 on Wayland).
- **`server-setup`** (separate future repository) owns headless Ubuntu server provisioning (SSH, UFW/nftables, Docker/Podman, server monitoring, unattended upgrades).
- Headless server manifests and server-only hardening scripts must never be mixed into `riced-linux`.

### 3. Shared User-Space Layer vs. Distro-Specific Profiles

| Layer | Scope | Implementation |
| --- | --- | --- |
| **Shared User-Space** | Dotfiles, shell, fonts, user systemd units, utility CLIs | `dotfiles/`, `scripts/lib/install-nerd-fonts.sh`, `scripts/03-dotfiles.sh` |
| **Shared Desktop Rice** | Portable KDE Plasma 6 theming, shortcuts, look-and-feel | `plasma/apply-portable-kde.sh`, `plasma/restore-kde.sh`, `plasma/configs/` |
| **Kubuntu Profile** | APT, PPAs, Snaps, Flatpaks (stages `00`–`04`, `sudo` for `00`–`02`) | `manifests/`, `scripts/00-repositories.sh` .. `scripts/04-plasma-theming.sh` |
| **Bazzite Profile** | Homebrew `Brewfile`, user Flatpak, `ujust`, zero `sudo`, zero `rpm-ostree` (stages `01`–`05`) | `profiles/bazzite/Brewfile`, `profiles/bazzite/flatpaks.list`, `profiles/bazzite/scripts/01-*.sh` .. `05-*.sh` |

Key Bazzite constraints:
- **Zero `sudo` prompts**: All Bazzite stages operate strictly in user space (Linuxbrew under `/home/linuxbrew/.linuxbrew`, user Flatpak remotes/apps, `$HOME` dotfiles, and `dconf`/`kwriteconfig6` settings).
- **Zero `rpm-ostree` layering**: CLI and developer tools are declared in `profiles/bazzite/Brewfile` rather than layering RPMs onto the base ostree image.
- **Bazzite-native helpers**: Stage `05` leverages `ujust` and user-level desktop/gaming tweaks without mutating the immutable base OS.

### 4. Wayland + Legacy NVIDIA GTX 1070 (Pascal / `bazzite-nvidia`) Considerations
- Gaming/workstation hardware includes a legacy **NVIDIA GTX 1070 (Pascal / GP104)** GPU.
- On Bazzite, Pascal requires the proprietary closed-source **`bazzite-nvidia`** image (NOT `-nvidia-open`, which only supports Turing/GTX 16xx+ and newer architectures).
- On both Kubuntu and Bazzite, GPU kernel drivers remain owned by the OS image/distribution (`bazzite-nvidia` ostree base or Kubuntu `apt`/driver packages)—`riced-linux` user-space scripts must not install or override kernel GPU modules.
- Plasma 6 Wayland sessions on Pascal rely on stable KWin Wayland compositor defaults and DRM KMS without injecting X11-only workarounds or incompatible Vulkan/kernel environment overrides.

### 5. Portable KDE Plasma 6 Strategy (`kwriteconfig6` + `qdbus6`/`qdbus-qt6`)
- Raw `~/.config/` synchronization breaks across distros and monitors due to volatile geometry, recent-file lists, and hardware display IDs.
- `plasma/apply-portable-kde.sh` applies declarative, idempotent INI settings via **`kwriteconfig6`**, isolating portable aesthetics (look-and-feel, Catppuccin Mocha color scheme, KWin rules/tiling, shortcuts) from host-specific state.
- Because Debian/Ubuntu packages the Qt6 D-Bus CLI as `qdbus6` (or `qdbus`) while Fedora/Bazzite packages it as `qdbus-qt6` (or `qdbus6`), Plasma reload helpers dynamically probe `qdbus6`, `qdbus-qt6`, and `qdbus` before invoking KWin/Plasma/KGlobalAccel reload methods.

---

## Consequences

- **Clean Multi-Distro Parity**: Kubuntu and Bazzite share one source of truth for dotfiles, Nerd Fonts, Rclone Google Drive sync, and KDE Plasma 6 theming while respecting each OS's native package boundaries.
- **Immutable OS Safety**: Bazzite machines stay free of `rpm-ostree` drift and never require elevated privileges during `bootstrap.sh`.
- **Focused Scope**: Keeping headless servers out of `riced-linux` avoids server/desktop cross-contamination and keeps `tests/test_bootstrap.py` fast and deterministic.
