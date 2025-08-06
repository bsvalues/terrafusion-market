#!/bin/bash
# CHAMPIONSHIP AUDIT SCRIPT V2 - WITH CORRECT APP NAMES
# The Truth Shall Set You Free

echo "🏆 CHAMPIONSHIP BUILD AUDIT V2 - ACTUAL REALITY CHECK"
echo "====================================================="
echo "Testing the ACTUAL applications that exist"
echo ""

# Function to test individual app
test_app() {
    local app_name=$1
    local app_path=$2
    
    echo "📱 Testing $app_name..."
    cd "$app_path" || {
        echo "❌ FAIL: Cannot access $app_name directory"
        return 1
    }
    
    # Check for package.json
    if [ ! -f "package.json" ]; then
        echo "❌ FAIL: No package.json found"
        return 1
    fi
    
    # Check for required Tauri files
    if [ ! -f "src-tauri/Cargo.toml" ]; then
        echo "❌ FAIL: Not a Tauri app (missing src-tauri/Cargo.toml)"
        return 1
    fi
    
    # Check for icon
    if [ ! -f "src-tauri/icons/icon.ico" ]; then
        echo "⚠️  WARNING: Missing src-tauri/icons/icon.ico"
    fi
    
    # Quick build test (just check if npm run build exists)
    if ! grep -q "\"build\"" package.json; then
        echo "❌ FAIL: No build script in package.json"
        return 1
    fi
    
    echo "✅ PASS: $app_name appears to be properly configured"
    return 0
}

# Initialize counters
TOTAL_APPS=0
PASSED_APPS=0
FAILED_APPS=0
WARNING_APPS=0

# Results array
declare -a RESULTS

# Base directory
BASE_DIR="/mnt/e/TerraFusion_Tauri_Master_Workspace/apps"

# ACTUAL applications (based on directory listing)
declare -a APPS=(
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

echo "🔍 REAL AUDIT: Testing ${#APPS[@]} ACTUAL applications"
echo ""

for app in "${APPS[@]}"; do
    TOTAL_APPS=$((TOTAL_APPS + 1))
    app_path="$BASE_DIR/$app"
    
    if test_app "$app" "$app_path"; then
        # Check for specific issues
        if [ ! -f "$app_path/src-tauri/icons/icon.ico" ]; then
            WARNING_APPS=$((WARNING_APPS + 1))
            RESULTS+=("⚠️  $app: CONFIGURED (missing icon.ico)")
        else
            PASSED_APPS=$((PASSED_APPS + 1))
            RESULTS+=("✅ $app: READY")
        fi
    else
        FAILED_APPS=$((FAILED_APPS + 1))
        RESULTS+=("❌ $app: FAILED")
    fi
    
    echo "---"
done

# Quick deep dive on a sample app
echo ""
echo "🔬 DEEP DIVE: Checking first app build capability..."
cd "$BASE_DIR/01-terra-agent"
echo "   Running npm install on terra-agent..."
if npm install --silent 2>/dev/null; then
    echo "   ✅ Dependencies installed successfully"
    echo "   Running npm run build..."
    if npm run build 2>/dev/null; then
        echo "   ✅ BUILD SUCCESS: terra-agent builds correctly!"
    else
        echo "   ❌ BUILD FAILED: terra-agent has build errors"
    fi
else
    echo "   ❌ INSTALL FAILED: Cannot install dependencies"
fi

# Generate Championship Report
echo ""
echo "🏆 CHAMPIONSHIP AUDIT RESULTS - THE REAL TRUTH"
echo "============================================="
echo "Total Applications: $TOTAL_APPS"
echo "✅ Fully Ready: $PASSED_APPS"
echo "⚠️  Missing Icons: $WARNING_APPS"
echo "❌ Failed: $FAILED_APPS"
echo ""
echo "Success Rate: $(( (PASSED_APPS + WARNING_APPS) * 100 / TOTAL_APPS ))%"
echo ""
echo "DETAILED RESULTS:"
for result in "${RESULTS[@]}"; do
    echo "$result"
done

# Expert Team Assessment
echo ""
echo "📋 EXPERT TEAM ASSESSMENT:"
echo ""
echo "🎨 JOBS/IVES: \"The apps exist but lack attention to detail (missing icons)\""
echo "⚡ MUSK: \"Stop claiming victory - actually test if they build and run\""
echo "🤖 ALTMAN: \"The AI was reporting fantasy. This is the ground truth.\""
echo "🏈 BELICHICK: \"You found the apps but haven't verified they work. Do your job.\""
echo ""

# Championship Verdict
if [ $FAILED_APPS -eq 0 ]; then
    echo "✅ CHAMPIONSHIP READY: All apps are configured for Tauri"
    echo "⚠️  BUT: Need to fix missing icons and verify actual builds"
else
    echo "❌ NOT CHAMPIONSHIP READY: $FAILED_APPS apps have configuration issues"
fi

echo ""
echo "🎯 IMMEDIATE CHAMPIONSHIP ACTIONS:"
echo "1. Fix all missing icon.ico files (affects $WARNING_APPS apps)"
echo "2. Run full build test on all 14 apps (not just config check)"
echo "3. Implement automated CI/CD to prevent regression"
echo "4. Create performance benchmarks for each app"
echo ""
echo "🏆 THE PATRIOT WAY: Details matter. Icons matter. Everything matters."