#!/bin/bash

# ═══════════════════════════════════════════════════════════════════════════════
# 🚀 TerraFusion Dynasty Quick Deploy Script
# ═══════════════════════════════════════════════════════════════════════════════
# 
# A simplified deployment script for rapid deployment scenarios
# 
# Usage:
#   ./quick-deploy.sh                    # Full deployment
#   ./quick-deploy.sh --build-only       # Build applications only
#   ./quick-deploy.sh --deploy-only      # Deploy pre-built applications
#   ./quick-deploy.sh --rollback         # Emergency rollback
# ═══════════════════════════════════════════════════════════════════════════════

set -euo pipefail

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# Configuration
WORKSPACE="/mnt/e/TerraFusion_Tauri_Master_Workspace"
MAIN_DEPLOY_SCRIPT="$WORKSPACE/championship-deploy-production.sh"

show_banner() {
    echo -e "${CYAN}╔════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                                                ║${NC}"
    echo -e "${CYAN}║  ${BOLD}🚀 TERRAFUSION DYNASTY QUICK DEPLOY 🚀${NC}${CYAN}     ║${NC}"
    echo -e "${CYAN}║                                                ║${NC}"
    echo -e "${CYAN}║  ${YELLOW}Rapid deployment for championship results${NC}${CYAN}  ║${NC}"
    echo -e "${CYAN}║                                                ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════╝${NC}"
    echo ""
}

show_usage() {
    echo -e "${BOLD}Usage:${NC}"
    echo -e "  ${GREEN}./quick-deploy.sh${NC}                    # Full championship deployment"
    echo -e "  ${GREEN}./quick-deploy.sh --build-only${NC}       # Build all applications only"
    echo -e "  ${GREEN}./quick-deploy.sh --deploy-only${NC}      # Deploy pre-built applications"
    echo -e "  ${GREEN}./quick-deploy.sh --rollback${NC}         # Emergency rollback"
    echo -e "  ${GREEN}./quick-deploy.sh --help${NC}             # Show this help"
    echo ""
    echo -e "${BOLD}Options:${NC}"
    echo -e "  ${YELLOW}--dry-run${NC}          # Validate configuration without deployment"
    echo -e "  ${YELLOW}--skip-tests${NC}       # Skip pre-deployment tests (not recommended)"
    echo -e "  ${YELLOW}--force${NC}            # Force deployment even with warnings"
    echo ""
}

log_info() {
    echo -e "${BLUE}ℹ️  [INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}✅ [SUCCESS]${NC} $1"
}

log_error() {
    echo -e "${RED}❌ [ERROR]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}⚠️  [WARNING]${NC} $1"
}

quick_preflight_check() {
    log_info "Running quick pre-flight check..."
    
    # Check if main deployment script exists
    if [ ! -f "$MAIN_DEPLOY_SCRIPT" ]; then
        log_error "Championship deployment script not found: $MAIN_DEPLOY_SCRIPT"
        return 1
    fi
    
    # Check if script is executable
    if [ ! -x "$MAIN_DEPLOY_SCRIPT" ]; then
        log_warning "Making deployment script executable..."
        chmod +x "$MAIN_DEPLOY_SCRIPT"
    fi
    
    # Quick system check
    local available_space=$(df "$WORKSPACE" | awk 'NR==2 {print $4}')
    if [ "$available_space" -lt 5242880 ]; then  # 5GB in KB
        log_error "Insufficient disk space. Need at least 5GB for quick deployment"
        return 1
    fi
    
    log_success "Quick pre-flight check passed!"
    return 0
}

execute_full_deployment() {
    log_info "Executing full championship deployment..."
    
    echo -e "\n${PURPLE}🎯 Launching Championship Deployment Script...${NC}"
    echo -e "${CYAN}This will execute the complete phased rollout process${NC}"
    echo ""
    
    # Execute the main championship deployment script
    if "$MAIN_DEPLOY_SCRIPT" "$@"; then
        log_success "🏆 Championship deployment completed successfully!"
        return 0
    else
        log_error "❌ Championship deployment failed!"
        return 1
    fi
}

build_only() {
    log_info "Building all applications..."
    
    cd "$WORKSPACE"
    
    # Use the build script if available
    if [ -f "scripts/build-all-apps.sh" ]; then
        log_info "Using championship build script..."
        if ./scripts/build-all-apps.sh; then
            log_success "All applications built successfully!"
            return 0
        else
            log_error "Build process failed!"
            return 1
        fi
    else
        log_error "Build script not found: scripts/build-all-apps.sh"
        return 1
    fi
}

deploy_only() {
    log_info "Deploying pre-built applications..."
    
    # Check if builds exist
    local built_apps=0
    local total_apps=14
    
    for i in $(seq -w 1 14); do
        local app_dir="apps/${i}-*"
        if ls $app_dir/src-tauri/target/release/* &>/dev/null; then
            ((built_apps++))
        fi
    done
    
    if [ "$built_apps" -eq 0 ]; then
        log_error "No pre-built applications found! Run --build-only first."
        return 1
    fi
    
    log_info "Found $built_apps/$total_apps pre-built applications"
    
    # Execute deployment without build phase
    export SKIP_BUILD=true
    execute_full_deployment --skip-build
}

emergency_rollback() {
    log_warning "🚨 INITIATING EMERGENCY ROLLBACK 🚨"
    
    echo -e "${RED}This will rollback the current deployment to the previous stable version.${NC}"
    echo -e "${YELLOW}Are you sure you want to proceed? (y/N)${NC}"
    read -r confirmation
    
    if [[ "$confirmation" =~ ^[Yy]$ ]]; then
        log_info "Executing emergency rollback..."
        
        # Execute rollback through main script
        if "$MAIN_DEPLOY_SCRIPT" --rollback; then
            log_success "🎉 Emergency rollback completed successfully!"
            return 0
        else
            log_error "❌ Emergency rollback failed! Manual intervention required!"
            return 1
        fi
    else
        log_info "Rollback cancelled by user"
        return 0
    fi
}

show_deployment_status() {
    echo -e "\n${BOLD}${BLUE}📊 DEPLOYMENT STATUS${NC}"
    echo -e "${BLUE}═══════════════════════${NC}"
    
    # Check if deployment log exists
    if [ -f "$WORKSPACE/championship-deployment.log" ]; then
        echo -e "${GREEN}✅ Deployment log found${NC}"
        local last_deploy=$(tail -1 "$WORKSPACE/championship-deployment.log" | cut -d']' -f1 | tr -d '[')
        echo -e "Last deployment: ${CYAN}$last_deploy${NC}"
    else
        echo -e "${YELLOW}⚠️  No deployment history found${NC}"
    fi
    
    # Check application status
    local running_apps=0
    for i in $(seq -w 1 14); do
        local app_pattern="apps/${i}-*"
        if ls $app_pattern &>/dev/null; then
            ((running_apps++))
        fi
    done
    
    echo -e "Applications ready: ${GREEN}$running_apps/14${NC}"
    
    if [ "$running_apps" -eq 14 ]; then
        echo -e "Status: ${GREEN}🏆 CHAMPIONSHIP READY${NC}"
    else
        echo -e "Status: ${YELLOW}⚠️ PARTIAL READY${NC}"
    fi
}

main() {
    show_banner
    
    # Parse command line arguments
    case "${1:-}" in
        --help|-h)
            show_usage
            exit 0
            ;;
        --build-only)
            if quick_preflight_check; then
                build_only
            else
                exit 1
            fi
            ;;
        --deploy-only)
            if quick_preflight_check; then
                deploy_only
            else
                exit 1
            fi
            ;;
        --rollback)
            emergency_rollback
            ;;
        --status)
            show_deployment_status
            ;;
        "")
            # Full deployment
            if quick_preflight_check; then
                execute_full_deployment
            else
                exit 1
            fi
            ;;
        *)
            # Pass unknown arguments to main deployment script
            if quick_preflight_check; then
                execute_full_deployment "$@"
            else
                exit 1
            fi
            ;;
    esac
}

# Execute main function with all arguments
main "$@"