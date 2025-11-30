---
title: ANTHILL v1.2 - Deployment Model & Process
version: 1.2.0
date: 2025-11-29
tags: [deployment, github, git-ops, nixos, flakes]
status: final
authors:
  - ANTHILL Project Team
related:
  - v1.2-architecture-overview.md
  - v1.2-quickstart.md
  - CONTRIBUTING.md
---
# 🐜 ANTHILL - Distributed Financial Intelligence Platform

[![NixOS](https://img.shields.io/badge/NixOS-24.05-blue.svg)](https://nixos.org)
[![Proxmox](https://img.shields.io/badge/Proxmox-7.0+-orange.svg)](https://www.proxmox.com)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Version](https://img.shields.io/badge/Version-1.2.0-yellow.svg)](CHANGELOG.md)
[![Status](https://img.shields.io/badge/Status-Proof_of_Concept-blue.svg)](docs/architecture/v1.2-architecture-overview.md)

---
## 🎯 Vision
    "Collective intelligence emerges from simple local rules"

ANTHILL is a distributed financial intelligence platform inspired by the most efficient biological systems—ant colonies, mycelial networks, bird flocks—to generate quantitative financial knowledge in a decentralized and resilient way.

Current version: v1.2 – Proof of Concept on VM/Proxmox architecture
---

# 🌟 Why ANTHILL?

## The Problem

Modern quantitative finance suffers from three critical issues:
    Knowledge fragmentation – Data locked behind paywalls (Bloomberg at $24,000/year)
    Increasing complexity – 50+ hypotheses to test simultaneously (spectral, topological, quantum)
    Proprietary silos – Opaque algorithms, inaccessible research

## The ANTHILL Solution

An open source, distributed, self‑organizing infrastructure that:
    ✅ Democratizes access to financial data
    ✅ Parallelizes quantitative research
    ✅ Adapts and self‑repairs automatically
    ✅ Produces insights that no single node possesses alone

See: Full Vision & Philosophy to understand the deeper why behind this project.

---

# 🚀 ANTHILL v1.2 - Deployment Model & Process

## 📋 Table of Contents

- [Overview](#overview)
- [The GitHub Centralized Model](#the-github-centralized-model)
- [Repository Structure](#repository-structure)
- [How Configurations Are Selected](#how-configurations-are-selected)
- [Step-by-Step Deployment Process](#step-by-step-deployment-process)
- [Understanding the Flake System](#understanding-the-flake-system)
- [Updating Configurations](#updating-configurations)
- [Common Confusions Explained](#common-confusions-explained)
- [Troubleshooting](#troubleshooting)

---

## 🎯 Overview

### The Core Principle

> **ONE GitHub Repository → THREE Physical Scouts**
> 
> GitHub contains ALL configurations, each scout uses ONLY its specific configuration.

**Key Insight**: The repository is like a **blueprint book** containing plans for all scouts. Each scout **reads only its own page** from the book.

---

## 🏗️ The GitHub Centralized Model

### Architecture Diagram

```
┌─────────────────────────────────────────────────────────┐
│         GitHub Repository (Source of Truth)             │
│                                                         │
│  anthill/                                               │
│  ├── flake.nix                 ← Entry point            │
│  ├── hosts/                                             │
│  │   ├── scout-01.nix          ← Config for Scout-01    │
│  │   ├── scout-02.nix          ← Config for Scout-02    │
│  │   └── scout-03.nix          ← Config for Scout-03    │
│  └── modules/                                           │
│      └── anthill-base.nix      ← Shared by all          │
└─────────────────────────────────────────────────────────┘
                        │
                        │ git clone
        ┌───────────────┼───────────────┐
        │               │               │
        ▼               ▼               ▼
┌─────────────┐  ┌─────────────┐  ┌─────────────┐
│  Scout-01   │  │  Scout-02   │  │  Scout-03   │
│  (Physical) │  │  (Physical) │  │  (Physical) │
│             │  │             │  │             │
│ Uses:       │  │ Uses:       │  │ Uses:       │
│ #scout-01   │  │ #scout-02   │  │ #scout-03   │
└─────────────┘  └─────────────┘  └─────────────┘
```

### Key Concepts

**1. Repository Contains ALL Configs**
- `hosts/scout-01.nix` - Coordinator configuration
- `hosts/scout-02.nix` - Data collector configuration
- `hosts/scout-03.nix` - Analyzer configuration
- ALL scouts clone the SAME repository

**2. Each Scout Uses ONLY Its Config**
- Scout-01 uses `#scout-01` from flake
- Scout-02 uses `#scout-02` from flake
- Scout-03 uses `#scout-03` from flake

**3. The Magic: `#scout-XX` Selector**
- This tells NixOS which configuration to use
- It's like saying "Use page 1, 2, or 3 from the book"

---

## 📁 Repository Structure

### On GitHub

```
anthill/                              # Root of repository
│
├── README.md                         # Project overview
├── flake.nix                         # ← ENTRY POINT (defines all configs)
├── flake.lock                        # Locked dependency versions
│
├── docs/                             # Documentation
│   ├── architecture/
│   ├── deployment/
│   └── operations/
│
├── hosts/                            # ← SCOUT CONFIGURATIONS
│   ├── scout-01.nix                  # Coordinator config
│   ├── scout-02.nix                  # Data collector config
│   ├── scout-03.nix                  # Analyzer config
│   └── hardware-configuration.nix.example  # Template
│
├── modules/                          # ← SHARED MODULES
│   ├── anthill-base.nix              # Common to ALL scouts
│   └── services/
│       ├── coordinator.nix           # Coordinator services
│       ├── data-collection.nix       # Data collection services
│       └── analysis.nix              # Analysis services
│
└── scripts/                          # Automation scripts
    ├── setup/
    ├── deployment/
    └── management/
```

### On Each Physical Scout

```
Scout-01 Machine:
├── /etc/nixos/
│   └── anthill/                      # ← Cloned from GitHub
│       ├── flake.nix
│       ├── hosts/
│       │   ├── scout-01.nix          # ← THIS ONE IS USED
│       │   ├── scout-02.nix          # Present but ignored
│       │   └── scout-03.nix          # Present but ignored
│       └── modules/
│           └── anthill-base.nix      # Used by all
│
└── /etc/nixos/hardware-configuration.nix  # ← Machine-specific (not in Git)

Scout-02 Machine:
├── /etc/nixos/
│   └── anthill/                      # ← Same repo cloned
│       ├── flake.nix
│       ├── hosts/
│       │   ├── scout-01.nix          # Present but ignored
│       │   ├── scout-02.nix          # ← THIS ONE IS USED
│       │   └── scout-03.nix          # Present but ignored
│       └── modules/
│           └── anthill-base.nix      # Used by all
│
└── /etc/nixos/hardware-configuration.nix  # ← Machine-specific (not in Git)
```

**Important**: 
- ✅ All scouts have the same repository
- ✅ The `#scout-XX` selector determines which config is active
- ✅ Other configs are dormant (present but not used)

---

## 🔑 How Configurations Are Selected

### The Flake Entry Point

**flake.nix** defines all possible configurations:

```nix
{
  outputs = { self, nixpkgs, ... }: {
    nixosConfigurations = {
      
      # Configuration for Scout-01
      scout-01 = nixpkgs.lib.nixosSystem {
        modules = [
          ./hosts/scout-01.nix    # ← Coordinator config
          ./modules/anthill-base.nix
        ];
      };
      
      # Configuration for Scout-02
      scout-02 = nixpkgs.lib.nixosSystem {
        modules = [
          ./hosts/scout-02.nix    # ← Data collector config
          ./modules/anthill-base.nix
        ];
      };
      
      # Configuration for Scout-03
      scout-03 = nixpkgs.lib.nixosSystem {
        modules = [
          ./hosts/scout-03.nix    # ← Analyzer config
          ./modules/anthill-base.nix
        ];
      };
    };
  };
}
```

### The Selection Command

When you run:

```bash
# On Scout-01
nixos-rebuild switch --flake /etc/nixos/anthill#scout-01
                                              ^^^^^^^^
                                              This selects the config
```

**What happens:**
1. NixOS reads `flake.nix`
2. Finds `nixosConfigurations.scout-01`
3. Loads `hosts/scout-01.nix`
4. Loads `modules/anthill-base.nix`
5. Builds and activates THIS configuration
6. **Ignores** `scout-02.nix` and `scout-03.nix`

---

## 🚀 Step-by-Step Deployment Process

### Prerequisites

Before deploying, ensure:

- ✅ Proxmox VE 7.0+ installed
- ✅ 3 VMs created (or 3 physical machines)
- ✅ NixOS 24.05+ installed on each
- ✅ Network connectivity between scouts
- ✅ SSH access to all machines

---

### Phase 1: Initial Setup (Once)

#### Step 1.1: Clone Repository on Development Machine

```bash
# On your laptop/workstation
git clone https://github.com/symbioticode/anthill.git
cd anthill

# Verify structure
ls -la
# Should see: flake.nix, hosts/, modules/, docs/, scripts/
```

---

### Phase 2: Deploy to Each Scout

#### Step 2.1: Deploy Scout-01 (Coordinator)

**On Scout-01 machine:**

```bash
# 1. Clone repository
sudo mkdir -p /etc/nixos
sudo git clone https://github.com/symbioticode/anthill.git /etc/nixos/anthill

# 2. Generate hardware configuration
sudo nixos-generate-config --show-hardware-config > /tmp/hardware.nix

# 3. Review and adjust if needed
sudo vim /tmp/hardware.nix

# 4. Copy hardware config
sudo cp /tmp/hardware.nix /etc/nixos/hardware-configuration.nix

# 5. Create symbolic link (optional but recommended)
sudo ln -sf /etc/nixos/anthill/flake.nix /etc/nixos/flake.nix

# 6. Build and activate Scout-01 configuration
sudo nixos-rebuild switch --flake /etc/nixos/anthill#scout-01
                                                    ^^^^^^^^^
                                                    Specifies Scout-01 config

# 7. Verify
systemctl status postgresql  # Should be running (coordinator service)
systemctl status anthill-status
ip addr show  # Should show 192.168.100.101
```

**What Happened:**
- ✅ Repository cloned with ALL configs
- ✅ `#scout-01` selected ONLY the coordinator config
- ✅ `hosts/scout-01.nix` loaded
- ✅ `modules/anthill-base.nix` loaded
- ✅ PostgreSQL, web UI, coordinator services started
- ❌ `scout-02.nix` and `scout-03.nix` NOT used (dormant)

---

#### Step 2.2: Deploy Scout-02 (Data Collector)

**On Scout-02 machine:**

```bash
# 1. Clone repository (same as Scout-01)
sudo mkdir -p /etc/nixos
sudo git clone https://github.com/symbioticode/anthill.git /etc/nixos/anthill

# 2. Generate hardware configuration
sudo nixos-generate-config --show-hardware-config > /tmp/hardware.nix
sudo cp /tmp/hardware.nix /etc/nixos/hardware-configuration.nix

# 3. Build and activate Scout-02 configuration
sudo nixos-rebuild switch --flake /etc/nixos/anthill#scout-02
                                                    ^^^^^^^^^
                                                    Specifies Scout-02 config

# 4. Verify
systemctl status anthill-yahoo-collector  # Should be running
systemctl status anthill-data-validator
ip addr show  # Should show 192.168.100.102
```

**What Happened:**
- ✅ Same repository cloned
- ✅ `#scout-02` selected ONLY the data collector config
- ✅ `hosts/scout-02.nix` loaded
- ✅ Data collection services started
- ❌ PostgreSQL NOT started (not in scout-02 config)
- ❌ `scout-01.nix` and `scout-03.nix` NOT used (dormant)

---

#### Step 2.3: Deploy Scout-03 (Analyzer)

**On Scout-03 machine:**

```bash
# 1. Clone repository (same as others)
sudo mkdir -p /etc/nixos
sudo git clone https://github.com/symbioticode/anthill.git /etc/nixos/anthill

# 2. Generate hardware configuration
sudo nixos-generate-config --show-hardware-config > /tmp/hardware.nix
sudo cp /tmp/hardware.nix /etc/nixos/hardware-configuration.nix

# 3. Build and activate Scout-03 configuration
sudo nixos-rebuild switch --flake /etc/nixos/anthill#scout-03
                                                    ^^^^^^^^^
                                                    Specifies Scout-03 config

# 4. Verify
systemctl status anthill-correlation-analyzer  # Should be running
systemctl status anthill-volatility-analyzer
ip addr show  # Should show 192.168.100.103
```

---

### Phase 3: Verification

**From any machine:**

```bash
# Check all scouts are reachable
ping -c 3 192.168.100.101  # Scout-01
ping -c 3 192.168.100.102  # Scout-02
ping -c 3 192.168.100.103  # Scout-03

# Check web interface
curl http://192.168.100.101:8080/health

# Check fleet status
ssh scout-01 'sudo systemctl status anthill-status'
ssh scout-02 'sudo systemctl status anthill-status'
ssh scout-03 'sudo systemctl status anthill-status'
```

---

## 🔄 Updating Configurations

### Update Workflow

```
Developer Machine               GitHub                Scout Machines
      │                           │                         │
      │ 1. Make changes           │                         │
      │ 2. Test locally           │                         │
      │ 3. Git commit & push ────>│                         │
      │                           │                         │
      │                           │ 4. Git pull <───────────┤
      │                           │    (on each scout)      │
      │                           │                         │
      │                           │ 5. Rebuild <────────────┤
      │                           │    nixos-rebuild        │
```

### Step-by-Step Update Process

#### On Development Machine:

```bash
cd anthill

# 1. Make changes
vim hosts/scout-01.nix  # Modify coordinator config

# 2. Test locally (if possible)
nix build .#nixosConfigurations.scout-01.config.system.build.toplevel

# 3. Commit and push
git add hosts/scout-01.nix
git commit -m "feat(scout-01): increase PostgreSQL memory"
git push origin main
```

#### On Scout-01 Machine:

```bash
# 1. Pull updates
cd /etc/nixos/anthill
sudo git pull origin main

# 2. Review changes
git log -1
git diff HEAD~1

# 3. Rebuild with new configuration
sudo nixos-rebuild switch --flake /etc/nixos/anthill#scout-01

# 4. Verify
systemctl status postgresql
journalctl -u postgresql -n 50
```

#### On Scout-02 and Scout-03:

```bash
# Only update if their configs changed
cd /etc/nixos/anthill
sudo git pull origin main

# Check if scout-02.nix or scout-03.nix changed
git diff HEAD~1 hosts/scout-02.nix

# If changed, rebuild
sudo nixos-rebuild switch --flake /etc/nixos/anthill#scout-02
```

---

## 🧠 Understanding the Flake System

### Anatomy of a Flake Command

```bash
nixos-rebuild switch --flake /etc/nixos/anthill#scout-01
│               │              │                 │
│               │              │                 └─> Configuration name
│               │              └──────────────────> Repository path
│               └─────────────────────────────────> Action (switch/boot/test)
└─────────────────────────────────────────────────> Tool
```

**Components:**
- `nixos-rebuild` - NixOS system management tool
- `switch` - Activate new configuration immediately
- `/etc/nixos/anthill` - Path to repository
- `#scout-01` - Configuration selector (from flake.nix)

### Alternative Commands

```bash
# Dry-run (show what would change)
nixos-rebuild dry-run --flake /etc/nixos/anthill#scout-01

# Build without activating
nixos-rebuild build --flake /etc/nixos/anthill#scout-01

# Build and reboot (for kernel changes)
nixos-rebuild boot --flake /etc/nixos/anthill#scout-01

# Test without making it permanent
nixos-rebuild test --flake /etc/nixos/anthill#scout-01
```

---

## 🤔 Common Confusions Explained

### Confusion 1: "Why do all scouts have all configs?"

**Answer**: 
- The repository is the **source of truth**
- Having all configs makes updates easier
- The `#scout-XX` selector ensures only the right config is used
- Think of it as a **shared blueprint book** where each scout reads its own page

**Analogy**:
```
GitHub Repo = Library with 3 books
├── Book 1 (scout-01.nix)  ← Scout-01 reads this
├── Book 2 (scout-02.nix)  ← Scout-02 reads this
└── Book 3 (scout-03.nix)  ← Scout-03 reads this

All scouts visit the library, but each reads only its book.
```

---

### Confusion 2: "What happens if I run wrong selector?"

**Example: Running `#scout-02` on Scout-01 machine**

```bash
# On Scout-01 physical machine
sudo nixos-rebuild switch --flake /etc/nixos/anthill#scout-02
                                                    ^^^^^^^^^
                                                    WRONG!
```

**Result**:
- ❌ Scout-01 would become a data collector
- ❌ PostgreSQL service would stop
- ❌ Web interface would disappear
- ❌ IP address would change to 192.168.100.102
- ⚠️ Coordinator functionality lost

**How to Fix**:
```bash
# Run the correct selector
sudo nixos-rebuild switch --flake /etc/nixos/anthill#scout-01
```

---

### Confusion 3: "Do I need to push to GitHub every time?"

**Answer**: It depends on your workflow

**Option A: GitHub-based (Recommended for Production)**
```bash
# On dev machine
git commit && git push

# On scout
git pull && nixos-rebuild switch --flake .#scout-01
```

**Option B: Direct Editing (Development/Testing)**
```bash
# On the scout directly
vim /etc/nixos/anthill/hosts/scout-01.nix

# Rebuild immediately (no git push needed)
nixos-rebuild switch --flake /etc/nixos/anthill#scout-01

# Later, commit changes
cd /etc/nixos/anthill
git add hosts/scout-01.nix
git commit -m "test: experiment with memory settings"
git push
```

---

### Confusion 4: "What about hardware-configuration.nix?"

**Important**: `hardware-configuration.nix` is **machine-specific**

```
GitHub Repository:
├── hosts/
│   ├── scout-01.nix               ← Shared (in Git)
│   └── hardware-configuration.nix.example  ← Template (in Git)

Scout-01 Machine:
├── /etc/nixos/anthill/
│   └── hosts/scout-01.nix         ← From Git
└── /etc/nixos/hardware-configuration.nix  ← Machine-specific (NOT in Git)
```

**Why?**
- Hardware differs between machines (disk UUIDs, network cards)
- Each scout generates its own during installation
- Should NOT be committed to Git (machine-specific)

**Best Practice:**
```bash
# Generate hardware config
sudo nixos-generate-config --show-hardware-config > /tmp/hardware.nix

# Review and customize
vim /tmp/hardware.nix

# Place in standard location (NOT in Git repo)
sudo cp /tmp/hardware.nix /etc/nixos/hardware-configuration.nix
```

---

## 🐛 Troubleshooting

### Problem: "Can't find hardware-configuration.nix"

**Error:**
```
error: getting status of '/etc/nixos/anthill/hosts/hardware-configuration.nix': No such file or directory
```

**Solution:**
```bash
# Generate it
sudo nixos-generate-config --show-hardware-config > /tmp/hardware.nix

# Copy to standard location
sudo cp /tmp/hardware.nix /etc/nixos/hardware-configuration.nix

# Update scout config to reference it
# In hosts/scout-01.nix, ensure:
imports = [
  /etc/nixos/hardware-configuration.nix  # Absolute path
  ../modules/anthill-base.nix
];
```

---

### Problem: "Wrong services started"

**Symptom**: Scout-01 has data collection services instead of PostgreSQL

**Cause**: Wrong configuration selector used

**Solution:**
```bash
# Check which config was used
nixos-rebuild list-generations

# Rebuild with correct selector
sudo nixos-rebuild switch --flake /etc/nixos/anthill#scout-01

# Verify correct services
systemctl list-units 'anthill-*'
```

---

### Problem: "Git pull fails"

**Error:**
```
error: Your local changes to the following files would be overwritten by merge
```

**Solution:**
```bash
cd /etc/nixos/anthill

# Option 1: Stash local changes
git stash
git pull
git stash pop  # Reapply if needed

# Option 2: Reset to upstream (CAUTION: loses local changes)
git fetch origin
git reset --hard origin/main
```

---

## 📊 Summary Diagram

```
┌─────────────────────────────────────────────────────────┐
│                   DEPLOYMENT FLOW                       │
└─────────────────────────────────────────────────────────┘

1. Development
   └─> Edit configs locally
   └─> Git commit & push to GitHub

2. GitHub (Source of Truth)
   └─> Contains ALL configurations
   └─> scout-01.nix, scout-02.nix, scout-03.nix

3. Deploy to Scouts
   ┌──────────────┬──────────────┬──────────────┐
   │  Scout-01    │  Scout-02    │  Scout-03    │
   │              │              │              │
   │ git clone    │ git clone    │ git clone    │
   │ (full repo)  │ (full repo)  │ (full repo)  │
   │              │              │              │
   │ rebuild      │ rebuild      │ rebuild      │
   │ #scout-01    │ #scout-02    │ #scout-03    │
   │              │              │              │
   │ Uses:        │ Uses:        │ Uses:        │
   │ scout-01.nix │ scout-02.nix │ scout-03.nix │
   │              │              │              │
   │ Ignores:     │ Ignores:     │ Ignores:     │
   │ scout-02.nix │ scout-01.nix │ scout-01.nix │
   │ scout-03.nix │ scout-03.nix │ scout-02.nix │
   └──────────────┴──────────────┴──────────────┘

4. Result: Three Specialized Scouts
   Scout-01: Coordinator (PostgreSQL, Web UI)
   Scout-02: Data Collector (APIs, Cache)
   Scout-03: Analyzer (Metrics, ML)
```

---

## 🎯 Key Takeaways

1. ✅ **ONE GitHub repository contains ALL configurations**
2. ✅ **Each scout clones the SAME repository**
3. ✅ **The `#scout-XX` selector determines which config is active**
4. ✅ **Other configs are dormant (present but not used)**
5. ✅ **Updates: git pull + rebuild**
6. ✅ **Hardware configs are machine-specific (not in Git)**

---

**Document Metadata:**
- **Version**: 1.2.0
- **Last Updated**: 2025-01-15
- **Maintained By**: ANTHILL Project Team
- **Status**: Final
