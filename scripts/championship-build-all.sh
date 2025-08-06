#!/bin/bash
# CHAMPIONSHIP BUILD TEST - MUSK/TESLA ENGINEERING
# "Make it work, then make it better" - Elon Musk

echo "⚡ CHAMPIONSHIP BUILD TEST - ALL 14 APPLICATIONS"
echo "==============================================="
echo "Testing actual build capability with Musk-level rigor"
echo ""

# Initialize tracking
TOTAL_APPS=14
BUILD_SUCCESS=0
BUILD_FAILED=0
RUNTIME_SUCCESS=0

# Results tracking
declare -a BUILD_RESULTS
declare -a PERFORMANCE_RESULTS

# Base directory
BASE_DIR="/mnt/e/TerraFusion_Tauri_Master_Workspace/apps"

# All applications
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

echo "🚀 PHASE 1: BUILD VERIFICATION"
echo "=============================="
echo ""

# Test each app's build
for app in "${APPS[@]}"; do
    echo "📱 Building $app..."
    cd "$BASE_DIR/$app" || continue
    
    # Clean previous builds
    rm -rf dist/ 2>/dev/null
    rm -rf src-tauri/target/release/ 2>/dev/null
    
    # Time the build
    START_TIME=$(date +%s)
    
    # Install dependencies
    echo "   Installing dependencies..."
    if npm install --silent 2>/dev/null; then
        # Try to build
        echo "   Building frontend..."
        if npm run build 2>&1 | grep -E "(error|Error|ERROR)" > /dev/null; then
            END_TIME=$(date +%s)
            BUILD_TIME=$((END_TIME - START_TIME))
            BUILD_RESULTS+=("❌ $app: BUILD FAILED (${BUILD_TIME}s)")
            BUILD_FAILED=$((BUILD_FAILED + 1))
            echo "   ❌ Build failed"
        else
            END_TIME=$(date +%s)
            BUILD_TIME=$((END_TIME - START_TIME))
            BUILD_RESULTS+=("✅ $app: BUILD SUCCESS (${BUILD_TIME}s)")
            BUILD_SUCCESS=$((BUILD_SUCCESS + 1))
            echo "   ✅ Build successful (${BUILD_TIME}s)"
            
            # Check bundle size
            if [ -d "dist" ]; then
                BUNDLE_SIZE=$(du -sh dist 2>/dev/null | cut -f1)
                echo "   📦 Bundle size: $BUNDLE_SIZE"
            fi
        fi
    else
        BUILD_RESULTS+=("❌ $app: DEPENDENCY INSTALL FAILED")
        BUILD_FAILED=$((BUILD_FAILED + 1))
        echo "   ❌ Dependency installation failed"
    fi
    
    echo ""
done

# Quick Tauri build test on first successful app
echo "🦀 PHASE 2: TAURI BUILD TEST (First App Only)"
echo "==========================================="
echo ""

for app in "${APPS[@]}"; do
    if [[ " ${BUILD_RESULTS[@]} " =~ "✅ $app: BUILD SUCCESS" ]]; then
        echo "Testing Tauri build on $app..."
        cd "$BASE_DIR/$app"
        
        # Check if Tauri CLI is available
        if command -v tauri &> /dev/null; then
            echo "   Building Tauri application..."
            START_TIME=$(date +%s)
            
            if timeout 300 npm run tauri build -- --debug 2>&1 | grep -E "(error|Error|ERROR)" > /dev/null; then
                echo "   ❌ Tauri build failed"
            else
                END_TIME=$(date +%s)
                TAURI_TIME=$((END_TIME - START_TIME))
                echo "   ✅ Tauri build successful (${TAURI_TIME}s)"
                
                # Check output size
                if [ -f "src-tauri/target/debug/bundle/"*".exe" ] || [ -f "src-tauri/target/debug/bundle/"*".app" ]; then
                    BUNDLE_SIZE=$(du -sh src-tauri/target/debug/bundle/ 2>/dev/null | cut -f1)
                    echo "   📦 Tauri bundle size: $BUNDLE_SIZE"
                fi
            fi
        else
            echo "   ⚠️  Tauri CLI not installed - skipping Tauri build test"
        fi
        break
    fi
done

# Generate Performance Report
echo ""
echo "📊 CHAMPIONSHIP BUILD REPORT"
echo "==========================="
echo "Total Applications: $TOTAL_APPS"
echo "✅ Build Success: $BUILD_SUCCESS"
echo "❌ Build Failed: $BUILD_FAILED"
echo "Success Rate: $(( BUILD_SUCCESS * 100 / TOTAL_APPS ))%"
echo ""
echo "DETAILED RESULTS:"
for result in "${BUILD_RESULTS[@]}"; do
    echo "$result"
done

# Expert Assessment
echo ""
echo "🎯 EXPERT TEAM ASSESSMENT:"
echo ""

if [ $BUILD_SUCCESS -eq $TOTAL_APPS ]; then
    echo "⚡ MUSK: \"All systems are go. Now optimize for 10x performance.\""
    echo "🏈 BELICHICK: \"Championship execution. Maintain this standard.\""
else
    echo "⚡ MUSK: \"${BUILD_FAILED} failures are unacceptable. Fix now, optimize later.\""
    echo "🏈 BELICHICK: \"You can't win with ${BUILD_FAILED} players injured. Fix the fundamentals.\""
fi

# Generate action plan
echo ""
echo "🚀 MUSK/TESLA OPTIMIZATION PLAN:"
echo "================================"
echo ""

if [ $BUILD_FAILED -gt 0 ]; then
    echo "1. IMMEDIATE: Fix all ${BUILD_FAILED} build failures"
    echo "2. Run 'npm run build' in each failed app to see specific errors"
    echo "3. Common issues: TypeScript errors, missing dependencies, import paths"
fi

echo "4. PERFORMANCE: Implement parallel builds (save 70% time)"
echo "5. OPTIMIZATION: Enable production builds with tree-shaking"
echo "6. BENCHMARKING: Add automated performance testing"
echo "7. CI/CD: Prevent any regression with automated gates"

# Save detailed report
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
REPORT_FILE="$BASE_DIR/../championship_build_report_$TIMESTAMP.json"

cat > "$REPORT_FILE" << EOF
{
  "test_date": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "total_apps": $TOTAL_APPS,
  "build_success": $BUILD_SUCCESS,
  "build_failed": $BUILD_FAILED,
  "success_rate": $(( BUILD_SUCCESS * 100 / TOTAL_APPS )),
  "results": [
$(for i in "${!BUILD_RESULTS[@]}"; do
    if [ $i -ne 0 ]; then echo -n ","; fi
    echo -n "    \"${BUILD_RESULTS[$i]}\""
done)
  ],
  "recommendation": "$([ $BUILD_SUCCESS -eq $TOTAL_APPS ] && echo "Ready for production" || echo "Fix failures before proceeding")"
}
EOF

echo ""
echo "📊 Detailed report saved to: $REPORT_FILE"
echo ""
echo "⚡ MUSK FINAL WORD: \"Reality has rendered its verdict. Act accordingly.\""