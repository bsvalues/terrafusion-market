#!/bin/bash

# CHAMPIONSHIP LOAD TESTING AUTOMATION SCRIPT
# Brady Standard Excellence - Execute Complete Load Test Suite

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Championship branding
echo -e "${PURPLE}🏆 ================================= 🏆${NC}"
echo -e "${PURPLE}   TERRAFUSION CHAMPIONSHIP LOAD TESTING${NC}"
echo -e "${PURPLE}      Brady Standard Excellence${NC}"
echo -e "${PURPLE}🏆 ================================= 🏆${NC}"
echo ""

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="$(dirname "$SCRIPT_DIR")"
LOAD_TEST_DIR="$WORKSPACE_DIR/load-testing"
RESULTS_DIR="$WORKSPACE_DIR/load-test-results"
LOG_FILE="$RESULTS_DIR/championship-load-test-$(date +%Y%m%d_%H%M%S).log"

# Default values
TEST_TYPE="full"
DURATION="300"
USERS="1000"
MULTIPLIER="1000"
MEMORY_MB="8192"
DB_CONNECTIONS="1000"
CONFIG_FILE=""
ENVIRONMENT="championship"
PARALLEL_APPS="false"
MONITORING="true"
CLEANUP="true"

# Function to display help
show_help() {
    cat << EOF
🏆 TerraFusion Championship Load Testing Script

USAGE:
    $0 [OPTIONS]

OPTIONS:
    -t, --test-type TYPE        Test type: full, database, ipc, memory, stress, users (default: full)
    -d, --duration SECONDS      Test duration in seconds (default: 300)
    -u, --users COUNT          Number of virtual users (default: 1000)
    -m, --multiplier X         Championship load multiplier (default: 1000)
    -M, --memory MB            Memory stress target in MB (default: 8192)
    -D, --db-connections COUNT Database connection count (default: 1000)
    -c, --config FILE          Configuration file path
    -e, --environment ENV      Environment: dev, staging, prod, championship (default: championship)
    -p, --parallel             Run app tests in parallel
    -n, --no-monitoring        Disable system monitoring
    -C, --no-cleanup           Skip cleanup after tests
    -h, --help                 Show this help message

EXAMPLES:
    # Championship load test (default)
    $0

    # Quick development test
    $0 -e dev -d 60 -u 10 -m 1

    # Database-only stress test
    $0 -t database -d 600 -D 2000

    # Memory stress test with custom config
    $0 -t memory -c ./my-config.json

    # Full parallel test suite
    $0 -p -d 900 -u 2000

BRADY STANDARD REQUIREMENTS:
    - System must handle 1000x normal load
    - 99%+ success rate under extreme stress
    - Sub-second response times at championship load
    - Zero data loss under any conditions
    - Automatic recovery from failures

EOF
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -t|--test-type)
            TEST_TYPE="$2"
            shift 2
            ;;
        -d|--duration)
            DURATION="$2"
            shift 2
            ;;
        -u|--users)
            USERS="$2"
            shift 2
            ;;
        -m|--multiplier)
            MULTIPLIER="$2"
            shift 2
            ;;
        -M|--memory)
            MEMORY_MB="$2"
            shift 2
            ;;
        -D|--db-connections)
            DB_CONNECTIONS="$2"
            shift 2
            ;;
        -c|--config)
            CONFIG_FILE="$2"
            shift 2
            ;;
        -e|--environment)
            ENVIRONMENT="$2"
            shift 2
            ;;
        -p|--parallel)
            PARALLEL_APPS="true"
            shift
            ;;
        -n|--no-monitoring)
            MONITORING="false"
            shift
            ;;
        -C|--no-cleanup)
            CLEANUP="false"
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo -e "${RED}❌ Unknown option: $1${NC}"
            show_help
            exit 1
            ;;
    esac
done

# Validation
if [[ ! "$TEST_TYPE" =~ ^(full|database|ipc|memory|stress|users)$ ]]; then
    echo -e "${RED}❌ Invalid test type: $TEST_TYPE${NC}"
    exit 1
fi

if [[ ! "$ENVIRONMENT" =~ ^(dev|development|staging|stage|prod|production|championship|brady)$ ]]; then
    echo -e "${RED}❌ Invalid environment: $ENVIRONMENT${NC}"
    exit 1
fi

# Function to log with timestamp
log() {
    local level=$1
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "${timestamp} [${level}] ${message}" | tee -a "$LOG_FILE"
}

# Function to check prerequisites
check_prerequisites() {
    log "INFO" "🔍 Checking prerequisites..."
    
    # Check if Rust is installed
    if ! command -v cargo &> /dev/null; then
        log "ERROR" "❌ Cargo not found. Please install Rust."
        exit 1
    fi
    
    # Check if Node.js is installed
    if ! command -v node &> /dev/null; then
        log "ERROR" "❌ Node.js not found. Please install Node.js."
        exit 1
    fi
    
    # Check if load testing directory exists
    if [[ ! -d "$LOAD_TEST_DIR" ]]; then
        log "ERROR" "❌ Load testing directory not found: $LOAD_TEST_DIR"
        exit 1
    fi
    
    # Create results directory
    mkdir -p "$RESULTS_DIR"
    
    log "INFO" "✅ Prerequisites check passed"
}

# Function to build load testing framework
build_load_tester() {
    log "INFO" "🔨 Building championship load testing framework..."
    
    cd "$LOAD_TEST_DIR"
    
    # Build in release mode for maximum performance
    if ! cargo build --release; then
        log "ERROR" "❌ Failed to build load testing framework"
        exit 1
    fi
    
    log "INFO" "✅ Load testing framework built successfully"
}

# Function to start applications if needed
start_applications() {
    log "INFO" "🚀 Starting TerraFusion applications..."
    
    cd "$WORKSPACE_DIR"
    
    # Check if apps are already running
    local running_apps=0
    for port in {3001..3014}; do
        if curl -s "http://localhost:$port/health" &> /dev/null; then
            ((running_apps++))
        fi
    done
    
    if [[ $running_apps -ge 10 ]]; then
        log "INFO" "✅ Applications already running ($running_apps/14 detected)"
        return
    fi
    
    # Start applications
    if [[ "$PARALLEL_APPS" == "true" ]]; then
        log "INFO" "🔄 Starting applications in parallel..."
        ./scripts/championship-parallel-build.sh > "$RESULTS_DIR/app-startup.log" 2>&1 &
        APP_STARTUP_PID=$!
    else
        log "INFO" "🔄 Starting applications sequentially..."
        ./scripts/championship-build-all.sh > "$RESULTS_DIR/app-startup.log" 2>&1
    fi
    
    # Wait for applications to be ready
    log "INFO" "⏳ Waiting for applications to be ready..."
    local max_wait=300 # 5 minutes
    local wait_time=0
    
    while [[ $wait_time -lt $max_wait ]]; do
        local ready_apps=0
        for port in {3001..3014}; do
            if curl -s --max-time 2 "http://localhost:$port/health" &> /dev/null; then
                ((ready_apps++))
            fi
        done
        
        log "INFO" "📊 Applications ready: $ready_apps/14"
        
        if [[ $ready_apps -ge 10 ]]; then
            log "INFO" "✅ Sufficient applications ready for testing"
            break
        fi
        
        sleep 10
        ((wait_time+=10))
    done
    
    if [[ $wait_time -ge $max_wait ]]; then
        log "WARN" "⚠️ Timeout waiting for applications. Proceeding with available apps."
    fi
}

# Function to generate configuration
generate_config() {
    log "INFO" "⚙️ Generating load test configuration..."
    
    local config_path="$RESULTS_DIR/load-test-config.json"
    
    if [[ -n "$CONFIG_FILE" && -f "$CONFIG_FILE" ]]; then
        cp "$CONFIG_FILE" "$config_path"
        log "INFO" "✅ Using provided configuration: $CONFIG_FILE"
    else
        # Generate default configuration based on environment
        cat > "$config_path" << EOF
{
  "test_name": "Championship Load Test - ${ENVIRONMENT}",
  "target_apps": [
    "01-terra-agent",
    "02-terra-flow",
    "03-web-audit-tracker",
    "04-terra-levy",
    "05-terra-miner",
    "06-terra-fusion-sync",
    "07-gispro",
    "08-costforge-ai",
    "09-property-workbench",
    "10-terra-insight",
    "11-terra-fusion-dashboard",
    "12-terra-fusion-assessor",
    "13-marketplace",
    "14-terra-collections"
  ],
  "duration_seconds": $DURATION,
  "virtual_users": $USERS,
  "ramp_up_time_seconds": 30,
  "concurrent_connections": $((USERS * 10)),
  "database_connections": $DB_CONNECTIONS,
  "memory_stress_mb": $MEMORY_MB,
  "cpu_stress_threads": 16,
  "ipc_message_rate": 10000,
  "championship_multiplier": $MULTIPLIER
}
EOF
        log "INFO" "✅ Generated default configuration for $ENVIRONMENT environment"
    fi
    
    echo "$config_path"
}

# Function to execute load tests
execute_load_tests() {
    local config_path=$1
    
    log "INFO" "🏆 EXECUTING CHAMPIONSHIP LOAD TESTS"
    log "INFO" "Test Type: $TEST_TYPE"
    log "INFO" "Environment: $ENVIRONMENT"
    log "INFO" "Duration: ${DURATION}s"
    log "INFO" "Virtual Users: $USERS"
    log "INFO" "Championship Multiplier: ${MULTIPLIER}x"
    
    cd "$LOAD_TEST_DIR"
    
    # Execute the load test
    local cmd="./target/release/championship_load_test"
    cmd="$cmd --test-type $TEST_TYPE"
    cmd="$cmd --duration $DURATION"
    cmd="$cmd --users $USERS"
    cmd="$cmd --multiplier $MULTIPLIER"
    cmd="$cmd --memory $MEMORY_MB"
    cmd="$cmd --db-connections $DB_CONNECTIONS"
    cmd="$cmd --output $RESULTS_DIR"
    
    log "INFO" "🚀 Executing: $cmd"
    
    # Run with monitoring if enabled
    if [[ "$MONITORING" == "true" ]]; then
        # Start system monitoring
        {
            while true; do
                echo "$(date '+%Y-%m-%d %H:%M:%S'),$(top -bn1 | grep "Cpu(s)" | sed "s/.*, *\([0-9.]*\)%* id.*/\1/" | awk '{print 100 - $1}'),$(free -m | awk 'NR==2{printf "%.1f", $3*100/$2}')" >> "$RESULTS_DIR/system-monitoring.csv"
                sleep 5
            done
        } &
        MONITORING_PID=$!
    fi
    
    # Execute load test with timeout
    local test_timeout=$((DURATION + 300)) # Add 5 minutes buffer
    
    if timeout "${test_timeout}s" $cmd; then
        log "INFO" "✅ Load test completed successfully"
        TEST_SUCCESS=true
    else
        local exit_code=$?
        if [[ $exit_code -eq 124 ]]; then
            log "ERROR" "❌ Load test timed out after ${test_timeout}s"
        else
            log "ERROR" "❌ Load test failed with exit code: $exit_code"
        fi
        TEST_SUCCESS=false
    fi
    
    # Stop monitoring
    if [[ "$MONITORING" == "true" && -n "${MONITORING_PID:-}" ]]; then
        kill $MONITORING_PID 2>/dev/null || true
    fi
}

# Function to analyze results
analyze_results() {
    log "INFO" "📊 Analyzing test results..."
    
    cd "$RESULTS_DIR"
    
    # Check if results files exist
    if [[ -f "championship_load_test_report.json" ]]; then
        # Extract key metrics from JSON report
        local success_rate=$(jq -r '.test_summary.overall_success_rate' championship_load_test_report.json 2>/dev/null || echo "0")
        local peak_rps=$(jq -r '.performance_analysis.throughput_analysis.peak_requests_per_second' championship_load_test_report.json 2>/dev/null || echo "0")
        local avg_response_time=$(jq -r '.performance_analysis.latency_analysis.average_response_time_ms' championship_load_test_report.json 2>/dev/null || echo "0")
        local championship_readiness=$(jq -r '.championship_verdict.championship_readiness' championship_load_test_report.json 2>/dev/null || echo "0")
        
        log "INFO" "📈 TEST RESULTS SUMMARY:"
        log "INFO" "  Success Rate: ${success_rate}%"
        log "INFO" "  Peak RPS: $peak_rps"
        log "INFO" "  Avg Response Time: ${avg_response_time}ms"
        log "INFO" "  Championship Readiness: ${championship_readiness}%"
        
        # Determine if test passed Brady standards
        if (( $(echo "$success_rate > 99" | bc -l) )) && (( $(echo "$championship_readiness > 90" | bc -l) )); then
            log "INFO" "🏆 CHAMPIONSHIP CERTIFICATION: PASSED"
            echo -e "${GREEN}🏆 ================================= 🏆${NC}"
            echo -e "${GREEN}    BRADY STANDARD EXCELLENCE ACHIEVED${NC}"
            echo -e "${GREEN}      Championship Certification: PASSED${NC}"
            echo -e "${GREEN}🏆 ================================= 🏆${NC}"
        else
            log "WARN" "⚠️ CHAMPIONSHIP CERTIFICATION: NEEDS IMPROVEMENT"
            echo -e "${YELLOW}⚠️ ================================= ⚠️${NC}"
            echo -e "${YELLOW}    CHAMPIONSHIP CERTIFICATION: FAILED${NC}"
            echo -e "${YELLOW}      Requires optimization and improvement${NC}"
            echo -e "${YELLOW}⚠️ ================================= ⚠️${NC}"
        fi
    else
        log "WARN" "⚠️ No detailed results found. Check logs for errors."
    fi
    
    # List generated reports
    log "INFO" "📄 Generated Reports:"
    for report in *.html *.json *.csv *.md; do
        if [[ -f "$report" ]]; then
            log "INFO" "  - $report"
        fi
    done
}

# Function to cleanup
cleanup_processes() {
    if [[ "$CLEANUP" == "true" ]]; then
        log "INFO" "🧹 Cleaning up processes..."
        
        # Kill any remaining processes
        [[ -n "${APP_STARTUP_PID:-}" ]] && kill $APP_STARTUP_PID 2>/dev/null || true
        [[ -n "${MONITORING_PID:-}" ]] && kill $MONITORING_PID 2>/dev/null || true
        
        # Clean up temporary files
        find /tmp -name "terrafusion-*" -type f -mmin +60 -delete 2>/dev/null || true
        
        log "INFO" "✅ Cleanup completed"
    fi
}

# Function to generate summary report
generate_summary() {
    local summary_file="$RESULTS_DIR/championship-test-summary.md"
    
    cat > "$summary_file" << EOF
# 🏆 TerraFusion Championship Load Test Summary

**Test Execution**: $(date)  
**Test Type**: $TEST_TYPE  
**Environment**: $ENVIRONMENT  
**Duration**: ${DURATION} seconds  
**Virtual Users**: $USERS  
**Championship Multiplier**: ${MULTIPLIER}x  

## Configuration
- Memory Stress: ${MEMORY_MB} MB
- Database Connections: $DB_CONNECTIONS
- Parallel Apps: $PARALLEL_APPS
- Monitoring: $MONITORING

## Test Status
$(if [[ "${TEST_SUCCESS:-false}" == "true" ]]; then echo "✅ **SUCCESS**"; else echo "❌ **FAILED**"; fi)

## Generated Reports
$(cd "$RESULTS_DIR" && ls -la *.html *.json *.csv *.md 2>/dev/null | awk '{print "- " $9}' || echo "No reports found")

## Next Steps
$(if [[ "${TEST_SUCCESS:-false}" == "true" ]]; then
    echo "1. Review detailed performance analysis in HTML report"
    echo "2. Implement optimization recommendations"
    echo "3. Schedule regular championship testing"
else
    echo "1. Review error logs for failure causes"
    echo "2. Fix identified issues"
    echo "3. Re-run tests after improvements"
fi)

---
*Generated by TerraFusion Championship Load Testing Framework*
EOF

    log "INFO" "📋 Summary report generated: $summary_file"
}

# Trap for cleanup on exit
trap cleanup_processes EXIT

# Main execution
main() {
    echo -e "${CYAN}🚀 Starting Championship Load Test Execution${NC}"
    echo "Timestamp: $(date)"
    echo "Test ID: championship-$(date +%Y%m%d_%H%M%S)"
    echo ""
    
    # Create log file
    mkdir -p "$(dirname "$LOG_FILE")"
    touch "$LOG_FILE"
    
    # Execute test phases
    check_prerequisites
    build_load_tester
    start_applications
    
    local config_path
    config_path=$(generate_config)
    
    execute_load_tests "$config_path"
    analyze_results
    generate_summary
    
    echo ""
    echo -e "${PURPLE}🏆 ================================= 🏆${NC}"
    echo -e "${PURPLE}   CHAMPIONSHIP LOAD TEST COMPLETED${NC}"
    echo -e "${PURPLE}      Results: $RESULTS_DIR${NC}"
    echo -e "${PURPLE}      Log: $LOG_FILE${NC}"
    echo -e "${PURPLE}🏆 ================================= 🏆${NC}"
    
    # Open results if on desktop environment
    if command -v xdg-open &> /dev/null && [[ -f "$RESULTS_DIR/championship_load_test_report.html" ]]; then
        xdg-open "$RESULTS_DIR/championship_load_test_report.html" 2>/dev/null || true
    fi
}

# Execute main function
main "$@"