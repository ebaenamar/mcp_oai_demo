#!/bin/bash

# cleanup_logs.sh
# Log cleanup script for gNB MCP Server
# Removes old log files to prevent disk space issues

set -e

# Configuration
MAX_LOG_AGE_DAYS=${MAX_LOG_AGE_DAYS:-7}  # Keep logs for 7 days by default
MAX_LOG_SIZE_MB=${MAX_LOG_SIZE_MB:-1000}  # Keep max 1GB of logs
LOG_DIR=${GNB_LOG_DIR:-"/app/gnb-logs"}
ACTION_LOG_DIR=${ACTION_LOG_DIR:-"/app/logs"}

# Function to log messages with timestamp
log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

# Function to cleanup old gNB logs
cleanup_gnb_logs() {
    log_message "Cleaning up gNB logs in $LOG_DIR"
    
    if [[ ! -d "$LOG_DIR" ]]; then
        log_message "WARNING: gNB log directory not found: $LOG_DIR"
        return 0
    fi
    
    # Find and remove log files older than MAX_LOG_AGE_DAYS
    local old_files=$(find "$LOG_DIR" -name "gnb_*.log" -type f -mtime +$MAX_LOG_AGE_DAYS 2>/dev/null || true)
    
    if [[ -n "$old_files" ]]; then
        log_message "Removing old gNB log files (older than $MAX_LOG_AGE_DAYS days):"
        echo "$old_files" | while read -r file; do
            if [[ -f "$file" ]]; then
                log_message "  Removing: $(basename "$file")"
                rm -f "$file"
            fi
        done
    else
        log_message "No old gNB log files to remove"
    fi
}

# Function to cleanup action logs
cleanup_action_logs() {
    log_message "Cleaning up action logs in $ACTION_LOG_DIR"
    
    if [[ ! -d "$ACTION_LOG_DIR" ]]; then
        log_message "WARNING: Action log directory not found: $ACTION_LOG_DIR"
        return 0
    fi
    
    # Find and remove log files older than MAX_LOG_AGE_DAYS
    local old_files=$(find "$ACTION_LOG_DIR" -name "*.log" -type f -mtime +$MAX_LOG_AGE_DAYS 2>/dev/null || true)
    
    if [[ -n "$old_files" ]]; then
        log_message "Removing old action log files (older than $MAX_LOG_AGE_DAYS days):"
        echo "$old_files" | while read -r file; do
            if [[ -f "$file" ]]; then
                log_message "  Removing: $(basename "$file")"
                rm -f "$file"
            fi
        done
    else
        log_message "No old action log files to remove"
    fi
}

# Function to check total log size and remove oldest if needed
check_log_size() {
    log_message "Checking total log size limit ($MAX_LOG_SIZE_MB MB)"
    
    if [[ ! -d "$LOG_DIR" ]]; then
        return 0
    fi
    
    # Calculate total size in MB
    local total_size_kb=$(du -sk "$LOG_DIR" 2>/dev/null | cut -f1 || echo "0")
    local total_size_mb=$((total_size_kb / 1024))
    
    log_message "Current log directory size: ${total_size_mb} MB"
    
    if [[ $total_size_mb -gt $MAX_LOG_SIZE_MB ]]; then
        log_message "Log size exceeds limit, removing oldest files..."
        
        # Remove oldest log files until under limit
        while [[ $total_size_mb -gt $MAX_LOG_SIZE_MB ]]; do
            local oldest_file=$(find "$LOG_DIR" -name "gnb_*.log" -type f -printf '%T@ %p\n' 2>/dev/null | sort -n | head -1 | cut -d' ' -f2- || true)
            
            if [[ -n "$oldest_file" ]] && [[ -f "$oldest_file" ]]; then
                log_message "  Removing oldest file: $(basename "$oldest_file")"
                rm -f "$oldest_file"
                
                # Recalculate size
                total_size_kb=$(du -sk "$LOG_DIR" 2>/dev/null | cut -f1 || echo "0")
                total_size_mb=$((total_size_kb / 1024))
            else
                log_message "No more log files to remove"
                break
            fi
        done
        
        log_message "Final log directory size: ${total_size_mb} MB"
    else
        log_message "Log size is within limits"
    fi
}

# Function to compress old logs (optional)
compress_old_logs() {
    log_message "Compressing logs older than 1 day"
    
    if [[ ! -d "$LOG_DIR" ]]; then
        return 0
    fi
    
    # Find log files older than 1 day that aren't compressed
    local old_logs=$(find "$LOG_DIR" -name "gnb_*.log" -type f -mtime +1 ! -name "*.gz" 2>/dev/null || true)
    
    if [[ -n "$old_logs" ]]; then
        echo "$old_logs" | while read -r file; do
            if [[ -f "$file" ]] && command -v gzip >/dev/null 2>&1; then
                log_message "  Compressing: $(basename "$file")"
                gzip "$file"
            fi
        done
    else
        log_message "No logs to compress"
    fi
}

# Function to show log statistics
show_log_stats() {
    log_message "=== Log Statistics ==="
    
    if [[ -d "$LOG_DIR" ]]; then
        local gnb_log_count=$(find "$LOG_DIR" -name "gnb_*.log*" -type f 2>/dev/null | wc -l || echo "0")
        local gnb_log_size_kb=$(du -sk "$LOG_DIR" 2>/dev/null | cut -f1 || echo "0")
        local gnb_log_size_mb=$((gnb_log_size_kb / 1024))
        
        log_message "gNB logs: $gnb_log_count files, ${gnb_log_size_mb} MB"
    fi
    
    if [[ -d "$ACTION_LOG_DIR" ]]; then
        local action_log_count=$(find "$ACTION_LOG_DIR" -name "*.log*" -type f 2>/dev/null | wc -l || echo "0")
        local action_log_size_kb=$(du -sk "$ACTION_LOG_DIR" 2>/dev/null | cut -f1 || echo "0")
        local action_log_size_mb=$((action_log_size_kb / 1024))
        
        log_message "Action logs: $action_log_count files, ${action_log_size_mb} MB"
    fi
}

# Main execution
main() {
    log_message "=== gNB Log Cleanup Started ==="
    log_message "Configuration:"
    log_message "  Max age: $MAX_LOG_AGE_DAYS days"
    log_message "  Max size: $MAX_LOG_SIZE_MB MB"
    log_message "  gNB log dir: $LOG_DIR"
    log_message "  Action log dir: $ACTION_LOG_DIR"
    
    # Show initial statistics
    show_log_stats
    
    # Perform cleanup
    cleanup_gnb_logs
    cleanup_action_logs
    check_log_size
    
    # Optionally compress old logs
    if [[ "${COMPRESS_LOGS:-false}" == "true" ]]; then
        compress_old_logs
    fi
    
    # Show final statistics
    show_log_stats
    
    log_message "=== gNB Log Cleanup Completed ==="
}

# Handle script interruption
trap 'log_message "Cleanup interrupted"; exit 130' INT TERM

# Run main function
main "$@"
