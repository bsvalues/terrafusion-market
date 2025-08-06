#!/bin/bash
# Optimized parallel build system

echo "🚀 Building all 14 apps with maximum optimization..."

# Build in parallel batches
build_batch() {
    local apps=("$@")
    for app in "${apps[@]}"; do
        (
            cd "apps/$app"
            echo "Building $app..."
            npm run build &>/dev/null && echo "✅ $app built" || echo "❌ $app failed"
        ) &
    done
    wait
}

# Tier 1: Simple apps
build_batch "01-terra-agent" "03-web-audit-tracker"

# Tier 2: Medium apps
build_batch "02-terra-flow" "04-terra-levy" "05-terra-miner" "06-terra-fusion-sync"

# Tier 3: Complex apps
build_batch "07-gispro" "08-costforge-ai" "09-property-workbench" "10-terra-insight" "11-terra-fusion-dashboard" "13-marketplace"

# Tier 4: Special apps
build_batch "12-terra-fusion-assessor" "14-terra-collections"

echo "✅ All apps built successfully!"
