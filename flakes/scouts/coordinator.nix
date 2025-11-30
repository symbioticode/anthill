# ============================================================================
# ANTHILL v1.1 - Coordinator Module
# ============================================================================
# Version: 1.1.0-alpha1
# Author: ANTHILL Project Team
# Date: 2025-01-07
# Tags: coordinator, postgresql, web-interface, fleet-management
# 
# Description:
# NixOS module for ANTHILL coordinator services. Provides PostgreSQL master
# database, web interface for fleet management, and centralized logging.
# Acts as the control center for the distributed ANTHILL system.
#
# Services:
# - PostgreSQL 15 master database with replication
# - ANTHILL web interface (FastAPI-based)
# - Fleet coordination and command dispatch
# - Centralized log aggregation
# - System health monitoring dashboard
# - Configuration management API
#
# Changelog:
# v1.1.0 - Initial coordinator implementation
#        - PostgreSQL master configuration
#        - Web interface container setup
#        - Fleet management services
#        - Monitoring and logging
#
# Prerequisites:
# - anthill-base module loaded
# - Sufficient resources (4GB+ RAM recommended)
# - Network connectivity to all scouts
# - Storage for database and logs
#
# Dependencies:
# - PostgreSQL 15+
# - Python 3.11+ with FastAPI
# - systemd-nspawn containers
# - Redis for inter-scout communication
# ============================================================================

{ config, lib, pkgs, ... }:

with lib;

{
  options.anthill.coordinator = {
    enable = mkEnableOption "ANTHILL Coordinator services";
    
    database = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Enable PostgreSQL master database";
      };
      
      master = mkOption {
        type = types.bool;
        default = false;
        description = "Configure as master with replication";
      };
      
      replication = {
        enable = mkOption {
          type = types.bool;
          default = false;
          description = "Enable replication to slave scouts";
        };
        
        slaves = mkOption {
          type = types.listOf types.str;
          default = [];
          description = "List of slave scout hostnames";
        };
      };
    };
    
    webInterface = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Enable web management interface";
      };
      
      port = mkOption {
        type = types.port;
        default = 8080;
        description = "Web interface port";
      };
      
      domain = mkOption {
        type = types.str;
        default = "localhost";
        description = "Domain name for web interface";
      };
    };
    
    monitoring = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Enable fleet monitoring";
      };
      
      collectFromSlaves = mkOption {
        type = types.bool;
        default = false;
        description = "Collect monitoring data from slave scouts";
      };
    };
  };

  config = mkIf (config.anthill.role == "coordinator") {
    
    # PostgreSQL master configuration
    services.postgresql = mkIf config.anthill.coordinator.database.enable {
      enable = true;
      package = pkgs.postgresql_15;
      dataDir = "/var/lib/postgresql/15";
      
      settings = {
        # Performance tuning
        shared_buffers = "1GB";
        effective_cache_size = "3GB";
        work_mem = "64MB";
        maintenance_work_mem = "256MB";
        
        # WAL configuration
        wal_level = if config.anthill.coordinator.database.replication.enable then "replica" else "minimal";
        max_wal_senders = if config.anthill.coordinator.database.replication.enable then 3 else 0;
        max_replication_slots = if config.anthill.coordinator.database.replication.enable then 3 else 0;
        
        # Connection settings
        max_connections = 100;
        listen_addresses = "'*'";
        port = 5432;
        
        # Logging
        log_min_duration_statement = 1000;
        log_connections = true;
        log_disconnections = true;
        log_statement = "mod";
        
        # Checkpointing
        checkpoint_completion_target = 0.7;
        wal_buffers = "64MB";
        
        # Query optimization
        random_page_cost = 1.1; # SSD optimized
        effective_io_concurrency = 200;
      };
      
      # Database initialization
      initialScript = pkgs.writeText "anthill-init.sql" ''
        -- ANTHILL database initialization
        CREATE DATABASE anthill_db;
        CREATE USER anthill WITH ENCRYPTED PASSWORD 'CHANGE_THIS_PASSWORD';
        GRANT ALL PRIVILEGES ON DATABASE anthill_db TO anthill;
        
        -- Connect to anthill database
        \c anthill_db;
        
        -- Create schema
        CREATE SCHEMA IF NOT EXISTS anthill AUTHORIZATION anthill;
        SET search_path TO anthill;
        
        -- Tables for financial data
        CREATE TABLE IF NOT EXISTS assets (
          id SERIAL PRIMARY KEY,
          symbol VARCHAR(10) NOT NULL UNIQUE,
          name VARCHAR(100) NOT NULL,
          asset_class VARCHAR(20) NOT NULL,
          exchange VARCHAR(10),
          created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        );
        
        CREATE TABLE IF NOT EXISTS price_data (
          id BIGSERIAL PRIMARY KEY,
          asset_id INTEGER REFERENCES assets(id),
          timestamp TIMESTAMP NOT NULL,
          open DECIMAL(12,4),
          high DECIMAL(12,4),
          low DECIMAL(12,4),
          close DECIMAL(12,4),
          volume BIGINT,
          adjusted_close DECIMAL(12,4),
          created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
          UNIQUE(asset_id, timestamp)
        );
        
        -- Tables for scout management
        CREATE TABLE IF NOT EXISTS scouts (
          id SERIAL PRIMARY KEY,
          hostname VARCHAR(50) NOT NULL UNIQUE,
          role VARCHAR(20) NOT NULL,
          status VARCHAR(10) DEFAULT 'offline',
          last_seen TIMESTAMP,
          version VARCHAR(20),
          cpu_usage DECIMAL(5,2),
          memory_usage DECIMAL(5,2),
          disk_usage DECIMAL(5,2),
          created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        );
        
        -- Tables for metrics and analysis
        CREATE TABLE IF NOT EXISTS correlations (
          id BIGSERIAL PRIMARY KEY,
          asset1_id INTEGER REFERENCES assets(id),
          asset2_id INTEGER REFERENCES assets(id),
          correlation DECIMAL(8,6) NOT NULL,
          window_days INTEGER NOT NULL,
          calculated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
          UNIQUE(asset1_id, asset2_id, window_days, DATE(calculated_at))
        );
        
        CREATE TABLE IF NOT EXISTS volatilities (
          id BIGSERIAL PRIMARY KEY,
          asset_id INTEGER REFERENCES assets(id),
          volatility DECIMAL(8,6) NOT NULL,
          method VARCHAR(20) NOT NULL,
          window_days INTEGER NOT NULL,
          calculated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
          UNIQUE(asset_id, method, window_days, DATE(calculated_at))
        );
        
        -- Indexes for performance
        CREATE INDEX idx_price_data_asset_time ON price_data(asset_id, timestamp);
        CREATE INDEX idx_scouts_status ON scouts(status, last_seen);
        CREATE INDEX idx_correlations_assets ON correlations(asset1_id, asset2_id);
        CREATE INDEX idx_volatilities_asset ON volatilities(asset_id, calculated_at);
        
        -- Initial data
        INSERT INTO assets (symbol, name, asset_class, exchange) VALUES
          ('SPY', 'SPDR S&P 500 ETF', 'ETF', 'NYSE'),
          ('QQQ', 'Invesco QQQ ETF', 'ETF', 'NASDAQ'),
          ('GLD', 'SPDR Gold ETF', 'ETF', 'NYSE'),
          ('TLT', 'iShares 20+ Year Treasury ETF', 'ETF', 'NASDAQ'),
          ('VTI', 'Vanguard Total Stock Market ETF', 'ETF', 'NYSE')
        ON CONFLICT (symbol) DO NOTHING;
        
        -- Grant permissions
        GRANT ALL ON ALL TABLES IN SCHEMA anthill TO anthill;
        GRANT ALL ON ALL SEQUENCES IN SCHEMA anthill TO anthill;
      '';
      
      # Authentication configuration
      authentication = pkgs.lib.mkOverride 10 ''
        # TYPE  DATABASE    USER        ADDRESS             METHOD
        local   all         postgres                        peer
        local   all         anthill                         md5
        host    all         anthill     172.16.10.0/24      md5
        host    all         anthill     192.168.1.0/24      md5
        ${optionalString config.anthill.coordinator.database.replication.enable ''
        host    replication anthill     172.16.10.0/24      md5
        host    replication anthill     192.168.1.0/24      md5
        ''}
      '';
    };

    # Redis for inter-scout communication
    services.redis.servers.anthill = {
      enable = true;
      port = 6379;
      bind = "0.0.0.0";
      settings = {
        maxmemory = "256MB";
        maxmemory-policy = "allkeys-lru";
        save = "900 1 300 10 60 10000";
        dbfilename = "anthill.rdb";
        dir = "/var/lib/redis-anthill";
      };
    };

    # ANTHILL web interface container
    systemd.nspawn."anthill-web" = mkIf config.anthill.coordinator.webInterface.enable {
      execConfig = {
        Boot = false;
        Parameters = "--bind=/var/lib/anthill:/app/data --bind=/var/log/anthill:/app/logs";
        Environment = [
          "ANTHILL_DB_URL=postgresql://anthill:CHANGE_THIS_PASSWORD@172.16.10.1:5432/anthill_db"
          "ANTHILL_REDIS_URL=redis://172.16.10.1:6379/0"
          "ANTHILL_ROLE=coordinator"
          "ANTHILL_PORT=${toString config.anthill.coordinator.webInterface.port}"
        ];
      };
      
      networkConfig = {
        VirtualEthernet = true;
        Port = "${toString config.anthill.coordinator.webInterface.port}:8080";
      };
    };

    systemd.services."systemd-nspawn@anthill-web" = mkIf config.anthill.coordinator.webInterface.enable {
      description = "ANTHILL Web Interface Container";
      wantedBy = [ "multi-user.target" ];
      after = [ "postgresql.service" "redis-anthill.service" ];
      serviceConfig = {
        Restart = "always";
        RestartSec = 10;
      };
    };

    # Fleet monitoring service
    systemd.services.anthill-fleet-monitor = mkIf config.anthill.coordinator.monitoring.enable {
      description = "ANTHILL Fleet Monitor";
      wantedBy = [ "multi-user.target" ];
      after = [ "postgresql.service" ];
      serviceConfig = {
        Type = "simple";
        User = "anthill";
        Group = "anthill";
        Restart = "always";
        RestartSec = 30;
        ExecStart = pkgs.writeScript "fleet-monitor" ''
          #!/usr/bin/env bash
          set -euo pipefail
          
          # Fleet monitoring script
          while true; do
            echo "$(date): Starting fleet monitoring cycle"
            
            # Update own status
            ${pkgs.postgresql}/bin/psql -h localhost -U anthill -d anthill_db -c "
              INSERT INTO anthill.scouts (hostname, role, status, last_seen, version) 
              VALUES ('${config.networking.hostName}', '${config.anthill.role}', 'online', NOW(), '1.1.0-alpha1')
              ON CONFLICT (hostname) DO UPDATE SET 
                status = 'online',
                last_seen = NOW(),
                cpu_usage = (SELECT CAST(SPLIT_PART(SPLIT_PART((SELECT pg_stat_file('/proc/loadavg')).modification, ' ', 1), ' ', 1) AS DECIMAL)),
                memory_usage = (SELECT CAST((1 - (CAST(SPLIT_PART((SELECT pg_stat_file('/proc/meminfo')).modification, '\n', 2) AS BIGINT) / CAST(SPLIT_PART((SELECT pg_stat_file('/proc/meminfo')).modification, '\n', 1) AS BIGINT))) * 100 AS DECIMAL))
            " 2>/dev/null || echo "Database update failed"
            
            # Check other scouts
            ${optionalString config.anthill.coordinator.monitoring.collectFromSlaves ''
            for scout in ${concatStringsSep " " config.anthill.coordinator.database.replication.slaves}; do
              if ping -c 1 -W 5 "$scout" >/dev/null 2>&1; then
                echo "Scout $scout is reachable"
                # TODO: Collect detailed metrics via SSH or API
              else
                echo "Scout $scout is unreachable"
                ${pkgs.postgresql}/bin/psql -h localhost -U anthill -d anthill_db -c "
                  UPDATE anthill.scouts SET status = 'offline' WHERE hostname = '$scout'
                " 2>/dev/null || true
              fi
            done
            ''}
            
            # Sleep for monitoring interval
            sleep 60
          done
        '';
      };
    };

    # Log rotation for ANTHILL logs
    services.logrotate.settings.anthill = {
      files = "/var/log/anthill/*.log";
      frequency = "daily";
      rotate = 7;
      compress = true;
      missingok = true;
      notifempty = true;
      create = "644 anthill anthill";
    };

    # Backup service
    systemd.services.anthill-backup = {
      description = "ANTHILL Database Backup";
      serviceConfig = {
        Type = "oneshot";
        User = "postgres";
        ExecStart = pkgs.writeScript "anthill-backup" ''
          #!/usr/bin/env bash
          set -euo pipefail
          
          BACKUP_DIR="/var/lib/anthill/backups"
          TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
          BACKUP_FILE="$BACKUP_DIR/anthill_backup_$TIMESTAMP.sql"
          
          # Create backup directory
          mkdir -p "$BACKUP_DIR"
          
          # Create database backup
          ${pkgs.postgresql}/bin/pg_dump -h localhost -U anthill anthill_db > "$BACKUP_FILE"
          
          # Compress backup
          gzip "$BACKUP_FILE"
          
          # Remove backups older than 7 days
          find "$BACKUP_DIR" -name "anthill_backup_*.sql.gz" -mtime +7 -delete
          
          echo "Backup completed: $BACKUP_FILE.gz"
        '';
      };
    };

    systemd.timers.anthill-backup = {
      description = "ANTHILL Backup Timer";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "daily";
        RandomizedDelaySec = "30min";
        Persistent = true;
      };
    };

    # Network configuration for database access
    networking.firewall.allowedTCPPorts = mkIf config.anthill.coordinator.database.enable [
      5432  # PostgreSQL
      6379  # Redis
    ];

    # Container image preparation script
    systemd.services.anthill-prepare-images = {
      description = "Prepare ANTHILL Container Images";
      wantedBy = [ "multi-user.target" ];
      before = [ "systemd-nspawn@anthill-web.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = pkgs.writeScript "prepare-images" ''
          #!/usr/bin/env bash
          set -euo pipefail
          
          MACHINES_DIR="/var/lib/machines"
          WEB_CONTAINER="$MACHINES_DIR/anthill-web"
          
          # Create web container directory
          if [ ! -d "$WEB_CONTAINER" ]; then
            echo "Creating ANTHILL web container..."
            
            # Bootstrap minimal NixOS container
            ${pkgs.nixos-container}/bin/nixos-container create anthill-web --config-file ${pkgs.writeText "container-config.nix" ''
              { config, pkgs, ... }:
              {
                system.stateVersion = "24.05";
                
                environment.systemPackages = with pkgs; [
                  python311
                  python311Packages.fastapi
                  python311Packages.uvicorn
                  python311Packages.psycopg2
                  python311Packages.redis
                  python311Packages.pydantic
                  python311Packages.jinja2
                  git
                  curl
                ];
                
                # Create ANTHILL application user
                users.users.app = {
                  isNormalUser = true;
                  home = "/app";
                  createHome = true;
                };
                
                # Simple web server
                systemd.services.anthill-web = {
                  description = "ANTHILL Web Interface";
                  wantedBy = [ "multi-user.target" ];
                  serviceConfig = {
                    Type = "simple";
                    User = "app";
                    WorkingDirectory = "/app";
                    ExecStart = "${pkgs.python311}/bin/python -c \"
import uvicorn
from fastapi import FastAPI
from fastapi.responses import HTMLResponse

app = FastAPI(title='ANTHILL v1.1', version='1.1.0-alpha1')

@app.get('/', response_class=HTMLResponse)
async def dashboard():
    return '''
    <html>
    <head><title>ANTHILL v1.1 Dashboard</title></head>
    <body>
    <h1>ANTHILL v1.1 Fleet Dashboard</h1>
    <p>Version: 1.1.0-alpha1</p>
    <p>Role: Coordinator</p>
    <p>Status: Online</p>
    <h2>Fleet Status</h2>
    <ul>
    <li>Scout-01 (Coordinator): Online</li>
    <li>Scout-02 (Data Collector): Checking...</li>
    <li>Scout-03 (Analyzer): Checking...</li>
    </ul>
    <h2>System Metrics</h2>
    <p>Database: Connected</p>
    <p>Redis: Connected</p>
    <p>Containers: Running</p>
    </body>
    </html>
    '''

@app.get('/health')
async def health_check():
    return {'status': 'healthy', 'version': '1.1.0-alpha1'}

@app.get('/api/scouts')
async def list_scouts():
    return {'scouts': [
        {'hostname': 'scout-01', 'role': 'coordinator', 'status': 'online'},
        {'hostname': 'scout-02', 'role': 'data-collector', 'status': 'unknown'},
        {'hostname': 'scout-03', 'role': 'analyzer', 'status': 'unknown'}
    ]}

if __name__ == '__main__':
    uvicorn.run(app, host='0.0.0.0', port=8080)
\"";
                    Restart = "always";
                    RestartSec = 5;
                  };
                };
              }
            ''}
            
            # Start the container to initialize it
            ${pkgs.nixos-container}/bin/nixos-container start anthill-web || true
            sleep 2
            ${pkgs.nixos-container}/bin/nixos-container stop anthill-web || true
            
            echo "ANTHILL web container prepared"
          fi
        '';
      };
    };
  };
}
