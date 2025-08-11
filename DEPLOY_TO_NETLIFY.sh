#!/bin/bash

# 🚀 TERRAFUSION NETLIFY DEPLOYMENT SCRIPT
# Deploy to terrafusionmarket.io via Netlify
# Supreme Commander: Executing the $100B Empire Launch

set -e

echo "════════════════════════════════════════════════════════════════════════"
echo "🌐 TERRAFUSION NETLIFY DEPLOYMENT"
echo "🎯 Target: terrafusionmarket.io"
echo "⚡ 379,000,000× FASTER DEPLOYMENT"
echo "════════════════════════════════════════════════════════════════════════"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "\n${BLUE}🔍 Step 1: Checking Prerequisites${NC}"

# Check if Netlify CLI is installed
if ! command -v netlify &> /dev/null; then
    echo -e "${YELLOW}Installing Netlify CLI...${NC}"
    npm install -g netlify-cli
fi

# Check if build exists
if [ ! -d "dist" ] && [ ! -d "web-deploy" ]; then
    echo -e "${YELLOW}No build found. Running build script...${NC}"
    ./BUILD_WEB_APP.sh
fi

echo -e "${GREEN}✅ Prerequisites checked${NC}"

echo -e "\n${BLUE}📦 Step 2: Preparing Deployment${NC}"

# Create a simple deployment if dist doesn't exist
if [ ! -d "dist" ]; then
    echo "Creating deployment directory..."
    mkdir -p dist
    
    # Copy from web-deploy if it exists
    if [ -d "web-deploy" ]; then
        cp -r web-deploy/* dist/
    else
        # Create a simple landing page
        cat > dist/index.html << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="description" content="TerraFusion County OS - Revolutionary Government Technology Platform">
    <title>TerraFusion County OS | Government. Transcended.</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: linear-gradient(135deg, #0a0f1c 0%, #1a2332 100%);
            color: white;
            min-height: 100vh;
            display: flex;
            flex-direction: column;
        }
        header {
            background: rgba(0, 0, 0, 0.3);
            backdrop-filter: blur(10px);
            padding: 20px;
            border-bottom: 1px solid rgba(0, 229, 255, 0.3);
        }
        .container {
            max-width: 1400px;
            margin: 0 auto;
            padding: 0 20px;
        }
        .hero {
            flex: 1;
            display: flex;
            align-items: center;
            justify-content: center;
            text-align: center;
            padding: 60px 20px;
        }
        h1 {
            font-size: clamp(2.5rem, 5vw, 4rem);
            margin-bottom: 20px;
            background: linear-gradient(135deg, #00e5ff, #00b8d4);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            font-weight: 800;
        }
        .tagline {
            font-size: 1.5rem;
            color: #FFD700;
            margin-bottom: 30px;
            font-weight: 600;
        }
        .speed-stat {
            font-size: 3rem;
            color: #00e5ff;
            margin: 30px 0;
            text-shadow: 0 0 30px rgba(0, 229, 255, 0.5);
        }
        .modules-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: 20px;
            margin: 50px 0;
        }
        .module-card {
            background: rgba(255, 255, 255, 0.05);
            border: 1px solid rgba(0, 229, 255, 0.3);
            border-radius: 12px;
            padding: 20px;
            transition: all 0.3s ease;
        }
        .module-card:hover {
            transform: translateY(-5px);
            box-shadow: 0 10px 30px rgba(0, 229, 255, 0.3);
            border-color: #00e5ff;
        }
        .module-icon {
            font-size: 2rem;
            margin-bottom: 10px;
        }
        .stats {
            display: flex;
            justify-content: space-around;
            flex-wrap: wrap;
            gap: 30px;
            margin: 50px 0;
            padding: 30px;
            background: rgba(0, 0, 0, 0.3);
            border-radius: 15px;
        }
        .stat {
            text-align: center;
        }
        .stat-value {
            font-size: 2.5rem;
            color: #00e5ff;
            font-weight: bold;
        }
        .stat-label {
            color: rgba(255, 255, 255, 0.7);
            margin-top: 10px;
        }
        .cta-section {
            padding: 60px 20px;
            background: rgba(0, 229, 255, 0.1);
            text-align: center;
        }
        .cta-button {
            display: inline-block;
            padding: 20px 50px;
            font-size: 1.2rem;
            background: linear-gradient(135deg, #00e5ff, #00b8d4);
            color: #0a0f1c;
            text-decoration: none;
            border-radius: 50px;
            font-weight: bold;
            transition: all 0.3s ease;
            margin: 10px;
        }
        .cta-button:hover {
            transform: scale(1.05);
            box-shadow: 0 20px 40px rgba(0, 229, 255, 0.4);
        }
        footer {
            background: rgba(0, 0, 0, 0.5);
            padding: 30px;
            text-align: center;
            border-top: 1px solid rgba(0, 229, 255, 0.3);
        }
    </style>
</head>
<body>
    <header>
        <div class="container">
            <h2>TerraFusion County OS</h2>
        </div>
    </header>

    <main class="hero">
        <div class="container">
            <h1>Government. Transcended.</h1>
            <p class="tagline">The Complete Operating System for Every Government on Earth</p>
            
            <div class="speed-stat">379,000,000× FASTER</div>
            <p style="font-size: 1.2rem; margin-bottom: 40px;">Than Marshall & Swift Property Valuations</p>

            <div class="stats">
                <div class="stat">
                    <div class="stat-value">94,149</div>
                    <div class="stat-label">Benton County Properties</div>
                </div>
                <div class="stat">
                    <div class="stat-value">3 sec</div>
                    <div class="stat-label">Valuation Time</div>
                </div>
                <div class="stat">
                    <div class="stat-value">14</div>
                    <div class="stat-label">Integrated Modules</div>
                </div>
                <div class="stat">
                    <div class="stat-value">$100B</div>
                    <div class="stat-label">Market Opportunity</div>
                </div>
            </div>

            <div class="modules-grid">
                <div class="module-card">
                    <div class="module-icon">⚡</div>
                    <h3>CostForge AI</h3>
                    <p>379M× Faster Property Valuations</p>
                </div>
                <div class="module-card">
                    <div class="module-icon">🗺️</div>
                    <h3>GIS Pro</h3>
                    <p>Advanced Mapping Intelligence</p>
                </div>
                <div class="module-card">
                    <div class="module-icon">🤖</div>
                    <h3>Terra Agent</h3>
                    <p>Autonomous AI Operations</p>
                </div>
                <div class="module-card">
                    <div class="module-icon">🔄</div>
                    <h3>Terra Flow</h3>
                    <p>Workflow Automation</p>
                </div>
                <div class="module-card">
                    <div class="module-icon">💰</div>
                    <h3>Terra Levy</h3>
                    <p>Tax Revenue Management</p>
                </div>
                <div class="module-card">
                    <div class="module-icon">🏠</div>
                    <h3>Property Workbench</h3>
                    <p>Complete Property Management</p>
                </div>
                <div class="module-card">
                    <div class="module-icon">📊</div>
                    <h3>Terra Assessor</h3>
                    <p>Professional Valuation Suite</p>
                </div>
                <div class="module-card">
                    <div class="module-icon">🔍</div>
                    <h3>Audit Tracker</h3>
                    <p>Compliance Management</p>
                </div>
                <div class="module-card">
                    <div class="module-icon">⛏️</div>
                    <h3>Terra Miner</h3>
                    <p>Data Intelligence Mining</p>
                </div>
                <div class="module-card">
                    <div class="module-icon">🔗</div>
                    <h3>Terra Sync</h3>
                    <p>Integration Hub</p>
                </div>
                <div class="module-card">
                    <div class="module-icon">📈</div>
                    <h3>Terra Insight</h3>
                    <p>Analytics & Reports</p>
                </div>
                <div class="module-card">
                    <div class="module-icon">🛒</div>
                    <h3>Marketplace</h3>
                    <p>30% Commission Platform</p>
                </div>
            </div>
        </div>
    </main>

    <section class="cta-section">
        <div class="container">
            <h2 style="font-size: 2.5rem; margin-bottom: 20px;">Ready to Transform Your County?</h2>
            <p style="font-size: 1.2rem; margin-bottom: 30px;">Join Benton County and 9 others already using TerraFusion</p>
            <a href="#demo" class="cta-button">Schedule Live Demo</a>
            <a href="#contact" class="cta-button">Contact Sales</a>
        </div>
    </section>

    <footer>
        <div class="container">
            <p>&copy; 2025 TerraFusion County OS. All rights reserved.</p>
            <p style="margin-top: 10px; color: #00e5ff;">Building the $100B Empire, One County at a Time</p>
        </div>
    </footer>
</body>
</html>
EOF
    fi
fi

echo -e "${GREEN}✅ Deployment prepared${NC}"

echo -e "\n${BLUE}🚀 Step 3: Deploying to Netlify${NC}"

# Check if we're already linked to a Netlify site
if [ -f ".netlify/state.json" ]; then
    echo "Using existing Netlify site configuration..."
    netlify deploy --prod --dir=dist
else
    echo -e "${YELLOW}First time deployment - Netlify setup required${NC}"
    echo ""
    echo "Options:"
    echo "1. Deploy to a new site (recommended for first deployment)"
    echo "2. Link to existing site"
    read -p "Choose option (1 or 2): " OPTION

    if [ "$OPTION" = "1" ]; then
        echo "Creating new Netlify site..."
        netlify deploy --dir=dist --prod
    else
        echo "Linking to existing site..."
        netlify link
        netlify deploy --prod --dir=dist
    fi
fi

echo -e "${GREEN}✅ Deployment complete!${NC}"

echo -e "\n${BLUE}📋 Post-Deployment Steps${NC}"
echo "════════════════════════════════════════════════════════════════════════"
echo ""
echo "✅ Your app is deployed to Netlify!"
echo ""
echo "🔧 Next steps for terrafusionmarket.io:"
echo ""
echo "1. Get your Netlify site URL from the deployment output above"
echo ""
echo "2. Configure your domain (terrafusionmarket.io):"
echo "   - Log into your domain registrar (Hostinger/GoDaddy/etc)"
echo "   - Add CNAME record: terrafusionmarket.io -> [your-site].netlify.app"
echo "   - Or use Netlify DNS for automatic configuration"
echo ""
echo "3. Enable HTTPS (automatic with Netlify):"
echo "   - Go to Site settings > Domain management"
echo "   - Click 'Verify DNS configuration'"
echo "   - HTTPS certificate will be provisioned automatically"
echo ""
echo "4. Set up continuous deployment (optional):"
echo "   - Connect to GitHub repository"
echo "   - Auto-deploy on every push to main branch"
echo ""
echo "════════════════════════════════════════════════════════════════════════"
echo -e "${GREEN}⚡ Government. Transcended.${NC}"
echo -e "${GREEN}🏆 The $100B Empire is LIVE!${NC}"
echo "════════════════════════════════════════════════════════════════════════"