#!/bin/bash

# TerraFusion Championship Conversion System - Convert All Apps
# The Patriot Way: Systematic excellence across all 14 applications

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Championship banner
echo -e "${BLUE}"
echo "🏆 TERRAFUSION CHAMPIONSHIP CONVERSION SYSTEM 🏆"
echo "=================================================="
echo "Converting all 14 applications to native desktop excellence"
echo "The Patriot Way: Systematic Championship Performance"
echo -e "${NC}"

# App definitions with complexity levels
declare -A APPS=(
    ["01-terra-agent"]="simple"
    ["02-terra-flow"]="medium"
    ["03-web-audit-tracker"]="simple"
    ["04-terra-levy"]="medium"
    ["05-terra-miner"]="medium"
    ["06-terra-fusion-sync"]="medium"
    ["07-gispro"]="complex"
    ["08-costforge-ai"]="complex"
    ["09-property-workbench"]="complex"
    ["10-terra-insight"]="complex"
    ["11-terra-fusion-dashboard"]="complex"
    ["12-terra-fusion-assessor"]="special"
    ["13-marketplace"]="complex"
    ["14-terra-collections"]="special"
)

# Parse command line arguments
MAX_PARALLEL=4
DRY_RUN=false
SKIP_EXISTING=true

while [[ $# -gt 0 ]]; do
  case $1 in
    --parallel)
      MAX_PARALLEL="$2"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --force)
      SKIP_EXISTING=false
      shift
      ;;
    --help)
      echo "Usage: $0 [--parallel <num>] [--dry-run] [--force]"
      echo ""
      echo "Options:"
      echo "  --parallel <num>  Maximum parallel conversions (default: 4)"
      echo "  --dry-run         Show what would be done without executing"
      echo "  --force           Overwrite existing app structures"
      echo ""
      echo "Examples:"
      echo "  $0 --parallel 6"
      echo "  $0 --dry-run"
      echo "  $0 --force --parallel 2"
      exit 0
      ;;
    *)
      echo -e "${RED}Unknown option $1${NC}"
      exit 1
      ;;
  esac
done

echo -e "${YELLOW}Configuration:${NC}"
echo -e "  Max parallel conversions: $MAX_PARALLEL"
echo -e "  Dry run mode: $DRY_RUN"
echo -e "  Skip existing: $SKIP_EXISTING"
echo ""

# Pre-flight checks
echo -e "${BLUE}Pre-flight Championship Checks:${NC}"

# Check required tools
REQUIRED_TOOLS=("node" "npm" "cargo" "git")
for tool in "${REQUIRED_TOOLS[@]}"; do
  if command -v $tool &> /dev/null; then
    echo -e "${GREEN}✅ $tool found${NC}"
  else
    echo -e "${RED}❌ $tool not found${NC}"
    exit 1
  fi
done

# Check workspace structure
if [ ! -f "package.json" ] || [ ! -f "Cargo.toml" ]; then
  echo -e "${RED}❌ Not in TerraFusion Tauri Master Workspace root${NC}"
  exit 1
fi

echo -e "${GREEN}✅ Workspace structure valid${NC}"
echo ""

# Display conversion plan
echo -e "${PURPLE}Championship Conversion Plan:${NC}"
echo "================================="

tier1_apps=()
tier2_apps=()
tier3_apps=()
tier4_apps=()

for app in "${!APPS[@]}"; do
  complexity="${APPS[$app]}"
  app_name=$(echo "$app" | sed 's/^[0-9]*-//')
  
  case $complexity in
    "simple")
      tier1_apps+=("$app")
      echo -e "${GREEN}🥉 Tier 1 (Simple):    $app_name${NC}"
      ;;
    "medium")
      tier2_apps+=("$app")
      echo -e "${YELLOW}🥈 Tier 2 (Medium):    $app_name${NC}"
      ;;
    "complex")
      tier3_apps+=("$app")
      echo -e "${BLUE}🥇 Tier 3 (Complex):   $app_name${NC}"
      ;;
    "special")
      tier4_apps+=("$app")
      echo -e "${PURPLE}🏆 Tier 4 (Special):   $app_name${NC}"
      ;;
  esac
done

echo ""
echo -e "${YELLOW}Conversion Strategy:${NC}"
echo "  Phase 1: ${#tier1_apps[@]} Simple applications (parallel execution)"
echo "  Phase 2: ${#tier2_apps[@]} Medium applications (parallel execution)"
echo "  Phase 3: ${#tier3_apps[@]} Complex applications (sequential execution)"
echo "  Phase 4: ${#tier4_apps[@]} Special applications (manual oversight)"
echo ""

if [ "$DRY_RUN" = true ]; then
  echo -e "${YELLOW}DRY RUN MODE - No actual conversions will be performed${NC}"
  exit 0
fi

# Conversion execution function
convert_app() {
  local app_dir=$1
  local complexity=$2
  local app_name=$(echo "$app_dir" | sed 's/^[0-9]*-//')
  
  echo -e "${BLUE}🚀 Converting $app_name ($complexity)...${NC}"
  
  # Check if app already exists
  if [ "$SKIP_EXISTING" = true ] && [ -d "apps/$app_dir" ] && [ -f "apps/$app_dir/package.json" ]; then
    echo -e "${YELLOW}⏭️  Skipping $app_name (already exists)${NC}"
    return 0
  fi
  
  # Run conversion
  if ./infrastructure/scripts/convert-app.sh --app "$app_name" --complexity "$complexity"; then
    echo -e "${GREEN}✅ $app_name conversion completed${NC}"
    return 0
  else
    echo -e "${RED}❌ $app_name conversion failed${NC}"
    return 1
  fi
}

# Phase 1: Simple Applications (Parallel)
if [ ${#tier1_apps[@]} -gt 0 ]; then
  echo -e "${GREEN}🥉 PHASE 1: SIMPLE APPLICATIONS${NC}"
  echo "======================================"
  
  active_jobs=0
  failed_conversions=0
  
  for app in "${tier1_apps[@]}"; do
    # Wait if we've hit the parallel limit
    while [ $active_jobs -ge $MAX_PARALLEL ]; do
      wait -n
      if [ $? -ne 0 ]; then
        ((failed_conversions++))
      fi
      ((active_jobs--))
    done
    
    # Start conversion in background
    convert_app "$app" "${APPS[$app]}" &
    ((active_jobs++))
  done
  
  # Wait for all Phase 1 jobs to complete
  wait
  if [ $? -ne 0 ]; then
    ((failed_conversions++))
  fi
  
  echo -e "${GREEN}✅ Phase 1 completed with $failed_conversions failures${NC}"
  echo ""
fi

# Phase 2: Medium Applications (Parallel)
if [ ${#tier2_apps[@]} -gt 0 ]; then
  echo -e "${YELLOW}🥈 PHASE 2: MEDIUM APPLICATIONS${NC}"
  echo "====================================="
  
  active_jobs=0
  failed_conversions=0
  
  for app in "${tier2_apps[@]}"; do
    # Wait if we've hit the parallel limit
    while [ $active_jobs -ge $MAX_PARALLEL ]; do
      wait -n
      if [ $? -ne 0 ]; then
        ((failed_conversions++))
      fi
      ((active_jobs--))
    done
    
    # Start conversion in background
    convert_app "$app" "${APPS[$app]}" &
    ((active_jobs++))
  done
  
  # Wait for all Phase 2 jobs to complete
  wait
  if [ $? -ne 0 ]; then
    ((failed_conversions++))
  fi
  
  echo -e "${GREEN}✅ Phase 2 completed with $failed_conversions failures${NC}"
  echo ""
fi

# Phase 3: Complex Applications (Sequential for quality)
if [ ${#tier3_apps[@]} -gt 0 ]; then
  echo -e "${BLUE}🥇 PHASE 3: COMPLEX APPLICATIONS${NC}"
  echo "===================================="
  echo -e "${YELLOW}Running sequentially for championship quality control${NC}"
  
  failed_conversions=0
  
  for app in "${tier3_apps[@]}"; do
    if ! convert_app "$app" "${APPS[$app]}"; then
      ((failed_conversions++))
    fi
    
    # Brief pause between complex apps
    sleep 2
  done
  
  echo -e "${GREEN}✅ Phase 3 completed with $failed_conversions failures${NC}"
  echo ""
fi

# Phase 4: Special Applications (Manual oversight recommended)
if [ ${#tier4_apps[@]} -gt 0 ]; then
  echo -e "${PURPLE}🏆 PHASE 4: SPECIAL APPLICATIONS${NC}"
  echo "===================================="
  echo -e "${YELLOW}These applications require special attention and manual oversight${NC}"
  
  for app in "${tier4_apps[@]}"; do
    app_name=$(echo "$app" | sed 's/^[0-9]*-//')
    echo -e "${PURPLE}🔍 Processing special application: $app_name${NC}"
    
    if ! convert_app "$app" "${APPS[$app]}"; then
      echo -e "${RED}⚠️  $app_name requires manual intervention${NC}"
    fi
  done
  
  echo -e "${GREEN}✅ Phase 4 completed${NC}"
  echo ""
fi

# Final championship report
echo -e "${BLUE}🏆 CHAMPIONSHIP CONVERSION COMPLETE! 🏆${NC}"
echo "============================================="
echo ""

# Count successful conversions
successful_conversions=0
total_apps=0

for app in "${!APPS[@]}"; do
  ((total_apps++))
  if [ -d "apps/$app" ] && [ -f "apps/$app/package.json" ]; then
    ((successful_conversions++))
  fi
done

echo -e "${GREEN}📊 Final Statistics:${NC}"
echo "  Total applications: $total_apps"
echo "  Successful conversions: $successful_conversions"
echo "  Success rate: $(( (successful_conversions * 100) / total_apps ))%"
echo ""

if [ $successful_conversions -eq $total_apps ]; then
  echo -e "${GREEN}🎉 PERFECT SEASON! ALL CONVERSIONS SUCCESSFUL! 🎉${NC}"
  echo -e "${BLUE}The Patriot Way: Championship Excellence Achieved${NC}"
else
  echo -e "${YELLOW}⚠️  Some conversions need attention. Review individual app logs.${NC}"
fi

echo ""
echo -e "${BLUE}Next Steps:${NC}"
echo "  1. Test individual applications: cd apps/<app-name> && npm run tauri dev"
echo "  2. Build all applications: ./infrastructure/scripts/build-all-apps.sh"
echo "  3. Run championship test suite: ./championship/scoreboard/run-tests.sh"
echo ""
echo -e "${PURPLE}\"Do Your Job. Execute with Excellence. Build the Future.\"${NC}"