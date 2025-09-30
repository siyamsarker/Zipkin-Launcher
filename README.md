# 🔍 Zipkin Launcher

[![Docker](https://img.shields.io/badge/Docker-Ready-blue?logo=docker)](https://www.docker.com/)
[![Zipkin](https://img.shields.io/badge/Zipkin-3.5-orange?logo=zipkin)](https://zipkin.io/)
[![Elasticsearch](https://img.shields.io/badge/Elasticsearch-8.15-yellow?logo=elasticsearch)](https://www.elastic.co/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
![Platform](https://img.shields.io/badge/Platform-Linux%20%7C%20macOS-lightgrey)

> **A production-ready, one-click Docker deployment for Zipkin distributed tracing with Elasticsearch backend**

Simplify your distributed tracing setup with automated deployment, optimized configuration, and comprehensive management tools. Perfect for development, testing, and production environments.

## ✨ Key Features

- 🚀 **One-command deployment** - Get running in under 5 minutes
- 🔧 **Zero configuration** - Optimized defaults for most use cases  
- 🐳 **Docker-native** - Containerized with proper resource limits
- 📊 **Production-ready** - Health checks, persistent storage, auto-restart
- 🛡️ **Secure by default** - Network isolation and proper permissions
- 🔄 **Easy management** - Start, stop, update, and monitor with simple commands
- 📈 **Resource optimized** - Tuned for 4 CPU / 8GB RAM servers
- 🌐 **Cross-platform** - Works on Linux and macOS

## 🚀 Quick Start

```bash
# 1. Make the script executable
chmod +x deploy.sh

# 2. Install and start everything
./deploy.sh install
./deploy.sh start

# 3. Open Zipkin UI
open http://localhost:9411
```

That's it! Zipkin is now running with Elasticsearch backend. 🎉

## 📋 Table of Contents

- [Quick Start](#-quick-start)
- [Prerequisites](#-prerequisites)
- [Installation](#-installation)
- [Usage](#-usage)
- [Configuration](#%EF%B8%8F-configuration)
- [Monitoring](#-monitoring)
- [Troubleshooting](#-troubleshooting)
- [Architecture](#%EF%B8%8F-architecture)
- [Security](#%EF%B8%8F-security)
- [Performance](#-performance)
- [Backup & Recovery](#-backup--recovery)
- [Contributing](#-contributing)
- [Support](#-support)

## 🎯 Prerequisites

**System Requirements:**

- **CPU:** 4 cores minimum (recommended: 8 cores)
- **RAM:** 8 GB minimum (recommended: 16 GB)
- **Storage:** 50 GB free space for persistent data
- **OS:** Linux (Ubuntu 20+, CentOS 8+, RHEL 8+) or macOS 11+

**Network Requirements:**

- Port 9411 (Zipkin UI) - required
- Internet access for Docker image downloads

**Auto-installed Dependencies:**

- Docker Engine (latest stable)
- Docker Compose (v2+)
- Required system packages

## 📦 Installation

### Option 1: Automated Installation (Recommended)

```bash
# Download the project
git clone <repository-url>
cd zipkin-launcher

# One-command setup
chmod +x deploy.sh
./deploy.sh install
./deploy.sh start
```

### Option 2: Manual Steps

```bash
# 1. Install Docker (if needed)
# Visit: https://docs.docker.com/get-docker/

# 2. Setup and start Zipkin
./deploy.sh install
./deploy.sh start
```

## 🎮 Usage

### Essential Commands

```bash
# 🚀 Service Management
./deploy.sh start        # Start all services
./deploy.sh stop         # Stop all services  
./deploy.sh restart      # Restart everything
./deploy.sh status       # Check health status

# 📊 Monitoring & Logs
./deploy.sh logs         # View real-time logs

# 🔄 Maintenance
./deploy.sh update       # Update to latest versions
./deploy.sh remove       # Complete cleanup (⚠️ destructive)
./deploy.sh help         # Show all commands
```

### Accessing Your Services

| Service | URL | Purpose |
|---------|-----|---------|
| **Zipkin UI** | [http://localhost:9411](http://localhost:9411) | Main dashboard & trace search |
| **Zipkin API** | [http://localhost:9411/api/v2](http://localhost:9411/api/v2) | REST API for integrations |
| **Health Check** | [http://localhost:9411/health](http://localhost:9411/health) | Service health status |

### Example Workflow

```bash
# Check everything is running
./deploy.sh status

# Send a test trace (using curl)
curl -X POST http://localhost:9411/api/v2/spans \
  -H 'Content-Type: application/json' \
  -d '[{
    "traceId": "1234567890abcdef",
    "id": "1234567890abcdef", 
    "name": "test-span",
    "timestamp": 1000000,
    "duration": 500000
  }]'

# View the trace in UI
open http://localhost:9411
```

## ⚙️ Configuration

### Default Resource Allocation

```yaml
# Optimized for 8GB RAM servers
Elasticsearch: 
  Memory: 2.5GB (JVM: 2GB + System: 0.5GB)
  CPU: 2 cores max, 1 core reserved

Zipkin:
  Memory: 2GB (JVM: 1.5GB + System: 0.5GB)  
  CPU: 1.5 cores max, 0.5 core reserved

System Reserved: 3.5GB RAM, 0.5 CPU cores
```

### Persistent Storage

```bash
# Data locations on host system
/data/elasticsearch/     # All trace data (persistent)
/data/zipkin-temp/      # Temporary files & cache
```

### Environment Customization

Edit `docker-compose.yml` to customize:

```yaml
# Elasticsearch JVM heap size
ES_JAVA_OPTS: "-Xms1g -Xmx2g"

# Zipkin JVM settings  
JAVA_OPTS: "-Xms512m -Xmx1536m -XX:+UseG1GC"

# Query timeout (adjust for large datasets)
ZIPKIN_QUERY_TIMEOUT: "11s"
```

## 📊 Monitoring

### Health Monitoring

```bash
# Comprehensive health check
./deploy.sh status

# Resource monitoring
docker stats zipkin-server zipkin-elasticsearch
```

### Log Analysis

```bash
# Real-time logs from all services
./deploy.sh logs

# Service-specific logs
docker compose logs zipkin
docker compose logs elasticsearch

# Filter logs
docker compose logs zipkin | grep ERROR
docker compose logs elasticsearch | grep WARN
```

### Performance Metrics

```bash
# Container resource usage
docker stats --no-stream

# System resources
free -h && df -h /data
```

## 🔧 Troubleshooting

### Quick Diagnostics

```bash
# Run comprehensive diagnostics
./deploy.sh status

# Check system resources
free -h
df -h /data
docker system df
```

### Common Issues & Solutions

#### ❌ Elasticsearch won't start

```bash
# Check memory settings
./deploy.sh logs | grep elasticsearch

# Fix vm.max_map_count (most common issue)
sudo sysctl -w vm.max_map_count=262144

# Check disk space
df -h /data
```

#### ❌ Permission denied errors

```bash
# Fix data directory permissions
sudo chown -R 1000:1000 /data/elasticsearch
sudo chmod -R 755 /data
```

#### ❌ Port conflicts

```bash
# Check what's using the port
sudo lsof -i :9411

# Stop conflicting service
sudo systemctl stop <service-name>
```

#### ❌ Out of memory

```bash
# Check available memory
free -h

# Reduce JVM heap in docker-compose.yml
# ES_JAVA_OPTS: "-Xms512m -Xmx1g"
# JAVA_OPTS: "-Xms256m -Xmx1g"
```

### Reset Everything

```bash
# Complete reset (⚠️ destroys all data)
./deploy.sh remove
./deploy.sh install  
./deploy.sh start
```

## 🏗️ Architecture

### System Overview

```mermaid
graph TB
    A[Your Applications] -->|Traces| B[Zipkin Server]
    B -->|Store| C[Elasticsearch]
    B -->|Query| C
    D[Web Browser] -->|HTTP| B
    E[Data Volume] -->|Persist| C
    
    subgraph "Docker Network"
        B
        C
    end
```

### Component Details

| Component | Version | Purpose | Resources |
|-----------|---------|---------|-----------|
| **Zipkin Server** | 3.5 | Trace collection & UI | 2GB RAM, 1.5 CPU |
| **Elasticsearch** | 8.15.x | Trace storage & search | 2.5GB RAM, 2 CPU |
| **Docker Network** | bridge | Service isolation | Custom subnet |

### Data Flow

1. **Applications** → Send traces via HTTP/gRPC → **Zipkin Server**
2. **Zipkin Server** → Processes & stores → **Elasticsearch**  
3. **Web UI** → Query traces → **Zipkin Server** → **Elasticsearch**
4. **Elasticsearch** → Persists data → **Host filesystem** (`/data`)

## �️ Security

### Security Features

- ✅ **Network isolation** with Docker bridge network
- ✅ **No external authentication** (internal use)
- ✅ **Controlled port exposure** (only necessary ports)
- ✅ **Filesystem permissions** properly configured
- ✅ **Container user security** (non-root execution)

### Production Hardening

```bash
# 1. Enable firewall
sudo ufw enable
sudo ufw allow 9411/tcp    # Zipkin UI only
# Don't expose port 9200 externally

# 2. Use reverse proxy for HTTPS
# Configure nginx/Apache with SSL certificates

# 3. Regular updates
./deploy.sh update

# 4. Monitor logs for issues
./deploy.sh logs | grep -i error
```

### Security Checklist

- [ ] Firewall configured (only port 9411 exposed)
- [ ] SSL/TLS termination at reverse proxy
- [ ] Regular security updates applied
- [ ] Access logs monitored
- [ ] Backup strategy implemented
- [ ] Network access restricted to trusted sources

## ⚡ Performance

### Resource Optimization

**Default Configuration (8GB RAM server):**

```yaml
Elasticsearch:
  JVM Heap: 2GB (25% of total RAM)
  System Memory: 0.5GB
  CPU Cores: 2 (burst), 1 (reserved)

Zipkin:
  JVM Heap: 1.5GB (18% of total RAM)  
  System Memory: 0.5GB
  CPU Cores: 1.5 (burst), 0.5 (reserved)

Host System:
  Available: 4GB RAM, 0.5 CPU cores
```

### Performance Tuning

```bash
# For high-throughput environments, adjust JVM settings
# Edit docker-compose.yml:

# Elasticsearch (increase heap for large datasets)
ES_JAVA_OPTS: "-Xms2g -Xmx4g -XX:+UseG1GC"

# Zipkin (optimize for trace ingestion)
JAVA_OPTS: "-Xms1g -Xmx2g -XX:+UseG1GC -XX:+UseStringDeduplication"

# Adjust query timeout for large trace searches
ZIPKIN_QUERY_TIMEOUT: "30s"
```

### Monitoring Performance

```bash
# Real-time resource usage
docker stats --no-stream zipkin-server zipkin-elasticsearch

# Service health
./deploy.sh status
```

## 💾 Backup & Recovery

### Automated Backup

```bash
# Create backup script
cat > backup-zipkin.sh << 'EOF'
#!/bin/bash
BACKUP_DIR="/backup/zipkin"
DATE=$(date +%Y%m%d_%H%M%S)
mkdir -p $BACKUP_DIR

# Stop services
./deploy.sh stop

# Backup data
sudo tar -czf $BACKUP_DIR/zipkin-data-$DATE.tar.gz /data/elasticsearch

# Backup configuration
tar -czf $BACKUP_DIR/zipkin-config-$DATE.tar.gz *.yml *.sh

# Restart services
./deploy.sh start

# Cleanup old backups (keep 7 days)
find $BACKUP_DIR -name "*.tar.gz" -mtime +7 -delete
EOF

chmod +x backup-zipkin.sh

# Schedule daily backups
echo "0 2 * * * ./backup-zipkin.sh" | crontab -
```

### Recovery Process

```bash
# 1. Stop services
./deploy.sh stop

# 2. Restore data
sudo rm -rf /data/elasticsearch/*
sudo tar -xzf backup-file.tar.gz -C /

# 3. Fix permissions
sudo chown -R 1000:1000 /data/elasticsearch

# 4. Start services
./deploy.sh start
```

## 🤝 Contributing

We welcome contributions! Here's how to get started:

### Development Setup

```bash
# Fork and clone the repository
cd zipkin-launcher

# Make your changes and test
./deploy.sh install
./deploy.sh start
./deploy.sh status
```

### Guidelines

- **Code style:** Follow shellcheck recommendations
- **Testing:** Test on multiple platforms (Ubuntu, CentOS, macOS)
- **Documentation:** Update README for any changes
- **Commits:** Use conventional commit format

### Submitting Changes

1. Create a feature branch: `git checkout -b feature/your-feature`
2. Make your changes and test thoroughly
3. Update documentation if needed
4. Submit a pull request with clear description

## 🆘 Support

### Getting Help

1. **Check troubleshooting section** above
2. **Review logs:** `./deploy.sh logs`
3. **Verify status:** `./deploy.sh status`
4. **Search existing issues** on GitHub
5. **Create new issue** with:
   - OS version and specs
   - Docker version
   - Complete error logs
   - Steps to reproduce

### Useful Debug Commands

```bash
# System information
uname -a
docker --version
docker compose version
free -h
df -h /data

# Service diagnostics
./deploy.sh status
docker compose ps
docker compose logs --tail=50
```

### Community

- 📝 **Documentation:** This README and inline code comments
- 🐛 **Issues:** GitHub Issues for bug reports
- 💡 **Feature Requests:** GitHub Discussions
- 🤝 **Community Support:** GitHub Discussions Q&A

---

## 📚 Quick Reference

### Commands

| Command | Description |
|---------|-------------|
| `./deploy.sh install` | Complete installation |
| `./deploy.sh start` | Start services |
| `./deploy.sh stop` | Stop services |
| `./deploy.sh restart` | Restart services |
| `./deploy.sh status` | Health check |
| `./deploy.sh logs` | View logs |
| `./deploy.sh update` | Update versions |
| `./deploy.sh remove` | Complete cleanup |

### Access Points

- **Zipkin UI:** <http://localhost:9411>
- **Zipkin API:** <http://localhost:9411/api/v2>  
- **Health Check:** <http://localhost:9411/health>

### Data Locations

- `/data/elasticsearch/` - Persistent trace data
- `/data/zipkin-temp/` - Temporary files

---

**Happy Tracing!** 🚀

Built with ❤️ for the distributed systems community
