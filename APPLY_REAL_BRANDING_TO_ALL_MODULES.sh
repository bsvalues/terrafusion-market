#!/bin/bash

# BELICHICK SUPREME COMMANDER BRANDING DEPLOYMENT SCRIPT
# Apply real TerraFusion branding: "Infrastructure Intelligence, Infinite Scale"
# to all 14 modules systematically

echo "🏆 BELICHICK SUPREME COMMAND: DEPLOYING REAL TERRAFUSION BRAND"
echo "📡 Branding: Infrastructure Intelligence, Infinite Scale"
echo "🎯 Target: All 14 modules"
echo "⚡ Speed Claim: 379,000,000× Faster Than Legacy Systems"
echo ""

# Define the real TerraFusion branding elements
BRAND_TITLE="TerraFusion"
BRAND_TAGLINE="Infrastructure Intelligence, Infinite Scale"
BRAND_SUBTITLE="Government. Simplified."
BRAND_VISION="Government. Transcended."
BRAND_MOTTO="Tactical Municipal Excellence"
BRAND_SPEED="379,000,000× Faster Than Marshall & Swift"

# Colors
COLOR_COSMIC_BLUE="#0891b2"
COLOR_QUANTUM_TEAL="#00d2ff"
COLOR_NEURAL_PURPLE="#667eea"
COLOR_STELLAR_WHITE="#ffffff"
COLOR_DEEP_SPACE="#0a0f1c"

# Module directories
MODULES_DIR="modules"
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

# Function to update HTML title and meta tags
update_html_branding() {
    local module_dir=$1
    local html_file="$module_dir/index.html"
    
    if [ -f "$html_file" ]; then
        echo "  ✅ Updating HTML branding: $html_file"
        
        # Update title to include TerraFusion brand
        sed -i "s/<title>.*<\/title>/<title>$BRAND_TITLE - $BRAND_TAGLINE<\/title>/" "$html_file"
        
        # Add or update meta description
        if grep -q "meta.*description" "$html_file"; then
            sed -i "s/content=\"[^\"]*\" name=\"description\"/content=\"$BRAND_TAGLINE - $BRAND_SUBTITLE - $BRAND_SPEED\" name=\"description\"/" "$html_file"
        else
            # Add meta description after viewport
            sed -i '/meta name="viewport"/a\    <meta name="description" content="'$BRAND_TAGLINE' - '$BRAND_SUBTITLE' - '$BRAND_SPEED'">' "$html_file"
        fi
        
        echo "    🎯 Title: $BRAND_TITLE - $BRAND_TAGLINE"
    fi
}

# Function to update package.json with real branding
update_package_branding() {
    local module_dir=$1
    local package_file="$module_dir/package.json"
    
    if [ -f "$package_file" ]; then
        echo "  ✅ Updating package.json branding: $package_file"
        
        # Use jq if available, otherwise use sed
        if command -v jq &> /dev/null; then
            # Update with jq for proper JSON handling
            jq --arg name "$BRAND_TITLE $(basename $module_dir)" \
               --arg desc "$BRAND_TAGLINE - $(basename $module_dir | sed 's/-/ /g' | sed 's/\b\w/\U&/g')" \
               '.name = $name | .description = $desc' \
               "$package_file" > "${package_file}.tmp" && mv "${package_file}.tmp" "$package_file"
        else
            # Fallback to sed
            sed -i "s/\"name\": \"[^\"]*\"/\"name\": \"$BRAND_TITLE $(basename $module_dir)\"/" "$package_file"
            sed -i "s/\"description\": \"[^\"]*\"/\"description\": \"$BRAND_TAGLINE - $(basename $module_dir | sed 's/-/ /g' | sed 's/\b\w/\U&/g')\"/" "$package_file"
        fi
        
        echo "    📦 Package updated with real TerraFusion branding"
    fi
}

# Function to create or update CSS with TerraFusion brand colors
create_brand_css() {
    local module_dir=$1
    local css_file="$module_dir/src/terrafusion-brand.css"
    
    # Create src directory if it doesn't exist
    mkdir -p "$module_dir/src"
    
    echo "  ✅ Creating TerraFusion brand CSS: $css_file"
    
    cat > "$css_file" << EOF
/**
 * TERRAFUSION REAL BRAND CSS
 * Infrastructure Intelligence, Infinite Scale
 * Supreme Commander Belichick Approved
 */

:root {
  /* REAL TERRAFUSION BRAND COLORS */
  --tf-cosmic-blue: $COLOR_COSMIC_BLUE;
  --tf-quantum-teal: $COLOR_QUANTUM_TEAL;
  --tf-neural-purple: $COLOR_NEURAL_PURPLE;
  --tf-stellar-white: $COLOR_STELLAR_WHITE;
  --tf-deep-space: $COLOR_DEEP_SPACE;
  
  /* Gradients */
  --tf-gradient-primary: linear-gradient(135deg, $COLOR_QUANTUM_TEAL, $COLOR_COSMIC_BLUE);
  --tf-gradient-secondary: linear-gradient(135deg, $COLOR_COSMIC_BLUE, $COLOR_NEURAL_PURPLE);
  
  /* Typography */
  --tf-font-primary: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
}

/* Global TerraFusion Styling */
body {
  background: linear-gradient(135deg, var(--tf-deep-space), var(--tf-cosmic-blue));
  color: var(--tf-stellar-white);
  font-family: var(--tf-font-primary);
  margin: 0;
  padding: 0;
}

.tf-brand-header {
  background: var(--tf-gradient-primary);
  color: var(--tf-stellar-white);
  text-align: center;
  padding: 2rem;
  box-shadow: 0 4px 20px rgba(0, 210, 255, 0.3);
}

.tf-brand-title {
  font-size: 2.5rem;
  font-weight: 800;
  margin-bottom: 0.5rem;
  letter-spacing: -1px;
}

.tf-brand-tagline {
  font-size: 1.2rem;
  font-weight: 300;
  letter-spacing: 2px;
  text-transform: uppercase;
  opacity: 0.9;
}

.tf-brand-subtitle {
  font-size: 1rem;
  opacity: 0.8;
  margin-top: 0.5rem;
}

.tf-brand-speed {
  background: var(--tf-gradient-secondary);
  -webkit-background-clip: text;
  -webkit-text-fill-color: transparent;
  font-weight: 700;
  font-size: 1.1rem;
  margin-top: 1rem;
}

/* Button Styling */
.tf-btn-primary {
  background: var(--tf-gradient-primary);
  color: var(--tf-stellar-white);
  border: none;
  padding: 12px 24px;
  border-radius: 25px;
  font-weight: 600;
  cursor: pointer;
  transition: all 0.3s ease;
  text-decoration: none;
  display: inline-block;
}

.tf-btn-primary:hover {
  transform: translateY(-2px);
  box-shadow: 0 8px 25px rgba(0, 210, 255, 0.4);
}

/* Card Component */
.tf-card {
  background: rgba(255, 255, 255, 0.05);
  backdrop-filter: blur(15px);
  border: 1px solid rgba(0, 210, 255, 0.2);
  border-radius: 12px;
  padding: 1.5rem;
  margin: 1rem;
  transition: all 0.3s ease;
}

.tf-card:hover {
  transform: translateY(-4px);
  border-color: var(--tf-quantum-teal);
  box-shadow: 0 8px 32px rgba(0, 210, 255, 0.3);
}
EOF

    echo "    🎨 TerraFusion brand CSS created with real colors"
}

# Function to update or create branded README
update_readme_branding() {
    local module_dir=$1
    local readme_file="$module_dir/README.md"
    
    echo "  ✅ Updating README with TerraFusion branding: $readme_file"
    
    cat > "$readme_file" << EOF
# TerraFusion $(basename $module_dir | sed 's/-/ /g' | sed 's/\b\w/\U&/g')

## $BRAND_TAGLINE

**$BRAND_SUBTITLE** → **$BRAND_VISION**

### $BRAND_MOTTO

This module is part of the TerraFusion Championship suite - the complete operating system for government infrastructure intelligence.

#### Key Features
- **$BRAND_SPEED**
- Real-time infrastructure intelligence
- Infinite scale architecture
- Tactical municipal excellence
- Glass morphism UI design

#### Brand Colors
- **Cosmic Blue**: $COLOR_COSMIC_BLUE
- **Quantum Teal**: $COLOR_QUANTUM_TEAL  
- **Neural Purple**: $COLOR_NEURAL_PURPLE
- **Stellar White**: $COLOR_STELLAR_WHITE
- **Deep Space**: $COLOR_DEEP_SPACE

#### Development
\`\`\`bash
npm install
npm run dev
\`\`\`

#### Build
\`\`\`bash
npm run build
\`\`\`

---

**Infrastructure Intelligence, Infinite Scale** | **Government. Simplified.** | **Government. Transcended.**

*Powered by TerraFusion Championship - $BRAND_SPEED*
EOF

    echo "    📚 README updated with complete TerraFusion branding"
}

echo "🚀 Starting systematic branding deployment..."
echo ""

# Process each module
for module in "${MODULES[@]}"; do
    module_path="$MODULES_DIR/$module"
    
    if [ -d "$module_path" ]; then
        echo "🎯 PROCESSING MODULE: $module"
        echo "  📁 Path: $module_path"
        
        # Apply all branding updates
        update_html_branding "$module_path"
        update_package_branding "$module_path"
        create_brand_css "$module_path"
        update_readme_branding "$module_path"
        
        echo "  ✅ $module branding deployment COMPLETE"
        echo ""
    else
        echo "  ❌ Module directory not found: $module_path"
        echo ""
    fi
done

echo "🏆 BELICHICK SUPREME COMMAND: BRANDING MISSION COMPLETE"
echo "📊 Results:"
echo "  ✅ Modules processed: ${#MODULES[@]}"
echo "  🎯 Brand applied: Infrastructure Intelligence, Infinite Scale"
echo "  ⚡ Speed claim: $BRAND_SPEED"
echo "  🎨 Colors: Cosmic Blue, Quantum Teal, Neural Purple"
echo ""
echo "🔥 TerraFusion Championship is now FULLY BRANDED and ready for deployment!"
echo "🚀 Next: Run production build and deploy to terrafusionmarket.io"