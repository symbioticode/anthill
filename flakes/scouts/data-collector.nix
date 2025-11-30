# ============================================================================
# ANTHILL v1.1 - Data Collector Module
# ============================================================================
# Version: 1.1.0-alpha1
# Author: ANTHILL Project Team
# Date: 2025-01-07
# Tags: data-collector, financial-apis, yahoo-finance, alpha-vantage
# 
# Description:
# NixOS module for ANTHILL data collection services. Handles financial data
# gathering from external APIs, data validation, local caching, and feeding
# the central database through the coordinator.
#
# Features:
# - Multi-source API integration (Yahoo Finance, Alpha Vantage)
# - Data validation and quality checks
# - Local caching for reliability
# - Automatic retry mechanisms
# - Rate limiting compliance
# - Real-time and historical data collection
#
# Changelog:
# v1.1.0 - Initial data collector implementation
#        - Yahoo Finance API integration
#        - Alpha Vantage API support
#        - Caching and validation system
#        - Database integration
#
# Prerequisites:
# - anthill-base module loaded
# - Network connectivity to financial APIs
# - API keys for premium data sources
# - Cache storage allocation
#
# Dependencies:
# - Python 3.11+ with requests, pandas
# - PostgreSQL client libraries
# - Redis for caching
# - systemd for service management
# ============================================================================

{ config, lib, pkgs, ... }:

with lib;

{
  options.anthill.dataCollection = {
    enable = mkEnableOption "ANTHILL Data Collection services";
    
    sources = {
      yahooFinance = {
        enable = mkOption {
          type = types.bool;
          default = true;
          description = "Enable Yahoo Finance data collection";
        };
        
        symbols = mkOption {
          type = types.listOf types.str;
          default = [ "SPY" "QQQ" "GLD" "TLT" "VTI" ];
          description = "List of symbols to collect";
        };
        
        interval = mkOption {
          type = types.int;
          default = 300;
          description = "Collection interval in seconds";
        };
      };
      
      alphaVantage = {
        enable = mkOption {
          type = types.bool;
          default = false;
          description = "Enable Alpha Vantage data collection";
        };
        
        apiKey = mkOption {
          type = types.str;
          default = "/etc/anthill/secrets/alpha-vantage.key";
          description = "Path to API key file";
        };
        
        symbols = mkOption {
          type = types.listOf types.str;
          default = [ "AAPL" "GOOGL" "MSFT" ];
          description = "List of symbols to collect";
        };
        
        interval = mkOption {
          type = types.int;
          default = 900;
          description = "Collection interval in seconds";
        };
      };
    };
    
    cache = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Enable local data caching";
      };
      
      directory = mkOption {
        type = types.str;
        default = "/var/cache/anthill";
        description = "Cache directory path";
      };
      
      retention = mkOption {
        type = types.str;
        default = "30d";
        description = "Cache retention period";
      };
    };
    
    validation = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Enable data validation";
      };
      
      maxPriceDeviation = mkOption {
        type = types.float;
        default = 0.10;
        description = "Maximum allowed price deviation (10%)";
      };
      
      volumeChecks = mkOption {
        type = types.bool;
        default = true;
        description = "Enable volume validation checks";
      };
    };
  };

  config = mkIf (config.anthill.role == "data-collector") {
    
    # Cache directory setup
    systemd.tmpfiles.rules = mkIf config.anthill.dataCollection.cache.enable [
      "d ${config.anthill.dataCollection.cache.directory} 0755 anthill anthill -"
      "d ${config.anthill.dataCollection.cache.directory}/raw 0755 anthill anthill -"
      "d ${config.anthill.dataCollection.cache.directory}/processed 0755 anthill anthill -"
    ];

    # Yahoo Finance collector service
    systemd.services.anthill-yahoo-collector = mkIf config.anthill.dataCollection.sources.yahooFinance.enable {
      description = "ANTHILL Yahoo Finance Data Collector";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      requires = [ "network-online.target" ]; # ← à ajouter
      serviceConfig = {
        Type = "simple";
        User = "anthill";
        Group = "anthill";
        Restart = "always";
        RestartSec = 30;
        ExecStart = pkgs.writeScript "yahoo-collector" ''
          #!/usr/bin/env ${pkgs.python3}/bin/python3
          
          import json
          import time
          import requests
          import logging
          import sqlite3
          import os
          from datetime import datetime, timedelta
          from pathlib import Path
          
          # Configuration
          SYMBOLS = ${builtins.toJSON config.anthill.dataCollection.sources.yahooFinance.symbols}
          INTERVAL = ${toString config.anthill.dataCollection.sources.yahooFinance.interval}
          CACHE_DIR = "${config.anthill.dataCollection.cache.directory}"
          COORDINATOR_HOST = "${config.anthill.coordinator.host}"
          COORDINATOR_PORT = ${toString config.anthill.coordinator.port}
          
          # Setup logging
          logging.basicConfig(
              level=logging.INFO,
              format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
              handlers=[
                  logging.FileHandler('/var/log/anthill/yahoo-collector.log'),
                  logging.StreamHandler()
              ]
          )
          logger = logging.getLogger('yahoo-collector')
          
          # Cache database setup
          cache_db = os.path.join(CACHE_DIR, 'yahoo_cache.db')
          conn = sqlite3.connect(cache_db)
          conn.execute('''
              CREATE TABLE IF NOT EXISTS price_cache (
                  symbol TEXT,
                  timestamp INTEGER,
                  open REAL,
                  high REAL,
                  low REAL,
                  close REAL,
                  volume INTEGER,
                  PRIMARY KEY (symbol, timestamp)
              )
          ''')
          conn.commit()
          
          def fetch_yahoo_data(symbol):
              """Fetch data from Yahoo Finance API"""
              try:
                  # Yahoo Finance API endpoint
                  url = f"https://query1.finance.yahoo.com/v8/finance/chart/{symbol}"
                  params = {
                      'interval': '1m',
                      'range': '1d'
                  }
                  
                  headers = {
                      'User-Agent': 'Mozilla/5.0 (compatible; ANTHILL/1.1.0)'
                  }
                  
                  response = requests.get(url, params=params, headers=headers, timeout=30)
                  response.raise_for_status()
                  
                  data = response.json()
                  result = data['chart']['result'][0]
                  
                  # Extract OHLCV data
                  timestamps = result['timestamp']
                  quotes = result['indicators']['quote'][0]
                  
                  ohlcv_data = []
                  for i, ts in enumerate(timestamps):
                      if all(quotes[field][i] is not None for field in ['open', 'high', 'low', 'close']):
                          ohlcv_data.append({
                              'timestamp': ts,
                              'open': quotes['open'][i],
                              'high': quotes['high'][i],
                              'low': quotes['low'][i],
                              'close': quotes['close'][i],
                              'volume': quotes['volume'][i] or 0
                          })
                  
                  return ohlcv_data
                  
              except Exception as e:
                  logger.error(f"Failed to fetch data for {symbol}: {e}")
                  return []
          
          def validate_data(symbol, data):
              """Validate collected data"""
              if not data:
                  return False
              
              # Check for reasonable price ranges
              for point in data:
                  if any(point[field] <= 0 for field in ['open', 'high', 'low', 'close']):
                      logger.warning(f"Invalid price data for {symbol}: {point}")
                      return False
                  
                  if point['high'] < max(point['open'], point['close']) or point['low'] > min(point['open'], point['close']):
                      logger.warning(f"Inconsistent OHLC data for {symbol}: {point}")
                      return False
              
              return True
          
          def cache_data(symbol, data):
              """Cache data locally"""
              for point in data:
                  try:
                      conn.execute('''
                          INSERT OR REPLACE INTO price_cache 
                          (symbol, timestamp, open, high, low, close, volume)
                          VALUES (?, ?, ?, ?, ?, ?, ?)
                      ''', (symbol, point['timestamp'], point['open'], point['high'], 
                           point['low'], point['close'], point['volume']))
                  except Exception as e:
                      logger.error(f"Failed to cache data for {symbol}: {e}")
              
              conn.commit()
          
          def send_to_coordinator(symbol, data):
              """Send data to coordinator"""
              try:
                  url = f"http://{COORDINATOR_HOST}:{COORDINATOR_PORT}/api/data/ingest"
                  payload = {
                      'symbol': symbol,
                      'source': 'yahoo_finance',
                      'data': data,
                      'collector_id': 'scout-02',
                      'timestamp': datetime.now().isoformat()
                  }
                  
                  response = requests.post(url, json=payload, timeout=30)
                  if response.status_code == 200:
                      logger.info(f"Successfully sent {len(data)} data points for {symbol}")
                      return True
                  else:
                      logger.error(f"Failed to send data for {symbol}: {response.status_code}")
                      return False
                      
              except Exception as e:
                  logger.error(f"Failed to send data to coordinator: {e}")
                  return False
          
          # Main collection loop
          logger.info("Starting Yahoo Finance data collector")
          
          while True:
              try:
                  for symbol in SYMBOLS:
                      logger.info(f"Collecting data for {symbol}")
                      
                      # Fetch data
                      data = fetch_yahoo_data(symbol)
                      
                      if data and validate_data(symbol, data):
                          # Cache locally
                          cache_data(symbol, data)
                          
                          # Send to coordinator
                          send_to_coordinator(symbol, data)
                          
                          logger.info(f"Successfully processed {len(data)} data points for {symbol}")
                      else:
                          logger.warning(f"No valid data collected for {symbol}")
                      
                      # Rate limiting
                      time.sleep(5)
                  
                  logger.info(f"Collection cycle completed. Sleeping for {INTERVAL} seconds")
                  time.sleep(INTERVAL)
                  
              except KeyboardInterrupt:
                  logger.info("Collector stopped by user")
                  break
              except Exception as e:
                  logger.error(f"Unexpected error in collection loop: {e}")
                  time.sleep(60)  # Wait before retry
          
          conn.close()
        '';
      };
    };

    # Alpha Vantage collector service
    systemd.services.anthill-alphavantage-collector = mkIf config.anthill.dataCollection.sources.alphaVantage.enable {
      description = "ANTHILL Alpha Vantage Data Collector";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      serviceConfig = {
        Type = "simple";
        User = "anthill";
        Group = "anthill";
        Restart = "always";
        RestartSec = 60;
        ExecStart = pkgs.writeScript "alphavantage-collector" ''
          #!/usr/bin/env ${pkgs.python3}/bin/python3
          
          import json
          import time
          import requests
          import logging
          import sqlite3
          import os
          from datetime import datetime
          from pathlib import Path
          
          # Configuration
          SYMBOLS = ${builtins.toJSON config.anthill.dataCollection.sources.alphaVantage.symbols}
          INTERVAL = ${toString config.anthill.dataCollection.sources.alphaVantage.interval}
          API_KEY_FILE = "${config.anthill.dataCollection.sources.alphaVantage.apiKey}"
          CACHE_DIR = "${config.anthill.dataCollection.cache.directory}"
          COORDINATOR_HOST = "${config.anthill.coordinator.host}"
          COORDINATOR_PORT = ${toString config.anthill.coordinator.port}
          
          # Setup logging
          logging.basicConfig(
              level=logging.INFO,
              format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
              handlers=[
                  logging.FileHandler('/var/log/anthill/alphavantage-collector.log'),
                  logging.StreamHandler()
              ]
          )
          logger = logging.getLogger('alphavantage-collector')
          
          # Load API key
          try:
              with open(API_KEY_FILE, 'r') as f:
                  API_KEY = f.read().strip()
          except Exception as e:
              logger.error(f"Failed to load API key from {API_KEY_FILE}: {e}")
              exit(1)
          
          def fetch_alphavantage_data(symbol):
              """Fetch data from Alpha Vantage API"""
              try:
                  url = "https://www.alphavantage.co/query"
                  params = {
                      'function': 'TIME_SERIES_INTRADAY',
                      'symbol': symbol,
                      'interval': '5min',
                      'apikey': API_KEY,
                      'outputsize': 'compact'
                  }
                  
                  response = requests.get(url, params=params, timeout=30)
                  response.raise_for_status()
                  
                  data = response.json()
                  
                  if 'Error Message' in data:
                      logger.error(f"API error for {symbol}: {data['Error Message']}")
                      return []
                  
                  if 'Note' in data:
                      logger.warning(f"API rate limit for {symbol}: {data['Note']}")
                      return []
                  
                  time_series = data.get('Time Series (5min)', {})
                  
                  ohlcv_data = []
                  for timestamp, values in time_series.items():
                      ohlcv_data.append({
                          'timestamp': int(datetime.fromisoformat(timestamp.replace(' ', 'T')).timestamp()),
                          'open': float(values['1. open']),
                          'high': float(values['2. high']),
                          'low': float(values['3. low']),
                          'close': float(values['4. close']),
                          'volume': int(values['5. volume'])
                      })
                  
                  return sorted(ohlcv_data, key=lambda x: x['timestamp'])
                  
              except Exception as e:
                  logger.error(f"Failed to fetch Alpha Vantage data for {symbol}: {e}")
                  return []
          
          # Main collection loop (similar structure to Yahoo collector)
          logger.info("Starting Alpha Vantage data collector")
          
          while True:
              try:
                  for symbol in SYMBOLS:
                      logger.info(f"Collecting Alpha Vantage data for {symbol}")
                      
                      data = fetch_alphavantage_data(symbol)
                      
                      if data:
                          logger.info(f"Successfully collected {len(data)} data points for {symbol}")
                          # Process data (cache, validate, send to coordinator)
                      else:
                          logger.warning(f"No data collected for {symbol}")
                      
                      # Alpha Vantage rate limiting (5 requests per minute)
                      time.sleep(15)
                  
                  logger.info(f"Collection cycle completed. Sleeping for {INTERVAL} seconds")
                  time.sleep(INTERVAL)
                  
              except KeyboardInterrupt:
                  logger.info("Collector stopped by user")
                  break
              except Exception as e:
                  logger.error(f"Unexpected error: {e}")
                  time.sleep(120)  # Wait longer before retry
        '';
      };
    };

    # Data validation service
    systemd.services.anthill-data-validator = mkIf config.anthill.dataCollection.validation.enable {
      description = "ANTHILL Data Validation Service";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "simple";
        User = "anthill";
        Group = "anthill";
        Restart = "always";
        RestartSec = 30;
        ExecStart = pkgs.writeScript "data-validator" ''
          #!/usr/bin/env ${pkgs.python3}/bin/python3
          
          import time
          import logging
          import sqlite3
          import statistics
          from datetime import datetime, timedelta
          
          # Configuration
          CACHE_DIR = "${config.anthill.dataCollection.cache.directory}"
          MAX_DEVIATION = ${toString config.anthill.dataCollection.validation.maxPriceDeviation}
          
          # Setup logging
          logging.basicConfig(
              level=logging.INFO,
              format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
              handlers=[
                  logging.FileHandler('/var/log/anthill/data-validator.log'),
                  logging.StreamHandler()
              ]
          )
          logger = logging.getLogger('data-validator')
          
          def validate_price_consistency():
              """Validate price data consistency"""
              try:
                  cache_db = f"{CACHE_DIR}/yahoo_cache.db"
                  conn = sqlite3.connect(cache_db)
                  
                  # Get recent data for analysis
                  cutoff = int((datetime.now() - timedelta(hours=1)).timestamp())
                  
                  cursor = conn.execute('''
                      SELECT symbol, timestamp, open, high, low, close, volume
                      FROM price_cache 
                      WHERE timestamp > ?
                      ORDER BY symbol, timestamp
                  ''', (cutoff,))
                  
                  current_symbol = None
                  symbol_data = []
                  
                  for row in cursor:
                      symbol, timestamp, open_p, high, low, close, volume = row
                      
                      if current_symbol != symbol:
                          if current_symbol and symbol_data:
                              validate_symbol_data(current_symbol, symbol_data)
                          current_symbol = symbol
                          symbol_data = []
                      
                      symbol_data.append({
                          'timestamp': timestamp,
                          'open': open_p,
                          'high': high,
                          'low': low,
                          'close': close,
                          'volume': volume
                      })
                  
                  # Validate last symbol
                  if current_symbol and symbol_data:
                      validate_symbol_data(current_symbol, symbol_data)
                  
                  conn.close()
                  
              except Exception as e:
                  logger.error(f"Validation error: {e}")
          
          def validate_symbol_data(symbol, data):
              """Validate data for a specific symbol"""
              if len(data) < 2:
                  return
              
              # Check for price jumps
              closes = [point['close'] for point in data]
              
              for i in range(1, len(closes)):
                  change = abs(closes[i] - closes[i-1]) / closes[i-1]
                  if change > MAX_DEVIATION:
                      logger.warning(f"Large price change detected for {symbol}: {change:.2%} at {data[i]['timestamp']}")
              
              # Check volume consistency
              volumes = [point['volume'] for point in data if point['volume'] > 0]
              if volumes:
                  avg_volume = statistics.mean(volumes)
                  for point in data:
                      if point['volume'] > avg_volume * 10:
                          logger.warning(f"Unusual volume for {symbol}: {point['volume']} vs avg {avg_volume:.0f}")
          
          # Main validation loop
          logger.info("Starting data validation service")
          
          while True:
              try:
                  validate_price_consistency()
                  time.sleep(300)  # Run every 5 minutes
              except KeyboardInterrupt:
                  logger.info("Validator stopped by user")
                  break
              except Exception as e:
                  logger.error(f"Validation error: {e}")
                  time.sleep(60)
        '';
      };
    };

    # Cache cleanup service
    systemd.services.anthill-cache-cleanup = mkIf config.anthill.dataCollection.cache.enable {
      description = "ANTHILL Cache Cleanup Service";
      serviceConfig = {
        Type = "oneshot";
        User = "anthill";
        Group = "anthill";
        ExecStart = pkgs.writeScript "cache-cleanup" ''
          #!/usr/bin/env bash
          set -euo pipefail
          
          CACHE_DIR="${config.anthill.dataCollection.cache.directory}"
          RETENTION="${config.anthill.dataCollection.cache.retention}"
          
          echo "Starting cache cleanup for retention period: $RETENTION"
          
          # Clean old cache files
          find "$CACHE_DIR" -type f -name "*.db" -mtime +30 -delete 2>/dev/null || true
          find "$CACHE_DIR" -type f -name "*.log" -mtime +7 -delete 2>/dev/null || true
          
          # Clean database records
          for db_file in "$CACHE_DIR"/*.db; do
            if [ -f "$db_file" ]; then
              cutoff_timestamp=$(date -d "30 days ago" +%s)
              sqlite3 "$db_file" "DELETE FROM price_cache WHERE timestamp < $cutoff_timestamp;" 2>/dev/null || true
              sqlite3 "$db_file" "VACUUM;" 2>/dev/null || true
            fi
          done
          
          echo "Cache cleanup completed"
        '';
      };
    };

    systemd.timers.anthill-cache-cleanup = mkIf config.anthill.dataCollection.cache.enable {
      description = "ANTHILL Cache Cleanup Timer";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "daily";
        RandomizedDelaySec = "1h";
        Persistent = true;
      };
    };

    # Install required Python packages
    environment.systemPackages = with pkgs; [
      python3
      python3Packages.requests
      python3Packages.pandas
      python3Packages.numpy
      python3Packages.sqlite-utils
      sqlite
    ];

    # Network access for data collection
    networking.firewall.allowedTCPPorts = [
      8081  # Data collector API
    ];
  };
}
