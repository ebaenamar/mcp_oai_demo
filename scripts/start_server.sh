#!/bin/bash

# start_server.sh
# Enhanced startup script for gNB MCP Server with system validation

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to log messages with colors
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to run system validation
run_system_validation() {
    log_info "Running system validation..."
    
    if [[ -x "/app/scripts/test_system.sh" ]]; then
        if /app/scripts/test_system.sh; then
            log_success "System validation passed"
            return 0
        else
            log_error "System validation failed"
            return 1
        fi
    else
        log_warning "System validation script not found, skipping..."
        return 0
    fi
}

# Function to setup log rotation
setup_log_rotation() {
    log_info "Setting up log rotation..."
    
    # Create a simple cron job for log cleanup (if cron is available)
    if command -v crontab >/dev/null 2>&1; then
        # Add daily log cleanup at 2 AM
        (crontab -l 2>/dev/null || true; echo "0 2 * * * /app/scripts/cleanup_logs.sh") | crontab -
        log_success "Log rotation configured"
    else
        log_warning "Cron not available, manual log cleanup required"
    fi
}

# Function to check and create required directories
setup_directories() {
    log_info "Setting up directories..."
    
    local dirs=(
        "/app/logs"
        "${GNB_LOG_DIR:-/app/gnb-logs}"
        "${ACTION_LOG_DIR:-/app/logs}"
    )
    
    for dir in "${dirs[@]}"; do
        if [[ ! -d "$dir" ]]; then
            mkdir -p "$dir"
            log_info "Created directory: $dir"
        fi
    done
}

# Function to display startup information
show_startup_info() {
    log_info "=== gNB MCP Server Startup ==="
    log_info "Version: $(date '+%Y-%m-%d %H:%M:%S')"
    log_info "Port: ${PORT:-8000}"
    log_info "gNB Config: ${GNB_CONFIG_FILE:-gnb.sa.band78.51prb.usrpb200.conf}"
    log_info "Build Dir: ${GNB_BUILD_DIR:-/app/gnb-logs}"
    log_info "Restart Timeout: ${RESTART_TIMEOUT:-60}s"
    echo
}

# Function to start the MCP server
start_mcp_server() {
    log_info "Starting MCP server..."
    
    # Change to app directory
    cd /app
    
    # Start the server with proper error handling
    if python server.py; then
        log_success "MCP server started successfully"
    else
        log_error "Failed to start MCP server"
        exit 1
    fi
}

# Function to handle cleanup on exit
cleanup() {
    log_info "Shutting down gNB MCP Server..."
    
    # Kill any running gNB processes
    local pids=$(pgrep -f "nr-softmodem.*-O.*\.conf" 2>/dev/null || true)
    if [[ -n "$pids" ]]; then
        log_info "Stopping gNB processes: $pids"
        echo "$pids" | xargs -r kill -TERM 2>/dev/null || true
        sleep 3
        
        # Force kill if still running
        local remaining=$(pgrep -f "nr-softmodem.*-O.*\.conf" 2>/dev/null || true)
        if [[ -n "$remaining" ]]; then
            echo "$remaining" | xargs -r kill -KILL 2>/dev/null || true
        fi
    fi
    
    log_info "Cleanup completed"
}

# Main execution
main() {
    # Set up signal handlers
    trap cleanup EXIT INT TERM
    
    # Show startup information
    show_startup_info
    
    # Setup directories
    setup_directories
    
    # Run system validation (optional, can be disabled with SKIP_VALIDATION=true)
    if [[ "${SKIP_VALIDATION:-false}" != "true" ]]; then
        if ! run_system_validation; then
            log_error "System validation failed. Set SKIP_VALIDATION=true to bypass."
            exit 1
        fi
    else
        log_warning "System validation skipped"
    fi
    
    # Setup log rotation
    setup_log_rotation
    
    # Start the MCP server
    start_mcp_server
}

# Handle script interruption
trap 'log_error "Startup interrupted"; exit 130' INT TERM

# Run main function
main "$@"
