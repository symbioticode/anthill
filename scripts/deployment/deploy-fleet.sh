#!/usr/bin/env bash

# ============================================================================
# ANTHILL v1.2 - Fleet Deployment Script
# ============================================================================
# Version: 1.2.0-alpha1
# Author: ANTHILL Project Team
# Date: 2025-11-29
# Tags: deployment, nixos, fleet-management, automation
# 
# Description:
# Automated deployment script for ANTHILL fleet. Handles NixOS configuration
# deployment, service verification, and fleet coordination setup.
#
# Features:
# - Sequential scout deployment with validation
# - Service health checks and verification
# - Rollback capability on deployment failures
# - Progress reporting and logging
#
# Usage:
#   ./deploy-fleet.sh [scout-name]  # Deploy specific scout
#   ./deploy-fleet.sh --all         # Deploy entire fleet
#   ./deploy-fleet.sh --status      # Check fleet status
# ============================================================================

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
FLAKE_DIR="$PROJECT_ROOT"
LOG_FILE="/tmp/anthill-deploy-$(date +%Y%m%d_%H%M%S).log"

# Scout definitions
declare -A SCOUTS=(
    ["scout-01"]="coordinator"
    ["scout-02"]="data-collector" 
    ["scout-03"]="analyzer"
)

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
    
    case "$level" in
        ERROR)   echo -e "${RED}ERROR: $message${NC}" >&2 ;;
        SUCCESS) echo -e "${GREEN}SUCCESS: $message${NC}" ;;
        WARNING) echo -e "${YELLOW}WARNING: $message${NC}" ;;
        INFO)    echo -e "${BLUE}INFO: $message${NC}" ;;
    esac
}

usage() {
    cat << USAGE
ANTHILL v1.1 Fleet Deployment Script

Usage:
    $0 <scout-name>     Deploy specific scout (scout-01, scout-02, scout-03)
    $0 --all            Deploy entire fleet in order
    $0 --status         Check deployment status
    $0 --help           Show this help message

Examples:
    $0 scout-01         # Deploy coordinator scout
    $0 --all            # Deploy full fleet
    $0 --status         # Check fleet status

USAGE
}

check_prerequisites() {
    log "INFO" "Checking deployment prerequisites..."
    
    # Check if we're in a git repository with flakes
    if [ ! -f "$FLAKE_DIR/flake.nix" ]; then
        log "ERROR" "flake.nix not found in $FLAKE_DIR"
        exit 1
    fi
    
    # Check for required commands
    local required_commands=("nixos-rebuild" "git" "ssh")
    for cmd in "${required_commands[@]}"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            log "ERROR" "Required command '$cmd' not found"
            exit 1
        fi
    done
    
    # Check if flake is valid
    if ! nix flake show "$FLAKE_DIR" >/dev/null 2>&1; then
        log "ERROR" "Invalid flake configuration"
        exit 1
    fi
    
    log "SUCCESS" "Prerequisites check passed"
}

check_scout_connectivity() {
    local scout="$1"
    
    log "INFO" "Checking connectivity to $scout..."
    
    if ping -c 1 -W 5 "$scout" >/dev/null 2>&1; then
        log "SUCCESS" "Scout $scout is reachable"
        return 0
    else
        log "ERROR" "Scout $scout is not reachable"
        return 1
    fi
}

deploy_scout() {
    local scout="$1"
    local role="${SCOUTS[$scout]}"
    
    log "INFO" "Starting deployment of $scout (role: $role)"
    
    # Check connectivity
    if ! check_scout_connectivity "$scout"; then
        log "ERROR" "Cannot deploy $scout - connectivity check failed"
        return 1
    fi
    
    # Deploy configuration
    log "INFO" "Deploying NixOS configuration to $scout..."
    
    if nixos-rebuild switch \
        --flake "$FLAKE_DIR#$scout" \
        --target-host "$scout" \
        --use-remote-sudo \
        --log-format bar-with-logs 2>&1 | tee -a "$LOG_FILE"; then
        
        log "SUCCESS" "NixOS configuration deployed to $scout"
    else
        log "ERROR" "Failed to deploy NixOS configuration to $scout"
        return 1
    fi
    
    # Wait for services to start
    log "INFO" "Waiting for services to start on $scout..."
    sleep 30
    
    # Verify deployment
    if verify_scout_deployment "$scout"; then
        log "SUCCESS" "Scout $scout deployment completed successfully"
        return 0
    else
        log "ERROR" "Scout $scout deployment verification failed"
        return 1
    fi
}

verify_scout_deployment() {
    local scout="$1"
    local role="${SCOUTS[$scout]}"
    
    log "INFO" "Verifying deployment of $scout..."
    
    # Check basic system status
    if ! ssh -o ConnectTimeout=10 "$scout" "systemctl is-system-running --wait" 2>/dev/null; then
        log "WARNING" "System on $scout may not be fully ready"
    fi
    
    # Check ANTHILL base service
    if ssh -o ConnectTimeout=10 "$scout" "systemctl is-active anthill-status" >/dev/null 2>&1; then
        log "SUCCESS" "ANTHILL base services active on $scout"
    else
        log "ERROR" "ANTHILL base services not active on $scout"
        return 1
    fi
    
    # Role-specific verification
    case "$role" in
        "coordinator")
            verify_coordinator "$scout"
            ;;
        "data-collector")
            verify_data_collector "$scout"
            ;;
        "analyzer")
            verify_analyzer "$scout"
            ;;
        *)
            log "WARNING" "Unknown role $role for scout $scout"
            ;;
    esac
}

verify_coordinator() {
    local scout="$1"
    
    log "INFO" "Verifying coordinator services on $scout..."
    
    # Check PostgreSQL
    if ssh -o ConnectTimeout=10 "$scout" "systemctl is-active postgresql" >/dev/null 2>&1; then
        log "SUCCESS" "PostgreSQL active on $scout"
    else
        log "ERROR" "PostgreSQL not active on $scout"
        return 1
    fi
    
    # Check web interface container
    if ssh -o ConnectTimeout=10 "$scout" "machinectl list anthill-web" >/dev/null 2>&1; then
        log "SUCCESS" "Web interface container running on $scout"
    else
        log "WARNING" "Web interface container not found on $scout"
    fi
    
    # Check database connectivity
    if ssh -o ConnectTimeout=10 "$scout" "sudo -u postgres psql -d anthill_db -c 'SELECT version();'" >/dev/null 2>&1; then
        log "SUCCESS" "Database connectivity verified on $scout"
    else
        log "ERROR" "Database connectivity failed on $scout"
        return 1
    fi
}

verify_data_collector() {
    local scout="$1"
    
    log "INFO" "Verifying data collector services on $scout..."
    
    # Check data collection services
    if ssh -o ConnectTimeout=10 "$scout" "systemctl is-active anthill-yahoo-collector" >/dev/null 2>&1; then
        log "SUCCESS" "Yahoo collector active on $scout"
    else
        log "WARNING" "Yahoo collector not active on $scout"
    fi
    
    # Check cache directory
    if ssh -o ConnectTimeout=10 "$scout" "test -d /var/cache/anthill" >/dev/null 2>&1; then
        log "SUCCESS" "Cache directory exists on $scout"
    else
        log "WARNING" "Cache directory missing on $scout"
    fi
}

verify_analyzer() {
    local scout="$1"
    
    log "INFO" "Verifying analyzer services on $scout..."
    
    # Check analysis services
    if ssh -o ConnectTimeout=10 "$scout" "systemctl is-active anthill-correlation-analyzer" >/dev/null 2>&1; then
        log "SUCCESS" "Correlation analyzer active on $scout"
    else
        log "WARNING" "Correlation analyzer not active on $scout"
    fi
    
    # Check computation workspace
    if ssh -o ConnectTimeout=10 "$scout" "test -d /var/lib/anthill-compute" >/dev/null 2>&1; then
        log "SUCCESS" "Computation workspace exists on $scout"
    else
        log "WARNING" "Computation workspace missing on $scout"
    fi
}

deploy_fleet() {
    log "INFO" "Starting ANTHILL fleet deployment"
    
    local deployment_order=("scout-01" "scout-02" "scout-03")
    local failed_scouts=()
    
    for scout in "${deployment_order[@]}"; do
        if deploy_scout "$scout"; then
            log "SUCCESS" "Scout $scout deployed successfully"
        else
            log "ERROR" "Scout $scout deployment failed"
            failed_scouts+=("$scout")
        fi
        
        # Brief pause between deployments
        sleep 10
    done
    
    if [ ${#failed_scouts[@]} -eq 0 ]; then
        log "SUCCESS" "Fleet deployment completed successfully"
        show_fleet_status
        return 0
    else
        log "ERROR" "Fleet deployment completed with failures: ${failed_scouts[*]}"
        return 1
    fi
}

show_fleet_status() {
    log "INFO" "Fleet Status Summary"
    echo
    printf "%-12s %-15s %-10s %-15s\n" "Scout" "Role" "Status" "Services"
    echo "----------------------------------------------------------------"
    
    for scout in "${!SCOUTS[@]}"; do
        local role="${SCOUTS[$scout]}"
        local status="Unknown"
        local services="Unknown"
        
        if ping -c 1 -W 5 "$scout" >/dev/null 2>&1; then
            status="Online"
            services=$(ssh -o ConnectTimeout=5 "$scout" \
                "systemctl list-units --state=active 'anthill-*' --no-legend | wc -l" 2>/dev/null || echo "?")
        else
            status="Offline"
            services="N/A"
        fi
        
        printf "%-12s %-15s %-10s %-15s\n" "$scout" "$role" "$status" "$services"
    done
    echo
}

rollback_scout() {
    local scout="$1"
    
    log "INFO" "Rolling back $scout to previous configuration..."
    
    if ssh -o ConnectTimeout=10 "$scout" "sudo nixos-rebuild switch --rollback" 2>&1 | tee -a "$LOG_FILE"; then
        log "SUCCESS" "Rollback completed for $scout"
        return 0
    else
        log "ERROR" "Rollback failed for $scout"
        return 1
    fi
}

main() {
    local action="${1:-}"
    
    case "$action" in
        --help|-h)
            usage
            exit 0
            ;;
        --status)
            show_fleet_status
            exit 0
            ;;
        --all)
            check_prerequisites
            deploy_fleet
            ;;
        scout-*)
            if [[ -n "${SCOUTS[$action]:-}" ]]; then
                check_prerequisites
                deploy_scout "$action"
            else
                log "ERROR" "Unknown scout: $action"
                usage
                exit 1
            fi
            ;;
        "")
            log "ERROR" "No action specified"
            usage
            exit 1
            ;;
        *)
            log "ERROR" "Unknown action: $action"
            usage
            exit 1
            ;;
    esac
}

# Handle script interruption
trap 'log "WARNING" "Deployment interrupted by user"; exit 130' INT TERM

# Run main function
main "$@"
