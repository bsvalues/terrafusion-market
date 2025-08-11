#!/bin/bash

# 🚀 TERRAFUSION ULTIMATE GIT DEPLOYMENT
# Push-to-deploy automation with Hostinger Git integration
# Infrastructure Intelligence, Infinite Scale

set -e

echo "════════════════════════════════════════════════════════════════════════"
echo "🚀 TERRAFUSION ULTIMATE GIT DEPLOYMENT"
echo "⚡ Push-to-Deploy Automation"
echo "🎯 Infrastructure Intelligence, Infinite Scale"
echo "════════════════════════════════════════════════════════════════════════"
echo ""

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
PURPLE='\033[0;35m'
NC='\033[0m'

# Configuration
MAIN_BRANCH="main"
STAGING_BRANCH="staging"
DEV_BRANCH="development"

# Check if we're in a git repository
if [ ! -d ".git" ]; then
    echo -e "${RED}❌ Not a git repository. Initializing...${NC}"
    git init
    echo -e "${GREEN}✅ Git repository initialized${NC}"
fi

# Check current branch
CURRENT_BRANCH=$(git branch --show-current)
echo -e "${CYAN}📍 Current branch: ${CURRENT_BRANCH}${NC}"

echo ""
echo -e "${BLUE}🎯 DEPLOYMENT OPTIONS:${NC}"
echo ""
echo "1. 🚀 Deploy to PRODUCTION (main branch → terrafusionmarket.io)"
echo "2. 🧪 Deploy to STAGING (staging branch → staging.terrafusionmarket.io)"  
echo "3. 🔧 Deploy to DEVELOPMENT (development branch → dev.terrafusionmarket.io)"
echo "4. 🆕 Create Feature Branch & Deploy"
echo "5. 🔥 ULTIMATE DEPLOY (All environments)"
echo "6. 📊 Setup Git Repository (First time)"
echo ""
read -p "Select deployment option (1-6): " deploy_option

case $deploy_option in
    1)
        echo -e "${GREEN}🚀 PRODUCTION DEPLOYMENT${NC}"
        echo ""
        
        # Switch to main branch
        git checkout $MAIN_BRANCH 2>/dev/null || git checkout -b $MAIN_BRANCH
        
        # Pull latest changes
        git pull origin $MAIN_BRANCH 2>/dev/null || echo "First push to this branch"
        
        # Add deployment files
        git add final-deploy/
        git add *.sh *.md *.json *.js *.html 2>/dev/null || true
        
        # Get commit message
        echo -e "${YELLOW}📝 Enter deployment message:${NC}"
        read -p "Commit message: " commit_msg
        
        if [ -z "$commit_msg" ]; then
            commit_msg="🚀 Production deployment - $(date +'%Y-%m-%d %H:%M:%S')"
        fi
        
        # Commit and push
        git commit -m "$commit_msg"
        git push origin $MAIN_BRANCH
        
        echo -e "${GREEN}✅ PRODUCTION DEPLOYED!${NC}"
        echo -e "${CYAN}🌐 Live at: https://terrafusionmarket.io${NC}"
        ;;
        
    2)
        echo -e "${YELLOW}🧪 STAGING DEPLOYMENT${NC}"
        
        # Switch to staging branch
        git checkout $STAGING_BRANCH 2>/dev/null || git checkout -b $STAGING_BRANCH
        
        # Merge from main
        git merge $MAIN_BRANCH
        
        # Add any staging-specific files
        git add .
        git commit -m "🧪 Staging deployment - $(date +'%Y-%m-%d %H:%M:%S')"
        git push origin $STAGING_BRANCH
        
        echo -e "${GREEN}✅ STAGING DEPLOYED!${NC}"
        echo -e "${CYAN}🌐 Live at: https://staging.terrafusionmarket.io${NC}"
        ;;
        
    3)
        echo -e "${CYAN}🔧 DEVELOPMENT DEPLOYMENT${NC}"
        
        # Switch to development branch
        git checkout $DEV_BRANCH 2>/dev/null || git checkout -b $DEV_BRANCH
        
        # Add development files
        git add .
        git commit -m "🔧 Development update - $(date +'%Y-%m-%d %H:%M:%S')"
        git push origin $DEV_BRANCH
        
        echo -e "${GREEN}✅ DEVELOPMENT DEPLOYED!${NC}"
        echo -e "${CYAN}🌐 Live at: https://dev.terrafusionmarket.io${NC}"
        ;;
        
    4)
        echo -e "${PURPLE}🆕 FEATURE BRANCH DEPLOYMENT${NC}"
        
        read -p "Feature name: " feature_name
        if [ -z "$feature_name" ]; then
            feature_name="enhancement-$(date +%s)"
        fi
        
        FEATURE_BRANCH="feature/$feature_name"
        
        # Create and switch to feature branch
        git checkout -b $FEATURE_BRANCH
        
        # Add changes
        git add .
        git commit -m "✨ Feature: $feature_name - $(date +'%Y-%m-%d %H:%M:%S')"
        git push origin $FEATURE_BRANCH
        
        echo -e "${GREEN}✅ FEATURE BRANCH DEPLOYED!${NC}"
        echo -e "${CYAN}📋 Create PR: https://github.com/[USERNAME]/terrafusion-championship/compare/$FEATURE_BRANCH${NC}"
        ;;
        
    5)
        echo -e "${RED}🔥 ULTIMATE DEPLOYMENT TO ALL ENVIRONMENTS${NC}"
        echo ""
        echo -e "${YELLOW}⚠️ This will deploy to ALL environments. Continue?${NC}"
        read -p "Type 'YES' to proceed: " confirm
        
        if [ "$confirm" != "YES" ]; then
            echo "Deployment cancelled."
            exit 1
        fi
        
        # Ultimate deployment sequence
        echo -e "${BLUE}🎯 Phase 1: Development${NC}"
        git checkout $DEV_BRANCH 2>/dev/null || git checkout -b $DEV_BRANCH
        git add .
        git commit -m "🔥 Ultimate deployment - Development - $(date +'%Y-%m-%d %H:%M:%S')"
        git push origin $DEV_BRANCH
        
        echo -e "${BLUE}🎯 Phase 2: Staging${NC}"
        git checkout $STAGING_BRANCH 2>/dev/null || git checkout -b $STAGING_BRANCH
        git merge $DEV_BRANCH
        git commit -m "🔥 Ultimate deployment - Staging - $(date +'%Y-%m-%d %H:%M:%S')" 2>/dev/null || true
        git push origin $STAGING_BRANCH
        
        echo -e "${BLUE}🎯 Phase 3: Production${NC}"
        git checkout $MAIN_BRANCH
        git merge $STAGING_BRANCH
        git commit -m "🔥 Ultimate deployment - Production - $(date +'%Y-%m-%d %H:%M:%S')" 2>/dev/null || true
        git push origin $MAIN_BRANCH
        
        echo -e "${GREEN}🔥 ULTIMATE DEPLOYMENT COMPLETE!${NC}"
        echo ""
        echo -e "${CYAN}🌐 All environments updated:${NC}"
        echo "   • Development: https://dev.terrafusionmarket.io"
        echo "   • Staging: https://staging.terrafusionmarket.io" 
        echo "   • Production: https://terrafusionmarket.io"
        ;;
        
    6)
        echo -e "${PURPLE}📊 GIT REPOSITORY SETUP${NC}"
        echo ""
        
        # Check if remote exists
        if git remote get-url origin 2>/dev/null; then
            echo -e "${GREEN}✅ Remote origin already configured${NC}"
            git remote -v
        else
            echo -e "${YELLOW}🔗 Configure GitHub repository:${NC}"
            read -p "GitHub username: " github_user
            read -p "Repository name (terrafusion-championship): " repo_name
            
            if [ -z "$repo_name" ]; then
                repo_name="terrafusion-championship"
            fi
            
            git remote add origin "https://github.com/$github_user/$repo_name.git"
            echo -e "${GREEN}✅ Remote origin configured${NC}"
        fi
        
        # Initial commit if needed
        if [ -z "$(git log --oneline 2>/dev/null)" ]; then
            echo -e "${BLUE}📝 Creating initial commit...${NC}"
            git add .
            git commit -m "🚀 Initial TerraFusion Championship commit

✨ Complete deployment package:
- Landing page with real TerraFusion branding
- Automated deployment scripts (Hostinger, Vercel, Netlify)
- Continuous monitoring system
- DNS configuration guides  
- API documentation
- Analytics tracking
- User onboarding flow
- Error logging system

🎯 Ready for: terrafusionmarket.io, .org, .com
⚡ Infrastructure Intelligence, Infinite Scale
🏆 Government. Simplified. Government. Transcended.

#TerraFusion #CountyOS #InfrastructureIntelligence"
        fi
        
        # Push to main
        git branch -M main
        git push -u origin main
        
        echo -e "${GREEN}✅ REPOSITORY SETUP COMPLETE!${NC}"
        echo ""
        echo -e "${CYAN}📋 Next steps:${NC}"
        echo "1. Configure Hostinger Git integration"
        echo "2. Set up deployment webhooks"
        echo "3. Test automatic deployment"
        ;;
        
    *)
        echo -e "${RED}Invalid option${NC}"
        exit 1
        ;;
esac

echo ""
echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}⚡ GIT DEPLOYMENT COMPLETE${NC}"
echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${BLUE}🎯 WORKFLOW ESTABLISHED:${NC}"
echo "   • Push to deploy automatically"
echo "   • Version control for all changes" 
echo "   • Professional development workflow"
echo "   • Instant rollback capabilities"
echo ""
echo -e "${PURPLE}📊 REPOSITORY STATUS:${NC}"
git status --short 2>/dev/null || echo "   Repository status unavailable"
echo ""
echo -e "${CYAN}🌟 AMAZING DEPLOYMENT COMPLETE!${NC}"
echo -e "${YELLOW}Infrastructure Intelligence, Infinite Scale${NC}"
echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"