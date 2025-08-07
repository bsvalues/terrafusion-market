#!/bin/bash

# TerraFusion Production Build & Deployment Script
# Championship-level production build system with comprehensive validation
# Version: 1.0.0
# Date: 2025-08-07

set -euo pipefail

# Script configuration
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly BUILD_TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
readonly BUILD_LOG_DIR="$SCRIPT_DIR/build-logs/production-$BUILD_TIMESTAMP"
readonly DEPLOYMENT_DIR="$SCRIPT_DIR/deployment-packages"
readonly CHECKSUMS_FILE="$DEPLOYMENT_DIR/checksums-$BUILD_TIMESTAMP.sha256"

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly PURPLE='\033[0;35m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m' # No Color

# Build configuration
MAX_PARALLEL_BUILDS=4
SKIP_TESTS=false
CREATE_INSTALLERS=true
GENERATE_DOCS=false
DEPLOYMENT_TARGET="all"
OPTIMIZATION_LEVEL="release"

# System requirements
REQUIRED_NODE_VERSION="18.0.0"
REQUIRED_RUST_VERSION="1.70.0"
MIN_MEMORY_GB=8
MIN_DISK_GB=50

# Application list - derived from workspace
declare -a APPS=()
declare -A APP_STATUS=()
declare -A BUILD_TIMES=()
declare -a FAILED_APPS=()

# Performance metrics
TOTAL_BUILD_TIME=0
START_TIME=$(date +%s)

# Build process tracking
declare -a BUILD_PIDS=()

# Cleanup trap
cleanup() {
    local exit_code=$?
    echo -e "\n${YELLOW}🧹 Performing cleanup...${NC}"
    
    # Kill any background processes
    if [[ ${#BUILD_PIDS[@]} -gt 0 ]]; then
        for pid in "${BUILD_PIDS[@]}"; do
            if kill -0 "$pid" 2>/dev/null; then
                echo "Terminating build process $pid"
                kill -TERM "$pid" 2>/dev/null || true
            fi
        done
    fi
    
    # Generate final report even on failure
    if [[ $exit_code -ne 0 ]]; then
        echo -e "${RED}💥 Build failed with exit code $exit_code${NC}"
        generate_failure_report
    fi
    
    exit $exit_code
}

trap cleanup EXIT INT TERM

# Logging functions
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}" | tee -a "$BUILD_LOG_DIR/master.log"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}" | tee -a "$BUILD_LOG_DIR/master.log"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}" | tee -a "$BUILD_LOG_DIR/master.log"
}

log_error() {
    echo -e "${RED}❌ $1${NC}" | tee -a "$BUILD_LOG_DIR/master.log"
}

log_header() {
    echo -e "\n${PURPLE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${PURPLE}🏆 $1${NC}"
    echo -e "${PURPLE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

# Usage function
show_usage() {
    cat << EOF
TerraFusion Production Build System v1.0.0

USAGE:
    $0 [OPTIONS]

OPTIONS:
    --parallel <n>          Max parallel builds (default: 4)
    --skip-tests           Skip test execution
    --no-installers        Don't create installation packages
    --docs                 Generate documentation
    --target <target>      Deployment target (all|current) (default: all)
    --optimization <opt>   Optimization level (release|debug) (default: release)
    --help                 Show this help message

EXAMPLES:
    $0 --parallel 8 --target all
    $0 --skip-tests --no-installers
    $0 --docs --optimization release

ENVIRONMENT VARIABLES:
    BUILD_PARALLEL         Override parallel build count
    BUILD_SKIP_TESTS       Skip tests if set to 'true'
    BUILD_TARGET           Override deployment target

EOF
}

# Parse command line arguments
parse_arguments() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --parallel)
                MAX_PARALLEL_BUILDS="$2"
                shift 2
                ;;
            --skip-tests)
                SKIP_TESTS=true
                shift
                ;;
            --no-installers)
                CREATE_INSTALLERS=false
                shift
                ;;
            --docs)
                GENERATE_DOCS=true
                shift
                ;;
            --target)
                DEPLOYMENT_TARGET="$2"
                shift 2
                ;;
            --optimization)
                OPTIMIZATION_LEVEL="$2"
                shift 2
                ;;
            --help)
                show_usage
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                show_usage
                exit 1
                ;;
        esac
    done

    # Apply environment variable overrides
    MAX_PARALLEL_BUILDS="${BUILD_PARALLEL:-$MAX_PARALLEL_BUILDS}"
    SKIP_TESTS="${BUILD_SKIP_TESTS:-$SKIP_TESTS}"
    DEPLOYMENT_TARGET="${BUILD_TARGET:-$DEPLOYMENT_TARGET}"
}

# System requirements check
check_system_requirements() {
    log_header "SYSTEM REQUIREMENTS VALIDATION"
    
    local errors=0
    
    # Check Node.js version
    if command -v node >/dev/null 2>&1; then
        local node_version
        node_version=$(node --version | sed 's/v//')
        if ! printf '%s\n%s\n' "$REQUIRED_NODE_VERSION" "$node_version" | sort -V | head -n1 | grep -q "^$REQUIRED_NODE_VERSION$"; then
            log_error "Node.js version $node_version is below required $REQUIRED_NODE_VERSION"
            ((errors++))
        else
            log_success "Node.js version $node_version meets requirements"
        fi
    else
        log_error "Node.js is not installed"
        ((errors++))
    fi
    
    # Check Rust version
    if command -v rustc >/dev/null 2>&1; then
        local rust_version
        rust_version=$(rustc --version | awk '{print $2}')
        if ! printf '%s\n%s\n' "$REQUIRED_RUST_VERSION" "$rust_version" | sort -V | head -n1 | grep -q "^$REQUIRED_RUST_VERSION$"; then
            log_error "Rust version $rust_version is below required $REQUIRED_RUST_VERSION"
            ((errors++))
        else
            log_success "Rust version $rust_version meets requirements"
        fi
    else
        log_error "Rust is not installed"
        ((errors++))
    fi
    
    # Check Tauri CLI
    if ! command -v cargo tauri >/dev/null 2>&1; then
        log_error "Tauri CLI is not installed"
        ((errors++))
    else
        log_success "Tauri CLI is available"
    fi
    
    # Check memory
    if command -v free >/dev/null 2>&1; then
        local memory_gb
        memory_gb=$(free -g | awk 'NR==2{print $2}')
        if [[ $memory_gb -lt $MIN_MEMORY_GB ]]; then
            log_warning "Available memory ${memory_gb}GB is below recommended ${MIN_MEMORY_GB}GB"
        else
            log_success "Memory ${memory_gb}GB meets requirements"
        fi
    fi
    
    # Check disk space
    local disk_available
    disk_available=$(df -BG "$SCRIPT_DIR" | awk 'NR==2 {print $4}' | sed 's/G//')
    if [[ $disk_available -lt $MIN_DISK_GB ]]; then
        log_error "Available disk space ${disk_available}GB is below required ${MIN_DISK_GB}GB"
        ((errors++))
    else
        log_success "Disk space ${disk_available}GB meets requirements"
    fi
    
    # Check required tools
    local tools=("npm" "cargo" "git" "tar" "gzip" "sha256sum")
    for tool in "${tools[@]}"; do
        if command -v "$tool" >/dev/null 2>&1; then
            log_success "Found required tool: $tool"
        else
            log_error "Missing required tool: $tool"
            ((errors++))
        fi
    done
    
    if [[ $errors -gt 0 ]]; then
        log_error "System requirements check failed with $errors errors"
        exit 1
    fi
    
    log_success "All system requirements satisfied"
}

# Initialize build environment
initialize_build_environment() {
    log_header "BUILD ENVIRONMENT INITIALIZATION"
    
    # Create directories
    mkdir -p "$BUILD_LOG_DIR"
    mkdir -p "$DEPLOYMENT_DIR"
    
    # Initialize master log
    echo "TerraFusion Production Build Log" > "$BUILD_LOG_DIR/master.log"
    echo "Started at: $(date)" >> "$BUILD_LOG_DIR/master.log"
    echo "Build ID: $BUILD_TIMESTAMP" >> "$BUILD_LOG_DIR/master.log"
    echo "Configuration:" >> "$BUILD_LOG_DIR/master.log"
    echo "  Parallel builds: $MAX_PARALLEL_BUILDS" >> "$BUILD_LOG_DIR/master.log"
    echo "  Skip tests: $SKIP_TESTS" >> "$BUILD_LOG_DIR/master.log"
    echo "  Create installers: $CREATE_INSTALLERS" >> "$BUILD_LOG_DIR/master.log"
    echo "  Generate docs: $GENERATE_DOCS" >> "$BUILD_LOG_DIR/master.log"
    echo "  Deployment target: $DEPLOYMENT_TARGET" >> "$BUILD_LOG_DIR/master.log"
    echo "  Optimization level: $OPTIMIZATION_LEVEL" >> "$BUILD_LOG_DIR/master.log"
    
    log_success "Build environment initialized"
    log_info "Build logs: $BUILD_LOG_DIR"
    log_info "Deployment packages: $DEPLOYMENT_DIR"
}

# Discover applications
discover_applications() {
    log_header "APPLICATION DISCOVERY"
    
    # Find all apps with package.json and src-tauri directory
    while IFS= read -r -d '' app_dir; do
        local app_path
        app_path=$(dirname "$app_dir")
        local app_name
        app_name=$(basename "$app_path")
        
        # Check if it has a Tauri backend
        if [[ -d "$app_path/src-tauri" && -f "$app_path/src-tauri/Cargo.toml" ]]; then
            APPS+=("$app_path")
            APP_STATUS["$app_name"]="pending"
            log_info "Discovered app: $app_name at $app_path"
        fi
    done < <(find "$SCRIPT_DIR/apps" -name "package.json" -type f -print0 2>/dev/null)
    
    if [[ ${#APPS[@]} -eq 0 ]]; then
        log_error "No Tauri applications found in workspace"
        exit 1
    fi
    
    log_success "Discovered ${#APPS[@]} applications for production build"
}

# Install dependencies
install_dependencies() {
    log_header "DEPENDENCY INSTALLATION"
    
    # Install workspace dependencies
    log_info "Installing workspace dependencies..."
    if npm ci --production=false > "$BUILD_LOG_DIR/npm-install.log" 2>&1; then
        log_success "Workspace dependencies installed"
    else
        log_error "Failed to install workspace dependencies"
        cat "$BUILD_LOG_DIR/npm-install.log"
        exit 1
    fi
    
    # Install app-specific dependencies in parallel
    local pids=()
    for app_path in "${APPS[@]}"; do
        local app_name
        app_name=$(basename "$app_path")
        
        (
            cd "$app_path"
            if npm ci --production=false > "$BUILD_LOG_DIR/${app_name}-npm-install.log" 2>&1; then
                log_success "Dependencies installed for $app_name"
            else
                log_error "Failed to install dependencies for $app_name"
            fi
        ) &
        pids+=($!)
        
        # Limit parallel installations
        if [[ ${#pids[@]} -ge $MAX_PARALLEL_BUILDS ]]; then
            wait "${pids[@]}"
            pids=()
        fi
    done
    
    # Wait for remaining installations
    if [[ ${#pids[@]} -gt 0 ]]; then
        wait "${pids[@]}"
    fi
    
    log_success "All dependencies installed"
}

# Build shared components
build_shared_components() {
    log_header "SHARED COMPONENTS BUILD"
    
    log_info "Building shared IPC protocol..."
    if (cd shared/ipc-protocol && npm run build) > "$BUILD_LOG_DIR/ipc-protocol-build.log" 2>&1; then
        log_success "IPC protocol built successfully"
    else
        log_error "Failed to build IPC protocol"
        exit 1
    fi
    
    log_info "Building shared UI components..."
    if (cd shared/ui-components && npm run build) > "$BUILD_LOG_DIR/ui-components-build.log" 2>&1; then
        log_success "UI components built successfully"
    else
        log_error "Failed to build UI components"
        exit 1
    fi
    
    log_info "Building shared state management..."
    if (cd shared/state-management && npm run build) > "$BUILD_LOG_DIR/state-management-build.log" 2>&1; then
        log_success "State management built successfully"
    else
        log_error "Failed to build state management"
        exit 1
    fi
    
    log_success "All shared components built successfully"
}

# Run tests
run_tests() {
    if [[ $SKIP_TESTS == true ]]; then
        log_warning "Skipping tests as requested"
        return 0
    fi
    
    log_header "TEST EXECUTION"
    
    log_info "Running unit tests..."
    if npm run test:unit > "$BUILD_LOG_DIR/unit-tests.log" 2>&1; then
        log_success "Unit tests passed"
    else
        log_error "Unit tests failed"
        tail -20 "$BUILD_LOG_DIR/unit-tests.log"
        exit 1
    fi
    
    log_info "Running integration tests..."
    if npm run test:integration > "$BUILD_LOG_DIR/integration-tests.log" 2>&1; then
        log_success "Integration tests passed"
    else
        log_error "Integration tests failed"
        tail -20 "$BUILD_LOG_DIR/integration-tests.log"
        exit 1
    fi
    
    log_success "All tests passed successfully"
}

# Build single application
build_application() {
    local app_path="$1"
    local app_name
    app_name=$(basename "$app_path")
    local build_start
    build_start=$(date +%s)
    
    log_info "Building $app_name..."
    APP_STATUS["$app_name"]="building"
    
    cd "$app_path"
    
    # Frontend build
    log_info "Building frontend for $app_name"
    if ! npm run build > "$BUILD_LOG_DIR/${app_name}-frontend.log" 2>&1; then
        log_error "Frontend build failed for $app_name"
        APP_STATUS["$app_name"]="failed"
        FAILED_APPS+=("$app_name")
        return 1
    fi
    
    # Tauri build
    log_info "Building Tauri backend for $app_name"
    local tauri_cmd="npm run tauri:build"
    
    if [[ $DEPLOYMENT_TARGET == "all" ]]; then
        # Build for multiple targets if specified
        if [[ $OPTIMIZATION_LEVEL == "release" ]]; then
            tauri_cmd="npm run tauri:build -- --release"
        fi
    fi
    
    if ! eval "$tauri_cmd" > "$BUILD_LOG_DIR/${app_name}-tauri.log" 2>&1; then
        log_error "Tauri build failed for $app_name"
        APP_STATUS["$app_name"]="failed"
        FAILED_APPS+=("$app_name")
        return 1
    fi
    
    local build_end
    build_end=$(date +%s)
    local duration=$((build_end - build_start))
    
    APP_STATUS["$app_name"]="success"
    BUILD_TIMES["$app_name"]=$duration
    
    log_success "$app_name built successfully in ${duration}s"
    return 0
}

# Build all applications
build_applications() {
    log_header "APPLICATION BUILDS"
    
    declare -a BUILD_PIDS=()
    local active_builds=0
    local app_index=0
    
    while [[ $app_index -lt ${#APPS[@]} ]] || [[ $active_builds -gt 0 ]]; do
        # Start new builds if slots available
        while [[ $active_builds -lt $MAX_PARALLEL_BUILDS ]] && [[ $app_index -lt ${#APPS[@]} ]]; do
            local app_path="${APPS[$app_index]}"
            
            # Start build in background
            (build_application "$app_path") &
            BUILD_PIDS+=($!)
            
            ((active_builds++))
            ((app_index++))
        done
        
        # Wait for any build to complete
        if [[ $active_builds -gt 0 ]]; then
            wait -n
            ((active_builds--))
        fi
    done
    
    # Wait for all builds to complete
    wait
    
    # Check for failures
    if [[ ${#FAILED_APPS[@]} -gt 0 ]]; then
        log_error "Build failed for ${#FAILED_APPS[@]} applications: ${FAILED_APPS[*]}"
        exit 1
    fi
    
    log_success "All applications built successfully"
}

# Create deployment packages
create_deployment_packages() {
    if [[ $CREATE_INSTALLERS == false ]]; then
        log_warning "Skipping installer creation as requested"
        return 0
    fi
    
    log_header "DEPLOYMENT PACKAGE CREATION"
    
    # Create individual app packages
    for app_path in "${APPS[@]}"; do
        local app_name
        app_name=$(basename "$app_path")
        local package_dir="$DEPLOYMENT_DIR/$app_name"
        
        log_info "Creating deployment package for $app_name"
        
        mkdir -p "$package_dir"
        
        # Copy built artifacts
        if [[ -d "$app_path/src-tauri/target/release" ]]; then
            cp -r "$app_path/src-tauri/target/release" "$package_dir/"
        fi
        
        if [[ -d "$app_path/dist" ]]; then
            cp -r "$app_path/dist" "$package_dir/"
        fi
        
        # Copy configuration files
        cp "$app_path/package.json" "$package_dir/"
        if [[ -f "$app_path/src-tauri/tauri.conf.json" ]]; then
            cp "$app_path/src-tauri/tauri.conf.json" "$package_dir/"
        fi
        
        # Create installation script
        cat > "$package_dir/install.sh" << 'EOF'
#!/bin/bash
# Auto-generated installation script for TerraFusion application

set -e

APP_NAME="$(basename "$(pwd)")"
INSTALL_DIR="/opt/terrafusion/$APP_NAME"

echo "Installing $APP_NAME to $INSTALL_DIR"

# Create installation directory
sudo mkdir -p "$INSTALL_DIR"

# Copy application files
sudo cp -r * "$INSTALL_DIR/"

# Make executable
sudo chmod +x "$INSTALL_DIR/release/"*

# Create desktop entry if on Linux
if [[ -f /usr/share/applications ]]; then
    sudo tee "/usr/share/applications/$APP_NAME.desktop" > /dev/null << DESKTOP_EOF
[Desktop Entry]
Name=$APP_NAME
Comment=TerraFusion $APP_NAME Application
Exec=$INSTALL_DIR/release/$APP_NAME
Icon=$INSTALL_DIR/icon.png
Terminal=false
Type=Application
Categories=Utility;Office;
DESKTOP_EOF
fi

echo "Installation completed successfully!"
EOF
        
        chmod +x "$package_dir/install.sh"
        
        # Create archive
        (cd "$DEPLOYMENT_DIR" && tar -czf "${app_name}-${BUILD_TIMESTAMP}.tar.gz" "$app_name")
        
        log_success "Package created for $app_name"
    done
    
    # Create master deployment package
    log_info "Creating master deployment package"
    (cd "$DEPLOYMENT_DIR" && tar -czf "terrafusion-complete-${BUILD_TIMESTAMP}.tar.gz" *.tar.gz)
    
    log_success "Deployment packages created successfully"
}

# Generate checksums
generate_checksums() {
    log_header "CHECKSUM GENERATION"
    
    log_info "Generating checksums for deployment packages"
    
    (
        cd "$DEPLOYMENT_DIR"
        find . -name "*.tar.gz" -type f -exec sha256sum {} \; > "$CHECKSUMS_FILE"
    )
    
    log_success "Checksums generated: $(basename "$CHECKSUMS_FILE")"
}

# Generate documentation
generate_documentation() {
    if [[ $GENERATE_DOCS == false ]]; then
        log_warning "Skipping documentation generation"
        return 0
    fi
    
    log_header "DOCUMENTATION GENERATION"
    
    local docs_dir="$DEPLOYMENT_DIR/documentation"
    mkdir -p "$docs_dir"
    
    # Generate API documentation
    log_info "Generating API documentation"
    if command -v typedoc >/dev/null 2>&1; then
        npx typedoc --out "$docs_dir/api" --readme README.md src/ > "$BUILD_LOG_DIR/docs-generation.log" 2>&1
    fi
    
    # Copy deployment guides
    if [[ -d docs ]]; then
        cp -r docs/* "$docs_dir/"
    fi
    
    log_success "Documentation generated"
}

# Generate build report
generate_build_report() {
    log_header "BUILD REPORT GENERATION"
    
    local report_file="$DEPLOYMENT_DIR/BUILD_REPORT_$BUILD_TIMESTAMP.md"
    
    cat > "$report_file" << EOF
# TerraFusion Production Build Report

**Build ID**: $BUILD_TIMESTAMP  
**Date**: $(date)  
**Duration**: ${TOTAL_BUILD_TIME}s  

## Configuration

- **Parallel Builds**: $MAX_PARALLEL_BUILDS
- **Skip Tests**: $SKIP_TESTS
- **Create Installers**: $CREATE_INSTALLERS
- **Generate Docs**: $GENERATE_DOCS
- **Deployment Target**: $DEPLOYMENT_TARGET
- **Optimization Level**: $OPTIMIZATION_LEVEL

## Applications Built

| Application | Status | Build Time | Size |
|-------------|--------|------------|------|
EOF
    
    for app_path in "${APPS[@]}"; do
        local app_name
        app_name=$(basename "$app_path")
        local status="${APP_STATUS[$app_name]}"
        local build_time="${BUILD_TIMES[$app_name]:-0}"
        local size="N/A"
        
        if [[ -f "$DEPLOYMENT_DIR/${app_name}-${BUILD_TIMESTAMP}.tar.gz" ]]; then
            size=$(du -h "$DEPLOYMENT_DIR/${app_name}-${BUILD_TIMESTAMP}.tar.gz" | cut -f1)
        fi
        
        echo "| $app_name | $status | ${build_time}s | $size |" >> "$report_file"
    done
    
    cat >> "$report_file" << EOF

## System Information

- **Node.js**: $(node --version 2>/dev/null || echo "Not available")
- **Rust**: $(rustc --version 2>/dev/null || echo "Not available")
- **Platform**: $(uname -a)
- **Memory**: $(free -h | awk 'NR==2{print $2}' 2>/dev/null || echo "Unknown")

## Files Generated

- **Deployment Packages**: $DEPLOYMENT_DIR
- **Build Logs**: $BUILD_LOG_DIR
- **Checksums**: $(basename "$CHECKSUMS_FILE")

## Success Metrics

- **Total Applications**: ${#APPS[@]}
- **Successful Builds**: $((${#APPS[@]} - ${#FAILED_APPS[@]}))
- **Failed Builds**: ${#FAILED_APPS[@]}
- **Success Rate**: $(( (${#APPS[@]} - ${#FAILED_APPS[@]}) * 100 / ${#APPS[@]} ))%

EOF
    
    log_success "Build report generated: $(basename "$report_file")"
    log_info "View report: cat $report_file"
}

# Generate failure report
generate_failure_report() {
    local report_file="$BUILD_LOG_DIR/FAILURE_REPORT_$BUILD_TIMESTAMP.md"
    
    cat > "$report_file" << EOF
# TerraFusion Production Build Failure Report

**Build ID**: $BUILD_TIMESTAMP  
**Date**: $(date)  
**Failed At**: $(date)

## Failed Applications

EOF
    
    for failed_app in "${FAILED_APPS[@]}"; do
        echo "- $failed_app" >> "$report_file"
        if [[ -f "$BUILD_LOG_DIR/${failed_app}-frontend.log" ]]; then
            echo "  - Frontend log: $BUILD_LOG_DIR/${failed_app}-frontend.log" >> "$report_file"
        fi
        if [[ -f "$BUILD_LOG_DIR/${failed_app}-tauri.log" ]]; then
            echo "  - Tauri log: $BUILD_LOG_DIR/${failed_app}-tauri.log" >> "$report_file"
        fi
    done
    
    echo -e "\n## Debugging Commands\n" >> "$report_file"
    echo '```bash' >> "$report_file"
    echo "cd $SCRIPT_DIR" >> "$report_file"
    echo "# Check individual app logs:" >> "$report_file"
    for failed_app in "${FAILED_APPS[@]}"; do
        echo "tail -50 $BUILD_LOG_DIR/${failed_app}-*.log" >> "$report_file"
    done
    echo '```' >> "$report_file"
    
    log_error "Failure report generated: $(basename "$report_file")"
}

# Print final summary
print_final_summary() {
    local end_time
    end_time=$(date +%s)
    TOTAL_BUILD_TIME=$((end_time - START_TIME))
    
    log_header "BUILD COMPLETION SUMMARY"
    
    echo -e "${CYAN}🏆 TERRAFUSION PRODUCTION BUILD COMPLETE 🏆${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════${NC}"
    echo
    echo -e "${GREEN}📊 Build Statistics:${NC}"
    echo -e "   • Total Time: ${TOTAL_BUILD_TIME}s ($(($TOTAL_BUILD_TIME / 60))m $(($TOTAL_BUILD_TIME % 60))s)"
    echo -e "   • Applications: ${#APPS[@]} total"
    echo -e "   • Successful: $((${#APPS[@]} - ${#FAILED_APPS[@]}))"
    echo -e "   • Failed: ${#FAILED_APPS[@]}"
    echo -e "   • Success Rate: $(( (${#APPS[@]} - ${#FAILED_APPS[@]}) * 100 / ${#APPS[@]} ))%"
    echo
    echo -e "${GREEN}📦 Deployment Assets:${NC}"
    echo -e "   • Packages: $DEPLOYMENT_DIR"
    echo -e "   • Logs: $BUILD_LOG_DIR"
    echo -e "   • Checksums: $(basename "$CHECKSUMS_FILE")"
    echo
    echo -e "${GREEN}🚀 Next Steps:${NC}"
    echo -e "   • Run validation: ./VALIDATE_DEPLOYMENT.sh"
    echo -e "   • Check status: cat PRODUCTION_STATUS.md"
    echo -e "   • Deploy packages from: $DEPLOYMENT_DIR"
    echo
    
    if [[ ${#FAILED_APPS[@]} -eq 0 ]]; then
        echo -e "${GREEN}🎉 PERFECT BUILD - ALL APPLICATIONS SUCCESSFUL! 🎉${NC}"
        return 0
    else
        echo -e "${YELLOW}⚠️  Some applications failed. Check logs for details.${NC}"
        return 1
    fi
}

# Main execution function
main() {
    log_header "TERRAFUSION PRODUCTION BUILD SYSTEM"
    echo -e "${CYAN}🏗️  Championship-level production build automation${NC}"
    echo -e "${CYAN}   Version 1.0.0 | Build ID: $BUILD_TIMESTAMP${NC}"
    echo
    
    parse_arguments "$@"
    check_system_requirements
    initialize_build_environment
    discover_applications
    install_dependencies
    build_shared_components
    run_tests
    build_applications
    create_deployment_packages
    generate_checksums
    generate_documentation
    generate_build_report
    print_final_summary
}

# Execute main function with all arguments
main "$@"