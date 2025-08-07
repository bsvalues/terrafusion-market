#!/bin/bash

# TerraFusion Status Update Script
# Updates PRODUCTION_STATUS.md with current build and validation results

set -e

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly STATUS_FILE="$SCRIPT_DIR/PRODUCTION_STATUS.md"
readonly DEPLOYMENT_DIR="$SCRIPT_DIR/deployment-packages"

# Colors
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m'

echo -e "${BLUE}📊 Updating TerraFusion Production Status Dashboard${NC}"

# Check if build has been run
if [[ -d "$DEPLOYMENT_DIR" ]] && [[ -n "$(find "$DEPLOYMENT_DIR" -name "*.tar.gz" -type f 2>/dev/null)" ]]; then
    BUILD_STATUS="✅ COMPLETED"
    BUILD_READINESS="75%"
    
    # Count successful builds
    PACKAGE_COUNT=$(find "$DEPLOYMENT_DIR" -name "*.tar.gz" -not -name "terrafusion-complete-*" -type f | wc -l)
    
    if [[ $PACKAGE_COUNT -eq 14 ]]; then
        BUILD_READINESS="100%"
        OVERALL_STATUS="🎯 BUILD COMPLETE"
    else
        OVERALL_STATUS="⚠️ PARTIAL BUILD ($PACKAGE_COUNT/14)"
    fi
else
    BUILD_STATUS="⏳ PENDING"
    BUILD_READINESS="0%"
    OVERALL_STATUS="🔄 INITIALIZATION REQUIRED"
fi

# Check if validation has been run
VALIDATION_STATUS="⏳ PENDING"
VALIDATION_LOGS=$(find . -name "validation-logs" -type d 2>/dev/null | head -1)
if [[ -n "$VALIDATION_LOGS" ]]; then
    RECENT_VALIDATION=$(find "$VALIDATION_LOGS" -name "VALIDATION_REPORT_*.md" -type f 2>/dev/null | head -1)
    if [[ -n "$RECENT_VALIDATION" ]]; then
        if grep -q "Overall Status.*PASS" "$RECENT_VALIDATION" 2>/dev/null; then
            VALIDATION_STATUS="✅ PASSED"
            if [[ "$BUILD_STATUS" == "✅ COMPLETED" ]]; then
                OVERALL_STATUS="🚀 DEPLOYMENT READY"
                BUILD_READINESS="100%"
            fi
        else
            VALIDATION_STATUS="❌ FAILED"
            OVERALL_STATUS="⚠️ VALIDATION ISSUES"
        fi
    fi
fi

# Get system info
NODE_VERSION=$(node --version 2>/dev/null || echo "Not installed")
RUST_VERSION=$(rustc --version 2>/dev/null | awk '{print $2}' || echo "Not installed")
CURRENT_TIME=$(date)

# Update the status file (just the header section)
sed -i "s/\*\*Last Updated\*\*:.*/\*\*Last Updated\**: $CURRENT_TIME (Auto-updated)/" "$STATUS_FILE"
sed -i "s/🔄 Status:.*/🔄 Status: $OVERALL_STATUS/" "$STATUS_FILE"
sed -i "s/📊 Readiness:.*/📊 Readiness: $BUILD_READINESS/" "$STATUS_FILE"

# Update system requirements
if [[ "$NODE_VERSION" != "Not installed" ]]; then
    sed -i "s/| \*\*Node.js\*\* | ⏳ Check Required.*/| **Node.js** | ✅ Installed | $NODE_VERSION |/" "$STATUS_FILE"
else
    sed -i "s/| \*\*Node.js\*\* | .*/| **Node.js** | ❌ Missing | Version ≥18.0.0 needed |/" "$STATUS_FILE"
fi

if [[ "$RUST_VERSION" != "Not installed" ]]; then
    sed -i "s/| \*\*Rust\*\* | ⏳ Check Required.*/| **Rust** | ✅ Installed | $RUST_VERSION |/" "$STATUS_FILE"
else
    sed -i "s/| \*\*Rust\*\* | .*/| **Rust** | ❌ Missing | Version ≥1.70.0 needed |/" "$STATUS_FILE"
fi

if command -v cargo >/dev/null 2>&1; then
    sed -i "s/| \*\*Tauri CLI\*\* | ⏳ Check Required.*/| **Tauri CLI** | ✅ Available | Ready for builds |/" "$STATUS_FILE"
fi

echo -e "${GREEN}✅ Status dashboard updated successfully${NC}"
echo -e "${YELLOW}📋 Current Status:${NC}"
echo -e "   Overall: $OVERALL_STATUS"  
echo -e "   Build: $BUILD_STATUS"
echo -e "   Validation: $VALIDATION_STATUS"
echo -e "   Readiness: $BUILD_READINESS"
echo
echo -e "${BLUE}📖 View full status: cat PRODUCTION_STATUS.md${NC}"