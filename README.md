<p align="center">
  <img src="docs/assets/rko-banner.jpg" alt="riced-linux (formerly RKO) Banner" width="100%" />
</p>

# riced-linux *(formerly `riced-kubuntu-os` / RKO)*

**Layer 0** multi-distro Linux desktop provisioner for **Kubuntu LTS** and **Bazzite Desktop (KDE Plasma 6)**.

Designed to:
1. **Replicate** a unified, personalized KDE Plasma 6 Wayland desktop, shell stack, and developer environment across mutable and immutable Linux desktops.
2. **Isolate Distro Ecosystems** cleanly—using APT/PPAs/Snaps/Flatpaks on Kubuntu and zero-`sudo`, zero-`rpm-ostree` Homebrew + Flatpak + `ujust` on Bazzite.
3. **Preserve Context & Learnings** across AI agent conversations with built-in Antigravity rules, skills, ADRs, and atomic learning records.

> **Repository Scope (Two-Repo Split):** `riced-linux` targets interactive **user desktop machines** (workstations, laptops, and gaming desktops). Headless Ubuntu servers belong in a separate future **`server-setup`** repository.

---

## Supported Distro Profiles

| Profile | Target OS | Desktop & Display | Package Strategy | Privileges |
| --- | --- | --- | --- | --- |
| `kubuntu` | Kubuntu 26.04 LTS (Resolute) | KDE Plasma 6 (Wayland) | APT, PPAs, Snaps, Flatpaks (`manifests/`) | `sudo` for stages `00`–`02` |
| `bazzite` | Bazzite Desktop (Fedora Atomic / `ostree`) | KDE Plasma 6 (Wayland, incl. `bazzite-nvidia` for Pascal/GTX 1070) | Homebrew `Brewfile`, Flatpak, `ujust` (`profiles/bazzite/`) | **Zero `sudo`**, zero `rpm-ostree` layering |

For architecture rationale, see [docs/decisions/ADR-002-multi-distro-riced-linux-and-server-split.md](docs/decisions/ADR-002-multi-distro-riced-linux-and-server-split.md) and [docs/system-specs.md](docs/system-specs.md).

---

## Quickstart

### 1. Dry-Run Provisioning (Auto-Detected Profile)
Preview the provisioning sequence for the detected OS without modifying the host:
```bash
./bootstrap.sh --dry-run
```

### 2. Provision by Distro Profile
Run the full provisioning pipeline for a specific target profile:

```bash
# Kubuntu LTS (stages 00-04)
./bootstrap.sh --profile kubuntu

# Bazzite Desktop KDE Plasma 6 (stages 01-05, zero sudo)
./bootstrap.sh --profile bazzite
```

### 3. Run Specific Stages or Dry-Run a Profile
Use `--stage` (`-s`) to target a single stage, optionally combined with `--profile` and `--dry-run`:

```bash
# Preview Bazzite provisioning without making changes
./bootstrap.sh --profile bazzite --dry-run

# Apply only dotfiles (Stage 03 on either profile)
./bootstrap.sh --stage 03

# Apply only Bazzite Stage 01 (Homebrew Brewfile)
./bootstrap.sh --profile bazzite --stage 01

# Apply only Kubuntu Stage 04 (KDE Plasma 6 theming)
./bootstrap.sh --profile kubuntu --stage 04
```

---

## Capturing Your Current System State

To update this repository with customizations from your running machine:

1. **Capture KDE Plasma Configurations**:
   ```bash
   bash plasma/backup-kde.sh
   git diff plasma/configs/
   ```
2. **Audit & Update Package Manifests**:
   - **Kubuntu**: compare installed manual APT packages against `manifests/apt-packages.list`:
     ```bash
     comm -13 <(sort -u manifests/apt-packages.list) <(apt-mark showmanual | sort -u)
     ```
   - **Bazzite**: audit user Homebrew formulas via `brew bundle dump` against `profiles/bazzite/Brewfile` and user Flatpaks against `profiles/bazzite/flatpaks.list`.
3. **Record Learnings**:
   When fixing a machine-specific quirk, copy `docs/learnings/TEMPLATE.md` to a new entry in `docs/learnings/`.

---

## Testing

Run the automated test suite (Bash syntax checks, distro profile detection, and guarded dry-run tests):

```bash
python3 -m unittest discover tests -v
```

---

## Repository Structure

```text
.
├── AGENTS.md                 # Agent routing instructions & multi-distro principles
├── README.md                 # Human-facing guide
├── bootstrap.sh              # Multi-profile master provisioner
├── .agents/                  # Agent skills & rules (Antigravity integration)
│   ├── rules/                # Bash safety and package hierarchy rules
│   └── skills/               # Snapshot & audit runbooks
├── docs/                     # System specs, replication guide, learnings & ADRs
│   └── decisions/            # Architecture Decision Records (ADR-001, ADR-002)
├── dotfiles/                 # Shared user-space dotfiles & utility scripts
├── manifests/                # Kubuntu declarative lists (APT, Flatpak, Snap, PPAs)
├── plasma/                   # Portable KDE Plasma 6 backup, restore & kwriteconfig6 scripts
│   └── apply-portable-kde.sh # Cross-distro kwriteconfig6 + qdbus6/qdbus-qt6 applicator
├── profiles/                 # Distro-specific profiles
│   └── bazzite/              # Bazzite Brewfile, Flatpak list & stages (01-05)
├── scripts/                  # Shared helpers (lib/common.sh) & Kubuntu stages (00-04)
└── tests/                    # Automated unittest suite (tests/test_bootstrap.py)
```
