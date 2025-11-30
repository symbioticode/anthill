# ============================================================================
# ANTHILL v1.2 - Scout-02 Configuration (Data Collector)
# ============================================================================
# Version: 1.2.0
# Author: ANTHILL Project Team
# Date: 2025-01-15
# Tags: [scout-02, data-collector, apis, cache, nixos]
#
# Description:
# Configuration for Scout-02, the data collector of the ANTHILL fleet.
# Responsible for fetching financial data from external APIs, validation,
# caching, and feeding the coordinator database.
#
# Role: Data Collector
# Services:
# - Yahoo Finance data collector
# - Alpha Vantage data collector
# - Data validation pipeline
# - Local caching (SQLite/Redis)
# - Data quality metrics
#
# Resources (Recommended):
# - RAM: 4 GB
# - CPU: 2 cores
# - Storage: 50 GB (for cache)
# - Network: Static IP 192.168.100.102
#
# Changelog:
# v1.2.0 - 2025-01-15 - Initial data collector configuration
#        - Yahoo Finance collector
#        - Alpha Vantage collector
#        - Data validation
#        - Cache management
#
# Prerequisites:
# - NixOS 24.05+ installed
# - Network connectivity to coordinator (scout-01)
# - API keys for data sources
# - Hardware configuration generated
#
# Usage:
#   nixos-rebuild switch --flake /etc/nixos/anthill#scout-02
#
# IMPORTANT:
# This file is used ONLY when deploying with #scout-02 selector.
# Other scout configs (scout-01.nix, scout-03.nix) are dormant on this machine.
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
    
    # Data collection services (will be generated)
    # Uncomment when module is created:
    # ../modules/services/data-collection.nix
  ];

  # ==========================================================================
  # SYSTEM IDENTIFICATION
  # ==========================================================================
  networking.hostName = lib.mkForce "scout-02";
  networking.hostId = "c0000002";

  # ==========================================================================
  # ANTHILL ROLE CONFIGURATION
  # ==========================================================================
  anthill = {
    role = "data-collector";
    
    # Coordinator connection
    coordinator = {
      host = "192.168.100.101"; # Scout-01 IP
      port = 8080;
    };
    
    # Data collection services
    dataCollection = {
      enable = true;
      
      # Data sources configuration
      sources = {
        yahooFinance = {
          enable = true;
          symbols = [ "SPY" "QQQ" "GLD" "TLT" "VTI" "BTC-USD" "ETH-USD" ];
          interval = 300; # 5 minutes
        };
        
        alphaVantage = {
          enable = false; # Requires API key
          # apiKey stored in /etc/anthill/secrets/alphavantage.key
          symbols = [ "AAPL" "GOOGL" "MSFT" ];
          interval = 900; # 15 minutes (free tier limit)
        };
      };
      
      # Cache configuration
      cache = {
        enable = true;
        directory = "/var/cache/anthill";
        retention = "30d";
      };
      
      # Data validation
      validation = {
        enable = true;
      };
    };
  };

  # ==========================================================================
  # NETWORK CONFIGURATION
  # ==========================================================================
  
  networking.networkmanager.enable = true;
  
  # Static IP Configuration
  # NOTE: Check interface name with: ip link show
  # Adjust if needed (eno1, enp0s31f6, ens18, etc.)
  networking.interfaces.eno1 = {
    useDHCP = false;
    ipv4.addresses = [{
      address = "192.168.100.102";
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
      8081  # Data Collector API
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
  # DATA COLLECTION SERVICES (Temporary - will move to module)
  # ==========================================================================
  
  # Yahoo Finance Collector Service
  systemd.services.anthill-yahoo-collector = {
    enable = true;
    description = "ANTHILL Yahoo Finance Data Collector";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    
    serviceConfig = {
      Type = "simple";
      User = "anthill";
      Group = "anthill";
      Restart = "always";
      RestartSec = 30;
      
      # Environment
      Environment = [
        "COORDINATOR_HOST=192.168.100.101"
        "COORDINATOR_PORT=8080"
        "CACHE_DIR=/var/cache/anthill"
      ];
      
      # Placeholder script (will be replaced by proper module)
      ExecStart = pkgs.writeScript "yahoo-collector" ''
        #!${pkgs.bash}/bin/bash
        echo "Yahoo Finance collector would run here"
        echo "This is a placeholder - proper implementation in modules/services/data-collection.nix"
        
        # Keep running
        while true; do
          echo "$(date): Collector active"
          sleep 300
        done
      '';
    };
  };
  
  # Data Validator Service
  systemd.services.anthill-data-validator = {
    enable = true;
    description = "ANTHILL Data Validation Service";
    wantedBy = [ "multi-user.target" ];
    after = [ "anthill-yahoo-collector.service" ];
    
    serviceConfig = {
      Type = "simple";
      User = "anthill";
      Group = "anthill";
      Restart = "always";
      RestartSec = 60;
      
      ExecStart = pkgs.writeScript "data-validator" ''
        #!${pkgs.bash}/bin/bash
        echo "Data validator would run here"
        echo "This is a placeholder - proper implementation in modules/services/data-collection.nix"
        
        while true; do
          echo "$(date): Validator active"
          sleep 300
        done
      '';
    };
  };
  
  # Cache Cleanup Timer
  systemd.timers.anthill-cache-cleanup = {
    enable = true;
    description = "ANTHILL Cache Cleanup Timer";
    wantedBy = [ "timers.target" ];
    
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
      RandomizedDelaySec = "1h";
    };
  };
  
  systemd.services.anthill-cache-cleanup = {
    description = "ANTHILL Cache Cleanup Service";
    
    serviceConfig = {
      Type = "oneshot";
      User = "anthill";
      Group = "anthill";
      
      ExecStart = pkgs.writeScript "cache-cleanup" ''
        #!${pkgs.bash}/bin/bash
        CACHE_DIR="/var/cache/anthill"
        RETENTION_DAYS=30
        
        echo "Cleaning cache older than $RETENTION_DAYS days"
        
        # Clean old cache files
        ${pkgs.findutils}/bin/find "$CACHE_DIR" -type f -mtime +$RETENTION_DAYS -delete 2>/dev/null || true
        
        # Clean old log files
        ${pkgs.findutils}/bin/find /var/log/anthill -name "*.log" -mtime +7 -delete 2>/dev/null || true
        
        echo "Cache cleanup completed"
      '';
    };
  };

  # ==========================================================================
  # ENVIRONMENT VARIABLES
  # ==========================================================================
  
  environment.variables = {
    ANTHILL_SCOUT_ID = "scout-02";
    ANTHILL_SCOUT_ROLE = "data-collector";
    ANTHILL_COORDINATOR_URL = "http://192.168.100.101:8080";
  };

  # ==========================================================================
  # SYSTEM PACKAGES (Data Collector Specific)
  # ==========================================================================
  
  environment.systemPackages = with pkgs; [
    # Python for data collection
    python3
    python3Packages.requests
    python3Packages.pandas
    python3Packages.numpy
    
    # Database client for coordinator
    postgresql_15
    
    # Cache tools
    sqlite
    
    # Network tools
    curl
    wget
    jq
    
    # Monitoring
    htop
    nethogs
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
#    - [ ] Add Alpha Vantage API key if using (optional)
#    - [ ] Add your SSH public key
#
# 2. First Deployment:
#    sudo nixos-rebuild switch --flake /etc/nixos/anthill#scout-02
#
# 3. Verify Deployment:
#    systemctl status anthill-yahoo-collector
#    systemctl status anthill-data-validator
#    ls -la /var/cache/anthill
#    ping -c 3 192.168.100.101  # Check coordinator reachability
#
# 4. Test Data Collection:
#    journalctl -u anthill-yahoo-collector -f
#    # Should see collection activity
#
# 5. Verify Coordinator Connection:
#    curl http://192.168.100.101:8080/health
#    # Should respond if coordinator is running
#
# 6. Common Issues:
#    - See DEBUG-LOG.md Issue #002 for network interface names
#    - See DEBUG-LOG.md Issue #005 for service startup dependencies
#    - See DEBUG-LOG.md Issue #006 for cache directory permissions
#
# 7. Security Notes:
#    - API keys should be stored in /etc/anthill/secrets/
#    - Never commit API keys to Git
#    - Disable password authentication after SSH key setup
#
# ============================================================================