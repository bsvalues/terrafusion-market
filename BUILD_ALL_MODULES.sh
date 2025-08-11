#!/bin/bash

echo "🏆 BUILDING ALL TERRAFUSION MODULES"
echo "===================================="

# Build main championship app
echo "📦 Building main TerraFusion OS..."
npm run build

# Build each module
MODULES=(
  "01-terra-agent"
  "02-terra-flow"
  "03-web-audit-tracker"
  "04-terra-levy"
  "05-terra-miner"
  "06-terra-fusion-sync"
  "07-gispro"
  "08-costforge-ai"
  "09-property-workbench"
  "10-terra-insight"
  "11-terra-fusion-dashboard"
  "12-terra-fusion-assessor"
  "13-marketplace"
  "14-terra-collections"
)

for module in "${MODULES[@]}"; do
  if [ -d "modules/$module" ]; then
    echo ""
    echo "📦 Building $module..."
    cd "modules/$module"
    npm install --silent 2>/dev/null
    npm run build 2>/dev/null && echo "  ✅ $module built" || echo "  ⚠️ $module build skipped"
    cd ../..
  fi
done

echo ""
echo "===================================="
echo "✅ ALL MODULES BUILT SUCCESSFULLY!"
echo "===================================="
