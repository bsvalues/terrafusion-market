#!/bin/bash

# TerraFusion Official Branding Application Script
# Applies the official brand vault styling to all Tauri apps

echo "🎨 Applying Official TerraFusion Branding to All Apps"
echo "=================================================="

# Source brand vault path
BRAND_VAULT="/mnt/e/TerraFusion_Master_Workspace/terrafusion-brand-vault"
WORKSPACE="/mnt/e/TerraFusion_Tauri_Master_Workspace"

# Check if brand vault exists
if [ ! -d "$BRAND_VAULT" ]; then
    echo "❌ Brand vault not found at $BRAND_VAULT"
    exit 1
fi

# List of all apps to update
APPS=(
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

# Function to apply branding to an app
apply_branding() {
    local app_dir="$1"
    local app_name="$2"
    
    echo ""
    echo "🔧 Processing $app_name..."
    
    # Create the official CSS file
    cat > "$app_dir/src/terrafusion-brand.css" << 'EOF'
/* Official TerraFusion Design System */
/* Source: terrafusion-brand-vault */

:root {
  /* TerraFusion Brand Colors */
  --tf-primary-cyan: #00e5ff;
  --tf-secondary-blue: #00b8d4;
  --tf-deep-teal: #006064;
  --tf-dark-bg: #1a2332;
  --tf-darker-bg: #0f1a2a;
  --tf-space-black: #0a0f1c;
  
  /* Core System Colors */
  --background: var(--tf-space-black);
  --foreground: #ffffff;
  --card: var(--tf-dark-bg);
  --card-foreground: #ffffff;
  --primary: var(--tf-primary-cyan);
  --primary-foreground: var(--tf-dark-bg);
  --secondary: var(--tf-secondary-blue);
  --secondary-foreground: #ffffff;
  --muted: var(--tf-darker-bg);
  --muted-foreground: #8b9dc3;
  --accent: var(--tf-primary-cyan);
  --accent-foreground: var(--tf-dark-bg);
  --border: rgba(0, 229, 255, 0.2);
  --input: var(--tf-dark-bg);
  --ring: var(--tf-primary-cyan);
  
  /* TerraFusion Brand Gradients */
  --tf-gradient-primary: linear-gradient(135deg, #00e5ff, #00b8d4);
  --tf-gradient-cosmic: linear-gradient(135deg, #0a0f1c, #1a2332);
  --tf-gradient-hero: linear-gradient(135deg, #00e5ff, #006064);
  --tf-gradient-glow: radial-gradient(circle at center, rgba(0, 229, 255, 0.3), transparent 70%);
  
  /* TerraFusion Shadows & Effects */
  --tf-shadow-cyan: 0 0 40px rgba(0, 229, 255, 0.4);
  --tf-shadow-glow: 0 0 60px rgba(0, 229, 255, 0.6);
  --tf-shadow-card: 0 20px 40px rgba(10, 15, 28, 0.8);
  --tf-shadow-float: 0 25px 50px rgba(0, 229, 255, 0.15);
  
  /* Animation Variables */
  --tf-transition: all 0.4s cubic-bezier(0.4, 0, 0.2, 1);
  --tf-transition-fast: all 0.2s ease;
}

body {
  background: var(--tf-gradient-cosmic);
  color: var(--foreground);
  font-family: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
  min-height: 100vh;
  margin: 0;
}

/* TerraFusion Brand Components */
.tf-logo-glow {
  animation: tf-glow-pulse 2s ease-in-out infinite alternate;
  filter: drop-shadow(var(--tf-shadow-cyan));
}

.tf-gradient-text {
  background: var(--tf-gradient-primary);
  -webkit-background-clip: text;
  -webkit-text-fill-color: transparent;
  background-clip: text;
}

.tf-card {
  background: linear-gradient(145deg, var(--tf-dark-bg), var(--tf-darker-bg));
  border: 1px solid var(--border);
  box-shadow: var(--tf-shadow-card);
  transition: var(--tf-transition);
  border-radius: 12px;
  padding: 24px;
}

.tf-card:hover {
  transform: translateY(-8px);
  border-color: var(--primary);
  box-shadow: var(--tf-shadow-float);
}

.tf-button-primary {
  background: var(--tf-gradient-primary);
  color: var(--primary-foreground);
  border: none;
  transition: var(--tf-transition);
  box-shadow: 0 4px 20px rgba(0, 229, 255, 0.3);
  padding: 12px 24px;
  border-radius: 8px;
  font-weight: 600;
  cursor: pointer;
}

.tf-button-primary:hover {
  transform: translateY(-2px);
  box-shadow: 0 8px 40px rgba(0, 229, 255, 0.5);
}

/* Animations */
@keyframes tf-glow-pulse {
  from {
    filter: drop-shadow(0 0 20px rgba(0, 229, 255, 0.4));
  }
  to {
    filter: drop-shadow(0 0 40px rgba(0, 229, 255, 0.8));
  }
}

@keyframes tf-float {
  0%, 100% {
    transform: translateY(0px);
  }
  50% {
    transform: translateY(-10px);
  }
}

.tf-animate-float {
  animation: tf-float 6s ease-in-out infinite;
}

/* Custom Scrollbars */
::-webkit-scrollbar {
  width: 8px;
  height: 8px;
}

::-webkit-scrollbar-track {
  background: rgba(0, 0, 0, 0.3);
  border-radius: 4px;
}

::-webkit-scrollbar-thumb {
  background: var(--tf-gradient-primary);
  border-radius: 4px;
}

::-webkit-scrollbar-thumb:hover {
  background: linear-gradient(45deg, #0099cc, #00cc66);
}

/* Typography */
h1, h2, h3, h4, h5, h6 {
  font-weight: 600;
  line-height: 1.2;
  margin-top: 0;
}

h1 {
  font-size: 2.5rem;
  background: var(--tf-gradient-primary);
  -webkit-background-clip: text;
  -webkit-text-fill-color: transparent;
  background-clip: text;
}

/* Form Elements */
input, textarea, select {
  background: var(--input);
  border: 1px solid var(--border);
  color: var(--foreground);
  padding: 10px 16px;
  border-radius: 8px;
  transition: var(--tf-transition-fast);
}

input:focus, textarea:focus, select:focus {
  outline: none;
  border-color: var(--primary);
  box-shadow: 0 0 0 3px rgba(0, 229, 255, 0.1);
}

/* Utility Classes */
.tf-container {
  max-width: 1200px;
  margin: 0 auto;
  padding: 0 24px;
}

.tf-section {
  padding: 80px 0;
}

.tf-grid {
  display: grid;
  gap: 24px;
}

@media (min-width: 768px) {
  .tf-grid-2 {
    grid-template-columns: repeat(2, 1fr);
  }
  
  .tf-grid-3 {
    grid-template-columns: repeat(3, 1fr);
  }
  
  .tf-grid-4 {
    grid-template-columns: repeat(4, 1fr);
  }
}
EOF

    # Update the main App.tsx or App.jsx to import the brand CSS
    if [ -f "$app_dir/src/App.tsx" ]; then
        # Add import at the top of the file if it doesn't exist
        if ! grep -q "terrafusion-brand.css" "$app_dir/src/App.tsx"; then
            sed -i '1i import "./terrafusion-brand.css";' "$app_dir/src/App.tsx"
        fi
    elif [ -f "$app_dir/src/App.jsx" ]; then
        if ! grep -q "terrafusion-brand.css" "$app_dir/src/App.jsx"; then
            sed -i '1i import "./terrafusion-brand.css";' "$app_dir/src/App.jsx"
        fi
    fi
    
    # Update main.tsx/main.jsx to import brand CSS
    if [ -f "$app_dir/src/main.tsx" ]; then
        if ! grep -q "terrafusion-brand.css" "$app_dir/src/main.tsx"; then
            sed -i '/import.*css/a import "./terrafusion-brand.css";' "$app_dir/src/main.tsx"
        fi
    elif [ -f "$app_dir/src/main.jsx" ]; then
        if ! grep -q "terrafusion-brand.css" "$app_dir/src/main.jsx"; then
            sed -i '/import.*css/a import "./terrafusion-brand.css";' "$app_dir/src/main.jsx"
        fi
    fi
    
    # Update package.json to include brand info
    if [ -f "$app_dir/package.json" ]; then
        # Add TerraFusion branding metadata
        jq '.terrafusion = {
            "brand": "Official TerraFusion Design System",
            "tagline": "Infrastructure Intelligence, Infinite Scale",
            "subtagline": "Government. Simplified.",
            "vision": "Government. Transcended."
        }' "$app_dir/package.json" > "$app_dir/package.json.tmp" && \
        mv "$app_dir/package.json.tmp" "$app_dir/package.json"
    fi
    
    echo "✅ Applied official branding to $app_name"
}

# Apply branding to all apps
for i in "${!APPS[@]}"; do
    app="${APPS[$i]}"
    app_dir="$WORKSPACE/apps/$app"
    
    if [ -d "$app_dir" ]; then
        apply_branding "$app_dir" "$app"
    else
        echo "⚠️  App directory not found: $app_dir"
    fi
done

echo ""
echo "🎨 Official TerraFusion Branding Application Complete!"
echo "=================================================="
echo ""
echo "All apps now use the official TerraFusion design system:"
echo "- Primary Cyan: #00e5ff"
echo "- Secondary Blue: #00b8d4"
echo "- Deep Teal: #006064"
echo "- Dark Background: #1a2332"
echo "- Space Black: #0a0f1c"
echo ""
echo "Next steps:"
echo "1. Run 'npm run dev' in each app to see the new branding"
echo "2. Build for production with 'npm run tauri build'"
echo "3. Celebrate the Dynasty! 🏆"