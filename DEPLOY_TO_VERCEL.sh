#!/bin/bash

# 🚀 TERRAFUSION VERCEL DEPLOYMENT SCRIPT
# One-command deployment to all three domains
# Infrastructure Intelligence, Infinite Scale

set -e

echo "════════════════════════════════════════════════════════════════════════"
echo "🚀 TERRAFUSION VERCEL DEPLOYMENT"
echo "📦 Deploying to: terrafusionmarket.io, .org, .com"
echo "⚡ Infrastructure Intelligence, Infinite Scale"
echo "════════════════════════════════════════════════════════════════════════"
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if we're in the right directory
if [ ! -f "final-deploy/index.html" ]; then
    echo -e "${RED}❌ Error: final-deploy/index.html not found${NC}"
    echo "Please run this script from the championship directory"
    exit 1
fi

# Create vercel.json if it doesn't exist
if [ ! -f "final-deploy/vercel.json" ]; then
    echo -e "${BLUE}📝 Creating vercel.json configuration...${NC}"
    cat > final-deploy/vercel.json << 'EOF'
{
  "version": 2,
  "name": "terrafusion-market",
  "alias": [
    "terrafusionmarket.io",
    "terrafusionmarket.org",
    "terrafusionmarket.com"
  ],
  "routes": [
    {
      "src": "/(.*)",
      "headers": {
        "Cache-Control": "s-maxage=31536000, immutable",
        "X-Content-Type-Options": "nosniff",
        "X-Frame-Options": "DENY",
        "X-XSS-Protection": "1; mode=block"
      },
      "dest": "/$1"
    }
  ],
  "redirects": [
    {
      "source": "https://terrafusionmarket.org/(.*)",
      "destination": "https://terrafusionmarket.io/$1",
      "permanent": true
    },
    {
      "source": "https://terrafusionmarket.com/(.*)",
      "destination": "https://terrafusionmarket.io/$1",
      "permanent": true
    }
  ]
}
EOF
    echo -e "${GREEN}✅ vercel.json created${NC}"
fi

# Check if Vercel CLI is installed
if ! command -v vercel &> /dev/null; then
    echo -e "${YELLOW}📦 Vercel CLI not found. Installing...${NC}"
    npm install -g vercel
    echo -e "${GREEN}✅ Vercel CLI installed${NC}"
else
    echo -e "${GREEN}✅ Vercel CLI found${NC}"
fi

# Navigate to deployment directory
cd final-deploy

echo ""
echo -e "${BLUE}🔐 Please login to Vercel if prompted...${NC}"
echo ""

# Deploy to Vercel
echo -e "${BLUE}🚀 Deploying to Vercel...${NC}"

# First deployment (creates project)
if [ ! -d ".vercel" ]; then
    echo -e "${YELLOW}This appears to be your first deployment.${NC}"
    echo -e "${YELLOW}Vercel will ask you a few questions:${NC}"
    echo ""
    echo "  1. Set up and deploy? → ${GREEN}Yes${NC}"
    echo "  2. Which scope? → ${GREEN}Your Account${NC}"
    echo "  3. Link to existing project? → ${GREEN}No${NC}"
    echo "  4. Project name? → ${GREEN}terrafusion-market${NC}"
    echo "  5. Directory with code? → ${GREEN}./${NC}"
    echo "  6. Override settings? → ${GREEN}No${NC}"
    echo ""
    
    vercel
    
    echo ""
    echo -e "${BLUE}🚀 Now deploying to production...${NC}"
    vercel --prod
else
    # Subsequent deployments
    echo "Deploying to production..."
    vercel --prod --yes
fi

echo ""
echo -e "${GREEN}════════════════════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ DEPLOYMENT SUCCESSFUL!${NC}"
echo -e "${GREEN}════════════════════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${BLUE}📋 NEXT STEPS:${NC}"
echo ""
echo "1. ${YELLOW}Configure DNS at your domain registrar:${NC}"
echo "   Go to Hostinger/GoDaddy/Namecheap and add:"
echo ""
echo "   ${BLUE}A Record:${NC}"
echo "   Name: @"
echo "   Value: 76.76.21.21"
echo ""
echo "   ${BLUE}CNAME Record:${NC}"
echo "   Name: www"
echo "   Value: cname.vercel-dns.com"
echo ""
echo "2. ${YELLOW}Add domains in Vercel Dashboard:${NC}"
echo "   https://vercel.com/dashboard"
echo "   → Select your project"
echo "   → Settings → Domains"
echo "   → Add: terrafusionmarket.io"
echo "   → Add: terrafusionmarket.org"
echo "   → Add: terrafusionmarket.com"
echo ""
echo "3. ${YELLOW}Wait for DNS propagation (0-48 hours)${NC}"
echo ""
echo -e "${GREEN}🌐 Your sites will be available at:${NC}"
echo "   • https://terrafusionmarket.io"
echo "   • https://terrafusionmarket.org"
echo "   • https://terrafusionmarket.com"
echo ""
echo -e "${BLUE}📊 Preview URL (available immediately):${NC}"
vercel ls 2>/dev/null | grep terrafusion-market | head -1 || echo "Check dashboard for preview URL"
echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}⚡ Infrastructure Intelligence, Infinite Scale${NC}"
echo -e "${GREEN}🏆 TerraFusion is LIVE!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"

# Return to original directory
cd ..

# Create deployment record
echo "[$(date +'%Y-%m-%d %H:%M:%S')] Deployed to Vercel" >> deployment-history.log

echo ""
echo "Deployment logged to: deployment-history.log"