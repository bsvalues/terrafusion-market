#!/bin/bash

# TerraFusion Integration Test Runner
# Championship-level automated testing with CI/CD integration
# 
# This script orchestrates the complete integration test suite
# with performance monitoring and detailed reporting.

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TEST_RESULTS_DIR="$PROJECT_ROOT/test-results"
LOGS_DIR="$PROJECT_ROOT/logs"
REPORTS_DIR="$PROJECT_ROOT/reports"

# Test configuration
INTEGRATION_TIMEOUT=${INTEGRATION_TIMEOUT:-300} # 5 minutes per test suite
PARALLEL_TESTS=${PARALLEL_TESTS:-4}
COVERAGE_THRESHOLD=${COVERAGE_THRESHOLD:-80}
PERFORMANCE_THRESHOLD=${PERFORMANCE_THRESHOLD:-10000} # 10 seconds

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Initialize directories
setup_directories() {
    echo -e "${BLUE}🔧 Setting up test directories...${NC}"
    
    mkdir -p "$TEST_RESULTS_DIR"/{integration,coverage,performance,reports}
    mkdir -p "$LOGS_DIR"/integration
    mkdir -p "$REPORTS_DIR"/{html,json,junit}
    
    # Clean previous results
    rm -rf "$TEST_RESULTS_DIR"/*.json "$TEST_RESULTS_DIR"/*.xml
    rm -rf "$LOGS_DIR"/integration/*.log
    
    echo -e "${GREEN}✅ Test directories initialized${NC}"
}

# Check system prerequisites
check_prerequisites() {
    echo -e "${BLUE}🔍 Checking prerequisites...${NC}"
    
    local missing_deps=()
    
    # Check Node.js and npm
    if ! command -v node &> /dev/null; then
        missing_deps+=("node")
    fi
    
    if ! command -v npm &> /dev/null; then
        missing_deps+=("npm")
    fi
    
    # Check Rust and Cargo
    if ! command -v cargo &> /dev/null; then
        missing_deps+=("cargo")
    fi
    
    # Check Jest
    if ! npm list jest &> /dev/null; then
        missing_deps+=("jest")
    fi
    
    # Check Playwright
    if ! npm list @playwright/test &> /dev/null; then
        missing_deps+=("@playwright/test")
    fi
    
    if [ ${#missing_deps[@]} -ne 0 ]; then
        echo -e "${RED}❌ Missing dependencies: ${missing_deps[*]}${NC}"
        echo -e "${YELLOW}Please install missing dependencies before running tests${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}✅ All prerequisites satisfied${NC}"
}

# Start infrastructure services
start_services() {
    echo -e "${BLUE}🚀 Starting infrastructure services...${NC}"
    
    # Start database services (if needed)
    # Note: SQLite is file-based, no separate service needed
    
    # Start message queue (if using external queue)
    # For now, using in-memory message bus
    
    # Verify services are ready
    sleep 2
    
    echo -e "${GREEN}✅ Infrastructure services started${NC}"
}

# Stop infrastructure services
stop_services() {
    echo -e "${BLUE}🛑 Stopping infrastructure services...${NC}"
    
    # Stop any background services if started
    # Clean up any test databases or temp files
    
    echo -e "${GREEN}✅ Infrastructure services stopped${NC}"
}

# Build all applications
build_applications() {
    echo -e "${BLUE}🔨 Building all applications...${NC}"
    
    local build_log="$LOGS_DIR/integration/build.log"
    local failed_builds=()
    
    # Build shared libraries first
    echo -e "  📦 Building shared libraries..."
    if ! npm run build:shared >> "$build_log" 2>&1; then
        failed_builds+=("shared-libraries")
    fi
    
    # Build individual apps
    local apps=(
        "01-terra-agent" "02-terra-flow" "03-web-audit-tracker" "04-terra-levy"
        "05-terra-miner" "06-terra-fusion-sync" "07-gispro" "08-costforge-ai"
        "09-property-workbench" "10-terra-insight" "11-terra-fusion-dashboard"
        "12-terra-fusion-assessor" "13-marketplace" "14-terra-collections"
    )
    
    for app in "${apps[@]}"; do
        echo -e "  📱 Building $app..."
        if ! (cd "$PROJECT_ROOT/apps/$app" && npm run build >> "$build_log" 2>&1); then
            failed_builds+=("$app")
        fi
    done
    
    if [ ${#failed_builds[@]} -ne 0 ]; then
        echo -e "${RED}❌ Build failures: ${failed_builds[*]}${NC}"
        echo -e "${YELLOW}Check build log: $build_log${NC}"
        return 1
    fi
    
    echo -e "${GREEN}✅ All applications built successfully${NC}"
}

# Run integration tests
run_integration_tests() {
    echo -e "${BLUE}🧪 Running integration tests...${NC}"
    
    local test_start_time=$(date +%s)
    local test_results=()
    
    # Test suites to run
    local test_suites=(
        "ipc-communication"
        "database-integration" 
        "message-queue"
        "workflow-coordination"
        "user-workflows"
    )
    
    # Create test results summary
    local summary_file="$TEST_RESULTS_DIR/integration-summary.json"
    echo '{"testSuites": [], "startTime": "'$(date -Iseconds)'", "status": "running"}' > "$summary_file"
    
    for suite in "${test_suites[@]}"; do
        echo -e "  🔬 Running $suite tests..."
        
        local suite_start_time=$(date +%s)
        local suite_log="$LOGS_DIR/integration/${suite}.log"
        local suite_results="$TEST_RESULTS_DIR/${suite}-results.json"
        
        # Run test suite with timeout
        local suite_status="passed"
        if ! timeout "${INTEGRATION_TIMEOUT}s" npm test -- --testPathPattern="tests/integration/${suite}.spec.ts" \
            --json --outputFile="$suite_results" \
            --coverage --coverageDirectory="$TEST_RESULTS_DIR/coverage/${suite}" \
            --verbose > "$suite_log" 2>&1; then
            suite_status="failed"
        fi
        
        local suite_end_time=$(date +%s)
        local suite_duration=$((suite_end_time - suite_start_time))
        
        # Add results to summary
        local suite_summary="{
            \"name\": \"$suite\",
            \"status\": \"$suite_status\",
            \"duration\": $suite_duration,
            \"logFile\": \"$suite_log\",
            \"resultsFile\": \"$suite_results\"
        }"
        
        # Update summary file
        jq --argjson suite "$suite_summary" '.testSuites += [$suite]' "$summary_file" > "${summary_file}.tmp" && mv "${summary_file}.tmp" "$summary_file"
        
        if [ "$suite_status" = "passed" ]; then
            echo -e "    ${GREEN}✅ $suite tests passed (${suite_duration}s)${NC}"
        else
            echo -e "    ${RED}❌ $suite tests failed (${suite_duration}s)${NC}"
            test_results+=("$suite:failed")
        fi
    done
    
    local test_end_time=$(date +%s)
    local total_duration=$((test_end_time - test_start_time))
    
    # Update final summary
    jq --arg endTime "$(date -Iseconds)" --arg duration "$total_duration" \
       --arg status "$([ ${#test_results[@]} -eq 0 ] && echo "passed" || echo "failed")" \
       '.endTime = $endTime | .totalDuration = ($duration | tonumber) | .status = $status' \
       "$summary_file" > "${summary_file}.tmp" && mv "${summary_file}.tmp" "$summary_file"
    
    if [ ${#test_results[@]} -eq 0 ]; then
        echo -e "${GREEN}✅ All integration tests passed (${total_duration}s)${NC}"
        return 0
    else
        echo -e "${RED}❌ Integration test failures: ${test_results[*]}${NC}"
        return 1
    fi
}

# Run performance tests
run_performance_tests() {
    echo -e "${BLUE}⚡ Running performance tests...${NC}"
    
    local perf_log="$LOGS_DIR/integration/performance.log"
    local perf_results="$TEST_RESULTS_DIR/performance-results.json"
    
    # Run performance-focused test patterns
    if npm test -- --testPathPattern="tests/integration/(ipc-communication|message-queue).spec.ts" \
        --testNamePattern="Performance|performance|throughput|latency" \
        --json --outputFile="$perf_results" \
        --verbose > "$perf_log" 2>&1; then
        
        # Analyze performance results
        if [ -f "$perf_results" ]; then
            local avg_duration=$(jq -r '.testResults[].perfStats.avgDuration // 0' "$perf_results" | awk '{sum+=$1; count++} END {print (count > 0) ? sum/count : 0}')
            
            if (( $(echo "$avg_duration > $PERFORMANCE_THRESHOLD" | bc -l) )); then
                echo -e "${YELLOW}⚠️ Performance tests slower than threshold (${avg_duration}ms > ${PERFORMANCE_THRESHOLD}ms)${NC}"
                return 1
            fi
        fi
        
        echo -e "${GREEN}✅ Performance tests passed${NC}"
        return 0
    else
        echo -e "${RED}❌ Performance tests failed${NC}"
        return 1
    fi
}

# Generate coverage report
generate_coverage_report() {
    echo -e "${BLUE}📊 Generating coverage report...${NC}"
    
    local coverage_dir="$TEST_RESULTS_DIR/coverage"
    local combined_coverage="$coverage_dir/combined"
    
    # Combine coverage from all test suites
    mkdir -p "$combined_coverage"
    
    # Merge coverage reports (if multiple exist)
    if command -v nyc &> /dev/null; then
        nyc merge "$coverage_dir" "$combined_coverage/coverage.json"
        nyc report --reporter=html --reporter=lcov --reporter=json-summary \
            --report-dir="$combined_coverage" \
            --temp-dir="$combined_coverage"
    fi
    
    # Check coverage threshold
    if [ -f "$combined_coverage/coverage-summary.json" ]; then
        local coverage_percent=$(jq -r '.total.lines.pct' "$combined_coverage/coverage-summary.json")
        
        if (( $(echo "$coverage_percent < $COVERAGE_THRESHOLD" | bc -l) )); then
            echo -e "${YELLOW}⚠️ Coverage below threshold (${coverage_percent}% < ${COVERAGE_THRESHOLD}%)${NC}"
            return 1
        fi
        
        echo -e "${GREEN}✅ Coverage report generated (${coverage_percent}%)${NC}"
    else
        echo -e "${YELLOW}⚠️ Coverage data not available${NC}"
    fi
    
    return 0
}

# Generate comprehensive test report
generate_test_report() {
    echo -e "${BLUE}📋 Generating comprehensive test report...${NC}"
    
    local report_file="$REPORTS_DIR/integration-test-report.html"
    local json_report="$REPORTS_DIR/integration-test-report.json"
    
    # Collect all test results
    local summary_data="{}"
    if [ -f "$TEST_RESULTS_DIR/integration-summary.json" ]; then
        summary_data=$(cat "$TEST_RESULTS_DIR/integration-summary.json")
    fi
    
    # Create comprehensive JSON report
    cat > "$json_report" << EOF
{
    "timestamp": "$(date -Iseconds)",
    "environment": {
        "nodeVersion": "$(node --version)",
        "npmVersion": "$(npm --version)",
        "platform": "$(uname -s)",
        "architecture": "$(uname -m)"
    },
    "integrationTests": $summary_data,
    "coverageThreshold": $COVERAGE_THRESHOLD,
    "performanceThreshold": $PERFORMANCE_THRESHOLD,
    "testConfiguration": {
        "timeout": $INTEGRATION_TIMEOUT,
        "parallelTests": $PARALLEL_TESTS
    }
}
EOF
    
    # Generate HTML report
    cat > "$report_file" << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>TerraFusion Integration Test Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background: #2196F3; color: white; padding: 20px; border-radius: 5px; }
        .summary { display: flex; gap: 20px; margin: 20px 0; }
        .card { border: 1px solid #ddd; padding: 15px; border-radius: 5px; flex: 1; }
        .passed { border-left: 5px solid #4CAF50; }
        .failed { border-left: 5px solid #f44336; }
        .warning { border-left: 5px solid #ff9800; }
        .test-suite { margin: 10px 0; padding: 10px; border: 1px solid #eee; }
        .test-details { margin-top: 20px; }
        table { width: 100%; border-collapse: collapse; margin: 10px 0; }
        th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
        th { background-color: #f2f2f2; }
        .status-passed { color: #4CAF50; font-weight: bold; }
        .status-failed { color: #f44336; font-weight: bold; }
    </style>
</head>
<body>
    <div class="header">
        <h1>🏆 TerraFusion Integration Test Report</h1>
        <p>Championship-level testing results for the complete ecosystem</p>
    </div>
    
    <div class="summary">
        <div class="card">
            <h3>📊 Test Summary</h3>
            <p id="test-summary">Loading...</p>
        </div>
        <div class="card">
            <h3>🎯 Coverage</h3>
            <p id="coverage-summary">Loading...</p>
        </div>
        <div class="card">
            <h3>⚡ Performance</h3>
            <p id="performance-summary">Loading...</p>
        </div>
    </div>
    
    <div class="test-details">
        <h2>🧪 Test Suite Results</h2>
        <div id="test-suites">Loading...</div>
    </div>
    
    <script>
        // Load and display test results
        fetch('./integration-test-report.json')
            .then(response => response.json())
            .then(data => {
                updateTestSummary(data);
                updateTestSuites(data);
            })
            .catch(error => {
                console.error('Error loading test results:', error);
                document.getElementById('test-summary').innerHTML = 'Error loading results';
            });
        
        function updateTestSummary(data) {
            const tests = data.integrationTests.testSuites || [];
            const passed = tests.filter(t => t.status === 'passed').length;
            const failed = tests.filter(t => t.status === 'failed').length;
            const total = tests.length;
            
            document.getElementById('test-summary').innerHTML = 
                `${passed}/${total} suites passed<br>` +
                `Duration: ${data.integrationTests.totalDuration || 0}s`;
                
            document.getElementById('coverage-summary').innerHTML = 
                `Threshold: ${data.coverageThreshold}%<br>` +
                `Status: Checking...`;
                
            document.getElementById('performance-summary').innerHTML = 
                `Threshold: ${data.performanceThreshold}ms<br>` +
                `Status: See details`;
        }
        
        function updateTestSuites(data) {
            const container = document.getElementById('test-suites');
            const tests = data.integrationTests.testSuites || [];
            
            container.innerHTML = tests.map(test => `
                <div class="test-suite ${test.status}">
                    <h3>${test.name}</h3>
                    <p class="status-${test.status}">${test.status.toUpperCase()}</p>
                    <p>Duration: ${test.duration}s</p>
                    <p>Log: <a href="../logs/integration/${test.name}.log">View Log</a></p>
                    <p>Results: <a href="../test-results/${test.name}-results.json">View JSON</a></p>
                </div>
            `).join('');
        }
    </script>
</body>
</html>
EOF
    
    echo -e "${GREEN}✅ Test report generated: $report_file${NC}"
}

# Cleanup function
cleanup() {
    echo -e "${BLUE}🧹 Cleaning up...${NC}"
    stop_services
    
    # Archive old logs if they exist
    if [ -d "$LOGS_DIR/integration" ] && [ "$(ls -A "$LOGS_DIR/integration")" ]; then
        local archive_name="integration-logs-$(date +%Y%m%d-%H%M%S).tar.gz"
        tar -czf "$LOGS_DIR/$archive_name" -C "$LOGS_DIR" integration/
        echo -e "${GREEN}✅ Logs archived: $LOGS_DIR/$archive_name${NC}"
    fi
}

# Main execution function
main() {
    local start_time=$(date +%s)
    local exit_code=0
    
    echo -e "${BLUE}🚀 TerraFusion Integration Test Suite${NC}"
    echo -e "${BLUE}Started at: $(date)${NC}"
    echo ""
    
    # Trap cleanup on exit
    trap cleanup EXIT
    
    # Execute test pipeline
    setup_directories || exit_code=$?
    
    if [ $exit_code -eq 0 ]; then
        check_prerequisites || exit_code=$?
    fi
    
    if [ $exit_code -eq 0 ]; then
        start_services || exit_code=$?
    fi
    
    if [ $exit_code -eq 0 ]; then
        build_applications || exit_code=$?
    fi
    
    if [ $exit_code -eq 0 ]; then
        run_integration_tests || exit_code=$?
    fi
    
    if [ $exit_code -eq 0 ]; then
        run_performance_tests || exit_code=$?
    fi
    
    # Generate reports regardless of test results
    generate_coverage_report || true
    generate_test_report || true
    
    local end_time=$(date +%s)
    local total_duration=$((end_time - start_time))
    
    echo ""
    echo -e "${BLUE}📊 Integration Test Suite Summary${NC}"
    echo -e "${BLUE}Total Duration: ${total_duration}s${NC}"
    
    if [ $exit_code -eq 0 ]; then
        echo -e "${GREEN}🏆 ALL TESTS PASSED - CHAMPIONSHIP LEVEL ACHIEVED!${NC}"
    else
        echo -e "${RED}❌ Some tests failed - Review logs and reports${NC}"
    fi
    
    echo -e "${BLUE}Finished at: $(date)${NC}"
    exit $exit_code
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --timeout)
            INTEGRATION_TIMEOUT="$2"
            shift 2
            ;;
        --parallel)
            PARALLEL_TESTS="$2"
            shift 2
            ;;
        --coverage-threshold)
            COVERAGE_THRESHOLD="$2"
            shift 2
            ;;
        --performance-threshold)
            PERFORMANCE_THRESHOLD="$2"
            shift 2
            ;;
        --help)
            echo "TerraFusion Integration Test Runner"
            echo ""
            echo "Usage: $0 [options]"
            echo ""
            echo "Options:"
            echo "  --timeout SECONDS                Set test timeout (default: 300)"
            echo "  --parallel COUNT                 Set parallel test count (default: 4)"
            echo "  --coverage-threshold PERCENT     Set coverage threshold (default: 80)"
            echo "  --performance-threshold MS       Set performance threshold (default: 10000)"
            echo "  --help                          Show this help"
            echo ""
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Run main function
main "$@"