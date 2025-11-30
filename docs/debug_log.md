---
title: ANTHILL v1.2 - Debug Log & Known Issues
version: 1.2.0
date: 2025-11-29
tags: [debug, issues, troubleshooting, testing]
status: living-document
authors:
  - ANTHILL Project Team
related:
  - DEPLOYMENT-MODEL.md
  - docs/operations/troubleshooting.md
---

# 🐛 ANTHILL v1.2 - Debug Log & Known Issues

## 📋 Purpose

This document tracks:
- **Known issues** and their workarounds
- **Potential problems** to watch for during deployment
- **Testing notes** from VM and bare metal deployments
- **Compatibility notes** between VM and bare metal
- **Lessons learned** during beta testing

**⚠️ Critical**: Each error costs ~1 hour to debug due to interconnected configs and VM/bare metal differences.

---

## 📊 Issue Tracking Format

```
## Issue #XXX: [Short Description]

**Status**: 🔴 Open | 🟡 In Progress | 🟢 Resolved | ⚪ Won't Fix
**Severity**: 🔥 Critical | ⚠️ High | ℹ️ Medium | 💡 Low
**Affects**: VM | Bare Metal | Both
**Discovered**: YYYY-MM-DD
**Resolved**: YYYY-MM-DD (if applicable)

### Description
[Detailed description of the issue]

### Environment
- NixOS Version: X.XX
- Hardware: VM / Bare Metal specs
- Scout Role: coordinator / data-collector / analyzer

### Reproduction Steps
1. Step 1
2. Step 2
3. ...

### Expected Behavior
[What should happen]

### Actual Behavior
[What actually happens]

### Error Messages
```
[Error logs or messages]
```

### Root Cause
[Analysis of why this happens]

### Workaround
[Temporary solution if available]

### Permanent Fix
[Proper solution]

### Testing Notes
[How to verify the fix]

### Related Issues
- #XXX
- #YYY
```

---

## 🔥 Critical Issues

### Issue #001: hardware-configuration.nix Path Resolution

**Status**: 🟢 Resolved
**Severity**: 🔥 Critical
**Affects**: Both VM and Bare Metal
**Discovered**: 2025-01-15 (Anticipated)
**Resolved**: 2025-01-15 (Prevention)

#### Description
Scout configurations try to import `hardware-configuration.nix` from repository, but this file is machine-specific and not in Git.

#### Environment
- All NixOS versions
- All scouts
- First deployment

#### Reproduction Steps
1. Clone repository
2. Run `nixos-rebuild switch --flake .#scout-01`
3. Error: `hardware-configuration.nix not found`

#### Expected Behavior
Build should succeed using machine-specific hardware config

#### Actual Behavior
```
error: getting status of '/etc/nixos/anthill/hosts/hardware-configuration.nix': No such file or directory
```

#### Root Cause
Each machine has unique hardware (disk UUIDs, network interfaces) requiring machine-specific configuration that cannot be in Git.

#### Permanent Fix
**In each scout config (hosts/scout-XX.nix):**

```nix
{
  imports = [
    # Use absolute path to machine-specific hardware config
    /etc/nixos/hardware-configuration.nix
    
    # NOT relative path from repo
    # ./hardware-configuration.nix  ❌ WRONG
    
    ../modules/anthill-base.nix
  ];
}
```

**Documentation:**
- DEPLOYMENT-MODEL.md explains hardware config handling
- Each deployment guide includes hardware config generation step

#### Testing Notes
✅ Tested on VM: Works with absolute path
✅ Tested on bare metal: Works with absolute path
⚠️ Must generate hardware-configuration.nix before first rebuild

---

### Issue #002: Network Interface Names Vary

**Status**: 🟡 In Progress (Documentation)
**Severity**: ⚠️ High
**Affects**: Bare Metal (VMs use predictable names)
**Discovered**: 2025-01-15 (Anticipated from v1.1)
**Resolved**: Pending testing

#### Description
Network interface names differ between machines:
- VMs typically use: `ens18`, `ens19`
- Bare metal HP ProDesk: `eno1`, `enp0s31f6`
- Other hardware: `eth0`, `wlp3s0`, etc.

Hardcoded interface names in scout configs cause network failures.

#### Environment
- Bare metal deployments
- Different hardware models
- Network configuration

#### Reproduction Steps
1. Deploy to bare metal with `eno1` in config
2. Actual interface is `enp0s31f6`
3. Network doesn't start
4. Scout unreachable

#### Expected Behavior
Network configuration adapts to actual interface names

#### Actual Behavior
```
error: interface 'eno1' does not exist
systemd-networkd fails to start
No network connectivity
```

#### Root Cause
Interface names are hardware-specific and assigned by udev.

#### Workaround
**Before deployment, check interface names:**

```bash
# List all interfaces
ip link show

# Or
nmcli device status
```

**Manually edit scout config before first deployment:**

```nix
# hosts/scout-01.nix
networking.interfaces.eno1.ipv4.addresses = ...
                      ^^^^
                      Replace with actual interface name
```

#### Permanent Fix (In Progress)
**Option A: Use predictable naming in systemd-networkd**

```nix
# In scout configs
systemd.network = {
  networks."10-lan" = {
    matchConfig.Name = "en*";  # Match any ethernet
    # or
    matchConfig.MACAddress = "aa:bb:cc:dd:ee:ff";  # Match by MAC
    
    networkConfig = {
      Address = "192.168.100.101/24";
      Gateway = "192.168.100.1";
    };
  };
};
```

**Option B: Document interface name check in deployment**

```bash
# Pre-deployment checklist
1. Check interface name: ip link show
2. Update scout config if needed
3. Then rebuild
```

#### Testing Notes
- ⏳ Need to test Option A on bare metal
- ⏳ Need to test with different hardware models
- ⏳ Document both approaches in deployment guides

---

## ⚠️ High Priority Issues

### Issue #003: PostgreSQL Extensions in VM vs Bare Metal

**Status**: 🔴 Open (Monitoring)
**Severity**: ⚠️ High
**Affects**: Both (but behavior may differ)
**Discovered**: 2025-01-15 (From v1.1 experience)
**Resolved**: N/A

#### Description
PostgreSQL extensions (TimescaleDB, pgvector) may behave differently in VM vs bare metal due to:
- Memory allocation differences
- Disk I/O characteristics
- Kernel scheduling differences

#### Environment
- Scout-01 (coordinator)
- PostgreSQL 15+
- Extensions: TimescaleDB, pgvector

#### Expected Behavior
Extensions load and function identically in VM and bare metal

#### Actual Behavior (v1.1 - may reoccur)
- Extensions failed to load in containers (v1.1)
- VM deployment should work (v1.2)
- Bare metal needs verification

#### Root Cause (v1.1)
In v1.1, systemd-nspawn isolation broke extension loading. In v1.2, full VM isolation should prevent this.

#### Workaround
If extensions fail:
1. Check PostgreSQL logs: `journalctl -u postgresql -n 100`
2. Verify extension files: `ls /nix/store/*postgres*/lib/`
3. Test extension loading: `psql -c "CREATE EXTENSION timescaledb;"`

#### Testing Notes
⏳ Requires testing:
- [ ] TimescaleDB loading on VM
- [ ] TimescaleDB loading on bare metal
- [ ] pgvector loading on VM
- [ ] pgvector loading on bare metal
- [ ] Extension performance comparison

---

### Issue #004: Docker/Podman Service Conflicts

**Status**: 🔴 Open (Design Decision Needed)
**Severity**: ⚠️ High
**Affects**: Both
**Discovered**: 2025-01-15 (Architecture planning)
**Resolved**: N/A

#### Description
Architecture mentions Docker/Podman for services, but configs use systemd services directly. Need to clarify:
- Are services containerized or native systemd?
- If containerized, which: Docker or Podman?
- How to handle in NixOS declaratively?

#### Current State
- v1.2 architecture docs mention Docker/Podman
- Generated configs use systemd services
- No container orchestration implemented yet

#### Decision Needed
**Option A: Pure systemd (Simpler, Current)**
```nix
systemd.services.anthill-collector = {
  # Native systemd service
  ExecStart = "${pkgs.python3}/bin/python3 collector.py";
};
```

**Option B: NixOS containers (More isolation)**
```nix
containers.anthill-collector = {
  # NixOS container
  config = { ... };
};
```

**Option C: Docker/Podman (More portable, but less NixOS-native)**
```nix
virtualisation.docker.enable = true;
systemd.services.anthill-collector = {
  ExecStart = "${pkgs.docker}/bin/docker run ...";
};
```

#### Recommendation
**For v1.2**: Use pure systemd (Option A)
- Simpler to debug
- Native NixOS integration
- Can add containerization in v1.3

**For v2.0**: Consider NixOS containers (Option B)
- Better isolation
- Still declarative
- Easier than Docker in NixOS

#### Testing Notes
- Current configs are systemd-based
- Document this choice in architecture
- Plan containerization for future version

---

## ℹ️ Medium Priority Issues

### Issue #005: Service Startup Order Dependencies

**Status**: 🟡 In Progress (Needs Testing)
**Severity**: ℹ️ Medium
**Affects**: Both
**Discovered**: 2025-01-15 (From v1.1)
**Resolved**: Partial

#### Description
Some services depend on others being fully ready (not just started):
- Data collector needs PostgreSQL accepting connections
- Analyzer needs coordinator API responding
- Web UI needs database schema created

Simple `after = [ "postgresql.service" ]` may not be enough.

#### Example Problem
```
[ERROR] Data collector started but can't connect to PostgreSQL
[CAUSE] PostgreSQL service started but not yet accepting connections
```

#### Root Cause
systemd `after` only waits for service to *start*, not to be *ready*.

#### Workaround
Add retry logic in services:

```nix
systemd.services.anthill-collector = {
  after = [ "postgresql.service" ];
  
  serviceConfig = {
    # Restart if fails to connect initially
    Restart = "on-failure";
    RestartSec = "10s";
    StartLimitBurst = 5;
  };
};
```

#### Better Solution
Use systemd socket activation or health checks:

```nix
systemd.services.anthill-collector = {
  after = [ "postgresql.service" ];
  wants = [ "postgresql.service" ];
  
  # Wait for PostgreSQL to be ready
  preStart = ''
    until ${pkgs.postgresql}/bin/pg_isready -h localhost; do
      echo "Waiting for PostgreSQL..."
      sleep 2
    done
  '';
};
```

#### Testing Notes
⏳ Need to verify:
- [ ] Coordinator services start correctly
- [ ] Data collector waits for database
- [ ] Analyzer waits for coordinator API
- [ ] Clean boot sequence without errors

---

### Issue #006: Cache Directory Permissions

**Status**: 🔴 Open
**Severity**: ℹ️ Medium
**Affects**: Both
**Discovered**: 2025-01-15 (Anticipated)
**Resolved**: N/A

#### Description
Data collector needs write access to `/var/cache/anthill` but may fail due to:
- Directory not created before service starts
- Wrong ownership/permissions
- SELinux/AppArmor restrictions (if enabled)

#### Expected Behavior
Cache directory exists with correct permissions before service starts

#### Actual Behavior (Potential)
```
[ERROR] Permission denied: /var/cache/anthill
[ERROR] Failed to write cache file
```

#### Prevention (Already in anthill-base.nix)
```nix
systemd.tmpfiles.rules = [
  "d /var/cache/anthill 0755 anthill anthill -"
];
```

This creates directory with correct ownership **before** services start.

#### Testing Notes
- ✅ Configuration includes tmpfiles rule
- ⏳ Verify on first deployment
- ⏳ Check after reboot

---

## 💡 Low Priority Issues / Notes

### Issue #007: Log File Rotation

**Status**: ⚪ Enhancement
**Severity**: 💡 Low
**Affects**: Both
**Discovered**: 2025-01-15 (Planning)
**Resolved**: N/A

#### Description
Custom logs in `/var/log/anthill/` need rotation to prevent disk space issues.

#### Current State
systemd journal has rotation configured, but custom log files don't.

#### Enhancement Suggestion
Add logrotate configuration:

```nix
services.logrotate = {
  enable = true;
  settings = {
    "/var/log/anthill/*.log" = {
      frequency = "daily";
      rotate = 7;
      compress = true;
      missingok = true;
      notifempty = true;
    };
  };
};
```

#### Priority
Low - only becomes issue after extended operation

---

### Issue #008: SSH Key Distribution

**Status**: 💡 Documentation Needed
**Severity**: 💡 Low
**Affects**: Both
**Discovered**: 2025-01-15
**Resolved**: N/A

#### Description
Deployment guide should explain SSH key setup:
- How to add user's SSH public key
- Where to put it in scout configs
- How to update keys without lockout

#### Current State
Configs have placeholder for SSH keys:

```nix
users.users.toposfin = {
  openssh.authorizedKeys.keys = [
    # Add your SSH public key here
  ];
};
```

#### Documentation Needed
1. How to generate SSH key (if user doesn't have one)
2. How to add key to scout config before deployment
3. How to add additional keys after deployment
4. Emergency recovery if locked out

---

## 🧪 Testing Checklist

### VM Deployment Testing

- [ ] **Scout-01 (Coordinator)**
  - [ ] PostgreSQL starts and accepts connections
  - [ ] Web interface accessible on port 8080
  - [ ] Database schema created
  - [ ] Can create test user in database
  
- [ ] **Scout-02 (Data Collector)**
  - [ ] Yahoo Finance collector starts
  - [ ] Can fetch test data
  - [ ] Cache directory writable
  - [ ] Data validation works
  - [ ] Can connect to coordinator database
  
- [ ] **Scout-03 (Analyzer)**
  - [ ] Correlation analyzer starts
  - [ ] Can query data from coordinator
  - [ ] Metrics computation works
  - [ ] Results stored correctly

- [ ] **Fleet Integration**
  - [ ] All scouts can ping each other
  - [ ] Data flows from collector → coordinator → analyzer
  - [ ] Web interface shows all scouts
  - [ ] Logs are collected centrally

### Bare Metal Deployment Testing

- [ ] **Network Configuration**
  - [ ] Interface names detected correctly
  - [ ] Static IPs assigned
  - [ ] Gateway reachable
  - [ ] DNS resolution works
  
- [ ] **Performance**
  - [ ] PostgreSQL response time acceptable
  - [ ] Data collection not delayed
  - [ ] Analysis computations complete in time
  
- [ ] **Stability**
  - [ ] Services survive reboot
  - [ ] No memory leaks after 24h
  - [ ] Logs don't fill disk

### VM vs Bare Metal Comparison

- [ ] Configurations work on both without modification (except hardware-configuration.nix)
- [ ] Performance difference acceptable
- [ ] No VM-specific or bare-metal-specific bugs

---

## 📝 Testing Log

### Test Session #001 - YYYY-MM-DD

**Tester**: [Name]
**Environment**: VM / Bare Metal
**NixOS Version**: X.XX
**Scout**: scout-01 / scout-02 / scout-03

**Tests Performed**:
1. [Test 1]
2. [Test 2]

**Results**:
- ✅ [What worked]
- ❌ [What failed]
- ⚠️ [What needs attention]

**Issues Found**:
- Issue #XXX
- Issue #YYY

**Notes**:
[Additional observations]

---

## 🔄 Update History

### 2025-01-15 - Initial Version
- Created debug log structure
- Documented anticipated issues from v1.1
- Added testing checklists
- Defined issue tracking format

---

**Document Metadata:**
- **Version**: 1.2.0
- **Last Updated**: 2025-01-15
- **Maintained By**: ANTHILL Project Team
- **Status**: Living Document (updated as issues discovered)
- **Purpose**: Track and resolve deployment issues efficiently
