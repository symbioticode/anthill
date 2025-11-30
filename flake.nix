# ============================================================================
# ANTHILL v1.2 - Main Flake Configuration
# ============================================================================
# Version: 1.2.0
# Author: ANTHILL Project Team
# Date: 2025-01-15
# Tags: [nixos, flakes, configuration, distributed-system]
#
# Description:
# Main entry point for ANTHILL v1.2 NixOS configurations. Defines all scout
# configurations using a template-based approach for VM deployment on Proxmox.
#
# Features:
# - Template VM configuration (anthill-template)
# - Scout-specific configurations (scout-01, scout-02, scout-03)
# - Shared module system
# - Development shell
# - System checks and validation
#
# Changelog:
# v1.2.0 - 2025-01-15 - VM/Proxmox architecture
#        - Template-based deployment
#        - Simplified configuration structure
#        - Dev shell with required tools
#
# Prerequisites:
# - NixOS 24.05+
# - Nix with flakes enabled
# - Proxmox VE 7.0+ (for VM deployment)
#
# Usage:
#   # Build template configuration
#   nix build .#nixosConfigurations.anthill-template.config.system.build.toplevel
#
#   # Build scout configuration
#   nix build .#nixosConfigurations.scout-01.config.system.build.toplevel
#
#   # Deploy to machine
#   nixos-rebuild switch --flake .#scout-01
#
#   # Enter development shell
#   nix develop
#
# Dependencies:
# - nixpkgs (nixos-24.05 channel)
# - anthill modules (./modules/)
# - scout configurations (./hosts/)
# ============================================================================

{
  description = "ANTHILL v1.2 - Distributed Financial Intelligence Platform";

  # ============================================================================
  # INPUTS
  # ============================================================================
  inputs = {
    # NixOS stable channel
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";
    
    # Hardware-specific configurations (optional)
    # nixos-hardware.url = "github:NixOS/nixos-hardware/master";
  };

  # ============================================================================
  # OUTPUTS
  # ============================================================================
  outputs = { self, nixpkgs, ... }@inputs:
    let
      # System architecture
      system = "x86_64-linux";
      
      # Nixpkgs with ANTHILL-specific overlays
      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = false; # Keep it free software
        };
      };

      # ========================================================================
      # SHARED MODULES
      # ========================================================================
      # Modules imported by all scouts
      baseModules = [
        # Common ANTHILL configuration
        ./modules/anthill-base.nix
        
        # Common system settings
        {
          # NixOS system basics
          system.stateVersion = "24.05";
          
          # Nix settings
          nix.settings = {
            experimental-features = [ "nix-command" "flakes" ];
            auto-optimise-store = true;
          };
          
          # Networking basics
          networking = {
            useDHCP = false;
            firewall.enable = true;
          };
          
          # Time and locale
          time.timeZone = "America/Montreal";
          i18n.defaultLocale = "en_CA.UTF-8";
          
          # Boot configuration
          boot.loader = {
            systemd-boot.enable = true;
            efi.canTouchEfiVariables = true;
          };
        }
      ];

      # ========================================================================
      # CONFIGURATION BUILDER
      # ========================================================================
      # Helper function to build scout configurations
      mkScoutConfig = { hostname, role, extraModules ? [] }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          
          specialArgs = { inherit inputs; };
          
          modules = baseModules ++ [
            # Host-specific configuration
            ./hosts/${hostname}.nix
            
            # Role-specific overrides
            {
              # Scout identification
              anthill.role = role;
              networking.hostName = hostname;
              
              # Environment variables for services
              environment.variables = {
                ANTHILL_SCOUT_ID = hostname;
                ANTHILL_SCOUT_ROLE = role;
              };
            }
          ] ++ extraModules;
        };

    in {
      # ========================================================================
      # NIXOS CONFIGURATIONS
      # ========================================================================
      nixosConfigurations = {
        
        # ----------------------------------------------------------------------
        # Template VM - Base for all scouts
        # ----------------------------------------------------------------------
        anthill-template = mkScoutConfig {
          hostname = "anthill-template";
          role = "template";
          extraModules = [
            {
              # Template-specific configuration
              # This VM serves as the base for all scouts
              
              # Hostname for template
              networking.hostName = nixpkgs.lib.mkForce "anthill-template";
              
              # Development tools included in template
              environment.systemPackages = with pkgs; [
                git
                vim
                htop
                curl
                wget
                nixos-rebuild
              ];
              
              # Ensure services are disabled by default
              # Scouts will enable their specific services
              anthill.coordinator.enable = nixpkgs.lib.mkDefault false;
              anthill.dataCollection.enable = nixpkgs.lib.mkDefault false;
              anthill.analysis.enable = nixpkgs.lib.mkDefault false;
            }
          ];
        };

        # ----------------------------------------------------------------------
        # Scout-01 - Coordinator
        # ----------------------------------------------------------------------
        scout-01 = mkScoutConfig {
          hostname = "scout-01";
          role = "coordinator";
          extraModules = [
            ./modules/services/coordinator.nix
            {
              # Coordinator-specific settings
              anthill.coordinator.enable = true;
              
              # Network configuration
              networking.interfaces.eno1.ipv4.addresses = [{
                address = "192.168.100.101";
                prefixLength = 24;
              }];
              
              # Firewall rules
              networking.firewall.allowedTCPPorts = [ 
                22    # SSH
                8080  # Web Interface
                5432  # PostgreSQL
              ];
              
              # Resource allocation (adjust as needed)
              # Note: These are recommendations, adjust based on hardware
              # In VM: 6-8 GB RAM, 4 cores, 100 GB storage
            }
          ];
        };

        # ----------------------------------------------------------------------
        # Scout-02 - Data Collector
        # ----------------------------------------------------------------------
        scout-02 = mkScoutConfig {
          hostname = "scout-02";
          role = "data-collector";
          extraModules = [
            ./modules/services/data-collection.nix
            {
              # Data collector-specific settings
              anthill.dataCollection.enable = true;
              
              # Coordinator connection
              anthill.coordinator = {
                host = "192.168.100.101";
                port = 8080;
              };
              
              # Network configuration
              networking.interfaces.eno1.ipv4.addresses = [{
                address = "192.168.100.102";
                prefixLength = 24;
              }];
              
              # Firewall rules
              networking.firewall.allowedTCPPorts = [ 
                22    # SSH
                8081  # Data Collector API
              ];
              
              # Resource allocation
              # In VM: 4 GB RAM, 2 cores, 50 GB storage
            }
          ];
        };

        # ----------------------------------------------------------------------
        # Scout-03 - Analyzer
        # ----------------------------------------------------------------------
        scout-03 = mkScoutConfig {
          hostname = "scout-03";
          role = "analyzer";
          extraModules = [
            ./modules/services/analysis.nix
            {
              # Analyzer-specific settings
              anthill.analysis.enable = true;
              
              # Coordinator connection
              anthill.coordinator = {
                host = "192.168.100.101";
                port = 8080;
              };
              
              # Network configuration
              networking.interfaces.eno1.ipv4.addresses = [{
                address = "192.168.100.103";
                prefixLength = 24;
              }];
              
              # Firewall rules
              networking.firewall.allowedTCPPorts = [ 
                22    # SSH
                8082  # Analyzer API
              ];
              
              # Resource allocation
              # In VM: 8 GB RAM, 4 cores, 50 GB storage
            }
          ];
        };
      };

      # ========================================================================
      # DEVELOPMENT SHELL
      # ========================================================================
      devShells.${system} = {
        default = pkgs.mkShell {
          name = "anthill-dev";
          
          buildInputs = with pkgs; [
            # NixOS tools
            nixos-rebuild
            nix-tree
            nix-diff
            
            # Development tools
            git
            gnumake
            
            # System administration
            openssh
            rsync
            
            # Debugging tools
            htop
            jq
            curl
            
            # Documentation tools
            mdbook
            
            # Python (for scripts)
            python3
            python3Packages.black
            python3Packages.pylint
          ];
          
          shellHook = ''
            echo "🐜 ANTHILL v1.2 Development Environment"
            echo "======================================"
            echo ""
            echo "Available commands:"
            echo "  nix flake check          - Validate flake"
            echo "  nix build .#scout-01     - Build scout configuration"
            echo "  nixos-rebuild switch     - Deploy to current machine"
            echo "  ./scripts/setup/*        - VM setup scripts"
            echo "  ./scripts/deployment/*   - Deployment scripts"
            echo ""
            echo "Documentation: docs/"
            echo "Quick Start:   docs/deployment/v1.2-quickstart.md"
            echo ""
          '';
        };
      };

      # ========================================================================
      # CHECKS
      # ========================================================================
      checks.${system} = {
        # Validate flake structure
        flake-check = pkgs.runCommand "anthill-flake-check" {} ''
          cd ${./.}
          ${pkgs.nix}/bin/nix flake check --no-build
          touch $out
        '';
        
        # Build all configurations (fast check)
        build-all-configs = pkgs.runCommand "anthill-build-check" {} ''
          ${pkgs.nix}/bin/nix build --no-link \
            .#nixosConfigurations.anthill-template.config.system.build.toplevel \
            .#nixosConfigurations.scout-01.config.system.build.toplevel \
            .#nixosConfigurations.scout-02.config.system.build.toplevel \
            .#nixosConfigurations.scout-03.config.system.build.toplevel
          touch $out
        '';
      };

      # ========================================================================
      # PACKAGES
      # ========================================================================
      # Useful packages for ANTHILL operations
      packages.${system} = {
        # VM Template Installer
        vm-template-installer = pkgs.writeScriptBin "anthill-create-template" ''
          #!${pkgs.bash}/bin/bash
          echo "🐜 Creating ANTHILL Template VM"
          exec ${./scripts/setup/create-vm-template.sh}
        '';
        
        # Scout Cloner
        scout-cloner = pkgs.writeScriptBin "anthill-clone-scout" ''
          #!${pkgs.bash}/bin/bash
          exec ${./scripts/setup/clone-scout.sh} "$@"
        '';
        
        # Fleet Status
        fleet-status = pkgs.writeScriptBin "anthill-status" ''
          #!${pkgs.bash}/bin/bash
          exec ${./scripts/management/fleet-status.sh} "$@"
        '';
      };

      # ========================================================================
      # FORMATTER
      # ========================================================================
      formatter.${system} = pkgs.nixpkgs-fmt;
    };
}

# ============================================================================
# USAGE EXAMPLES
# ============================================================================
# 
# # 1. Check flake validity
# nix flake check
# 
# # 2. Build a scout configuration
# nix build .#nixosConfigurations.scout-01.config.system.build.toplevel
# 
# # 3. Deploy to current machine
# sudo nixos-rebuild switch --flake .#scout-01
# 
# # 4. Deploy remotely
# nixos-rebuild switch --flake .#scout-01 \
#   --target-host scout-01.local \
#   --build-host localhost
# 
# # 5. Dry-run deployment
# nixos-rebuild dry-run --flake .#scout-01
# 
# # 6. Show configuration diff
# nix-diff \
#   $(nix build --no-link --print-out-paths .#nixosConfigurations.scout-01.config.system.build.toplevel) \
#   /run/current-system
# 
# # 7. Enter development shell
# nix develop
# 
# # 8. Run checks
# nix flake check
#
# ============================================================================