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
CURRENT_BRANCH=$(git branch --show-current 2>/dev/null || echo "main")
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
        
        # Pull latest changes if remote exists
        git pull origin $MAIN_BRANCH 2>/dev/null || echo "First push to this branch"
        
        # Add deployment files
        echo -e "${BLUE}📦 Adding deployment files...${NC}"
        git add final-deploy/ 2>/dev/null || true
        git add *.sh *.md *.json *.js *.html *.cjs 2>/dev/null || true
        git add CLAUDE.md 2>/dev/null || true
        
        # Get commit message
        echo -e "${YELLOW}📝 Enter deployment message (or press Enter for default):${NC}"
        read -p "Commit message: " commit_msg
        
        if [ -z "$commit_msg" ]; then
            commit_msg="🚀 Production deployment - $(date +'%Y-%m-%d %H:%M:%S')

✨ TerraFusion Championship deployment:
- Complete landing page with real branding
- Infrastructure Intelligence, Infinite Scale
- All deployment scripts and documentation
- Audit swarm results and fixes

🎯 Ready for: terrafusionmarket.io
🏆 Government. Simplified. Government. Transcended."
        fi
        
        # Check if there are changes to commit
        if git diff --staged --quiet; then
            echo -e "${YELLOW}⚠️ No changes to commit. Adding all files...${NC}"
            git add .
        fi
        
        # Commit and push
        if ! git diff --staged --quiet; then
            git commit -m "$commit_msg"
            
            # Push to remote
            echo -e "${BLUE}🌐 Pushing to GitHub...${NC}"
            git push origin $MAIN_BRANCH || {
                echo -e "${RED}❌ Push failed. Setting up remote...${NC}"
                echo -e "${YELLOW}🔗 GitHub repository URL needed${NC}"
                read -p "GitHub repository URL (https://github.com/username/repo.git): " repo_url
                git remote add origin "$repo_url" 2>/dev/null || git remote set-url origin "$repo_url"
                git push -u origin $MAIN_BRANCH
            }
            
            echo -e "${GREEN}✅ PRODUCTION DEPLOYED!${NC}"
            echo -e "${CYAN}🌐 Live at: https://terrafusionmarket.io${NC}"
            echo -e "${PURPLE}📊 GitHub: $(git remote get-url origin)${NC}"
        else
            echo -e "${YELLOW}⚠️ No changes to commit${NC}"
        fi
        ;;
        
    2)
        echo -e "${YELLOW}🧪 STAGING DEPLOYMENT${NC}"
        
        # Switch to staging branch
        git checkout $STAGING_BRANCH 2>/dev/null || {
            git checkout -b $STAGING_BRANCH
            echo -e "${GREEN}✅ Created staging branch${NC}"
        }
        
        # Merge from main if it exists
        if git show-ref --verify --quiet refs/heads/$MAIN_BRANCH; then
            git merge $MAIN_BRANCH --no-edit
        fi
        
        # Add any staging-specific files
        git add .
        if ! git diff --staged --quiet; then
            git commit -m "🧪 Staging deployment - $(date +'%Y-%m-%d %H:%M:%S')"
            git push origin $STAGING_BRANCH
            
            echo -e "${GREEN}✅ STAGING DEPLOYED!${NC}"
            echo -e "${CYAN}🌐 Live at: https://staging.terrafusionmarket.io${NC}"
        else
            echo -e "${YELLOW}⚠️ No changes to deploy to staging${NC}"
        fi
        ;;
        
    3)
        echo -e "${CYAN}🔧 DEVELOPMENT DEPLOYMENT${NC}"
        
        # Switch to development branch
        git checkout $DEV_BRANCH 2>/dev/null || {
            git checkout -b $DEV_BRANCH
            echo -e "${GREEN}✅ Created development branch${NC}"
        }
        
        # Add development files
        git add .
        if ! git diff --staged --quiet; then
            git commit -m "🔧 Development update - $(date +'%Y-%m-%d %H:%M:%S')"
            git push origin $DEV_BRANCH
            
            echo -e "${GREEN}✅ DEVELOPMENT DEPLOYED!${NC}"
            echo -e "${CYAN}🌐 Live at: https://dev.terrafusionmarket.io${NC}"
        else
            echo -e "${YELLOW}⚠️ No changes to deploy to development${NC}"
        fi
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
        if ! git diff --staged --quiet; then
            git commit -m "✨ Feature: $feature_name - $(date +'%Y-%m-%d %H:%M:%S')"
            git push origin $FEATURE_BRANCH
            
            echo -e "${GREEN}✅ FEATURE BRANCH DEPLOYED!${NC}"
            echo -e "${CYAN}📋 Create PR: https://github.com/[USERNAME]/terrafusion-os/compare/$FEATURE_BRANCH${NC}"
        else
            echo -e "${YELLOW}⚠️ No changes to commit for feature branch${NC}"
        fi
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
        if ! git diff --staged --quiet; then
            git commit -m "🔥 Ultimate deployment - Development - $(date +'%Y-%m-%d %H:%M:%S')"
        fi
        git push origin $DEV_BRANCH
        
        echo -e "${BLUE}🎯 Phase 2: Staging${NC}"
        git checkout $STAGING_BRANCH 2>/dev/null || git checkout -b $STAGING_BRANCH
        git merge $DEV_BRANCH --no-edit
        git push origin $STAGING_BRANCH
        
        echo -e "${BLUE}🎯 Phase 3: Production${NC}"
        git checkout $MAIN_BRANCH 2>/dev/null || git checkout -b $MAIN_BRANCH
        git merge $STAGING_BRANCH --no-edit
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
            read -p "Repository name (terrafusion-os): " repo_name
            
            if [ -z "$repo_name" ]; then
                repo_name="terrafusion-os"
            fi
            
            if [ -z "$github_user" ]; then
                echo -e "${RED}❌ GitHub username required${NC}"
                exit 1
            fi
            
            git remote add origin "https://github.com/$github_user/$repo_name.git"
            echo -e "${GREEN}✅ Remote origin configured: https://github.com/$github_user/$repo_name.git${NC}"
        fi
        
        # Initial commit if needed
        if [ -z "$(git log --oneline 2>/dev/null)" ]; then
            echo -e "${BLUE}📝 Creating initial commit...${NC}"
            git add .
            git commit -m "🚀 Initial TerraFusion OS commit

✨ Complete deployment package:
- Landing page with real TerraFusion branding
- Automated deployment scripts (Hostinger, Vercel, Netlify)
- Continuous monitoring system
- DNS configuration guides  
- API documentation
- Analytics tracking
- User onboarding flow
- Error logging system
- Git deployment automation

🎯 Ready for: terrafusionmarket.io, .org, .com
⚡ Infrastructure Intelligence, Infinite Scale
🏆 Government. Simplified. Government. Transcended.

#TerraFusionOS #CountyOS #InfrastructureIntelligence"
        fi
        
        # Push to main
        git branch -M main 2>/dev/null || true
        git push -u origin main
        
        echo -e "${GREEN}✅ REPOSITORY SETUP COMPLETE!${NC}"
        echo ""
        echo -e "${CYAN}📋 Next steps for Hostinger Git integration:${NC}"
        echo "1. Login to Hostinger hPanel"
        echo "2. Go to Website → Git"
        echo "3. Connect to: $(git remote get-url origin)"
        echo "4. Set branch: main"
        echo "5. Set path: /public_html"
        echo "6. Enable auto-deploy on push"
        echo ""
        echo -e "${PURPLE}🎯 Then push changes with this script for instant deployment!${NC}"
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
git status --short 2>/dev/null || echo "   Repository clean"
echo ""
echo -e "${CYAN}🌟 AMAZING DEPLOYMENT COMPLETE!${NC}"
echo -e "${YELLOW}Infrastructure Intelligence, Infinite Scale${NC}"
echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"