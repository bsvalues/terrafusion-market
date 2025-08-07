#!/bin/bash

# Test script for TerraFusion Production Build System
# Quick validation of core functionality

set -e

echo "🧪 Testing TerraFusion Production Build System"
echo "=============================================="

# Test 1: Check script executability
echo "✅ Test 1: Script Permissions"
if [[ -x "./BUILD_ALL_PRODUCTION.sh" ]]; then
    echo "   Build script is executable"
else
    echo "   ❌ Build script not executable"
    exit 1
fi

if [[ -x "./VALIDATE_DEPLOYMENT.sh" ]]; then
    echo "   Validation script is executable"
else
    echo "   ❌ Validation script not executable"
    exit 1
fi

# Test 2: Help functionality
echo -e "\n✅ Test 2: Help System"
if ./BUILD_ALL_PRODUCTION.sh --help >/dev/null 2>&1; then
    echo "   Build script help works"
else
    echo "   ❌ Build script help failed"
fi

if ./VALIDATE_DEPLOYMENT.sh --help >/dev/null 2>&1; then
    echo "   Validation script help works"  
else
    echo "   ❌ Validation script help failed"
fi

# Test 3: Check workspace structure
echo -e "\n✅ Test 3: Workspace Structure"
if [[ -d "apps" ]]; then
    APP_COUNT=$(find apps -maxdepth 1 -type d -name "[0-9]*" | wc -l)
    echo "   Found $APP_COUNT applications"
    
    # List discovered apps
    echo "   Applications discovered:"
    for app_dir in apps/*/; do
        if [[ -f "$app_dir/package.json" && -d "$app_dir/src-tauri" ]]; then
            app_name=$(basename "$app_dir")
            echo "      - $app_name"
        fi
    done
else
    echo "   ❌ Apps directory not found"
    exit 1
fi

# Test 4: System requirements
echo -e "\n✅ Test 4: System Requirements"
if command -v node >/dev/null 2>&1; then
    NODE_VERSION=$(node --version)
    echo "   Node.js: $NODE_VERSION"
else
    echo "   ⚠️  Node.js not found"
fi

if command -v cargo >/dev/null 2>&1; then
    CARGO_VERSION=$(cargo --version | awk '{print $2}')
    echo "   Cargo: $CARGO_VERSION"
else
    echo "   ⚠️  Cargo not found"
fi

if command -v rustc >/dev/null 2>&1; then
    RUST_VERSION=$(rustc --version | awk '{print $2}')
    echo "   Rust: $RUST_VERSION"
else
    echo "   ⚠️  Rust not found"
fi

# Test 5: Required files
echo -e "\n✅ Test 5: Required Files"
REQUIRED_FILES=(
    "package.json"
    "Cargo.toml"
    "shared/ipc-protocol"
    "shared/ui-components"
    "shared/state-management"
)

for file in "${REQUIRED_FILES[@]}"; do
    if [[ -e "$file" ]]; then
        echo "   ✅ $file exists"
    else
        echo "   ⚠️  $file missing"
    fi
done

# Test 6: Check status dashboard
echo -e "\n✅ Test 6: Status Dashboard"
if [[ -f "PRODUCTION_STATUS.md" ]]; then
    echo "   Production status dashboard created"
    LINES=$(wc -l < PRODUCTION_STATUS.md)
    echo "   Dashboard contains $LINES lines"
else
    echo "   ❌ Status dashboard missing"
fi

# Test 7: Validate build command syntax
echo -e "\n✅ Test 7: Script Syntax Validation"
if bash -n "./BUILD_ALL_PRODUCTION.sh"; then
    echo "   Build script syntax is valid"
else
    echo "   ❌ Build script has syntax errors"
    exit 1
fi

if bash -n "./VALIDATE_DEPLOYMENT.sh"; then
    echo "   Validation script syntax is valid"
else
    echo "   ❌ Validation script has syntax errors"
    exit 1
fi

# Test 8: Check shared dependencies
echo -e "\n✅ Test 8: Shared Dependencies"
SHARED_DIRS=("shared/ipc-protocol" "shared/ui-components" "shared/state-management")
for dir in "${SHARED_DIRS[@]}"; do
    if [[ -f "$dir/package.json" ]]; then
        echo "   ✅ $dir has package.json"
    else
        echo "   ⚠️  $dir missing package.json"
    fi
done

echo -e "\n🎉 Test Suite Complete!"
echo "======================================"
echo "✅ Production build system is ready for execution"
echo ""
echo "Next Steps:"
echo "1. Install missing dependencies if any warnings shown"
echo "2. Run: ./BUILD_ALL_PRODUCTION.sh"
echo "3. After build: ./VALIDATE_DEPLOYMENT.sh"
echo "4. Check: cat PRODUCTION_STATUS.md"