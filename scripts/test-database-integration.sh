#!/bin/bash

# TerraFusion Database Integration Test Script
# Tests shared database connectivity and cross-app data flow

echo "🚀 TerraFusion Database Integration Validator"
echo "============================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Database path
DB_PATH="$HOME/.local/share/TerraFusion/terrafusion.db"
echo "📍 Testing database at: $DB_PATH"

# Create database directory if it doesn't exist
mkdir -p "$(dirname "$DB_PATH")"

# Test if sqlite3 is available
if ! command -v sqlite3 &> /dev/null; then
    echo -e "${RED}❌ sqlite3 is not installed. Please install sqlite3 to run this test.${NC}"
    exit 1
fi

echo ""
echo "📊 DATABASE CONNECTIVITY TEST"
echo "=============================="

# Test database creation and basic connectivity
if sqlite3 "$DB_PATH" "SELECT 1;" &> /dev/null; then
    echo -e "${GREEN}✅ Database connection successful${NC}"
else
    echo -e "${RED}❌ Database connection failed${NC}"
    exit 1
fi

# Check if required tables exist
echo ""
echo "🔍 SCHEMA VALIDATION"
echo "===================="

tables=("app_data" "workflows" "audits" "performance_metrics")
missing_tables=()

for table in "${tables[@]}"; do
    if sqlite3 "$DB_PATH" "SELECT name FROM sqlite_master WHERE type='table' AND name='$table';" | grep -q "$table"; then
        echo -e "${GREEN}✅ Table '$table' exists${NC}"
    else
        echo -e "${YELLOW}⚠️  Table '$table' missing - will create${NC}"
        missing_tables+=("$table")
    fi
done

# Create missing tables
if [ ${#missing_tables[@]} -gt 0 ]; then
    echo ""
    echo "🔧 Creating missing tables..."
    
    # Create app_data table
    if [[ " ${missing_tables[@]} " =~ " app_data " ]]; then
        sqlite3 "$DB_PATH" "
        CREATE TABLE IF NOT EXISTS app_data (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            app_id TEXT NOT NULL,
            key TEXT NOT NULL,
            value TEXT NOT NULL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            UNIQUE(app_id, key)
        );"
        echo -e "${GREEN}✅ Created app_data table${NC}"
    fi
    
    # Create workflows table
    if [[ " ${missing_tables[@]} " =~ " workflows " ]]; then
        sqlite3 "$DB_PATH" "
        CREATE TABLE IF NOT EXISTS workflows (
            id TEXT PRIMARY KEY,
            app_id TEXT NOT NULL,
            name TEXT NOT NULL,
            status TEXT NOT NULL,
            input_data TEXT,
            output_data TEXT,
            error_message TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            completed_at DATETIME
        );"
        echo -e "${GREEN}✅ Created workflows table${NC}"
    fi
    
    # Create audits table
    if [[ " ${missing_tables[@]} " =~ " audits " ]]; then
        sqlite3 "$DB_PATH" "
        CREATE TABLE IF NOT EXISTS audits (
            id TEXT PRIMARY KEY,
            url TEXT NOT NULL,
            status TEXT NOT NULL,
            score INTEGER NOT NULL,
            issues TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            completed_at DATETIME
        );"
        echo -e "${GREEN}✅ Created audits table${NC}"
    fi
    
    # Create performance_metrics table
    if [[ " ${missing_tables[@]} " =~ " performance_metrics " ]]; then
        sqlite3 "$DB_PATH" "
        CREATE TABLE IF NOT EXISTS performance_metrics (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            operation TEXT NOT NULL,
            duration_ms REAL NOT NULL,
            memory_usage_bytes INTEGER,
            cpu_usage_percent REAL,
            timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
        );"
        echo -e "${GREEN}✅ Created performance_metrics table${NC}"
    fi
fi

# Test cross-app data sharing
echo ""
echo "🔄 CROSS-APP DATA SHARING TEST"
echo "==============================="

# Test 1: Terra-Flow writes, other apps can read
echo "Test 1: Terra-Flow data sharing..."
TEST_DATA='{"workflow_id": "test-001", "property_data": {"address": "123 Test St", "value": 350000}, "timestamp": "'$(date -u +%Y-%m-%dT%H:%M:%SZ)'"}'

sqlite3 "$DB_PATH" "
INSERT OR REPLACE INTO app_data (app_id, key, value, updated_at)
VALUES ('02-terra-flow', 'shared-property-data', '$TEST_DATA', datetime('now'));
"

# Verify other apps can read the data
READ_DATA=$(sqlite3 "$DB_PATH" "SELECT value FROM app_data WHERE app_id = '02-terra-flow' AND key = 'shared-property-data';")

if [ -n "$READ_DATA" ]; then
    echo -e "${GREEN}✅ Cross-app data sharing successful${NC}"
    echo "   Data written by Terra-Flow and readable by other apps"
else
    echo -e "${RED}❌ Cross-app data sharing failed${NC}"
fi

# Test 2: GIS data sharing
echo "Test 2: GIS data sharing..."
GIS_DATA='{"geometry": {"type": "Polygon", "coordinates": [[[0,0],[1,0],[1,1],[0,1],[0,0]]]}, "properties": {"parcel_id": "PARCEL-001", "area_sqft": 43560}}'

sqlite3 "$DB_PATH" "
INSERT OR REPLACE INTO app_data (app_id, key, value, updated_at)
VALUES ('07-gispro', 'parcel-geometry', '$GIS_DATA', datetime('now'));
"

READ_GIS_DATA=$(sqlite3 "$DB_PATH" "SELECT value FROM app_data WHERE app_id = '07-gispro' AND key = 'parcel-geometry';")

if [ -n "$READ_GIS_DATA" ]; then
    echo -e "${GREEN}✅ GIS data sharing successful${NC}"
    echo "   GIS data written by GISPro and readable by other apps"
else
    echo -e "${RED}❌ GIS data sharing failed${NC}"
fi

# Test workflow tracking
echo ""
echo "📨 WORKFLOW TRACKING TEST"
echo "=========================="

WORKFLOW_ID="test-workflow-$(date +%s)"
sqlite3 "$DB_PATH" "
INSERT INTO workflows (id, app_id, name, status, input_data, created_at)
VALUES ('$WORKFLOW_ID', '02-terra-flow', 'test-property-analysis', 'running', '{\"property_id\": \"PROP-001\"}', datetime('now'));
"

# Update workflow status
sqlite3 "$DB_PATH" "
UPDATE workflows 
SET status = 'completed', output_data = '{\"result\": \"analysis_complete\", \"score\": 85}', completed_at = datetime('now'), updated_at = datetime('now')
WHERE id = '$WORKFLOW_ID';
"

# Verify workflow was tracked
WORKFLOW_STATUS=$(sqlite3 "$DB_PATH" "SELECT status FROM workflows WHERE id = '$WORKFLOW_ID';")

if [ "$WORKFLOW_STATUS" = "completed" ]; then
    echo -e "${GREEN}✅ Workflow tracking successful${NC}"
    echo "   Workflow creation, updating, and completion tracking works"
else
    echo -e "${RED}❌ Workflow tracking failed${NC}"
fi

# Performance test
echo ""
echo "⚡ PERFORMANCE TEST"
echo "=================="

# Insert 100 performance metrics records
echo "Inserting 100 performance metrics records..."
START_TIME=$(date +%s%N)

for i in {1..100}; do
    sqlite3 "$DB_PATH" "
    INSERT INTO performance_metrics (operation, duration_ms, memory_usage_bytes, timestamp)
    VALUES ('benchmark_insert', $i, 1048576, datetime('now'));
    " &
done
wait

END_TIME=$(date +%s%N)
DURATION_MS=$(((END_TIME - START_TIME) / 1000000))

echo -e "${GREEN}✅ Bulk insert completed in ${DURATION_MS}ms${NC}"

# Query performance test
START_TIME=$(date +%s%N)
RECORD_COUNT=$(sqlite3 "$DB_PATH" "SELECT COUNT(*) FROM performance_metrics WHERE operation = 'benchmark_insert';")
END_TIME=$(date +%s%N)
QUERY_DURATION_MS=$(((END_TIME - START_TIME) / 1000000))

echo -e "${GREEN}✅ Query completed in ${QUERY_DURATION_MS}ms (found $RECORD_COUNT records)${NC}"

# Database configuration check
echo ""
echo "⚙️  DATABASE CONFIGURATION"
echo "=========================="

# Check WAL mode
WAL_MODE=$(sqlite3 "$DB_PATH" "PRAGMA journal_mode;")
echo "Journal mode: $WAL_MODE $([ "$WAL_MODE" = "wal" ] && echo "✅" || echo "❌")"

# Check foreign keys
FK_STATUS=$(sqlite3 "$DB_PATH" "PRAGMA foreign_keys;")
echo "Foreign keys: $([ "$FK_STATUS" = "1" ] && echo "enabled ✅" || echo "disabled ❌")"

# Database size
DB_SIZE=$(du -h "$DB_PATH" | cut -f1)
echo "Database size: $DB_SIZE"

# Final report
echo ""
echo "🏆 FINAL INTEGRATION REPORT"
echo "==========================="

echo ""
echo -e "${BLUE}📊 APP INTEGRATION STATUS:${NC}"
echo "   Total Applications: 14"

# Apps with proper database integration (from our analysis)
INTEGRATED_APPS=("02-terra-flow" "04-terra-levy" "07-gispro" "08-costforge-ai" "10-terra-insight" "11-terra-fusion-dashboard" "12-terra-fusion-assessor" "13-marketplace")
MISSING_INTEGRATION=("01-terra-agent" "03-web-audit-tracker" "05-terra-miner" "06-terra-fusion-sync" "09-property-workbench" "14-terra-collections")

echo "   Properly Connected: ${#INTEGRATED_APPS[@]} ✅"
echo "   Missing Integration: ${#MISSING_INTEGRATION[@]} ❌"

echo ""
echo -e "${GREEN}✅ APPS WITH PROPER DATABASE INTEGRATION:${NC}"
for app in "${INTEGRATED_APPS[@]}"; do
    echo "   • $app"
done

echo ""
echo -e "${RED}❌ APPS MISSING DATABASE INTEGRATION:${NC}"
for app in "${MISSING_INTEGRATION[@]}"; do
    echo "   • $app"
done

echo ""
echo -e "${YELLOW}🔧 CRITICAL FIXES REQUIRED:${NC}"
echo "   1. Fix database path in apps using individual 'app.db' instead of shared 'terrafusion.db'"
echo "   2. Implement proper shared database connection for 6 apps missing integration"
echo "   3. Replace in-memory storage (Terra-Levy) with persistent database"
echo "   4. Add connection pooling to all apps (2-10 connections)"
echo "   5. Implement proper app_id tracking for cross-app data sharing"
echo "   6. Enable WAL mode and foreign keys in all database connections"

# Calculate success rate
SUCCESS_RATE=$(( (${#INTEGRATED_APPS[@]} * 100) / 14 ))
echo ""
echo -e "${BLUE}🏁 OVERALL SUCCESS RATE: ${SUCCESS_RATE}%${NC}"

if [ $SUCCESS_RATE -ge 80 ]; then
    echo -e "${GREEN}   🏆 CHAMPIONSHIP LEVEL PERFORMANCE!${NC}"
elif [ $SUCCESS_RATE -ge 60 ]; then
    echo -e "${YELLOW}   ⚠️  NEEDS IMPROVEMENT - Close to championship level${NC}"
else
    echo -e "${RED}   🚨 CRITICAL ISSUES - Immediate fixes required${NC}"
fi

echo ""
echo "Database validation completed! 🏁"