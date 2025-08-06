#!/bin/bash

# TerraFusion Hybrid LLM Setup Script
# World's First Government Hybrid LLM System

set -e  # Exit on any error

echo "🚀 TerraFusion Hybrid LLM Setup - Championship Installation"
echo "==========================================================="

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MODELS_DIR="$SCRIPT_DIR/models"
VENV_DIR="$SCRIPT_DIR/venv"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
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

# Check system requirements
check_requirements() {
    log_info "Checking system requirements..."
    
    # Check Python version
    if ! python3 --version | grep -q "Python 3.1[0-9]"; then
        log_error "Python 3.10+ is required"
        exit 1
    fi
    log_success "Python version check passed"
    
    # Check available memory
    MEMORY_GB=$(free -g | awk '/^Mem:/{print $2}')
    if [ "$MEMORY_GB" -lt 32 ]; then
        log_warning "Less than 32GB RAM detected. gpt-oss-120b may not work properly."
    else
        log_success "Memory check passed (${MEMORY_GB}GB available)"
    fi
    
    # Check disk space
    DISK_GB=$(df -BG "$SCRIPT_DIR" | awk 'NR==2{print $4}' | sed 's/G//')
    if [ "$DISK_GB" -lt 500 ]; then
        log_warning "Less than 500GB free disk space. Model downloads may fail."
    else
        log_success "Disk space check passed (${DISK_GB}GB available)"
    fi
    
    # Check for CUDA (optional)
    if command -v nvidia-smi &> /dev/null; then
        GPU_COUNT=$(nvidia-smi --list-gpus | wc -l)
        log_success "CUDA detected with $GPU_COUNT GPU(s)"
    else
        log_warning "No CUDA GPUs detected. Using CPU inference (will be slower)"
    fi
}

# Create virtual environment
setup_venv() {
    log_info "Setting up Python virtual environment..."
    
    if [ ! -d "$VENV_DIR" ]; then
        python3 -m venv "$VENV_DIR"
        log_success "Virtual environment created"
    else
        log_info "Virtual environment already exists"
    fi
    
    # Activate virtual environment
    source "$VENV_DIR/bin/activate"
    
    # Upgrade pip
    pip install --upgrade pip
    log_success "Virtual environment ready"
}

# Install dependencies
install_dependencies() {
    log_info "Installing Python dependencies..."
    
    # Activate virtual environment
    source "$VENV_DIR/bin/activate"
    
    # Install requirements
    pip install -r "$SCRIPT_DIR/requirements.txt"
    
    # Install gpt-oss from GitHub
    log_info "Installing OpenAI gpt-oss..."
    pip install git+https://github.com/openai/gpt-oss.git
    
    log_success "Dependencies installed"
}

# Setup directories
setup_directories() {
    log_info "Setting up directory structure..."
    
    # Create required directories
    mkdir -p "$MODELS_DIR"
    mkdir -p "$SCRIPT_DIR/data"
    mkdir -p "$SCRIPT_DIR/logs"
    mkdir -p "$SCRIPT_DIR/cache"
    
    log_success "Directories created"
}

# Download models
download_models() {
    log_info "Setting up model downloads..."
    
    # Activate virtual environment
    source "$VENV_DIR/bin/activate"
    
    echo "Available models to download:"
    echo "1. gpt-oss-20b (40GB, recommended for most use cases)"
    echo "2. gpt-oss-120b (240GB, for advanced reasoning)"
    echo "3. Both models"
    echo "4. Skip model download (download later)"
    
    read -p "Select option (1-4): " MODEL_CHOICE
    
    case $MODEL_CHOICE in
        1)
            log_info "Downloading gpt-oss-20b model..."
            python -m gpt_oss.download --model gpt-oss-20b --output "$MODELS_DIR/gpt-oss-20b"
            log_success "gpt-oss-20b downloaded"
            ;;
        2)
            log_info "Downloading gpt-oss-120b model..."
            python -m gpt_oss.download --model gpt-oss-120b --output "$MODELS_DIR/gpt-oss-120b"
            log_success "gpt-oss-120b downloaded"
            ;;
        3)
            log_info "Downloading both models..."
            python -m gpt_oss.download --model gpt-oss-20b --output "$MODELS_DIR/gpt-oss-20b"
            python -m gpt_oss.download --model gpt-oss-120b --output "$MODELS_DIR/gpt-oss-120b"
            log_success "Both models downloaded"
            ;;
        4)
            log_info "Skipping model download"
            ;;
        *)
            log_warning "Invalid selection, skipping model download"
            ;;
    esac
}

# Setup Ollama (local models)
setup_ollama() {
    log_info "Setting up Ollama for local models..."
    
    if ! command -v ollama &> /dev/null; then
        log_info "Installing Ollama..."
        curl -fsSL https://ollama.ai/install.sh | sh
        log_success "Ollama installed"
    else
        log_info "Ollama already installed"
    fi
    
    # Start Ollama service
    log_info "Starting Ollama service..."
    ollama serve &
    sleep 5
    
    # Download local models
    log_info "Downloading local models..."
    ollama pull llama2:7b
    ollama pull codellama:7b
    ollama pull mistral:7b
    
    log_success "Local models ready"
}

# Setup Docker (for tools)
setup_docker() {
    log_info "Checking Docker setup for tool sandboxing..."
    
    if ! command -v docker &> /dev/null; then
        log_warning "Docker not found. Python tool sandboxing will be disabled."
        log_info "To enable Python tool, install Docker: https://docs.docker.com/get-docker/"
    else
        # Test Docker
        if docker run --rm hello-world &> /dev/null; then
            log_success "Docker is working correctly"
            
            # Pull Python image for sandboxing
            log_info "Pulling Python Docker image for tool sandboxing..."
            docker pull python:3.10-slim
            log_success "Docker setup complete"
        else
            log_warning "Docker installed but not working. Check Docker daemon."
        fi
    fi
}

# Create configuration files
setup_config() {
    log_info "Setting up configuration files..."
    
    # Update config with actual paths
    sed -i.bak "s|./models|$MODELS_DIR|g" "$SCRIPT_DIR/config/hybrid_llm.yaml"
    sed -i.bak "s|./data|$SCRIPT_DIR/data|g" "$SCRIPT_DIR/config/hybrid_llm.yaml"
    
    # Create environment file
    cat > "$SCRIPT_DIR/.env" << EOF
# TerraFusion Hybrid LLM Environment Configuration

# Model paths
MODELS_DIR=$MODELS_DIR
DATA_DIR=$SCRIPT_DIR/data
LOGS_DIR=$SCRIPT_DIR/logs
CACHE_DIR=$SCRIPT_DIR/cache

# Ollama configuration
OLLAMA_HOST=http://localhost:11434

# gpt-oss configuration
GPT_OSS_20B_PORT=8000
GPT_OSS_120B_PORT=8001

# Security
SECRET_KEY=$(openssl rand -hex 32)

# Optional: Exa API key for browser tool
# EXA_API_KEY=your_exa_api_key_here

# Redis configuration (if using Redis for caching)
REDIS_HOST=localhost
REDIS_PORT=6379

# Monitoring
PROMETHEUS_PORT=9090

# Development
DEBUG=false
LOG_LEVEL=INFO
EOF
    
    log_success "Configuration files created"
}

# Run tests
run_tests() {
    log_info "Running basic tests..."
    
    # Activate virtual environment
    source "$VENV_DIR/bin/activate"
    
    # Set PYTHONPATH
    export PYTHONPATH="$SCRIPT_DIR/src:$PYTHONPATH"
    
    # Run basic import test
    python3 -c "
import sys
sys.path.insert(0, '$SCRIPT_DIR/src')

try:
    from hybrid_service import HybridLLMService
    print('✅ Hybrid service import successful')
except Exception as e:
    print(f'❌ Import failed: {e}')
    sys.exit(1)

try:
    from query_router import QueryRouter
    print('✅ Query router import successful')
except Exception as e:
    print(f'❌ Import failed: {e}')
    sys.exit(1)
"
    
    log_success "Basic tests passed"
}

# Create startup scripts
create_scripts() {
    log_info "Creating startup scripts..."
    
    # Create start script
    cat > "$SCRIPT_DIR/start_hybrid_llm.sh" << EOF
#!/bin/bash

# TerraFusion Hybrid LLM Startup Script

SCRIPT_DIR="\$(cd "\$(dirname "\${BASH_SOURCE[0]}")" && pwd)"
cd "\$SCRIPT_DIR"

# Load environment
source .env
source venv/bin/activate

# Set Python path
export PYTHONPATH="\$SCRIPT_DIR/src:\$PYTHONPATH"

# Start services
echo "🚀 Starting TerraFusion Hybrid LLM System..."

# Start Ollama if not running
if ! pgrep -f "ollama serve" > /dev/null; then
    echo "Starting Ollama..."
    ollama serve &
    sleep 5
fi

# Start hybrid LLM service
python -m hybrid_service --config config/hybrid_llm.yaml

EOF
    
    chmod +x "$SCRIPT_DIR/start_hybrid_llm.sh"
    
    # Create health check script
    cat > "$SCRIPT_DIR/health_check.sh" << EOF
#!/bin/bash

# TerraFusion Hybrid LLM Health Check

SCRIPT_DIR="\$(cd "\$(dirname "\${BASH_SOURCE[0]}")" && pwd)"
cd "\$SCRIPT_DIR"

source venv/bin/activate
export PYTHONPATH="\$SCRIPT_DIR/src:\$PYTHONPATH"

python3 -c "
import asyncio
import sys
sys.path.insert(0, '$SCRIPT_DIR/src')

from hybrid_service import HybridLLMService

async def health_check():
    service = HybridLLMService()
    health = await service.health_check()
    print('Health Status:', health)
    await service.shutdown()

asyncio.run(health_check())
"

EOF
    
    chmod +x "$SCRIPT_DIR/health_check.sh"
    
    log_success "Startup scripts created"
}

# Main installation function
main() {
    echo "🏆 TerraFusion Hybrid LLM Setup"
    echo "==============================="
    echo "This will set up the world's first government hybrid LLM system"
    echo "combining local privacy with open source reasoning power."
    echo ""
    
    read -p "Continue with installation? (y/N): " CONFIRM
    if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
        log_info "Installation cancelled"
        exit 0
    fi
    
    # Run setup steps
    check_requirements
    setup_directories
    setup_venv
    install_dependencies
    setup_config
    setup_ollama
    setup_docker
    download_models
    create_scripts
    run_tests
    
    echo ""
    echo "🎉 TerraFusion Hybrid LLM Setup Complete!"
    echo "========================================"
    echo ""
    echo "Next steps:"
    echo "1. Start the system: ./start_hybrid_llm.sh"
    echo "2. Check health: ./health_check.sh"
    echo "3. View logs: tail -f logs/hybrid_llm.log"
    echo ""
    echo "Configuration file: config/hybrid_llm.yaml"
    echo "Environment file: .env"
    echo ""
    echo "🏛️ Ready to serve Benton County with championship-level AI!"
    
    log_success "Installation completed successfully"
}

# Run main function
main "$@"
