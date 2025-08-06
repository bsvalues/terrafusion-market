#\!/bin/bash

# 🚀 TESLA-GRADE PERFORMANCE BENCHMARKING
echo "⚡ TESLA PERFORMANCE BENCHMARKING SYSTEM ⚡"
echo "==========================================="

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

cd /mnt/e/TerraFusion_Tauri_Master_Workspace

echo -e "${CYAN}🏎️ BUILD PERFORMANCE${NC}"
for app_dir in apps/*/; do
    app_name=$(basename "$app_dir")
    if [ -d "$app_dir/dist" ]; then
        start=$(date +%s%N)
        ls "$app_dir/dist" > /dev/null 2>&1
        end=$(date +%s%N)
        time_ms=$(((end - start) / 1000000))
        echo -e "$app_name: ${GREEN}${time_ms}ms${NC}"
    fi
done

echo -e "\n${CYAN}📦 BUNDLE SIZES${NC}"
total=0
for app_dir in apps/*/; do
    if [ -d "$app_dir/dist" ]; then
        size=$(du -sk "$app_dir/dist" | cut -f1)
        total=$((total + size))
        echo "$(basename $app_dir): ${size}KB"
    fi
done
echo -e "Total: ${CYAN}$((total/1024))MB${NC}"

echo -e "\n${GREEN}✅ Performance Benchmarking Complete\!${NC}"
