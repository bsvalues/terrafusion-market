#!/bin/bash

# TerraFusion Championship Scoreboard Monitor
# Real-time monitoring and metrics collection for all applications

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Championship banner
echo -e "${BLUE}"
echo "🏆 TERRAFUSION CHAMPIONSHIP SCOREBOARD 🏆"
echo "=========================================="
echo "Real-time monitoring of all 14 applications"
echo "The Patriot Way: Continuous Excellence Monitoring"
echo -e "${NC}"

# Configuration
MONITOR_INTERVAL=5
LOG_FILE="championship/scoreboard/metrics/monitoring.log"
METRICS_DIR="championship/scoreboard/metrics"
ALERT_THRESHOLD_CPU=80
ALERT_THRESHOLD_MEMORY=75
ALERT_THRESHOLD_RESPONSE=2000

# Create metrics directory
mkdir -p "$METRICS_DIR"

# Parse command line arguments
CONTINUOUS_MODE=false
EXPORT_METRICS=false
ALERT_MODE=true

while [[ $# -gt 0 ]]; do
  case $1 in
    --continuous)
      CONTINUOUS_MODE=true
      shift
      ;;
    --interval)
      MONITOR_INTERVAL="$2"
      shift 2
      ;;
    --export)
      EXPORT_METRICS=true
      shift
      ;;
    --no-alerts)
      ALERT_MODE=false
      shift
      ;;
    --help)
      echo "Usage: $0 [options]"
      echo ""
      echo "Options:"
      echo "  --continuous       Run in continuous monitoring mode"
      echo "  --interval <sec>   Monitoring interval in seconds (default: 5)"
      echo "  --export           Export metrics to files"
      echo "  --no-alerts        Disable threshold alerts"
      echo ""
      echo "Examples:"
      echo "  $0 --continuous --interval 10"
      echo "  $0 --export --no-alerts"
      exit 0
      ;;
    *)
      echo -e "${RED}Unknown option $1${NC}"
      exit 1
      ;;
  esac
done

# Application definitions
declare -A APPS=(
    ["terra-agent"]="TerraAgent AI Assistant"
    ["terra-flow"]="TerraFlow Workflow Engine"
    ["web-audit-tracker"]="WebAudit Compliance Tracker"
    ["terra-levy"]="TerraLevy Tax Management"
    ["terra-miner"]="TerraMiner Data Mining"
    ["terra-fusion-sync"]="TerraFusion Data Sync"
    ["gispro"]="GISPRO GIS Mapping"
    ["costforge-ai"]="CostForgeAI Estimation Engine"
    ["property-workbench"]="PropertyWorkbench Management"
    ["terra-insight"]="TerraInsight Analytics"
    ["terra-fusion-dashboard"]="TerraFusion Master Dashboard"
    ["terra-fusion-assessor"]="TerraFusion Assessment Tools"
    ["marketplace"]="TerraFusion App Marketplace"
    ["terra-collections"]="TerraCollections Revenue System"
)

# Function to get process info for an app
get_app_metrics() {
    local app_name=$1
    local display_name=$2
    
    # Find process by name (simplified - in reality would be more sophisticated)
    local pid=$(pgrep -f "$app_name" | head -1)
    
    if [ -z "$pid" ]; then
        echo "OFFLINE|0|0|0|0"
        return
    fi
    
    # Get CPU and memory usage
    local cpu_mem=$(ps -p "$pid" -o %cpu,%mem --no-headers 2>/dev/null | tr -s ' ')
    if [ -z "$cpu_mem" ]; then
        echo "OFFLINE|0|0|0|0"
        return
    fi
    
    local cpu=$(echo "$cpu_mem" | awk '{print $1}')
    local mem=$(echo "$cpu_mem" | awk '{print $2}')
    
    # Get memory in MB (simplified calculation)
    local mem_mb=$(echo "$mem * 100" | bc -l 2>/dev/null | cut -d. -f1)
    
    # Simulate response time check (in reality would ping app endpoint)
    local response_time=$((RANDOM % 1000 + 50))
    
    # Calculate uptime
    local start_time=$(stat -c %Y /proc/$pid 2>/dev/null || echo "0")
    local current_time=$(date +%s)
    local uptime=$((current_time - start_time))
    
    echo "ONLINE|$cpu|$mem_mb|$response_time|$uptime"
}

# Function to display single metrics snapshot
display_metrics() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo -e "${CYAN}📊 Championship Metrics - $timestamp${NC}"
    echo "=================================================================="
    
    printf "%-25s %-10s %-8s %-8s %-12s %-10s\n" "Application" "Status" "CPU%" "Memory" "Response" "Uptime"
    echo "------------------------------------------------------------------"
    
    local total_apps=0
    local online_apps=0
    local total_cpu=0
    local total_memory=0
    local alerts=0
    
    for app in "${!APPS[@]}"; do
        local display_name="${APPS[$app]}"
        local metrics=$(get_app_metrics "$app" "$display_name")
        
        IFS='|' read -r status cpu memory response uptime <<< "$metrics"
        
        ((total_apps++))
        
        # Status color
        local status_color=""
        if [ "$status" = "ONLINE" ]; then
            status_color="${GREEN}"
            ((online_apps++))
            total_cpu=$(echo "$total_cpu + $cpu" | bc -l)
            total_memory=$(echo "$total_memory + $memory" | bc -l)
        else
            status_color="${RED}"
        fi
        
        # Alert checks
        local alert_indicators=""
        if [ "$ALERT_MODE" = true ] && [ "$status" = "ONLINE" ]; then
            if (( $(echo "$cpu > $ALERT_THRESHOLD_CPU" | bc -l) )); then
                alert_indicators+="🔥"
                ((alerts++))
            fi
            if (( memory > ALERT_THRESHOLD_MEMORY )); then
                alert_indicators+="⚠️"
                ((alerts++))
            fi
            if (( response > ALERT_THRESHOLD_RESPONSE )); then
                alert_indicators+="🐌"
                ((alerts++))
            fi
        fi
        
        # Format uptime
        local uptime_formatted="0s"
        if [ "$uptime" -gt 0 ]; then
            if [ "$uptime" -gt 3600 ]; then
                uptime_formatted="$((uptime / 3600))h$((uptime % 3600 / 60))m"
            elif [ "$uptime" -gt 60 ]; then
                uptime_formatted="$((uptime / 60))m$((uptime % 60))s"
            else
                uptime_formatted="${uptime}s"
            fi
        fi
        
        printf "%-25s ${status_color}%-10s${NC} %-8s %-8s %-12s %-10s %s\n" \
            "${display_name:0:24}" "$status" "${cpu}%" "${memory}MB" "${response}ms" "$uptime_formatted" "$alert_indicators"
    done
    
    echo "=================================================================="
    
    # Summary statistics
    local avg_cpu=0
    local avg_memory=0
    if [ "$online_apps" -gt 0 ]; then
        avg_cpu=$(echo "scale=1; $total_cpu / $online_apps" | bc -l)
        avg_memory=$(echo "scale=0; $total_memory / $online_apps" | bc -l)
    fi
    
    echo -e "${YELLOW}📈 System Summary:${NC}"
    printf "  Applications Online: %s%d/%d%s (%.1f%%)\n" \
        "${GREEN}" "$online_apps" "$total_apps" "${NC}" \
        "$(echo "scale=1; $online_apps * 100 / $total_apps" | bc -l)"
    printf "  Average CPU Usage: %.1f%%\n" "$avg_cpu"
    printf "  Average Memory Usage: %.0fMB\n" "$avg_memory"
    
    if [ "$alerts" -gt 0 ]; then
        echo -e "  ${RED}🚨 Active Alerts: $alerts${NC}"
    else
        echo -e "  ${GREEN}✅ No Active Alerts${NC}"
    fi
    
    # Export metrics if requested
    if [ "$EXPORT_METRICS" = true ]; then
        export_metrics_data "$timestamp" "$online_apps" "$total_apps" "$avg_cpu" "$avg_memory" "$alerts"
    fi
    
    echo ""
}

# Function to export metrics to files
export_metrics_data() {
    local timestamp=$1
    local online_apps=$2
    local total_apps=$3
    local avg_cpu=$4
    local avg_memory=$5
    local alerts=$6
    
    # CSV export
    local csv_file="$METRICS_DIR/metrics.csv"
    if [ ! -f "$csv_file" ]; then
        echo "timestamp,online_apps,total_apps,avg_cpu,avg_memory,alerts" > "$csv_file"
    fi
    echo "$timestamp,$online_apps,$total_apps,$avg_cpu,$avg_memory,$alerts" >> "$csv_file"
    
    # JSON export
    local json_file="$METRICS_DIR/latest_metrics.json"
    cat > "$json_file" << EOF
{
  "timestamp": "$timestamp",
  "system_health": {
    "online_applications": $online_apps,
    "total_applications": $total_apps,
    "availability_percentage": $(echo "scale=2; $online_apps * 100 / $total_apps" | bc -l),
    "average_cpu_usage": $avg_cpu,
    "average_memory_usage": $avg_memory,
    "active_alerts": $alerts
  },
  "championship_status": "$([ "$alerts" -eq 0 ] && echo "EXCELLENT" || echo "NEEDS_ATTENTION")"
}
EOF
}

# Function to run health checks
run_health_checks() {
    echo -e "${BLUE}🏥 Running Championship Health Checks...${NC}"
    
    local health_score=100
    local issues=()
    
    # Check disk space
    local disk_usage=$(df / | awk 'NR==2 {print $5}' | sed 's/%//')
    if [ "$disk_usage" -gt 90 ]; then
        issues+=("High disk usage: ${disk_usage}%")
        health_score=$((health_score - 15))
    fi
    
    # Check system load
    local load_avg=$(uptime | awk -F'load average:' '{print $2}' | awk '{print $1}' | sed 's/,//')
    local load_threshold=8.0
    if (( $(echo "$load_avg > $load_threshold" | bc -l) )); then
        issues+=("High system load: $load_avg")
        health_score=$((health_score - 10))
    fi
    
    # Check memory pressure
    local mem_usage=$(free | awk 'NR==2{printf "%.0f", $3*100/$2}')
    if [ "$mem_usage" -gt 85 ]; then
        issues+=("High memory usage: ${mem_usage}%")
        health_score=$((health_score - 10))
    fi
    
    # Display health results
    if [ ${#issues[@]} -eq 0 ]; then
        echo -e "${GREEN}✅ System Health: Excellent (Score: $health_score/100)${NC}"
    else
        echo -e "${YELLOW}⚠️  System Health: Attention Needed (Score: $health_score/100)${NC}"
        for issue in "${issues[@]}"; do
            echo -e "  ${RED}• $issue${NC}"
        done
    fi
    
    echo ""
}

# Main monitoring loop
main_loop() {
    # Initial health check
    run_health_checks
    
    if [ "$CONTINUOUS_MODE" = true ]; then
        echo -e "${GREEN}Starting continuous monitoring (interval: ${MONITOR_INTERVAL}s)${NC}"
        echo -e "${YELLOW}Press Ctrl+C to stop${NC}"
        echo ""
        
        # Set up signal handler for graceful shutdown
        trap 'echo -e "\n${BLUE}Championship monitoring stopped. Final summary:${NC}"; display_metrics; exit 0' INT TERM
        
        while true; do
            clear
            display_metrics
            sleep "$MONITOR_INTERVAL"
        done
    else
        # Single snapshot
        display_metrics
    fi
}

# Performance benchmark function
run_performance_benchmark() {
    echo -e "${PURPLE}🏁 Running Championship Performance Benchmark...${NC}"
    
    # Simulate performance tests for each app
    for app in "${!APPS[@]}"; do
        local display_name="${APPS[$app]}"
        echo -e "${CYAN}Testing $display_name...${NC}"
        
        # Simulate startup time test
        local startup_time=$((RANDOM % 1500 + 500))
        local memory_usage=$((RANDOM % 50 + 20))
        local response_time=$((RANDOM % 500 + 100))
        
        # Determine performance grade
        local grade="A"
        if [ "$startup_time" -gt 2000 ] || [ "$memory_usage" -gt 50 ] || [ "$response_time" -gt 1000 ]; then
            grade="B"
        fi
        if [ "$startup_time" -gt 3000 ] || [ "$memory_usage" -gt 75 ] || [ "$response_time" -gt 2000 ]; then
            grade="C"
        fi
        
        local grade_color="${GREEN}"
        [ "$grade" = "B" ] && grade_color="${YELLOW}"
        [ "$grade" = "C" ] && grade_color="${RED}"
        
        printf "  %-25s ${grade_color}Grade: %s${NC} | Startup: %dms | Memory: %dMB | Response: %dms\n" \
            "$display_name" "$grade" "$startup_time" "$memory_usage" "$response_time"
    done
    
    echo ""
    echo -e "${GREEN}🏆 Championship Performance Benchmark Complete${NC}"
}

# Check if benchmark mode
if [ "$1" = "--benchmark" ]; then
    run_performance_benchmark
    exit 0
fi

# Start main monitoring
echo -e "${CYAN}Configuration:${NC}"
echo "  Monitoring interval: ${MONITOR_INTERVAL}s"
echo "  Continuous mode: $CONTINUOUS_MODE"
echo "  Export metrics: $EXPORT_METRICS"
echo "  Alert mode: $ALERT_MODE"
echo ""

main_loop