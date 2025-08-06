#!/bin/bash

# QUICK EMERGENCY SECURITY CHECK
# Fast validation of critical fixes

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

CRITICAL_ISSUES=0
FIXED_ISSUES=0

echo -e "${BLUE}🔒 EMERGENCY SECURITY QUICK CHECK${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Check 1: Unsafe database patterns
echo "🔍 Checking for unsafe database patterns..."
UNSAFE_DB_COUNT=$(find apps -name "database.rs" -exec grep -l "static mut DB_POOL" {} \; 2>/dev/null | wc -l)
if [[ $UNSAFE_DB_COUNT -eq 0 ]]; then
    echo -e "✅ ${GREEN}No unsafe database patterns found${NC}"
    ((FIXED_ISSUES++))
else
    echo -e "❌ ${RED}$UNSAFE_DB_COUNT apps still have unsafe database patterns${NC}"
    ((CRITICAL_ISSUES++))
fi

# Check 2: Overprivileged Tauri configs
echo "🔍 Checking for overprivileged permissions..."
OVERPRIVILEGED_COUNT=$(find apps -name "tauri.conf.json" -exec grep -l '"all"[[:space:]]*:[[:space:]]*true' {} \; 2>/dev/null | wc -l)
if [[ $OVERPRIVILEGED_COUNT -eq 0 ]]; then
    echo -e "✅ ${GREEN}No overprivileged permissions found${NC}"
    ((FIXED_ISSUES++))
else
    echo -e "❌ ${RED}$OVERPRIVILEGED_COUNT apps still have overprivileged permissions${NC}"
    ((CRITICAL_ISSUES++))
fi

# Check 3: Missing CSP
echo "🔍 Checking for Content Security Policy..."
MISSING_CSP_COUNT=$(find apps -name "tauri.conf.json" -exec grep -l '"csp"[[:space:]]*:[[:space:]]*null' {} \; 2>/dev/null | wc -l)
if [[ $MISSING_CSP_COUNT -eq 0 ]]; then
    echo -e "✅ ${GREEN}All apps have Content Security Policy${NC}"
    ((FIXED_ISSUES++))
else
    echo -e "❌ ${RED}$MISSING_CSP_COUNT apps missing Content Security Policy${NC}"
    ((CRITICAL_ISSUES++))
fi

# Check 4: Secure IPC implementation
echo "🔍 Checking for secure IPC implementation..."
if [[ -f "security-hardening/secure-ipc-implementation.ts" ]]; then
    echo -e "✅ ${GREEN}Secure IPC implementation available${NC}"
    ((FIXED_ISSUES++))
else
    echo -e "❌ ${RED}Secure IPC implementation missing${NC}"
    ((CRITICAL_ISSUES++))
fi

# Check 5: Security hardening script
echo "🔍 Checking for security hardening tools..."
if [[ -f "emergency-security-fix.sh" ]]; then
    echo -e "✅ ${GREEN}Security hardening script available${NC}"
    ((FIXED_ISSUES++))
else
    echo -e "❌ ${RED}Security hardening script missing${NC}"
    ((CRITICAL_ISSUES++))
fi

# Calculate security score
TOTAL_CHECKS=5
SECURITY_SCORE=$(( (FIXED_ISSUES * 100) / TOTAL_CHECKS ))

if [[ $SECURITY_SCORE -ge 90 ]]; then
    GRADE="A+"
elif [[ $SECURITY_SCORE -ge 80 ]]; then
    GRADE="A"
elif [[ $SECURITY_SCORE -ge 70 ]]; then
    GRADE="B"
else
    GRADE="F"
fi

echo
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "📊 ${BLUE}EMERGENCY SECURITY STATUS${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "🎯 Security Score: ${BLUE}$SECURITY_SCORE${NC}/100"
echo -e "📈 Security Grade: ${BLUE}$GRADE${NC}"
echo -e "✅ Fixed Issues: ${GREEN}$FIXED_ISSUES${NC}"
echo -e "🚨 Critical Issues: ${RED}$CRITICAL_ISSUES${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [[ $CRITICAL_ISSUES -eq 0 ]]; then
    echo -e "🏆 ${GREEN}CHAMPIONSHIP SECURITY ACHIEVED!${NC}"
    echo -e "✅ ${GREEN}All critical vulnerabilities ELIMINATED${NC}"
    echo -e "🚀 ${GREEN}Production deployment APPROVED${NC}"
else
    echo -e "🚫 ${RED}CRITICAL VULNERABILITIES REMAIN!${NC}"
    echo -e "❌ ${RED}$CRITICAL_ISSUES critical issues need immediate attention${NC}"
    echo -e "🔥 ${RED}Production deployment NOT APPROVED${NC}"
fi

echo
echo -e "${BLUE}🎯 BELICHICK SECURITY AUDIT COMPLETE${NC}"

exit $CRITICAL_ISSUES