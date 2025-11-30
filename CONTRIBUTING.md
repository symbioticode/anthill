# 🤝 Contributing to ANTHILL

Thank you for your interest in contributing to ANTHILL! This document provides guidelines and best practices for contributing to the project.

---

## 📋 Table of Contents

- [Code of Conduct](#code-of-conduct)
- [Getting Started](#getting-started)
- [Development Workflow](#development-workflow)
- [Coding Standards](#coding-standards)
- [Documentation Standards](#documentation-standards)
- [Testing Requirements](#testing-requirements)
- [Pull Request Process](#pull-request-process)
- [Commit Message Guidelines](#commit-message-guidelines)
- [Areas of Contribution](#areas-of-contribution)

---

## 🤗 Code of Conduct

### Our Pledge

We are committed to providing a welcoming and inclusive environment. We pledge to:

- Use welcoming and inclusive language
- Be respectful of differing viewpoints and experiences
- Accept constructive criticism gracefully
- Focus on what is best for the community
- Show empathy towards other community members

### Expected Behavior

- **Be respectful**: Treat everyone with respect
- **Be collaborative**: Work together towards common goals
- **Be patient**: Help others learn and grow
- **Be constructive**: Provide actionable feedback

### Unacceptable Behavior

- Harassment, discrimination, or exclusionary behavior
- Trolling, insulting comments, or personal attacks
- Publishing others' private information
- Any conduct that could reasonably be considered inappropriate

---

## 🚀 Getting Started

### Prerequisites

Before contributing, ensure you have:

1. **NixOS knowledge** (basic to intermediate)
2. **Git** installed and configured
3. **GitHub account** with SSH keys configured
4. **Development environment** (see [Development Setup](#development-setup))

### Development Setup

```bash
# 1. Fork the repository on GitHub
# 2. Clone your fork
git clone git@github.com:YOUR_USERNAME/anthill.git
cd anthill

# 3. Add upstream remote
git remote add upstream git@github.com:symbioticode/anthill.git

# 4. Enter development shell
nix develop

# 5. Verify setup
nix flake check
```

### Project Structure

Familiarize yourself with the structure:

```
anthill/
├── docs/           # Documentation (Markdown)
├── flakes/         # NixOS configurations by role
├── modules/        # Reusable NixOS modules
├── hosts/          # Scout-specific configurations
├── scripts/        # Automation scripts
└── tests/          # Test suites
```

---

## 🔄 Development Workflow

### 1. Create a Feature Branch

```bash
# Update your fork
git fetch upstream
git checkout main
git merge upstream/main

# Create feature branch
git checkout -b feature/your-feature-name
# or
git checkout -b fix/your-bug-fix
```

### 2. Make Changes

- Follow [Coding Standards](#coding-standards)
- Write tests for new features
- Update documentation as needed
- Test your changes locally

### 3. Commit Changes

```bash
# Stage changes
git add .

# Commit with descriptive message
git commit -m "feat(module): add new feature X

- Implement feature X
- Add tests for feature X
- Update documentation

Closes #123"
```

### 4. Push and Create Pull Request

```bash
# Push to your fork
git push origin feature/your-feature-name

# Create Pull Request on GitHub
# - Fill out the PR template
# - Link related issues
# - Request reviews
```

---

## 📝 Coding Standards

### NixOS Configuration

#### File Headers

All `.nix` files must include a header:

```nix
# ============================================================================
# ANTHILL v1.2 - {Component Name}
# ============================================================================
# Version: 1.2.0
# Author: {Your Name}
# Date: YYYY-MM-DD
# Tags: [{tag1}, {tag2}, {tag3}]
# 
# Description:
# {Brief description of purpose}
#
# Features:
# - {Feature 1}
# - {Feature 2}
#
# Changelog:
# v1.2.0 - {Date} - Initial implementation
#
# Prerequisites:
# - {Prerequisite 1}
#
# Dependencies:
# - {Dependency 1}
# ============================================================================
```

#### Code Style

```nix
# Good: Consistent formatting
{ config, lib, pkgs, ... }:

with lib;

{
  options.anthill.myService = {
    enable = mkEnableOption "My Service";
    
    port = mkOption {
      type = types.port;
      default = 8080;
      description = "Port for my service";
    };
  };
  
  config = mkIf config.anthill.myService.enable {
    systemd.services.my-service = {
      description = "My Service";
      wantedBy = [ "multi-user.target" ];
      
      serviceConfig = {
        Type = "simple";
        User = "anthill";
        ExecStart = "${pkgs.myService}/bin/my-service";
        Restart = "always";
      };
    };
  };
}
```

**Rules:**
- Use 2-space indentation
- Use `with lib;` for lib functions
- Use `mkOption` with proper types
- Add `description` to all options
- Use `mkIf` for conditional configs

#### Naming Conventions

```nix
# Modules: kebab-case
modules/my-service.nix

# Options: camelCase
options.anthill.myService.enable

# Services: kebab-case
systemd.services.my-service

# Packages: camelCase or kebab-case
pkgs.myPackage or pkgs.my-package
```

### Shell Scripts

#### File Headers

```bash
#!/usr/bin/env bash
# ============================================================================
# ANTHILL v1.2 - {Script Name}
# ============================================================================
# Version: 1.2.0
# Author: {Your Name}
# Date: YYYY-MM-DD
# Tags: [{tag1}, {tag2}]
# 
# Description:
# {Purpose of the script}
#
# Usage:
#   ./script-name.sh [OPTIONS] [ARGUMENTS]
#
# Options:
#   --help, -h        Show help
#   --verbose, -v     Verbose output
# ============================================================================

set -euo pipefail
```

#### Best Practices

```bash
# Good: Strict error handling
set -euo pipefail

# Good: Functions with documentation
# Deploy a scout to target host
# Arguments:
#   $1 - Scout name (e.g., scout-01)
#   $2 - Target host (e.g., 192.168.100.101)
deploy_scout() {
  local scout_name="$1"
  local target_host="$2"
  
  echo "Deploying ${scout_name} to ${target_host}..."
  # Implementation
}

# Good: Input validation
if [[ -z "${SCOUT_NAME:-}" ]]; then
  echo "Error: SCOUT_NAME not set" >&2
  exit 1
fi

# Good: Verbose logging
log() {
  echo "[$(date +'%Y-%m-%d %H:%M:%S')] $*"
}
```

---

## 📚 Documentation Standards

### Markdown Files

#### Structure

```markdown
---
title: {Document Title}
version: 1.2.0
date: YYYY-MM-DD
tags: [{tag1}, {tag2}]
status: {draft|review|final}
authors:
  - {Author Name}
related:
  - {related-doc.md}
---

# {Document Title}

## Overview
{Brief overview}

## Table of Contents
- [Section 1](#section-1)
- [Section 2](#section-2)

## Content
{Detailed content}
```

#### Writing Style

- **Be clear**: Use simple language
- **Be concise**: Get to the point
- **Be consistent**: Use same terms throughout
- **Be helpful**: Include examples
- **Be correct**: Test commands before documenting

#### Code Examples

Always test code examples:

```bash
# ✅ Good: Complete, tested example
nix develop
nixos-rebuild switch --flake .#scout-01

# ❌ Bad: Incomplete or untested
nixos-rebuild switch
```

#### Links

Use relative links for internal docs:

```markdown
# ✅ Good
See [Architecture](docs/architecture/v1.2-architecture-overview.md)

# ❌ Bad
See [Architecture](https://github.com/symbioticode/anthill/blob/main/docs/...)
```

---

## 🧪 Testing Requirements

### Before Submitting PR

1. **Syntax Check**
   ```bash
   nix flake check
   ```

2. **Build Check**
   ```bash
   nix build .#nixosConfigurations.scout-01.config.system.build.toplevel
   ```

3. **Dry Run**
   ```bash
   nixos-rebuild dry-run --flake .#scout-01
   ```

4. **Documentation Check**
   - All links work
   - Code examples tested
   - Spelling checked

### Test Types

#### Unit Tests (NixOS Modules)

```nix
# tests/modules/my-service-test.nix
{ pkgs, ... }:

{
  name = "my-service-test";
  
  nodes = {
    machine = { config, pkgs, ... }: {
      imports = [ ../../modules/my-service.nix ];
      anthill.myService.enable = true;
    };
  };
  
  testScript = ''
    machine.wait_for_unit("my-service.service")
    machine.succeed("curl http://localhost:8080/health")
  '';
}
```

#### Integration Tests (Scout Deployment)

```bash
# Test deployment on clean VM
./scripts/testing/test-scout-deployment.sh scout-01
```

---

## 🔀 Pull Request Process

### Before Creating PR

- [ ] Code follows style guidelines
- [ ] Tests pass locally
- [ ] Documentation updated
- [ ] Commit messages follow guidelines
- [ ] Branch is up-to-date with main

### PR Template

```markdown
## Description
{Brief description of changes}

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Documentation update

## Related Issues
Closes #123
Relates to #456

## Testing
- [ ] Tested locally
- [ ] Added/updated tests
- [ ] Documentation updated

## Checklist
- [ ] Code follows style guidelines
- [ ] Self-review completed
- [ ] Comments added for complex code
- [ ] No new warnings generated
- [ ] Tests pass
```

### Review Process

1. **Automated Checks** run (CI/CD)
2. **Peer Review** by 1-2 maintainers
3. **Discussion** if changes needed
4. **Approval** when ready
5. **Merge** by maintainer

### After Merge

- Delete your feature branch
- Update your fork
- Celebrate! 🎉

---

## 💬 Commit Message Guidelines

### Format

```
<type>(<scope>): <subject>

<body>

<footer>
```

### Types

- **feat**: New feature
- **fix**: Bug fix
- **docs**: Documentation changes
- **style**: Formatting, no code change
- **refactor**: Code change without fixing bug or adding feature
- **test**: Adding tests
- **chore**: Maintenance tasks

### Scope

- **module**: NixOS module changes
- **script**: Script changes
- **docs**: Documentation
- **ci**: CI/CD changes
- **host**: Host configuration

### Examples

```bash
# Feature
feat(module): add data-collector service

Implement Yahoo Finance and Alpha Vantage collectors
with validation and caching.

Closes #42

# Bug fix
fix(script): correct deployment script error handling

- Add proper error checking
- Improve error messages
- Add rollback on failure

Fixes #55

# Documentation
docs(architecture): update v1.2 overview

Add section on scaling approach and resource limits.

# Refactor
refactor(module): simplify anthill-base configuration

Remove unused options and improve readability.
```

---

## 🎯 Areas of Contribution

### 1. Core Infrastructure

**Skills**: NixOS, systemd, networking

**Tasks**:
- Improve module configurations
- Optimize resource usage
- Enhance error handling
- Add new service integrations

### 2. Data Collection

**Skills**: Python, APIs, data validation

**Tasks**:
- Add new data sources
- Improve validation logic
- Optimize caching strategies
- Handle API rate limits

### 3. Analysis Engine

**Skills**: Python, statistics, machine learning

**Tasks**:
- Implement new metrics
- Add ML algorithms
- Optimize computations
- Improve anomaly detection

### 4. Documentation

**Skills**: Technical writing, Markdown

**Tasks**:
- Write tutorials
- Improve existing docs
- Translate documentation
- Create diagrams

### 5. Testing

**Skills**: NixOS tests, scripting

**Tasks**:
- Write unit tests
- Create integration tests
- Improve CI/CD
- Test edge cases

### 6. DevOps

**Skills**: Automation, monitoring

**Tasks**:
- Improve deployment scripts
- Add monitoring dashboards
- Create backup solutions
- Optimize CI/CD pipeline

---

## 📞 Getting Help

### Resources

- **Documentation**: [docs/](docs/)
- **Issues**: [GitHub Issues](https://github.com/symbioticode/anthill/issues)
- **Discussions**: [GitHub Discussions](https://github.com/symbioticode/anthill/discussions)

### Questions?

1. **Check existing issues** - Someone may have asked already
2. **Read the docs** - Answer might be there
3. **Ask in Discussions** - Community can help
4. **Open an issue** - If it's a bug or feature request

---

## 🏆 Recognition

Contributors are recognized in:

- **README.md** - Contributors section
- **CHANGELOG.md** - Per-version contributors
- **Release Notes** - Major contributions highlighted

---

## 📜 License

By contributing to ANTHILL, you agree that your contributions will be licensed under the MIT License.

---

**Thank you for contributing to ANTHILL!** 🐜

*"Alone we can do so little; together we can do so much." – Helen Keller*

---

**Document Metadata:**
- **Version**: 1.2.0
- **Last Updated**: 2025-01-15
- **Maintained By**: ANTHILL Project Team