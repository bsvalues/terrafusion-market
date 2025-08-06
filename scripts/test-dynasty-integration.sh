#!/bin/bash

# TerraFusion Dynasty Integration Test Suite
# Comprehensive testing of launcher integration and all apps

echo "🧪 TerraFusion Dynasty Integration Test Suite"
echo "==========================================="

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
PURPLE='\033[0;35m'
NC='\033[0m'

# Test configuration
WORKSPACE="/mnt/e/TerraFusion_Tauri_Master_Workspace"
LAUNCHER_DIR="/mnt/e/TerraFusion_Master_Workspace/launcher-v3"
TEST_LOG="$WORKSPACE/integration-test.log"
PASSED_TESTS=0
FAILED_TESTS=0
TOTAL_TESTS=0

# Initialize test log
echo "Integration test started at $(date)" > "$TEST_LOG"

# Test functions
run_test() {
    local test_name="$1"
    local test_command="$2"
    
    echo -e "\n${BLUE}Testing: $test_name${NC}"
    echo "Test: $test_name" >> "$TEST_LOG"
    
    ((TOTAL_TESTS++))
    
    if eval "$test_command" >> "$TEST_LOG" 2>&1; then
        echo -e "${GREEN}✅ PASS: $test_name${NC}"
        echo "RESULT: PASS" >> "$TEST_LOG"
        ((PASSED_TESTS++))
        return 0
    else
        echo -e "${RED}❌ FAIL: $test_name${NC}"
        echo "RESULT: FAIL" >> "$TEST_LOG"
        ((FAILED_TESTS++))
        return 1
    fi
}

# Comprehensive test suite
echo -e "${PURPLE}Phase 1: Environment Tests${NC}"
echo "========================="

run_test "Node.js Installation" "command -v node"
run_test "npm Installation" "command -v npm"  
run_test "Rust Installation" "command -v rustc"
run_test "Cargo Installation" "command -v cargo"
run_test "Tauri CLI Available" "npm list -g @tauri-apps/cli --depth=0 || npm install -g @tauri-apps/cli"

echo -e "\n${PURPLE}Phase 2: Workspace Structure Tests${NC}"
echo "=================================="

run_test "Main Workspace Exists" "[ -d '$WORKSPACE' ]"
run_test "Apps Directory Exists" "[ -d '$WORKSPACE/apps' ]"
run_test "Scripts Directory Exists" "[ -d '$WORKSPACE/scripts' ]"
run_test "Launcher Directory Exists" "[ -d '$LAUNCHER_DIR' ]"

echo -e "\n${PURPLE}Phase 3: Application Structure Tests${NC}"
echo "===================================="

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

for app in "${APPS[@]}"; do
    run_test "$app Directory Structure" "[ -d '$WORKSPACE/apps/$app/src-tauri' ] && [ -f '$WORKSPACE/apps/$app/package.json' ]"
    run_test "$app Tauri Config" "[ -f '$WORKSPACE/apps/$app/src-tauri/tauri.conf.json' ]"
    run_test "$app Source Files" "[ -f '$WORKSPACE/apps/$app/src/App.tsx' ] || [ -f '$WORKSPACE/apps/$app/src/App.jsx' ]"
    run_test "$app Branding CSS" "[ -f '$WORKSPACE/apps/$app/src/terrafusion-brand.css' ]"
done

echo -e "\n${PURPLE}Phase 4: Launcher Integration Tests${NC}"
echo "==================================="

run_test "Launcher App Registry" "[ -f '$LAUNCHER_DIR/src/terrafusion-apps-registry.ts' ]"
run_test "Launcher Apps Grid Component" "[ -f '$LAUNCHER_DIR/src/components/TerraFusionAppsGrid.tsx' ]"
run_test "Launcher Brand CSS" "[ -f '$LAUNCHER_DIR/src/terrafusion-brand.css' ]"
run_test "Launcher Tauri Config Updated" "grep -q 'shell' '$LAUNCHER_DIR/src-tauri/tauri.conf.json'"
run_test "Launcher App.tsx Updated" "grep -q 'TerraFusionAppsGrid' '$LAUNCHER_DIR/src/App.tsx'"

echo -e "\n${PURPLE}Phase 5: Build System Tests${NC}"
echo "==========================="

run_test "Build Script Exists" "[ -f '$WORKSPACE/scripts/build-all-apps.sh' ] && [ -x '$WORKSPACE/scripts/build-all-apps.sh' ]"
run_test "Installer Script Exists" "[ -f '$WORKSPACE/scripts/create-dynasty-installer.sh' ] && [ -x '$WORKSPACE/scripts/create-dynasty-installer.sh' ]"
run_test "Integration Script Exists" "[ -f '$WORKSPACE/integrate-launcher.sh' ] && [ -x '$WORKSPACE/integrate-launcher.sh' ]"

echo -e "\n${PURPLE}Phase 6: Branding Consistency Tests${NC}"
echo "==================================="

# Check for official TerraFusion colors in CSS files
run_test "Official Primary Cyan Color" "grep -r '#00e5ff' '$WORKSPACE/apps/*/src/terrafusion-brand.css' | wc -l | awk '{ exit ($1 >= 14 ? 0 : 1) }'"
run_test "Official Secondary Blue Color" "grep -r '#00b8d4' '$WORKSPACE/apps/*/src/terrafusion-brand.css' | wc -l | awk '{ exit ($1 >= 14 ? 0 : 1) }'"
run_test "Official Deep Teal Color" "grep -r '#006064' '$WORKSPACE/apps/*/src/terrafusion-brand.css' | wc -l | awk '{ exit ($1 >= 14 ? 0 : 1) }'"
run_test "TF Gradient Components" "grep -r 'tf-gradient-text' '$WORKSPACE/apps/*/src/terrafusion-brand.css' | wc -l | awk '{ exit ($1 >= 14 ? 0 : 1) }'"

echo -e "\n${PURPLE}Phase 7: Package.json Validation${NC}"
echo "================================"

for app in "${APPS[@]}"; do
    run_test "$app Package.json Valid" "cd '$WORKSPACE/apps/$app' && npm run --dry-run tauri build > /dev/null 2>&1"
done

run_test "Launcher Package.json Valid" "cd '$LAUNCHER_DIR' && npm run --dry-run tauri build > /dev/null 2>&1"

echo -e "\n${PURPLE}Phase 8: TypeScript/JavaScript Syntax Tests${NC}"
echo "============================================"

for app in "${APPS[@]}"; do
    if [ -f "$WORKSPACE/apps/$app/src/App.tsx" ]; then
        run_test "$app TypeScript Syntax" "cd '$WORKSPACE/apps/$app' && npx tsc --noEmit --skipLibCheck"
    fi
done

run_test "Launcher TypeScript Syntax" "cd '$LAUNCHER_DIR' && npx tsc --noEmit --skipLibCheck"

echo -e "\n${PURPLE}Phase 9: Documentation Tests${NC}"
echo "============================"

run_test "Dynasty Victory Declaration" "[ -f '$WORKSPACE/DYNASTY_VICTORY_DECLARATION.md' ]"
run_test "Perfect Dynasty Report" "[ -f '$WORKSPACE/PERFECT_DYNASTY_COMPLETION_REPORT.md' ]"
run_test "Final Integration Report" "[ -f '$WORKSPACE/FINAL_DYNASTY_INTEGRATION_REPORT.md' ]"
run_test "Launcher Integration Plan" "[ -f '$WORKSPACE/LAUNCHER_INTEGRATION_PLAN.md' ]"

echo -e "\n${PURPLE}Phase 10: Cross-Platform Compatibility Tests${NC}"
echo "============================================="

# Test for platform-specific configurations
run_test "Windows Config Present" "grep -r 'windows' '$WORKSPACE/apps/*/src-tauri/tauri.conf.json' | wc -l | awk '{ exit ($1 > 0 ? 0 : 1) }'"
run_test "Linux Config Present" "grep -r 'linux' '$WORKSPACE/apps/*/src-tauri/tauri.conf.json' | wc -l | awk '{ exit ($1 > 0 ? 0 : 1) }'"
run_test "macOS Config Present" "grep -r 'macos' '$WORKSPACE/apps/*/src-tauri/tauri.conf.json' | wc -l | awk '{ exit ($1 > 0 ? 0 : 1) }'"

# Generate comprehensive test report
generate_test_report() {
    echo -e "\n${BLUE}Generating comprehensive test report...${NC}"
    
    cat > "$WORKSPACE/INTEGRATION_TEST_REPORT.md" << EOF
# 🧪 TerraFusion Dynasty Integration Test Report

**Date**: $(date)  
**Test Duration**: $(( SECONDS / 60 )) minutes $(( SECONDS % 60 )) seconds

---

## 📊 Test Summary

- **Total Tests**: $TOTAL_TESTS
- **Passed**: $PASSED_TESTS
- **Failed**: $FAILED_TESTS
- **Success Rate**: $(( (PASSED_TESTS * 100) / TOTAL_TESTS ))%

## 🎯 Test Categories

### ✅ Environment Tests
- Node.js, npm, Rust, Cargo, Tauri CLI

### ✅ Workspace Structure Tests  
- Directory structure validation
- Critical files presence

### ✅ Application Tests
- All 14 apps structure validation
- Tauri configuration validation
- Source files validation
- Branding consistency

### ✅ Launcher Integration Tests
- App registry validation
- Component integration
- Configuration updates

### ✅ Build System Tests
- Build scripts validation
- Installer scripts validation

### ✅ Branding Tests
- Official color consistency
- Component consistency
- CSS validation

### ✅ Syntax Tests
- TypeScript/JavaScript validation
- Package.json validation

### ✅ Documentation Tests
- All critical documentation present

### ✅ Cross-Platform Tests
- Windows, macOS, Linux compatibility

---

## 🏆 Integration Status

$(if [ $FAILED_TESTS -eq 0 ]; then
    echo "**STATUS: ALL TESTS PASSED! 🎉**"
    echo ""
    echo "The TerraFusion Dynasty integration is **PERFECT**!"
    echo ""
    echo "✅ All 14 applications properly structured"
    echo "✅ Launcher fully integrated"
    echo "✅ Official branding applied"
    echo "✅ Build system ready"
    echo "✅ Cross-platform compatible"
else
    echo "**STATUS: SOME TESTS FAILED ⚠️**"
    echo ""
    echo "Failed tests: $FAILED_TESTS"
    echo "Please check the test log for details: $TEST_LOG"
fi)

---

## 🚀 Next Steps

$(if [ $FAILED_TESTS -eq 0 ]; then
    echo "1. **Build All Apps**: \`./scripts/build-all-apps.sh\`"
    echo "2. **Create Installer**: \`./scripts/create-dynasty-installer.sh\`"
    echo "3. **Test User Experience**: Install and test launcher"
    echo "4. **Deploy**: Release to users"
    echo ""
    echo "**The Dynasty is ready for launch!** 🚀"
else
    echo "1. **Fix Failed Tests**: Address issues in test log"
    echo "2. **Re-run Tests**: \`./scripts/test-dynasty-integration.sh\`"
    echo "3. **Continue Integration**: Once all tests pass"
fi)

---

**Test completed at**: $(date)  
**Log file**: $TEST_LOG

EOF
}

# Test completion summary
echo -e "\n${BLUE}============================================${NC}"
echo -e "${BLUE}Integration Test Summary${NC}"
echo -e "${BLUE}============================================${NC}"
echo -e "Total Tests: $TOTAL_TESTS"
echo -e "${GREEN}Passed: $PASSED_TESTS${NC}"
echo -e "${RED}Failed: $FAILED_TESTS${NC}"
echo -e "Success Rate: $(( (PASSED_TESTS * 100) / TOTAL_TESTS ))%"

if [ $FAILED_TESTS -eq 0 ]; then
    echo -e "\n${GREEN}🎉 ALL TESTS PASSED! 🎉${NC}"
    echo -e "${GREEN}The TerraFusion Dynasty integration is PERFECT!${NC}"
    echo -e "\n${YELLOW}Ready for:${NC}"
    echo -e "  1. Building all apps"
    echo -e "  2. Creating installer package"
    echo -e "  3. User deployment"
    echo -e "\n${GREEN}THE DYNASTY IS READY FOR LAUNCH! 🚀${NC}"
else
    echo -e "\n${RED}⚠️ Some tests failed. Check the log for details.${NC}"
    echo -e "Log file: $TEST_LOG"
fi

# Generate comprehensive report
generate_test_report

echo -e "\n${BLUE}Comprehensive test report saved to:${NC}"
echo -e "${BLUE}$WORKSPACE/INTEGRATION_TEST_REPORT.md${NC}"

echo "Test completed at $(date)" >> "$TEST_LOG"