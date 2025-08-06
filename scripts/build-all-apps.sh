#!/bin/bash

# TerraFusion Dynasty Build Script
# Builds all 14 Tauri applications for production

echo "🏗️ Building TerraFusion Dynasty - All 14 Apps"
echo "============================================"

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Base directory
BASE_DIR="/mnt/e/TerraFusion_Tauri_Master_Workspace/apps"
BUILD_LOG="/mnt/e/TerraFusion_Tauri_Master_Workspace/build.log"

# Initialize build log
echo "Build started at $(date)" > "$BUILD_LOG"

# Array of all apps
APPS=(
    "01-terra-agent"
    "02-terra-flow"
    "03-web-audit-tracker"
    "04-terra-levy"
    "05-terra-miner"
    "06-terra-fusion-sync"
    "07-gispro"
    "08-costforge-ai"
    "09-property-workbench"
    "10-terra-insight"
    "11-terra-fusion-dashboard"
    "12-terra-fusion-assessor"
    "13-marketplace"
    "14-terra-collections"
)

# Build statistics
TOTAL_APPS=${#APPS[@]}
BUILT_SUCCESSFULLY=0
FAILED_BUILDS=0

# Function to build an app
build_app() {
    local app_dir="$1"
    local app_name="$2"
    
    echo -e "\n${BLUE}Building $app_name...${NC}"
    echo "Building $app_name at $(date)" >> "$BUILD_LOG"
    
    cd "$BASE_DIR/$app_dir"
    
    # Install dependencies
    echo "Installing dependencies..."
    npm install >> "$BUILD_LOG" 2>&1
    
    # Build the Tauri app
    echo "Building Tauri app..."
    if npm run tauri build >> "$BUILD_LOG" 2>&1; then
        echo -e "${GREEN}✅ $app_name built successfully!${NC}"
        echo "$app_name: BUILD SUCCESS" >> "$BUILD_LOG"
        ((BUILT_SUCCESSFULLY++))
        return 0
    else
        echo -e "${RED}❌ $app_name build failed!${NC}"
        echo "$app_name: BUILD FAILED" >> "$BUILD_LOG"
        ((FAILED_BUILDS++))
        return 1
    fi
}

# Function to check prerequisites
check_prerequisites() {
    echo "🔍 Checking prerequisites..."
    
    # Check Node.js
    if ! command -v node &> /dev/null; then
        echo -e "${RED}❌ Node.js is not installed${NC}"
        return 1
    fi
    echo -e "${GREEN}✓ Node.js $(node --version)${NC}"
    
    # Check npm
    if ! command -v npm &> /dev/null; then
        echo -e "${RED}❌ npm is not installed${NC}"
        return 1
    fi
    echo -e "${GREEN}✓ npm $(npm --version)${NC}"
    
    # Check Rust
    if ! command -v rustc &> /dev/null; then
        echo -e "${RED}❌ Rust is not installed${NC}"
        echo "Please install Rust: curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh"
        return 1
    fi
    echo -e "${GREEN}✓ Rust $(rustc --version)${NC}"
    
    # Check Cargo
    if ! command -v cargo &> /dev/null; then
        echo -e "${RED}❌ Cargo is not installed${NC}"
        return 1
    fi
    echo -e "${GREEN}✓ Cargo $(cargo --version)${NC}"
    
    return 0
}

# Main build process
main() {
    # Check prerequisites
    if ! check_prerequisites; then
        echo -e "${RED}Prerequisites check failed. Please install missing dependencies.${NC}"
        exit 1
    fi
    
    echo -e "\n${YELLOW}Starting build process for $TOTAL_APPS apps...${NC}"
    echo "This may take 20-30 minutes. Grab some ☕"
    
    # Build each app
    for i in "${!APPS[@]}"; do
        app="${APPS[$i]}"
        app_num=$((i + 1))
        echo -e "\n${YELLOW}[$app_num/$TOTAL_APPS]${NC} Processing $app"
        
        if [ -d "$BASE_DIR/$app" ]; then
            build_app "$app" "$app"
        else
            echo -e "${RED}❌ Directory not found: $BASE_DIR/$app${NC}"
            ((FAILED_BUILDS++))
        fi
    done
    
    # Summary
    echo -e "\n${BLUE}============================================${NC}"
    echo -e "${BLUE}Build Summary${NC}"
    echo -e "${BLUE}============================================${NC}"
    echo -e "Total Apps: $TOTAL_APPS"
    echo -e "${GREEN}Successfully Built: $BUILT_SUCCESSFULLY${NC}"
    echo -e "${RED}Failed Builds: $FAILED_BUILDS${NC}"
    
    if [ $FAILED_BUILDS -eq 0 ]; then
        echo -e "\n${GREEN}🎉 ALL APPS BUILT SUCCESSFULLY! 🎉${NC}"
        echo -e "${GREEN}The TerraFusion Dynasty is ready for deployment!${NC}"
        
        # List built executables
        echo -e "\n${BLUE}Built executables:${NC}"
        for app in "${APPS[@]}"; do
            exe_path="$BASE_DIR/$app/src-tauri/target/release"
            if [ -d "$exe_path" ]; then
                echo "✓ $exe_path/"
            fi
        done
    else
        echo -e "\n${RED}⚠️  Some builds failed. Check $BUILD_LOG for details.${NC}"
    fi
    
    echo -e "\n${BLUE}Build log saved to: $BUILD_LOG${NC}"
    echo "Build completed at $(date)" >> "$BUILD_LOG"
}

# Run main function
main

# Create a summary file for the launcher
if [ $BUILT_SUCCESSFULLY -eq $TOTAL_APPS ]; then
    cat > "$BASE_DIR/../BUILD_SUCCESS.md" << EOF
# 🏆 TerraFusion Dynasty Build Success

**Date**: $(date)  
**Status**: ALL APPS BUILT SUCCESSFULLY

## Built Applications

$(for app in "${APPS[@]}"; do
    echo "- ✅ $app"
done)

## Next Steps

1. Update the launcher with the new executables
2. Test each application
3. Create distribution packages
4. Deploy to users

The Dynasty is ready! 🚀
EOF
fi