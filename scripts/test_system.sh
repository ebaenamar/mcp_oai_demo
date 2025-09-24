#!/bin/bash

# test_system.sh
# System validation and testing script for gNB MCP Server
# This script validates the environment and tests key functionality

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

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Test counter
TESTS_PASSED=0
TESTS_FAILED=0

# Function to run a test
run_test() {
    local test_name="$1"
    local test_command="$2"
    
    log_info "Testing: $test_name"
    
    if eval "$test_command"; then
        log_success "✓ $test_name"
        ((TESTS_PASSED++))
        return 0
    else
        log_error "✗ $test_name"
        ((TESTS_FAILED++))
        return 1
    fi
}

# Main testing function
main() {
    log_info "=== gNB MCP Server System Validation ==="
    echo
    
    # Test 1: Check required environment variables
    run_test "Environment Variables" '
        [[ -n "$GNB_BUILD_DIR" ]] && 
        [[ -n "$GNB_CONFIG_FILE" ]] && 
        [[ -n "$GNB_EXECUTABLE" ]] && 
        [[ -n "$GAIN_VALUE" ]]
    '
    
    # Test 2: Check directory structure
    run_test "Directory Structure" '
        [[ -d "/app" ]] && 
        [[ -d "/app/scripts" ]] && 
        [[ -d "/app/logs" ]]
    '
    
    # Test 3: Check script permissions
    run_test "Script Permissions" '
        [[ -x "/app/scripts/restart_gnb.sh" ]] && 
        [[ -x "/app/scripts/get_gnb_config.sh" ]]
    '
    
    # Test 4: Check sudo access
    run_test "Sudo Access" 'sudo -n true 2>/dev/null'
    
    # Test 5: Check for required commands
    run_test "Required Commands" '
        command_exists "pgrep" && 
        command_exists "kill" && 
        command_exists "nohup" && 
        command_exists "grep"
    '
    
    # Test 6: Check Python and MCP server
    run_test "Python Environment" '
        command_exists "python" && 
        python -c "import fastmcp, httpx" 2>/dev/null
    '
    
    # Test 7: Check mounted volumes (if paths exist)
    if [[ -n "$OAI_CONF_DIR" ]]; then
        run_test "OAI Configuration Directory" "[[ -d \"$OAI_CONF_DIR\" ]]"
    fi
    
    if [[ -n "$GNB_BUILD_DIR" ]]; then
        run_test "gNB Build Directory" "[[ -d \"$GNB_BUILD_DIR\" ]]"
    fi
    
    # Test 8: Check configuration file
    if [[ -n "$OAI_CONF_DIR" ]] && [[ -n "$GNB_CONFIG_FILE" ]]; then
        run_test "gNB Configuration File" "[[ -f \"$OAI_CONF_DIR/$GNB_CONFIG_FILE\" ]]"
    fi
    
    # Test 9: Check gNB executable
    if [[ -n "$GNB_BUILD_DIR" ]] && [[ -n "$GNB_EXECUTABLE" ]]; then
        run_test "gNB Executable" "[[ -f \"$GNB_BUILD_DIR/$GNB_EXECUTABLE\" ]] && [[ -x \"$GNB_BUILD_DIR/$GNB_EXECUTABLE\" ]]"
    fi
    
    # Test 10: Check USRP devices (optional)
    if command_exists "lsusb"; then
        log_info "Testing: USRP Hardware Detection"
        usrp_devices=$(lsusb | grep -i "ettus\|usrp" || true)
        if [[ -n "$usrp_devices" ]]; then
            log_success "✓ USRP Hardware Detection: Found devices"
            echo "  $usrp_devices"
            ((TESTS_PASSED++))
        else
            log_warning "⚠ USRP Hardware Detection: No USRP devices found"
            log_warning "  This is OK if testing without hardware"
        fi
    fi
    
    # Test 11: Check memory and system resources
    run_test "System Resources" '
        [[ $(free | awk "/^Mem:/{print \$2}") -gt 1000000 ]]  # At least 1GB RAM
    '
    
    # Test 12: Test restart script syntax
    run_test "Restart Script Syntax" 'bash -n /app/scripts/restart_gnb.sh'
    
    # Test 13: Test config script syntax  
    run_test "Config Script Syntax" 'bash -n /app/scripts/get_gnb_config.sh'
    
    echo
    log_info "=== Test Summary ==="
    log_success "Tests Passed: $TESTS_PASSED"
    if [[ $TESTS_FAILED -gt 0 ]]; then
        log_error "Tests Failed: $TESTS_FAILED"
        echo
        log_error "Some tests failed. Please check the configuration and fix issues before proceeding."
        exit 1
    else
        log_success "All tests passed! System is ready for gNB operations."
        echo
        log_info "You can now:"
        log_info "  1. Start the MCP server: python /app/server.py"
        log_info "  2. Test gNB restart: /app/scripts/restart_gnb.sh"
        log_info "  3. Check gNB config: /app/scripts/get_gnb_config.sh"
    fi
}

# Handle script interruption
trap 'log_error "Test interrupted"; exit 130' INT TERM

# Run main function
main "$@"
