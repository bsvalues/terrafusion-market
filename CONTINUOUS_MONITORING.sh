#!/bin/bash

# 📊 TERRAFUSION CONTINUOUS MONITORING SYSTEM
# Real-time production monitoring and alerting
# Infrastructure Intelligence, Infinite Scale

set -e

echo "════════════════════════════════════════════════════════════════════════"
echo "📊 TERRAFUSION CONTINUOUS MONITORING SYSTEM"
echo "⚡ Real-Time Production Intelligence"
echo "🎯 Domain: terrafusionmarket.io"
echo "════════════════════════════════════════════════════════════════════════"

# Configuration
DOMAIN="terrafusionmarket.io"
CHECK_INTERVAL=60  # seconds
ALERT_EMAIL="alerts@terrafusionmarket.io"
LOG_DIR="monitoring-logs"
METRICS_FILE="$LOG_DIR/metrics-$(date +%Y%m%d).json"
ALERTS_FILE="$LOG_DIR/alerts-$(date +%Y%m%d).log"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Create log directory
mkdir -p "$LOG_DIR"

# Initialize metrics
TOTAL_CHECKS=0
SUCCESSFUL_CHECKS=0
FAILED_CHECKS=0
TOTAL_RESPONSE_TIME=0
START_TIME=$(date +%s)

# Alert function
send_alert() {
    local severity=$1
    local message=$2
    local timestamp=$(date +'%Y-%m-%d %H:%M:%S')
    
    echo "[$timestamp] [$severity] $message" >> "$ALERTS_FILE"
    
    # Color code based on severity
    case $severity in
        "CRITICAL")
            echo -e "${RED}🚨 CRITICAL: $message${NC}"
            ;;
        "WARNING")
            echo -e "${YELLOW}⚠️ WARNING: $message${NC}"
            ;;
        "INFO")
            echo -e "${BLUE}ℹ️ INFO: $message${NC}"
            ;;
        "SUCCESS")
            echo -e "${GREEN}✅ SUCCESS: $message${NC}"
            ;;
    esac
}

# Check website availability
check_availability() {
    local start_ms=$(date +%s%3N)
    local status_code=$(curl -o /dev/null -s -w "%{http_code}" -m 10 "https://$DOMAIN" 2>/dev/null || echo "000")
    local end_ms=$(date +%s%3N)
    local response_time=$((end_ms - start_ms))
    
    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
    TOTAL_RESPONSE_TIME=$((TOTAL_RESPONSE_TIME + response_time))
    
    if [[ "$status_code" == "200" ]]; then
        SUCCESSFUL_CHECKS=$((SUCCESSFUL_CHECKS + 1))
        return 0
    else
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
        send_alert "CRITICAL" "Site returned status code: $status_code"
        return 1
    fi
}

# Check SSL certificate
check_ssl_certificate() {
    local days_until_expiry=$(echo | openssl s_client -servername "$DOMAIN" -connect "$DOMAIN:443" 2>/dev/null | \
        openssl x509 -noout -checkend 86400 2>/dev/null && echo "valid" || echo "expiring")
    
    if [[ "$days_until_expiry" == "expiring" ]]; then
        send_alert "WARNING" "SSL certificate expiring within 24 hours"
        return 1
    fi
    return 0
}

# Check DNS resolution
check_dns() {
    if ! nslookup "$DOMAIN" > /dev/null 2>&1; then
        send_alert "CRITICAL" "DNS resolution failed for $DOMAIN"
        return 1
    fi
    return 0
}

# Performance monitoring
check_performance() {
    local avg_response_time=0
    if [ $TOTAL_CHECKS -gt 0 ]; then
        avg_response_time=$((TOTAL_RESPONSE_TIME / TOTAL_CHECKS))
    fi
    
    # Alert if response time is too high (>3 seconds)
    if [ $avg_response_time -gt 3000 ]; then
        send_alert "WARNING" "High average response time: ${avg_response_time}ms"
    fi
    
    # Log metrics
    cat > "$METRICS_FILE" << EOF
{
    "timestamp": "$(date -Iseconds)",
    "uptime_percentage": $(echo "scale=2; $SUCCESSFUL_CHECKS * 100 / $TOTAL_CHECKS" | bc 2>/dev/null || echo "0"),
    "total_checks": $TOTAL_CHECKS,
    "successful_checks": $SUCCESSFUL_CHECKS,
    "failed_checks": $FAILED_CHECKS,
    "average_response_time_ms": $avg_response_time,
    "monitoring_duration_seconds": $(($(date +%s) - START_TIME))
}
EOF
}

# Display dashboard
display_dashboard() {
    clear
    echo "════════════════════════════════════════════════════════════════════════"
    echo "📊 TERRAFUSION MONITORING DASHBOARD"
    echo "🌐 Domain: $DOMAIN"
    echo "⏰ Time: $(date +'%Y-%m-%d %H:%M:%S')"
    echo "════════════════════════════════════════════════════════════════════════"
    
    local uptime_pct=0
    if [ $TOTAL_CHECKS -gt 0 ]; then
        uptime_pct=$(echo "scale=2; $SUCCESSFUL_CHECKS * 100 / $TOTAL_CHECKS" | bc 2>/dev/null || echo "0")
    fi
    
    echo ""
    echo "📈 METRICS:"
    echo "  • Uptime: ${uptime_pct}%"
    echo "  • Total Checks: $TOTAL_CHECKS"
    echo "  • Successful: $SUCCESSFUL_CHECKS"
    echo "  • Failed: $FAILED_CHECKS"
    
    if [ $TOTAL_CHECKS -gt 0 ]; then
        local avg_response=$((TOTAL_RESPONSE_TIME / TOTAL_CHECKS))
        echo "  • Avg Response: ${avg_response}ms"
    fi
    
    echo ""
    echo "🔄 STATUS:"
    
    # Run checks
    echo -n "  • Website: "
    if check_availability; then
        echo -e "${GREEN}ONLINE${NC}"
    else
        echo -e "${RED}OFFLINE${NC}"
    fi
    
    echo -n "  • SSL: "
    if check_ssl_certificate; then
        echo -e "${GREEN}VALID${NC}"
    else
        echo -e "${YELLOW}EXPIRING${NC}"
    fi
    
    echo -n "  • DNS: "
    if check_dns; then
        echo -e "${GREEN}RESOLVED${NC}"
    else
        echo -e "${RED}FAILED${NC}"
    fi
    
    echo ""
    echo "────────────────────────────────────────────────────────────────────────"
    echo "📝 Recent Alerts:"
    if [ -f "$ALERTS_FILE" ]; then
        tail -n 5 "$ALERTS_FILE" 2>/dev/null || echo "  No recent alerts"
    else
        echo "  No alerts logged"
    fi
    echo "────────────────────────────────────────────────────────────────────────"
    echo ""
    echo "Press Ctrl+C to stop monitoring..."
}

# Signal handler for graceful shutdown
cleanup() {
    echo -e "\n${YELLOW}Stopping monitoring...${NC}"
    check_performance
    
    echo -e "\n${BLUE}📊 Final Statistics:${NC}"
    echo "  • Total Runtime: $(($(date +%s) - START_TIME)) seconds"
    echo "  • Total Checks: $TOTAL_CHECKS"
    echo "  • Success Rate: $(echo "scale=2; $SUCCESSFUL_CHECKS * 100 / $TOTAL_CHECKS" | bc 2>/dev/null || echo "0")%"
    echo "  • Metrics saved to: $METRICS_FILE"
    echo "  • Alerts saved to: $ALERTS_FILE"
    
    exit 0
}

trap cleanup SIGINT SIGTERM

# Main monitoring loop
send_alert "INFO" "Monitoring started for $DOMAIN"

while true; do
    display_dashboard
    check_performance
    sleep $CHECK_INTERVAL
done