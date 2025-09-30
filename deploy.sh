#!/bin/bash

# Zipkin Production Deployment Manager
# Automated deployment and management tool for Zipkin distributed tracing stack
# Supports Docker installation, system configuration, and service lifecycle management

set -e  # Exit immediately on any error

# Script Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMPOSE_FILE="$SCRIPT_DIR/docker-compose.yml"
DATA_DIR="/data"  # Host directory for persistent storage

# Terminal Color Codes for Enhanced User Experience
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # Reset to default color

# Logging Functions: Provide consistent, colored output for different message types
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

# Privilege Management: Determine if sudo is required for system operations
check_sudo() {
    if [[ $EUID -eq 0 ]]; then
        SUDO_CMD=""  # Running as root, no sudo needed
    else
        SUDO_CMD="sudo"  # Regular user, use sudo for privileged operations
    fi
}

# System Requirements Validation: Check if system meets minimum requirements
check_system_requirements() {
    log_info "Validating system requirements..."
    
    # Check available memory (minimum 6GB for safety margin)
    local total_mem=$(free -m | awk '/^Mem:/{print $2}')
    if [[ $total_mem -lt 6144 ]]; then
        log_warning "Low memory detected: ${total_mem}MB available (recommended: 8GB+)"
        log_warning "Performance may be degraded. Consider reducing JVM heap sizes."
    else
        log_success "Memory check passed: ${total_mem}MB available"
    fi
    
    # Check available CPU cores
    local cpu_cores=$(nproc)
    if [[ $cpu_cores -lt 2 ]]; then
        log_warning "Low CPU cores detected: ${cpu_cores} cores (recommended: 4+)"
        log_warning "Performance may be degraded."
    else
        log_success "CPU check passed: ${cpu_cores} cores available"
    fi
    
    # Check available disk space in target directory
    local available_space=$(df /data 2>/dev/null | awk 'NR==2 {print $4}' || df / | awk 'NR==2 {print $4}')
    local available_gb=$((available_space / 1024 / 1024))
    if [[ $available_gb -lt 10 ]]; then
        log_warning "Low disk space detected: ${available_gb}GB available (recommended: 50GB+)"
        log_warning "Consider cleaning up disk space or changing data directory."
    else
        log_success "Disk space check passed: ${available_gb}GB available"
    fi
}

# Docker Installation: Automated Docker and Docker Compose installation
# Supports multiple Linux distributions and macOS with platform-specific methods
install_docker() {
    log_info "Installing Docker Engine and Docker Compose..."
    
    # Platform Detection: Identify operating system for appropriate installation method
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        # Linux Distribution Support
        if command -v apt-get &> /dev/null; then
            # Debian/Ubuntu Installation Process
            log_info "Detected Debian/Ubuntu system, installing via APT..."
            $SUDO_CMD apt-get update
            $SUDO_CMD apt-get install -y ca-certificates curl gnupg lsb-release
            
            # GPG Key Management: Add Docker's official signing key
            $SUDO_CMD mkdir -p /etc/apt/keyrings
            curl -fsSL https://download.docker.com/linux/ubuntu/gpg | $SUDO_CMD gpg --dearmor -o /etc/apt/keyrings/docker.gpg
            
            # Repository Configuration: Add Docker's official APT repository
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | $SUDO_CMD tee /etc/apt/sources.list.d/docker.list > /dev/null
            
            # Package Installation: Install Docker Engine and Compose plugin
            $SUDO_CMD apt-get update
            $SUDO_CMD apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
            
        elif command -v yum &> /dev/null; then
            # Red Hat/CentOS Installation Process
            log_info "Detected RHEL/CentOS system, installing via YUM..."
            $SUDO_CMD yum install -y yum-utils
            $SUDO_CMD yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
            $SUDO_CMD yum install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
        else
            log_error "Unsupported Linux distribution. Please install Docker manually."
            log_error "Visit: https://docs.docker.com/engine/install/"
            exit 1
        fi
        
        # Service Management: Start and enable Docker daemon
        log_info "Configuring Docker service..."
        $SUDO_CMD systemctl start docker
        $SUDO_CMD systemctl enable docker
        
        # User Permissions: Add current user to docker group for non-root access
        if [[ $EUID -ne 0 ]]; then
            $SUDO_CMD usermod -aG docker $USER
            log_warning "⚠️  SECURITY NOTICE: User '$USER' added to docker group"
            log_warning "This grants Docker daemon access (equivalent to root access)"
            log_warning "Please log out and back in, then run this script again."
        fi
        
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS Installation Process
        log_info "Detected macOS system..."
        if command -v brew &> /dev/null; then
            log_info "Installing Docker Desktop via Homebrew..."
            brew install --cask docker
            log_warning "Please start Docker Desktop manually, then run this script again."
        else
            log_error "Homebrew not found. Please install Docker Desktop manually."
            log_error "Download from: https://docker.com/products/docker-desktop"
            exit 1
        fi
    else
        log_error "Unsupported operating system: $OSTYPE"
        log_error "Please install Docker manually: https://docs.docker.com/engine/install/"
        exit 1
    fi
    
    log_success "Docker installation completed successfully!"
}

# System Requirements Validation: Check if system meets minimum requirements
check_system_requirements() {
    log_info "Validating system requirements..."
    
    # Check available memory (minimum 6GB for safety margin)
    local total_mem=$(free -m 2>/dev/null | awk '/^Mem:/{print $2}' || echo "0")
    if [[ $total_mem -gt 0 ]] && [[ $total_mem -lt 6144 ]]; then
        log_warning "Low memory detected: ${total_mem}MB available (recommended: 8GB+)"
        log_warning "Performance may be degraded. Consider reducing JVM heap sizes."
    elif [[ $total_mem -gt 0 ]]; then
        log_success "Memory check passed: ${total_mem}MB available"
    fi
    
    # Check available CPU cores
    local cpu_cores=$(nproc 2>/dev/null || echo "1")
    if [[ $cpu_cores -lt 2 ]]; then
        log_warning "Low CPU cores detected: ${cpu_cores} cores (recommended: 4+)"
        log_warning "Performance may be degraded."
    else
        log_success "CPU check passed: ${cpu_cores} cores available"
    fi
    
    # Check available disk space in target directory
    local available_space
    if [[ -d "/data" ]]; then
        available_space=$(df /data 2>/dev/null | awk 'NR==2 {print $4}' || echo "0")
    else
        available_space=$(df / 2>/dev/null | awk 'NR==2 {print $4}' || echo "0")
    fi
    local available_gb=$((available_space / 1024 / 1024))
    if [[ $available_space -gt 0 ]] && [[ $available_gb -lt 10 ]]; then
        log_warning "Low disk space detected: ${available_gb}GB available (recommended: 50GB+)"
        log_warning "Consider cleaning up disk space or changing data directory."
    elif [[ $available_space -gt 0 ]]; then
        log_success "Disk space check passed: ${available_gb}GB available"
    fi
}

# Configuration Validation: Ensure required docker-compose.yml file exists
check_compose_file() {
    if [[ ! -f "$COMPOSE_FILE" ]]; then
        log_error "Configuration file 'docker-compose.yml' not found in: $SCRIPT_DIR"
        log_error "Please ensure the docker-compose.yml file exists in the same directory as this script."
        log_info "Expected location: $COMPOSE_FILE"
        exit 1
    fi
    log_success "Configuration file validated: docker-compose.yml found"
}

# System Configuration: Prepare host environment for Zipkin deployment
setup_system() {
    log_info "Configuring system environment for Zipkin deployment..."
    
    check_sudo
    
    # Directory Creation: Set up persistent storage directories
    log_info "Creating data directories for persistent storage..."
    $SUDO_CMD mkdir -p $DATA_DIR/elasticsearch
    $SUDO_CMD mkdir -p $DATA_DIR/zipkin-temp
    
    # Permission Management: Configure proper ownership for Elasticsearch
    # UID 1000 corresponds to the elasticsearch user inside the container
    log_info "Configuring directory permissions for secure access..."
    $SUDO_CMD chown -R 1000:1000 $DATA_DIR/elasticsearch
    $SUDO_CMD chmod -R 755 $DATA_DIR/elasticsearch
    $SUDO_CMD chmod -R 755 $DATA_DIR/zipkin-temp
    
    # Kernel Parameter Tuning: Configure vm.max_map_count for Elasticsearch
    # This setting is required for Elasticsearch to handle memory mapping efficiently
    log_info "Optimizing kernel parameters for Elasticsearch performance..."
    if ! grep -q "vm.max_map_count=262144" /etc/sysctl.conf 2>/dev/null; then
        echo 'vm.max_map_count=262144' | $SUDO_CMD tee -a /etc/sysctl.conf > /dev/null
        log_info "Added vm.max_map_count setting to /etc/sysctl.conf for persistence"
    fi
    # Apply the setting immediately without requiring a reboot
    $SUDO_CMD sysctl -w vm.max_map_count=262144 2>/dev/null || true
    
    log_success "System configuration completed successfully!"
}

# Docker Environment Validation: Verify Docker installation and daemon status
check_docker() {
    # Check if Docker CLI is installed
    if ! command -v docker &> /dev/null; then
        log_warning "Docker CLI not found in system PATH"
        return 1
    fi
    
    # Check if Docker Compose is available (either as plugin or standalone)
    if ! docker compose version &> /dev/null && ! command -v docker-compose &> /dev/null; then
        log_warning "Docker Compose not available (neither plugin nor standalone)"
        return 1
    fi
    
    # Verify Docker daemon is running and accessible
    if ! docker info &> /dev/null; then
        log_warning "Docker daemon is not running or not accessible"
        log_info "Try: sudo systemctl start docker"
        return 1
    fi
    
    return 0
}

# Primary Installation Function: Complete Zipkin deployment setup
install_zipkin() {
    log_info "Initializing Zipkin production deployment..."
    
    # Configuration Validation: Ensure docker-compose.yml is present
    check_compose_file
    
    # System Requirements Check: Validate minimum requirements
    check_system_requirements
    
    # System Requirements Check: Validate minimum requirements
    check_system_requirements
    
    # Docker Environment Setup: Install Docker if not present
    if ! check_docker; then
        log_info "Docker environment not ready, initiating installation..."
        install_docker
        
        # Post-installation Validation: Verify Docker is working
        if ! check_docker; then
            log_error "Docker installation failed or Docker daemon is not accessible"
            log_info "Please manually start Docker daemon and retry: sudo systemctl start docker"
            exit 1
        fi
    else
        log_success "Docker environment verified and ready"
    fi
    
    # System Preparation: Configure host environment
    setup_system
    
    # Image Preparation: Download required Docker images
    log_info "Downloading Docker images specified in docker-compose.yml..."
    docker compose -f "$COMPOSE_FILE" pull
    
    log_success "Zipkin deployment installation completed successfully!"
    log_info "Next step: Run './deploy.sh start' to launch the services"
}

# Service Startup: Launch Zipkin distributed tracing stack
start_zipkin() {
    log_info "Starting Zipkin distributed tracing services..."
    
    # Pre-flight Check: Validate configuration file
    check_compose_file
    
    # Container Orchestration: Start all services in detached mode
    log_info "Launching containers in background mode..."
    docker compose -f "$COMPOSE_FILE" up -d
    
    # Startup Monitoring: Wait for services to initialize
    log_info "Monitoring service startup progress..."
    sleep 10
    
    # Health Verification: Wait for Elasticsearch to become healthy
    local max_attempts=30
    local attempt=1
    
    log_info "Waiting for Elasticsearch to become healthy..."
    while [[ $attempt -le $max_attempts ]]; do
        if docker compose -f "$COMPOSE_FILE" ps elasticsearch | grep -q "healthy"; then
            log_success "Elasticsearch is healthy and ready!"
            break
        fi
        
        if [[ $attempt -eq $max_attempts ]]; then
            log_error "Elasticsearch failed to become healthy after $max_attempts attempts ($(($max_attempts * 10)) seconds)"
            log_info "Check logs with: $0 logs"
            log_info "Check system resources: docker stats"
            exit 1
        fi
        
        log_info "Elasticsearch still starting... (attempt $attempt/$max_attempts)"
        sleep 10
        ((attempt++))
    done
    
    # Service Dependency Wait: Allow Zipkin additional time to initialize
    log_info "Allowing Zipkin additional startup time..."
    sleep 15
    
    # Final Health Check: Verify Zipkin service status
    if docker compose -f "$COMPOSE_FILE" ps zipkin | grep -q "healthy"; then
        log_success "Zipkin service is healthy and ready!"
    else
        log_warning "Zipkin may still be initializing. Monitor with 'logs' command if needed."
    fi
    
    log_success "Zipkin distributed tracing stack started successfully!"
    echo ""
    log_info "🌐 Access Points:"
    log_info "   • Zipkin Web UI: http://localhost:9411"
    log_info "   • Elasticsearch API: http://localhost:9200 (internal use)"
    echo ""
    log_info "📊 Next Steps:"
    log_info "   • Check status: $0 status"
    log_info "   • View logs: $0 logs"
    log_info "   • Send test traces to http://localhost:9411/api/v2/spans"
}

# Service Shutdown: Gracefully stop all Zipkin services
stop_zipkin() {
    log_info "Stopping Zipkin distributed tracing services..."
    
    if [[ ! -f "$COMPOSE_FILE" ]]; then
        log_warning "Configuration file not found. Services may already be stopped."
        return 0
    fi
    
    # Graceful Shutdown: Stop and remove containers, networks, and anonymous volumes
    docker compose -f "$COMPOSE_FILE" down
    log_success "All Zipkin services stopped successfully!"
}

# Service Restart: Perform clean restart of all services
restart_zipkin() {
    log_info "Restarting Zipkin distributed tracing services..."
    log_info "Phase 1: Stopping services..."
    stop_zipkin
    log_info "Phase 2: Starting services..."
    start_zipkin
}

# Service Status Monitor: Comprehensive health and status reporting
status_zipkin() {
    log_info "Performing comprehensive Zipkin service health check..."
    
    if [[ ! -f "$COMPOSE_FILE" ]]; then
        log_error "Configuration file not found. Please run 'install' command first."
        exit 1
    fi
    
    echo "";
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║                    CONTAINER STATUS REPORT                   ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    docker compose -f "$COMPOSE_FILE" ps
    
    echo ""
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║                    SERVICE HEALTH CHECKS                     ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    
    # Elasticsearch Health Assessment
    if curl -s http://localhost:9200/_cluster/health &> /dev/null; then
        echo -e "🟢 Elasticsearch: ${GREEN}✓ Healthy and Accessible${NC}"
        ES_STATUS=$(curl -s http://localhost:9200/_cluster/health | grep -o '"status":"[^"]*"' | cut -d'"' -f4)
        echo "   └─ Cluster Status: $ES_STATUS"
        
        # Additional Elasticsearch metrics
        ES_NODES=$(curl -s http://localhost:9200/_cluster/health | grep -o '"number_of_nodes":[0-9]*' | cut -d':' -f2)
        echo "   └─ Active Nodes: $ES_NODES"
    else
        echo -e "🔴 Elasticsearch: ${RED}✗ Unhealthy or Unreachable${NC}"
        echo "   └─ Check container logs: docker compose logs elasticsearch"
    fi
    
    # Zipkin Health Assessment
    if curl -s http://localhost:9411/health &> /dev/null; then
        echo -e "🟢 Zipkin Server: ${GREEN}✓ Healthy and Accessible${NC}"
        echo "   └─ Web UI: http://localhost:9411"
        echo "   └─ API Endpoint: http://localhost:9411/api/v2"
    else
        echo -e "🔴 Zipkin Server: ${RED}✗ Unhealthy or Unreachable${NC}"
        echo "   └─ Check container logs: docker compose logs zipkin"
    fi
    
    echo ""
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║                      QUICK ACTIONS                           ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    echo "📊 View real-time logs: $0 logs"
    echo "🔄 Restart services: $0 restart"
    echo "📈 Monitor resources: docker stats"
    echo "🌐 Access Web UI: open http://localhost:9411"
}

# Log Monitoring: Real-time log streaming from all services
show_logs() {
    log_info "Streaming real-time logs from all Zipkin services..."
    log_info "Press Ctrl+C to exit log streaming"
    
    if [[ ! -f "$COMPOSE_FILE" ]]; then
        log_error "Configuration file not found. Please run 'install' command first."
        exit 1
    fi
    
    echo ""
    log_info "Starting log stream... (this may take a few seconds)"
    echo ""
    
    # Follow logs from all services with timestamps
    docker compose -f "$COMPOSE_FILE" logs -f --timestamps
}

# Complete Removal: Safely remove all Zipkin components and data
remove_zipkin() {
    echo ""
    log_warning "⚠️  DESTRUCTIVE OPERATION WARNING ⚠️"
    echo ""
    echo "This operation will completely remove:"
    echo "  • All Zipkin containers and images"
    echo "  • All stored trace data (/data/elasticsearch)"
    echo "  • All temporary files (/data/zipkin-temp)"
    echo "  • Network configurations"
    echo ""
    echo "This action is IRREVERSIBLE and will result in permanent data loss."
    echo ""
    
    read -p "Are you absolutely sure you want to proceed? (type 'yes' to confirm): " -r
    echo
    
    if [[ ! $REPLY == "yes" ]]; then
        log_info "Operation cancelled by user. No changes made."
        return 0
    fi
    
    log_info "Proceeding with complete Zipkin removal..."
    
    # Phase 1: Container and Network Cleanup
    log_info "Phase 1: Stopping and removing containers..."
    if [[ -f "$COMPOSE_FILE" ]]; then
        docker compose -f "$COMPOSE_FILE" down -v --remove-orphans
        log_success "Containers and networks removed"
    else
        log_warning "docker-compose.yml not found, skipping container cleanup"
    fi
    
    # Phase 2: Image Cleanup
    log_info "Phase 2: Removing Docker images..."
    docker rmi openzipkin/zipkin:3.5 2>/dev/null && log_success "Zipkin image removed" || log_warning "Zipkin image not found"
    docker rmi docker.elastic.co/elasticsearch/elasticsearch:8.19.4 2>/dev/null && log_success "Elasticsearch image removed" || log_warning "Elasticsearch image not found"
    
    # Phase 3: Data Directory Cleanup
    check_sudo
    log_info "Phase 3: Removing persistent data directories..."
    if [[ -d "$DATA_DIR/elasticsearch" ]]; then
        $SUDO_CMD rm -rf $DATA_DIR/elasticsearch
        log_success "Elasticsearch data removed"
    fi
    if [[ -d "$DATA_DIR/zipkin-temp" ]]; then
        $SUDO_CMD rm -rf $DATA_DIR/zipkin-temp
        log_success "Zipkin temporary files removed"
    fi
    
    # Phase 4: Configuration Cleanup (Optional)
    if [[ -f "$COMPOSE_FILE" ]]; then
        echo ""
        read -p "Remove docker-compose.yml configuration file? (y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            rm -f "$COMPOSE_FILE"
            log_success "Configuration file removed"
        else
            log_info "Configuration file preserved"
        fi
    fi
    
    echo ""
    log_success "✓ Zipkin has been completely removed from the system"
    log_info "To reinstall: Run './deploy.sh install' followed by './deploy.sh start'"
}

# Service Update: Pull and deploy latest container images
update_zipkin() {
    log_info "Updating Zipkin deployment to latest image versions..."
    
    # Configuration Validation
    check_compose_file
    
    # Image Update: Pull latest versions specified in docker-compose.yml
    log_info "Downloading latest images from container registry..."
    docker compose -f "$COMPOSE_FILE" pull
    
    # Service Refresh: Restart with new images
    log_info "Applying updates by restarting services..."
    restart_zipkin
    
    log_success "Zipkin deployment updated successfully to latest versions!"
    log_info "Verify update: $0 status"
}

# Help Documentation: Comprehensive usage guide
show_help() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════════════════════╗"
    echo "║               ZIPKIN PRODUCTION DEPLOYMENT MANAGER                     ║"
    echo "║                   Distributed Tracing Stack                          ║"
    echo "╚════════════════════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "📈 USAGE: $0 [COMMAND]"
    echo ""
    echo "📄 PREREQUISITES:"
    echo "   • docker-compose.yml file must exist in the same directory as this script"
    echo "   • Linux/macOS operating system with 4+ CPU cores and 8+ GB RAM"
    echo "   • Internet connection for Docker image downloads"
    echo ""
    echo "⚙️  AVAILABLE COMMANDS:"
    echo ""
    echo "   🚀 install     Install Docker, configure system, and prepare deployment"
    echo "   ▶️  start       Launch all Zipkin services (Elasticsearch + Zipkin)"
    echo "   ⏹️  stop        Gracefully stop all running services"
    echo "   🔄 restart     Perform clean restart of all services"
    echo "   🟢 status      Display comprehensive service health report"
    echo "   📈 logs        Stream real-time logs from all services"
    echo "   ⬆️  update      Pull latest images and restart services"
    echo "   🗑️  remove      Completely remove Zipkin and all data (destructive)"
    echo "   ❓ help        Display this help message"
    echo ""
    echo "🎁 QUICK START EXAMPLES:"
    echo "";
    echo "   # Complete fresh installation:"
    echo "   $0 install"
    echo ""
    echo "   # Start services using existing docker-compose.yml:"
    echo "   $0 start"
    echo ""
    echo "   # Check if everything is running properly:"
    echo "   $0 status"
    echo ""
    echo "   # Monitor real-time activity:"
    echo "   $0 logs"
    echo ""
    echo "🌐 ACCESS POINTS (after successful start):"
    echo "   • Zipkin Web UI: http://localhost:9411"
    echo "   • Zipkin API: http://localhost:9411/api/v2"
    echo "   • Elasticsearch: http://localhost:9200 (internal use)"
    echo ""
    echo "💾 DATA PERSISTENCE:"
    echo "   • Trace data: /data/elasticsearch/"
    echo "   • Temporary files: /data/zipkin-temp/"
    echo ""
    echo "🎯 RESOURCE ALLOCATION (optimized for 4 CPU / 8GB RAM):"
    echo "   • Elasticsearch: 2.5GB RAM, 2 CPU cores"
    echo "   • Zipkin: 2.0GB RAM, 1.5 CPU cores"
    echo "   • System: 3.5GB RAM, 0.5 CPU cores (reserved)"
    echo ""
}

# Command Router: Main entry point for all deployment operations
main() {
    # Command Processing: Route user input to appropriate function
    case "${1:-help}" in
        "install")
            install_zipkin
            ;;
        "start")
            start_zipkin
            ;;
        "stop")
            stop_zipkin
            ;;
        "restart")
            restart_zipkin
            ;;
        "status")
            status_zipkin
            ;;
        "logs")
            show_logs
            ;;
        "update")
            update_zipkin
            ;;
        "remove")
            remove_zipkin
            ;;
        "help"|*)
            show_help
            ;;
    esac
}

# Script Execution: Launch main function with all command-line arguments
main "$@"