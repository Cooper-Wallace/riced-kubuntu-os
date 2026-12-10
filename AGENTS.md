# riced-linux (formerly RKO / riced-kubuntu-os) - Agent Directives & Architecture

Welcome to the **riced-linux** repository (planned GitHub repository rename from `riced-kubuntu-os`). This repository serves as the **Layer 0** multi-distro user desktop provisioner—storing shared dotfiles, portable KDE Plasma 6 configurations, distro-specific package manifests, and atomic system learnings to replicate a customized KDE Plasma 6 Wayland desktop across **Kubuntu LTS** and **Bazzite Desktop**.

> **Two-Repository Scope Boundary**: `riced-linux` targets interactive **user desktop machines** (workstations and gaming desktops). Headless Ubuntu servers belong in a separate future **`server-setup`** repository and must never be added here.

## Repository Layout

```text
.
├── AGENTS.md                 # This file: Primary agent instructions and repository map
├── GEMINI.md                 # Symlink to AGENTS.md for compatibility
├── README.md                 # Human-oriented quickstart and multi-profile bootstrap guide
├── bootstrap.sh              # Multi-distro master orchestration script (--profile kubuntu|bazzite)
│
├── .agents/                  # Antigravity agent customizations
│   ├── rules/                # Contextual guidelines (bash safety, packaging)
│   └── skills/               # Actionable runbooks (progressive disclosure)
│
├── docs/                     # Knowledge base
│   ├── system-specs.md       # Target machine hardware, OS, kernel, and desktop versions
│   ├── replication-guide.md  # Step-by-step human + automated installation checklist
│   ├── learnings/            # Atomic issue logs, quirks, and fixes
│   └── decisions/            # Architecture Decision Records (ADRs)
│       ├── ADR-001-directory-structure.md
│       └── ADR-002-multi-distro-riced-linux-and-server-split.md
│
├── manifests/                # Kubuntu declarative lists of APT, Flatpak, Snap & PPA packages
├── profiles/                 # Distro-specific provisioning profiles
│   └── bazzite/              # Bazzite Desktop profile (Brewfile, flatpaks.list, scripts/01-05)
├── dotfiles/                 # Shared user-space dotfiles (ready for GNU Stow or symlinking)
├── plasma/                   # Portable KDE Plasma 6 exporter, restorer, and configs
│   ├── apply-portable-kde.sh # Cross-distro kwriteconfig6 + qdbus6/qdbus-qt6 applicator
│   ├── backup-kde.sh         # Sanitized Plasma configuration exporter
│   └── restore-kde.sh        # Plasma configuration restorer
├── scripts/                  # Shared libraries (scripts/lib/common.sh) & Kubuntu stages (00-04)
└── tests/                    # Automated verification suite
    └── test_bootstrap.py     # Syntax, distro detection, dry-run & guarded failure tests
```

## Guiding Principles for Agent Interactions

When working in this repository or interacting with the host system:

1. **Idempotence & Safety First**:
   - All scripts in [scripts/](scripts/), [profiles/bazzite/scripts/](profiles/bazzite/scripts/), and [plasma/](plasma/) must be idempotent (safe to run multiple times without duplicating entries or causing data loss).
   - Scripts must support a `--dry-run` flag wherever destructive changes or package installations occur.
   - Never hardcode the absolute home directory path (`/home/cooper`). Always use `$HOME` or resolve dynamically.

2. **Multi-Distro Baseline Awareness (`kubuntu` & `bazzite`)**:
   - Inspect [docs/system-specs.md](docs/system-specs.md) and [docs/decisions/ADR-002-multi-distro-riced-linux-and-server-split.md](docs/decisions/ADR-002-multi-distro-riced-linux-and-server-split.md) before assuming package managers, display servers, or binary names.
   - **Kubuntu 26.04 LTS (`--profile kubuntu`)**: Traditional mutable Debian/Ubuntu stack using APT, PPAs, Snaps, and Flatpaks (`manifests/`), running KDE Plasma 6 on Wayland. Uses `sudo` only for privileged package stages (`00`–`02`).
   - **Bazzite Desktop (`--profile bazzite`)**: Immutable Fedora Atomic (`ostree` / Universal Blue) running KDE Plasma 6 on Wayland (including `bazzite-nvidia` for legacy NVIDIA GTX 1070 / Pascal GPUs—never `-nvidia-open`).
     - **Zero `rpm-ostree` layering**: Do NOT call `rpm-ostree install` in provisioning scripts; keep host image immutable.
     - **Zero `sudo`**: All Bazzite stages (`01`–`05`) must run strictly in user space using **Homebrew** (`profiles/bazzite/Brewfile`), **Flatpak** (`profiles/bazzite/flatpaks.list`), and **`ujust`** user-level tweaks.

3. **KDE Plasma 6 State Boundaries & Qt6 Tooling Portability**:
   - Do NOT track entire raw directories from `~/.config/` blindly. KDE files frequently store volatile geometry, recent document histories, and hardware monitor IDs.
   - Use [plasma/apply-portable-kde.sh](plasma/apply-portable-kde.sh) (`kwriteconfig6`), the sanitization procedures in [plasma/backup-kde.sh](plasma/backup-kde.sh), and [.agents/skills/snapshot-plasma/SKILL.md](.agents/skills/snapshot-plasma/SKILL.md).
   - Account for Qt6 D-Bus binary naming differences across distros: probe both `qdbus6` (Ubuntu/Kubuntu) and `qdbus-qt6` (Fedora/Bazzite) rather than hardcoding a single binary name.

4. **Continuous Knowledge Maintenance (Learnings)**:
   - When solving a system bug, driver quirk, or custom configuration challenge, create a new record in [docs/learnings/](docs/learnings/) using [docs/learnings/TEMPLATE.md](docs/learnings/TEMPLATE.md).
   - If a recurring agent behavioral preference or workflow rule is established, suggest using `/learn` to persist it as a rule in [.agents/rules/](.agents/rules/).

5. **Verification**:
   - Run `python3 -m unittest discover tests -v` after modifying `bootstrap.sh`, `scripts/`, `profiles/`, or `plasma/` scripts to verify Bash syntax, distro profile detection, dry-run execution, and guarded failure paths.
