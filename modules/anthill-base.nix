# ============================================================================
# ANTHILL v1.2 - Base Module Configuration
# ============================================================================
# Version: 1.2.0
# Author: ANTHILL Project Team
# Date: 2025-08-15
# Tags: [nixos, base, common, module, distributed-system]
#
# Description:
# Common base configuration module for all ANTHILL scouts. Provides shared
# settings, security baseline, user management, and core ANTHILL options.
# All scout configurations import this module.
#
# Features:
# - Common system settings and hardening
# - ANTHILL user and group management
# - Core ANTHILL options (role, coordinator connection)
# - SSH configuration and security
# - System monitoring baseline
# - Resource management defaults
# - Fleet communication setup
#
# Changelog:
# v1.2.0 - 2025-08-15 - VM/Proxmox approach
#        - Simplified from v1.1 nspawn approach
#        - Added coordinator connection options
#        - Enhanced security baseline
#        - Improved monitoring
#
# Prerequisites:
# - NixOS 24.05+
# - systemd 250+
# - Network connectivity
#
# Dependencies:
# - nixpkgs standard library
# - systemd
# - OpenSSH server
# ============================================================================

{ config, lib, pkgs, ... }:

with lib;

{
  # ==========================================================================
  # OPTIONS DEFINITION
  # ==========================================================================
  options = {
    anthill = {
      # ------------------------------------------------------------------------
      # Scout Identification
      # ------------------------------------------------------------------------
      role = mkOption {
        type = types.str;
        description = "Role of this scout in the ANTHILL fleet";
        example = "coordinator";
      };
      
      # ------------------------------------------------------------------------
      # Coordinator Connection
      # ------------------------------------------------------------------------
      coordinator = {
        host = mkOption {
          type = types.str;
          default = "192.168.100.101";
          description = "Hostname or IP of coordinator scout";
          example = "scout-01.local";
        };
        
        port = mkOption {
          type = types.port;
          default = 8080;
          description = "Port of coordinator API";
        };
      };
      
      # ------------------------------------------------------------------------
      # Coordinator Services
      # ------------------------------------------------------------------------
      coordinator = {
        enable = mkEnableOption "coordinator services";
        
        database = {
          port = mkOption {
            type = types.port;
            default = 5432;
            description = "PostgreSQL port";
          };
        };
        
        webInterface = {
          port = mkOption {
            type = types.port;
            default = 8080;
            description = "Web interface port";
          };
        };
      };
      
      # ------------------------------------------------------------------------
      # Data Collection Services
      # ------------------------------------------------------------------------
      dataCollection = {
        enable = mkEnableOption "data collection services";
        
        sources = mkOption {
          type = types.attrs;
          default = {};
          description = "Data source configurations";
          example = literalExpression ''
            {
              yahooFinance = { enable = true; apiKey = "..."; };
              alphaVantage = { enable = true; apiKey = "..."; };
            }
          '';
        };
        
        cache = {
          enable = mkOption {
            type = types.bool;
            default = true;
            description = "Enable caching of collected data";
          };
          
          directory = mkOption {
            type = types.str;
            default = "/var/cache/anthill";
            description = "Directory for cached data";
          };
          
          retention = mkOption {
            type = types.str;
            default = "30d";
            description = "Retention period for cached data";
          };
        };
        
        validation = {
          enable = mkOption {
            type = types.bool;
            default = true;
            description = "Enable validation of collected data";
          };
        };
      };
      
      # ------------------------------------------------------------------------
      # Analysis Services
      # ------------------------------------------------------------------------
      analysis = {
        enable = mkEnableOption "analysis services";
        
        metrics = mkOption {
          type = types.listOf types.str;
          default = [ "correlation" "volatility" "sharpe" ];
          description = "Metrics to compute";
        };
        
        anomalyDetection = {
          enable = mkOption {
            type = types.bool;
            default = true;
            description = "Enable anomaly detection";
          };
          
          algorithms = mkOption {
            type = types.listOf types.str;
            default = [ "zscore" "isolation-forest" ];
            description = "Anomaly detection algorithms";
          };
        };
      };
    };
  };

  # ==========================================================================
  # CONFIGURATION IMPLEMENTATION
  # ==========================================================================
  config = {
    # ------------------------------------------------------------------------
    # System Identification
    # ------------------------------------------------------------------------
    environment.etc."anthill/version".text = "1.2.0";
    environment.etc."anthill/role".text = config.anthill.role;
    
    # ------------------------------------------------------------------------
    # User and Group Management
    # ------------------------------------------------------------------------
    users.groups.anthill = {
      gid = 1001;
    };
    
    users.users = {
      # System user for ANTHILL services
      anthill = {
        isSystemUser = true;
        uid = 1001;
        group = "anthill";
        home = "/var/lib/anthill";
        createHome = true;
        description = "ANTHILL system user";
        shell = pkgs.bash;
      };
      
      # Administrative user
      toposfin = {
        isNormalUser = true;
        uid = 1000;
        description = "ANTHILL Administrator";
        extraGroups = [ "wheel" "networkmanager" "systemd-journal" "anthill" ];
        # SSH keys should be added in host-specific configs
      };
    };
    
    # ------------------------------------------------------------------------
    # Sudo Configuration
    # ------------------------------------------------------------------------
    security.sudo = {
      enable = true;
      wheelNeedsPassword = true;
    };
    
    # ------------------------------------------------------------------------
    # SSH Configuration
    # ------------------------------------------------------------------------
    services.openssh = {
      enable = true;
      ports = [ 22 ];
      settings = {
        PermitRootLogin = "no";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        X11Forwarding = false;
        AllowUsers = [ "toposfin" ];
      };
      extraConfig = ''
        # ANTHILL SSH hardening
        ClientAliveInterval 300
        ClientAliveCountMax 2
        MaxAuthTries 3
        MaxSessions 4
        TCPKeepAlive no
        Compression no
      '';
    };
    
    # ------------------------------------------------------------------------
    # Firewall Baseline
    # ------------------------------------------------------------------------
    networking.firewall = {
      enable = true;
      allowPing = true;
      logReversePathDrops = true;
      logRefusedConnections = false;
    };
    
    # ------------------------------------------------------------------------
    # Network Time Synchronization
    # ------------------------------------------------------------------------
    services.timesyncd = {
      enable = true;
      servers = [ "pool.ntp.org" "time.nist.gov" ];
    };
    
    # ------------------------------------------------------------------------
    # System Directories
    # ------------------------------------------------------------------------
    systemd.tmpfiles.rules = [
      "d /var/lib/anthill 0755 anthill anthill -"
      "d /var/log/anthill 0755 anthill anthill -"
      "d /var/cache/anthill 0755 anthill anthill -"
      "d /etc/anthill/secrets 0700 anthill anthill -"
    ];
    
    # ------------------------------------------------------------------------
    # Journal Configuration
    # ------------------------------------------------------------------------
    services.journald.extraConfig = ''
      Storage=persistent
      Compress=yes
      MaxRetentionSec=2weeks
      MaxFileSec=1day
      ForwardToSyslog=no
      ForwardToWall=no
    '';
    
    # ------------------------------------------------------------------------
    # System Packages
    # ------------------------------------------------------------------------
    environment.systemPackages = with pkgs; [
      # System administration
      git
      curl
      wget
      htop
      iotop
      iftop
      tree
      
      # Network utilities
      netcat
      dig
      traceroute
      
      # Monitoring and debugging
      strace
      lsof
      jq
      
      # Text processing
      gnused
      gnugrep
      gawk
      
      # Development tools
      python3
      gcc
      gnumake
      
      # ANTHILL specific
      postgresql_15
      procps
    ];
    
    # ------------------------------------------------------------------------
    # Automatic System Updates
    # ------------------------------------------------------------------------
    system.autoUpgrade = {
      enable = true;
      allowReboot = false;
      channel = "https://nixos.org/channels/nixos-24.05";
      dates = "04:00";
      randomizedDelaySec = "30min";
    };
    
    # ------------------------------------------------------------------------
    # Nix Configuration
    # ------------------------------------------------------------------------
    nix = {
      settings = {
        auto-optimise-store = true;
        experimental-features = [ "nix-command" "flakes" ];
        trusted-users = [ "root" "toposfin" ];
      };
      
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
      };
    };
    
    # ------------------------------------------------------------------------
    # System Performance Tuning
    # ------------------------------------------------------------------------
    boot.kernel.sysctl = {
      # Network performance
      "net.core.rmem_default" = 262144;
      "net.core.rmem_max" = 16777216;
      "net.core.wmem_default" = 262144;
      "net.core.wmem_max" = 16777216;
      
      # File system performance
      "fs.file-max" = 65536;
      "fs.inotify.max_user_watches" = 524288;
      
      # Security hardening
      "net.ipv4.conf.all.send_redirects" = false;
      "net.ipv4.conf.all.accept_redirects" = false;
      "net.ipv4.conf.all.accept_source_route" = false;
      "net.ipv4.conf.all.log_martians" = true;
      "net.ipv4.icmp_echo_ignore_broadcasts" = true;
      "net.ipv4.icmp_ignore_bogus_error_responses" = true;
    };
    
    # ------------------------------------------------------------------------
    # ANTHILL Fleet Status Service
    # ------------------------------------------------------------------------
    systemd.services.anthill-status = {
      enable = true;
      description = "ANTHILL Fleet Status Reporter";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      
      serviceConfig = {
        Type = "oneshot";
        User = "anthill";
        Group = "anthill";
        ExecStart = pkgs.writeScript "anthill-status" ''
          #!${pkgs.bash}/bin/bash
          {
            echo "ANTHILL Scout Status - $(date)"
            echo "Role: ${config.anthill.role}"
            echo "Uptime: $(${pkgs.coreutils}/bin/uptime -p)"
            echo "Load: $(${pkgs.coreutils}/bin/uptime | ${pkgs.gawk}/bin/awk -F'load average: ' '{print $2}')"
            echo "Memory: $(${pkgs.procps}/bin/free -h | ${pkgs.gawk}/bin/awk '/Mem:/ {print $3 " used / " $2 " total"}')"
            echo "Disk: $(${pkgs.coreutils}/bin/df -h / | ${pkgs.coreutils}/bin/tail -1)"
          } > /var/log/anthill/status.log
        '';
      };
    };
    
    systemd.timers.anthill-status = {
      enable = true;
      description = "ANTHILL Status Timer";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "*:0/15"; # Every 15 minutes
        Persistent = true;
      };
    };
    
    # ------------------------------------------------------------------------
    # Assertions
    # ------------------------------------------------------------------------
    assertions = [
      {
        assertion = config ? anthill && config.anthill ? role;
        message = "Each scout must define its anthill.role.";
      }
    ];
  };
}

# ============================================================================
# USAGE EXAMPLES
# ============================================================================
#
# # In a host configuration (e.g., hosts/scout-01.nix)
# {
#   imports = [ ../modules/anthill-base.nix ];
#   
#   anthill = {
#     role = "coordinator";
#     coordinator = {
#       enable = true;
#       database.port = 5432;
#       webInterface.port = 8080;
#     };
#   };
# }
#
# # Override coordinator connection in scout-02
# {
#   imports = [ ../modules/anthill-base.nix ];
#   
#   anthill = {
#     role = "data-collector";
#     coordinator = {
#       host = "192.168.100.101";
#       port = 8080;
#     };
#     dataCollection = {
#       enable = true;
#       cache.enable = true;
#     };
#   };
# }
#
# ============================================================================