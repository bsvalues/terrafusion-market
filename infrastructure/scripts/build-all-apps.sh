#!/bin/bash

# TerraFusion Tauri Master Workspace - Build All Apps Script
# Championship-level parallel building system

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Championship banner
echo -e "${BLUE}"
echo "🏆 TERRAFUSION CHAMPIONSHIP BUILD SYSTEM 🏆"
echo "=============================================="
echo "Building all 14 native desktop applications"
echo "The Patriot Way: Excellence in Every Detail"
echo -e "${NC}"

# Configuration
MAX_PARALLEL_BUILDS=4
BUILD_MODE="development"
TARGET_PLATFORM="current"

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --parallel)
      MAX_PARALLEL_BUILDS="$2"
      shift 2
      ;;
    --mode)
      BUILD_MODE="$2"
      shift 2
      ;;
    --platform)
      TARGET_PLATFORM="$2"
      shift 2
      ;;
    --help)
      echo "Usage: $0 [--parallel <num>] [--mode development|production] [--platform current|all]"
      echo ""
      echo "Examples:"
      echo "  $0 --parallel 4 --mode production"
      echo "  $0 --mode development --platform all"
      exit 0
      ;;
    *)
      echo -e "${RED}Unknown option $1${NC}"
      exit 1
      ;;
  esac
done

echo -e "${YELLOW}Configuration:${NC}"
echo -e "  Parallel builds: $MAX_PARALLEL_BUILDS"
echo -e "  Build mode: $BUILD_MODE"
echo -e "  Target platform: $TARGET_PLATFORM"
echo ""

# Find all app directories
APP_DIRS=($(find apps -name "package.json" -type f | xargs dirname | sort))
TOTAL_APPS=${#APP_DIRS[@]}

if [ $TOTAL_APPS -eq 0 ]; then
  echo -e "${RED}No applications found to build${NC}"
  exit 1
fi

echo -e "${GREEN}Found $TOTAL_APPS applications to build:${NC}"
for dir in "${APP_DIRS[@]}"; do
  app_name=$(basename "$dir" | sed 's/^[0-9]*-//')
  echo -e "  📱 $app_name ($dir)"
done
echo ""

# Build tracking
BUILD_RESULTS=()
BUILD_PIDS=()
SUCCESSFUL_BUILDS=0
FAILED_BUILDS=0

# Function to build a single app
build_app() {
  local app_dir=$1
  local app_name=$(basename "$app_dir" | sed 's/^[0-9]*-//')
  local log_file="build_logs/${app_name}_build.log"
  
  mkdir -p build_logs
  
  echo -e "${BLUE}🚀 Building $app_name...${NC}" | tee -a "$log_file"
  
  cd "$app_dir"
  
  # Determine build command based on mode
  local build_cmd=""
  case $BUILD_MODE in
    "development")
      build_cmd="npm run build"
      ;;
    "production")
      if [ "$TARGET_PLATFORM" = "all" ]; then
        build_cmd="npm run tauri build -- --target all"
      else
        build_cmd="npm run tauri build"
      fi
      ;;
    *)
      echo -e "${RED}Invalid build mode: $BUILD_MODE${NC}" | tee -a "$log_file"
      return 1
      ;;
  esac
  
  # Execute build
  local start_time=$(date +%s)
  
  if eval "$build_cmd" >> "../$log_file" 2>&1; then
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    echo -e "${GREEN}✅ $app_name built successfully in ${duration}s${NC}" | tee -a "../$log_file"
    echo "$app_name:SUCCESS:${duration}s" >> ../build_results.tmp
    return 0
  else
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    echo -e "${RED}❌ $app_name build failed after ${duration}s${NC}" | tee -a "../$log_file"
    echo "$app_name:FAILED:${duration}s" >> ../build_results.tmp
    return 1
  fi
}

# Initialize build results file
> build_results.tmp

# Start builds with limited parallelism
echo -e "${BLUE}Starting championship build process...${NC}"
echo ""

active_builds=0
app_index=0

while [ $app_index -lt $TOTAL_APPS ] || [ $active_builds -gt 0 ]; do
  # Start new builds if we have slots available
  while [ $active_builds -lt $MAX_PARALLEL_BUILDS ] && [ $app_index -lt $TOTAL_APPS ]; do
    app_dir="${APP_DIRS[$app_index]}"
    app_name=$(basename "$app_dir" | sed 's/^[0-9]*-//')
    
    echo -e "${YELLOW}📦 Starting build for $app_name...${NC}"
    
    # Start build in background
    (build_app "$app_dir") &
    BUILD_PIDS+=($!)
    
    ((active_builds++))
    ((app_index++))
  done
  
  # Wait for any build to complete
  if [ $active_builds -gt 0 ]; then
    wait -n
    ((active_builds--))
  fi
done

# Wait for all remaining builds
wait

echo ""
echo -e "${BLUE}🏁 All builds completed!${NC}"
echo ""

# Process results
if [ -f build_results.tmp ]; then
  echo -e "${YELLOW}📊 Build Results Summary:${NC}"
  echo "================================="
  
  while IFS=':' read -r app_name status duration; do
    if [ "$status" = "SUCCESS" ]; then
      echo -e "${GREEN}✅ $app_name - $duration${NC}"
      ((SUCCESSFUL_BUILDS++))
    else
      echo -e "${RED}❌ $app_name - $duration${NC}"
      ((FAILED_BUILDS++))
    fi
  done < build_results.tmp
  
  rm build_results.tmp
fi

echo ""
echo -e "${BLUE}📈 Championship Statistics:${NC}"
echo "============================="
echo -e "${GREEN}🏆 Successful builds: $SUCCESSFUL_BUILDS${NC}"
echo -e "${RED}💥 Failed builds: $FAILED_BUILDS${NC}"
echo -e "${YELLOW}📱 Total applications: $TOTAL_APPS${NC}"

if [ $FAILED_BUILDS -eq 0 ]; then
  echo ""
  echo -e "${GREEN}🎉 PERFECT SEASON! ALL BUILDS SUCCESSFUL! 🎉${NC}"
  echo -e "${BLUE}The Patriot Way: Excellence Achieved${NC}"
  exit 0
else
  echo ""
  echo -e "${YELLOW}⚠️  Some builds failed. Check build logs for details.${NC}"
  echo -e "${BLUE}Build logs available in: build_logs/${NC}"
  exit 1
fi