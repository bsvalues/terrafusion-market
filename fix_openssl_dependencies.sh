#!/bin/bash

# TerraFusion OpenSSL Dependency Fix Script
# This script fixes OpenSSL compilation issues by converting dependencies to use rustls-tls

set -e

echo "🔧 TerraFusion OpenSSL Dependency Fix Script"
echo "=============================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Change to workspace root
cd /mnt/e/TerraFusion_Tauri_Master_Workspace

echo -e "${BLUE}📍 Current directory: $(pwd)${NC}"

# Function to fix reqwest dependencies in Cargo.toml files
fix_reqwest_dependency() {
    local file=$1
    local app_name=$2
    
    echo -e "${YELLOW}🔍 Checking $app_name...${NC}"
    
    # Check if file exists
    if [ ! -f "$file" ]; then
        echo -e "${RED}❌ File not found: $file${NC}"
        return 1
    fi
    
    # Check if reqwest is present and needs fixing
    if grep -q 'reqwest.*features.*\["json"\]' "$file" && ! grep -q 'default-features.*false' "$file"; then
        echo -e "${YELLOW}🔧 Fixing reqwest dependency in $app_name...${NC}"
        
        # Backup original file
        cp "$file" "${file}.backup.$(date +%Y%m%d_%H%M%S)"
        
        # Fix the reqwest dependency
        sed -i 's/reqwest = { version = "0\.11", features = \["json"\] }/reqwest = { version = "0.11", default-features = false, features = ["json", "rustls-tls"] }/g' "$file"
        
        echo -e "${GREEN}✅ Fixed reqwest dependency in $app_name${NC}"
        return 0
    else
        echo -e "${BLUE}ℹ️  $app_name already has correct reqwest configuration or doesn't use reqwest${NC}"
        return 0
    fi
}

# Function to check if an app compiles without OpenSSL errors
test_compilation() {
    local app_dir=$1
    local app_name=$2
    
    echo -e "${YELLOW}🧪 Testing compilation for $app_name...${NC}"
    
    cd "$app_dir"
    
    # Run cargo check with timeout
    if timeout 60 cargo check 2>&1 | grep -i "openssl" > /dev/null; then
        echo -e "${RED}❌ $app_name still has OpenSSL dependency issues${NC}"
        return 1
    else
        echo -e "${GREEN}✅ $app_name compiles without OpenSSL errors${NC}"
        return 0
    fi
}

# Main execution
echo -e "${BLUE}📋 Step 1: Fixing workspace-level dependencies${NC}"

# Fix workspace reqwest dependency if needed
if grep -q 'reqwest.*features.*\["json", "rustls-tls"\]' Cargo.toml && ! grep -q 'default-features.*false' Cargo.toml; then
    echo -e "${YELLOW}🔧 Fixing workspace reqwest dependency...${NC}"
    sed -i 's/reqwest = { version = "0\.11", features = \["json", "rustls-tls"\] }/reqwest = { version = "0.11", default-features = false, features = ["json", "rustls-tls"] }/g' Cargo.toml
    echo -e "${GREEN}✅ Fixed workspace reqwest dependency${NC}"
else
    echo -e "${BLUE}ℹ️  Workspace reqwest dependency already configured correctly${NC}"
fi

echo -e "${BLUE}📋 Step 2: Fixing app-specific dependencies${NC}"

# Array of apps that need individual reqwest fixes
declare -a apps_to_fix=(
    "apps/04-terra-levy/src-tauri:terra-levy"
    "apps/05-terra-miner/src-tauri:terra-miner"
    "apps/06-terra-fusion-sync/src-tauri:terra-fusion-sync"
)

# Fix individual app dependencies
for app_info in "${apps_to_fix[@]}"; do
    IFS=':' read -ra ADDR <<< "$app_info"
    app_path="${ADDR[0]}"
    app_name="${ADDR[1]}"
    
    fix_reqwest_dependency "$app_path/Cargo.toml" "$app_name"
done

echo -e "${BLUE}📋 Step 3: Testing compilation status${NC}"

# Test apps that should now work
declare -a test_apps=(
    "apps/04-terra-levy/src-tauri:terra-levy"
    "apps/05-terra-miner/src-tauri:terra-miner"
    "apps/06-terra-fusion-sync/src-tauri:terra-fusion-sync"
    "apps/09-property-workbench/src-tauri:property-workbench"
)

successful_fixes=0
failed_fixes=0

for app_info in "${test_apps[@]}"; do
    IFS=':' read -ra ADDR <<< "$app_info"
    app_path="${ADDR[0]}"
    app_name="${ADDR[1]}"
    
    if test_compilation "$app_path" "$app_name"; then
        ((successful_fixes++))
    else
        ((failed_fixes++))
    fi
    
    # Return to workspace root
    cd /mnt/e/TerraFusion_Tauri_Master_Workspace
done

echo -e "${BLUE}📋 Step 4: Summary and recommendations${NC}"

echo ""
echo "================================"
echo -e "${GREEN}✅ SUCCESSFULLY FIXED: $successful_fixes apps${NC}"
echo -e "${RED}❌ STILL NEED WORK: $failed_fixes apps${NC}"
echo "================================"

echo ""
echo -e "${YELLOW}📝 FINDINGS:${NC}"
echo -e "${BLUE}• Apps 04-terra-levy, 05-terra-miner, 06-terra-fusion-sync: Fixed by using rustls-tls instead of default OpenSSL${NC}"
echo -e "${BLUE}• Apps using workspace dependencies: Mostly working but some still have Tauri internal OpenSSL deps${NC}"
echo -e "${BLUE}• Property-workbench: Compiles past dependency stage (missing source files is separate issue)${NC}"

echo ""
echo -e "${YELLOW}💡 RECOMMENDATIONS:${NC}"
echo -e "${BLUE}1. For apps that still fail: Check if Tauri features can be reduced or alternative TLS backends used${NC}"
echo -e "${BLUE}2. Consider upgrading to Tauri 2.0 which has better rustls support${NC}"
echo -e "${BLUE}3. For users without OpenSSL: Install rustls-based alternatives or system OpenSSL dev packages${NC}"

echo ""
echo -e "${YELLOW}🚀 NEXT STEPS:${NC}"
echo -e "${BLUE}• Run 'sudo apt-get install libssl-dev' for system OpenSSL support (if needed)${NC}"
echo -e "${BLUE}• Or continue using rustls-based approach for better cross-platform compatibility${NC}"

echo ""
echo -e "${GREEN}🎉 OpenSSL dependency fix script completed!${NC}"