# ============================================================================
# ANTHILL v1.2 - Scout-03 Configuration (Analyzer)
# ============================================================================
# Version: 1.2.0
# Author: ANTHILL Project Team
# Date: 2025-01-15
# Tags: [scout-03, analyzer, metrics, correlations, volatility, nixos]
#
# Description:
# Configuration for Scout-03, the analyzer of the ANTHILL fleet.
# Responsible for computing financial metrics, correlation analysis,
# volatility calculations, and anomaly detection.
#
# Role: Analyzer
# Services:
# - Correlation matrix computation
# - Volatility analysis (Historical, EWMA, GARCH)
# - Anomaly detection (Z-score, Isolation Forest)
# - Performance metrics (Sharpe, Sortino, Calmar)
# - Alert system
#
# Resources (Recommended):
# - RAM: 8 GB (for computation)
# - CPU: 4 cores
# - Storage: 50 GB
# - Network: Static IP 192.168.100.103
#
# Changelog:
# v1.2.0 - 2025-01-15 - Initial analyzer configuration
#        - Correlation analysis
#        - Volatility computation
#        - Anomaly detection
#        - Performance metrics
#
# Prerequisites:
# - NixOS 24.05+ installed
# - Network connectivity to coordinator (scout-01)
# - Hardware configuration generated
# - Sufficient CPU/RAM for computation
#
# Usage:
#   nixos-rebuild switch --flake /etc/nixos/anthill#scout-03
#
# IMPORTANT:
# This file is used ONLY when deploying with #scout-03 selector.
# Other scout configs (scout-01.nix, scout-02.nix) are dormant on this machine.
# ============================================================================

{ config, lib, pkgs, ... }:

{
  # ==========================================================================
  # IMPORTS
  # ==========================================================================
  imports = [
    # Hardware configuration (machine-specific, not in Git)
    /etc/nixos/hardware-configuration.nix
    
    # Common ANTHILL base configuration
    ../modules/anthill-base.nix
    
    # Analysis services (will be generated)
    # Uncomment when module is created:
    # ../modules/services/analysis.nix
  ];

  # ==========================================================================
  # SYSTEM IDENTIFICATION
  # ==========================================================================
  networking.hostName = lib.mkForce "scout-03";
  networking.hostId = "c0000003";

  # ==========================================================================
  # ANTHILL ROLE CONFIGURATION
  # ==========================================================================
  anthill = {
    role = "analyzer";
    
    # Coordinator connection
    coordinator = {
      host = "192.168.100.101"; # Scout-01 IP
      port = 8080;
    };
    
    # Analysis services
    analysis = {
      enable = true;
      
      # Metrics to compute
      metrics = [ "correlation" "volatility" "sharpe" "sortino" "max_drawdown" ];
      
      # Anomaly detection
      anomalyDetection = {
        enable = true;
        algorithms = [ "zscore" "isolation-forest" ];
      };
    };
  };

  # ==========================================================================
  # NETWORK CONFIGURATION
  # ==========================================================================
  
  networking.networkmanager.enable = true;
  
  # Static IP Configuration
  # NOTE: Check interface name with: ip link show
  networking.interfaces.eno1 = {
    useDHCP = false;
    ipv4.addresses = [{
      address = "192.168.100.103";
      prefixLength = 24;
    }];
  };
  
  networking.defaultGateway = "192.168.100.1";
  networking.nameservers = [ "8.8.8.8" "8.8.4.4" ];

  # ==========================================================================
  # FIREWALL CONFIGURATION
  # ==========================================================================
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [
      22    # SSH
      8082  # Analyzer API
    ];
    allowedUDPPorts = [
      5353  # mDNS
    ];
  };

  # ==========================================================================
  # USER CONFIGURATION
  # ==========================================================================
  
  users.users.toposfin = {
    hashedPassword = "$6$2vXvBQwf7mfTzVon$eeJ3qImJJVW/jd7OGVA6FIrJjV0f.Ivm.ZxOAYh/Q7ksLtXMIRT4AXsFoZ6hckF9qn.l7mdGR5p8koSeUWsb11";
    
    openssh.authorizedKeys.keys = [
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCUVTELqwpa2DdSVniQW0P/z4tObb0P5wmqrMl9MJX8so1Ivw600WKf5Pr+NxOeZ9oLv96gh5F6YYDnKs+BxgReBy6PrZ7Z+1eK25v+XHjkitN6TYHQfgCc1p1jgsCgozDV2XHh5C2BQ6+zMtvFEbub+njARBBhYQx4qy6ol3nXk08e8yLk1/VTKlr178xI3xWtLrYVDnvEgJD9nF51K86tJR5APD6RUueCLIedgZKbQSiBVbPDzkGfEJZGPDqe3g5TeWmseSB0OaPlkG5/gEFUMJ/A9lhcCRQUnOCkpuaiFt2q7LFrmjNXhsVeZu6TkH8hKMf1PVcmnR6yat/Vmd5fIhcDeB4bbC5X4BouPDyi3QOi/+hNobSe7M0NPFO2q3fbWwOU9J4Fw8cT4er4QKknf83yfc1RAizcb/JAhtYOjTdIvwRV2XUQ+suUK3EbmbhuH/Qa6syM6hrcNgB9URW0lTT+naN9W8DZZQ/mWjd53Q2TbWUVEoTwyOMWG51iiN40pJfDAu0oJyBq7ETErFAJ4rZvp/4f+yFCyPKzxkNRhdyw8egQJibYkBYLZFobcNnSTCceUYkc0/2DjoGuI+bIEB+iAn6z+pa9UTgxctFWIoxRl5I2AcPPE0Ya/s2wQE1aniRns0xPfmr/zZwVB+LQhe8GBzIv0d3bXQ6fAQGPFQ== andrei@vanillabox"
    ];
  };

  # ==========================================================================
  # SSH CONFIGURATION
  # ==========================================================================
  
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = lib.mkForce true;
      KbdInteractiveAuthentication = lib.mkForce true;
      AllowUsers = [ "toposfin" ];
      X11Forwarding = false;
    };
  };

  # ==========================================================================
  # ANALYSIS SERVICES (Temporary - will move to module)
  # ==========================================================================
  
  # Create computation workspace
  systemd.tmpfiles.rules = [
    "d /var/lib/anthill-compute 0755 anthill anthill -"
    "d /var/lib/anthill-compute/cache 0755 anthill anthill -"
    "d /var/lib/anthill-compute/temp 0755 anthill anthill -"
  ];
  
  # Correlation Analyzer Service
  systemd.services.anthill-correlation-analyzer = {
    enable = true;
    description = "ANTHILL Correlation Analyzer";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    
    serviceConfig = {
      Type = "simple";
      User = "anthill";
      Group = "anthill";
      WorkingDirectory = "/var/lib/anthill-compute";
      Restart = "always";
      RestartSec = 60;
      
      # Resource limits
      MemoryLimit = "4G";
      CPUQuota = "300%";
      
      # Environment
      Environment = [
        "COORDINATOR_HOST=192.168.100.101"
        "COORDINATOR_PORT=8080"
        "WORKSPACE=/var/lib/anthill-compute"
      ];
      
      # Placeholder script (will be replaced by proper module)
      ExecStart = pkgs.writeScript "correlation-analyzer" ''
        #!${pkgs.bash}/bin/bash
        echo "Correlation analyzer would run here"
        echo "This is a placeholder - proper implementation in modules/services/analysis.nix"
        
        # Keep running
        while true; do
          echo "$(date): Correlation analyzer active"
          sleep 3600  # Run hourly
        done
      '';
    };
  };
  
  # Volatility Analyzer Service
  systemd.services.anthill-volatility-analyzer = {
    enable = true;
    description = "ANTHILL Volatility Analyzer";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    
    serviceConfig = {
      Type = "simple";
      User = "anthill";
      Group = "anthill";
      WorkingDirectory = "/var/lib/anthill-compute";
      Restart = "always";
      RestartSec = 60;
      
      # Resource limits
      MemoryLimit = "4G";
      CPUQuota = "300%";
      
      ExecStart = pkgs.writeScript "volatility-analyzer" ''
        #!${pkgs.bash}/bin/bash
        echo "Volatility analyzer would run here"
        echo "This is a placeholder - proper implementation in modules/services/analysis.nix"
        
        while true; do
          echo "$(date): Volatility analyzer active"
          sleep 1800  # Run every 30 minutes
        done
      '';
    };
  };
  
  # Anomaly Detector Service
  systemd.services.anthill-anomaly-detector = {
    enable = true;
    description = "ANTHILL Anomaly Detector";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    
    serviceConfig = {
      Type = "simple";
      User = "anthill";
      Group = "anthill";
      WorkingDirectory = "/var/lib/anthill-compute";
      Restart = "always";
      RestartSec = 120;
      
      # Resource limits
      MemoryLimit = "2G";
      CPUQuota = "200%";
      
      ExecStart = pkgs.writeScript "anomaly-detector" ''
        #!${pkgs.bash}/bin/bash
        echo "Anomaly detector would run here"
        echo "This is a placeholder - proper implementation in modules/services/analysis.nix"
        
        while true; do
          echo "$(date): Anomaly detector active"
          sleep 3600  # Run hourly
        done
      '';
    };
  };
  
  # Performance Metrics Service
  systemd.services.anthill-performance-analyzer = {
    enable = true;
    description = "ANTHILL Performance Analyzer";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    
    serviceConfig = {
      Type = "simple";
      User = "anthill";
      Group = "anthill";
      WorkingDirectory = "/var/lib/anthill-compute";
      Restart = "always";
      RestartSec = 300;
      
      # Resource limits
      MemoryLimit = "2G";
      CPUQuota = "200%";
      
      ExecStart = pkgs.writeScript "performance-analyzer" ''
        #!${pkgs.bash}/bin/bash
        echo "Performance analyzer would run here"
        echo "This is a placeholder - proper implementation in modules/services/analysis.nix"
        
        while true; do
          echo "$(date): Performance analyzer active"
          sleep 86400  # Run daily
        done
      '';
    };
  };

  # ==========================================================================
  # SYSTEM PERFORMANCE TUNING (Analyzer Specific)
  # ==========================================================================
  
  boot.kernel.sysctl = {
    # Memory tuning for computation
    "vm.swappiness" = 10;
    "vm.dirty_ratio" = 15;
    "vm.dirty_background_ratio" = 5;
    
    # Increase shared memory for large computations
    "kernel.shmmax" = 17179869184; # 16GB
    "kernel.shmall" = 4194304;
  };

  # ==========================================================================
  # ENVIRONMENT VARIABLES
  # ==========================================================================
  
  environment.variables = {
    ANTHILL_SCOUT_ID = "scout-03";
    ANTHILL_SCOUT_ROLE = "analyzer";
    ANTHILL_COORDINATOR_URL = "http://192.168.100.101:8080";
    ANTHILL_COMPUTE_WORKSPACE = "/var/lib/anthill-compute";
  };

  # ==========================================================================
  # SYSTEM PACKAGES (Analyzer Specific)
  # ==========================================================================
  
  environment.systemPackages = with pkgs; [
    # Python scientific computing
    python3
    python3Packages.numpy
    python3Packages.pandas
    python3Packages.scipy
    python3Packages.scikit-learn
    python3Packages.matplotlib
    
    # Database client
    postgresql_15
    
    # Statistical tools
    R
    
    # Performance monitoring
    htop
    iotop
    nethogs
    
    # Profiling tools
    linuxPackages.perf
    valgrind
  ];

  # ==========================================================================
  # SYSTEM STATE VERSION
  # ==========================================================================
  
  system.stateVersion = "24.05";
}

# ============================================================================
# DEPLOYMENT NOTES
# ============================================================================
#
# 1. Pre-Deployment Checklist:
#    - [ ] Generate hardware-configuration.nix
#    - [ ] Update network interface name if needed
#    - [ ] Verify coordinator IP (192.168.100.101)
#    - [ ] Check available RAM (8GB recommended)
#    - [ ] Add your SSH public key
#
# 2. First Deployment:
#    sudo nixos-rebuild switch --flake /etc/nixos/anthill#scout-03
#
# 3. Verify Deployment:
#    systemctl status anthill-correlation-analyzer
#    systemctl status anthill-volatility-analyzer
#    systemctl status anthill-anomaly-detector
#    ls -la /var/lib/anthill-compute
#    ping -c 3 192.168.100.101  # Check coordinator reachability
#
# 4. Monitor Resource Usage:
#    htop  # Check CPU/memory usage
#    iotop  # Check disk I/O
#    journalctl -u anthill-correlation-analyzer -f
#
# 5. Test Analysis:
#    # Once proper modules are implemented
#    curl http://localhost:8082/health
#    curl http://192.168.100.101:8080/api/metrics/latest
#
# 6. Common Issues:
#    - See DEBUG-LOG.md Issue #002 for network interface names
#    - See DEBUG-LOG.md Issue #005 for service startup dependencies
#    - Insufficient RAM: Reduce MemoryLimit in service configs
#    - High CPU usage: Adjust CPUQuota settings
#
# 7. Performance Notes:
#    - Correlation analysis is CPU-intensive
#    - Volatility calculations require sufficient RAM
#    - Adjust resource limits based on actual hardware
#    - Monitor disk I/O if using slow storage
#
# 8. Resource Scaling:
#    - For 4GB RAM: Reduce MemoryLimit to 2G per service
#    - For 16GB RAM: Can increase to 8G per service
#    - For 2 cores: Reduce CPUQuota to 150%
#    - For 8 cores: Can increase to 600%
#
# ============================================================================