# OpenAirInterface gNB MCP Server - Fixed Version

This repository contains a Model Context Protocol (MCP) server for managing OpenAirInterface gNB operations with improved reliability and error handling.

## 🔧 Fixes Applied

This version includes several critical fixes to resolve gNB restart failures:

### 1. **Sudo Permission Issues**
- ✅ Added passwordless sudo configuration in Dockerfile
- ✅ Configured `Defaults !requiretty` for non-interactive execution

### 2. **Process Management Improvements**
- ✅ Enhanced process detection with specific pattern matching (`nr-softmodem.*-O.*\.conf`)
- ✅ Implemented proper graceful shutdown with configurable timeouts
- ✅ Added comprehensive process verification before restart

### 3. **Configuration and Validation**
- ✅ Improved configuration file validation
- ✅ Enhanced executable path handling (removed relative path issues)
- ✅ Added hardware detection (USRP devices)

### 4. **Timeout and Reliability**
- ✅ Increased restart timeout from 30s to 60s
- ✅ Extended process startup validation from 3s to 10s
- ✅ Added system cleanup delays

### 5. **Logging and Debugging**
- ✅ Enhanced logging with timestamps and detailed error reporting
- ✅ Added log file analysis for startup errors
- ✅ Improved hardware and system status reporting

### 6. **Docker Configuration**
- ✅ Added host network mode for better USRP access
- ✅ Configured USB device mounting for USRP hardware
- ✅ Improved environment variable management

## 🚀 Quick Start

### Prerequisites
- Docker and Docker Compose
- OpenAirInterface 5G installation
- USRP hardware (optional for testing)

### Installation

1. **Clone the repository:**
   ```bash
   git clone https://github.com/Ankita-Mandal/mcp-gnb-server.git
   cd mcp-gnb-server
   ```

2. **Update paths in docker-compose.yml:**
   Edit the volume mounts to match your OpenAirInterface installation:
   ```yaml
   volumes:
     # Update these paths to match your system:
     - /path/to/your/openairinterface5g/cmake_targets/ran_build/build:/app/gnb-logs
     - /path/to/your/openairinterface5g/ci-scripts/conf_files:/app/oai-files
     - /path/to/your/openairinterface5g/doc:/app/oai-docs
   ```

3. **Build and run:**
   ```bash
   docker-compose up --build
   ```

### Alternative: Local Development
Use the provided `docker-compose.local.yml` for local development:
```bash
docker-compose -f docker-compose.local.yml up --build
```

## 🛠️ Available Tools

The MCP server provides the following tools:

### Configuration Management
- `update_gnb_bandwidth(bandwidth)` - Update gNB bandwidth (10MHz/20MHz)
- `update_gnb_mcs(dl_mcs, ul_mcs)` - Update MCS parameters
- `get_gnb_config()` - Retrieve current gNB configuration

### Operations
- `restart_gnb()` - **IMPROVED** Restart gNB with enhanced reliability
- `get_gnb_logs(lines)` - Retrieve gNB log files

## 🔍 Troubleshooting

### Common Issues and Solutions

#### 1. **gNB Restart Fails**
**Symptoms:** Process fails to start or crashes immediately
**Solutions:**
- Check USRP connection: `docker exec -it gnb-mcp-server lsusb`
- Verify configuration file: `docker exec -it gnb-mcp-server ls -la /app/oai-files/`
- Check logs: `docker logs gnb-mcp-server`

#### 2. **Permission Denied Errors**
**Symptoms:** Sudo permission errors in logs
**Solutions:**
- Ensure container runs with `privileged: true`
- Verify sudo configuration is applied in Dockerfile

#### 3. **Process Detection Issues**
**Symptoms:** "gNB processes still running" errors
**Solutions:**
- The improved script now uses specific pattern matching
- Increased timeouts should resolve timing issues
- Check for zombie processes: `docker exec -it gnb-mcp-server ps aux | grep nr-softmodem`

#### 4. **Hardware Access Issues**
**Symptoms:** USRP not detected or connection errors
**Solutions:**
- Verify USB device mounting in docker-compose.yml
- Check host network mode is enabled
- Ensure USRP drivers are installed on host system

### Debug Commands

```bash
# Check container logs
docker logs gnb-mcp-server

# Access container shell
docker exec -it gnb-mcp-server bash

# Test restart script manually
docker exec -it gnb-mcp-server /app/scripts/restart_gnb.sh

# Check USRP devices
docker exec -it gnb-mcp-server lsusb | grep -i ettus

# Monitor gNB processes
docker exec -it gnb-mcp-server ps aux | grep nr-softmodem
```

## 📋 Environment Variables

Key environment variables for configuration:

```yaml
# Timeouts and behavior
RESTART_TIMEOUT=60          # Graceful shutdown timeout (seconds)
GAIN_VALUE=3               # RF gain value
USRP_TX_THREAD_CONFIG=1    # USRP TX thread configuration

# File paths
GNB_CONFIG_FILE=gnb.sa.band78.51prb.usrpb200.conf
GNB_EXECUTABLE=nr-softmodem
GNB_BUILD_DIR=/app/gnb-logs
OAI_CONF_DIR=/app/oai-files
```

## 🔄 What's Fixed

### Before (Issues):
- ❌ Sudo permission failures
- ❌ Process detection missed running instances
- ❌ Short timeouts caused premature failures
- ❌ Poor error reporting and debugging
- ❌ Hardware access issues with USRP

### After (Fixed):
- ✅ Passwordless sudo configured properly
- ✅ Robust process detection with specific patterns
- ✅ Extended timeouts for reliable operation
- ✅ Comprehensive logging and error analysis
- ✅ Proper hardware device mounting and access

## 📞 Support

If you encounter issues:

1. Check the troubleshooting section above
2. Review container logs: `docker logs gnb-mcp-server`
3. Test the restart script manually
4. Verify your OpenAirInterface installation paths
5. Ensure USRP hardware is properly connected

## 🤝 Contributing

When contributing:
1. Test all changes with actual hardware when possible
2. Update documentation for any new environment variables
3. Follow the existing logging patterns
4. Ensure backward compatibility with existing configurations