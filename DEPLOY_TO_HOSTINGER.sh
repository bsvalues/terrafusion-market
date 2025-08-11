#!/bin/bash

# 🏆 TERRAFUSION HOSTINGER PREMIUM DEPLOYMENT
# Complete deployment to Hostinger with all domains
# Infrastructure Intelligence, Infinite Scale

set -e

echo "════════════════════════════════════════════════════════════════════════"
echo "🏆 TERRAFUSION HOSTINGER PREMIUM DEPLOYMENT"
echo "🌐 Deploying to: terrafusionmarket.io, .org, .com"  
echo "⚡ Infrastructure Intelligence, Infinite Scale"
echo "════════════════════════════════════════════════════════════════════════"
echo ""

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m'

# Check if deployment files exist
if [ ! -f "final-deploy/index.html" ]; then
    echo -e "${RED}❌ Error: final-deploy/index.html not found${NC}"
    echo "Please run from the championship directory"
    exit 1
fi

echo -e "${BLUE}📋 HOSTINGER DEPLOYMENT OPTIONS${NC}"
echo ""
echo "Choose your deployment method:"
echo "1. 📁 File Manager Instructions (Manual upload)"
echo "2. 📤 FTP Upload (Automated if credentials provided)"
echo "3. 🌐 DNS Configuration Guide Only"
echo "4. 📦 Create Deployment Package"
echo ""
read -p "Select option (1-4): " choice

case $choice in
    1)
        echo -e "${CYAN}📁 FILE MANAGER DEPLOYMENT INSTRUCTIONS${NC}"
        echo ""
        echo "🎯 STEP-BY-STEP MANUAL UPLOAD:"
        echo ""
        echo "1. ${YELLOW}Login to Hostinger hPanel:${NC}"
        echo "   • Go to: https://hpanel.hostinger.com"
        echo "   • Login with your credentials"
        echo ""
        echo "2. ${YELLOW}Access File Manager:${NC}"
        echo "   • Click 'Website' section"
        echo "   • Click 'File Manager'"
        echo "   • Navigate to public_html folder"
        echo ""
        echo "3. ${YELLOW}Upload TerraFusion Files:${NC}"
        echo "   • Delete any existing index.html"
        echo "   • Upload final-deploy/index.html"
        echo "   • Rename to: index.html"
        echo ""
        echo "4. ${YELLOW}Test Your Site:${NC}"
        echo "   • Visit: https://terrafusionmarket.io"
        echo "   • Should see TerraFusion landing page"
        echo ""
        ;;
        
    2)
        echo -e "${CYAN}📤 FTP DEPLOYMENT SETUP${NC}"
        echo ""
        echo "Enter your Hostinger FTP credentials:"
        read -p "FTP Host (e.g., ftp.terrafusionmarket.io): " ftp_host
        read -p "Username: " ftp_user
        read -s -p "Password: " ftp_pass
        echo ""
        echo ""
        
        if command -v lftp &> /dev/null; then
            echo -e "${BLUE}📤 Uploading via FTP...${NC}"
            
            lftp -c "
            set ssl:verify-certificate no;
            open ftp://$ftp_user:$ftp_pass@$ftp_host;
            cd public_html;
            put final-deploy/index.html -o index.html;
            bye
            "
            
            if [ $? -eq 0 ]; then
                echo -e "${GREEN}✅ Upload successful!${NC}"
                echo "🌐 Visit: https://terrafusionmarket.io"
            else
                echo -e "${RED}❌ Upload failed. Try manual method.${NC}"
            fi
        else
            echo -e "${YELLOW}ℹ️ LFTP not installed. Manual instructions:${NC}"
            echo ""
            echo "Use FileZilla or similar FTP client:"
            echo "Host: $ftp_host"
            echo "Username: $ftp_user"
            echo "Password: [your password]"
            echo "Upload final-deploy/index.html to public_html/"
        fi
        ;;
        
    3)
        echo -e "${CYAN}🌐 DNS CONFIGURATION GUIDE${NC}"
        echo ""
        echo "🎯 Configure DNS in Hostinger hPanel:"
        echo ""
        echo "${YELLOW}For terrafusionmarket.io:${NC}"
        echo "• A Record: @ → [Hostinger IP - check hPanel]"
        echo "• CNAME: www → terrafusionmarket.io"
        echo ""
        echo "${YELLOW}For terrafusionmarket.org & .com:${NC}"
        echo "• Point to same Hostinger account"
        echo "• Or set up redirects to .io"
        echo ""
        echo "${YELLOW}SSL Setup:${NC}"
        echo "• hPanel → SSL → Enable for domain"
        echo "• Force HTTPS redirect: ON"
        echo ""
        ;;
        
    4)
        echo -e "${CYAN}📦 CREATING HOSTINGER DEPLOYMENT PACKAGE${NC}"
        echo ""
        
        # Create Hostinger-specific package
        TIMESTAMP=$(date +%Y%m%d_%H%M%S)
        PACKAGE_NAME="terrafusion-hostinger-$TIMESTAMP"
        
        mkdir -p "$PACKAGE_NAME"
        
        # Main site files
        cp final-deploy/index.html "$PACKAGE_NAME/"
        
        # Create redirect pages for .org and .com
        cat > "$PACKAGE_NAME/redirect-org.html" << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta http-equiv="refresh" content="0; url=https://terrafusionmarket.io">
    <link rel="canonical" href="https://terrafusionmarket.io">
    <title>TerraFusion - Infrastructure Intelligence</title>
</head>
<body>
    <script>window.location.href = "https://terrafusionmarket.io";</script>
    <p>Redirecting to <a href="https://terrafusionmarket.io">terrafusionmarket.io</a></p>
</body>
</html>
EOF
        
        cp "$PACKAGE_NAME/redirect-org.html" "$PACKAGE_NAME/redirect-com.html"
        
        # Create deployment instructions
        cat > "$PACKAGE_NAME/DEPLOYMENT_INSTRUCTIONS.txt" << EOF
🏆 TERRAFUSION HOSTINGER DEPLOYMENT INSTRUCTIONS

📁 FILE UPLOADS:
1. Upload index.html to terrafusionmarket.io/public_html/
2. Upload redirect-org.html to terrafusionmarket.org/public_html/ as index.html  
3. Upload redirect-com.html to terrafusionmarket.com/public_html/ as index.html

📧 EMAIL SETUP (in hPanel):
• admin@terrafusionmarket.io
• sales@terrafusionmarket.io
• support@terrafusionmarket.io

🔒 SSL SETUP:
• Enable SSL for all three domains in hPanel
• Force HTTPS redirect

🌐 RESULT:
• terrafusionmarket.io → Main TerraFusion site
• terrafusionmarket.org → Redirects to .io
• terrafusionmarket.com → Redirects to .io

Infrastructure Intelligence, Infinite Scale
EOF
        
        # Create zip package
        zip -r "$PACKAGE_NAME.zip" "$PACKAGE_NAME/"
        
        echo -e "${GREEN}✅ Package created: $PACKAGE_NAME.zip${NC}"
        echo ""
        echo "📦 Package contents:"
        echo "   • index.html (main site)"
        echo "   • redirect-org.html (for .org domain)" 
        echo "   • redirect-com.html (for .com domain)"
        echo "   • DEPLOYMENT_INSTRUCTIONS.txt"
        echo ""
        echo "🚀 Upload these files to your respective domains in hPanel!"
        ;;
        
    *)
        echo -e "${RED}Invalid option${NC}"
        exit 1
        ;;
esac

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}🏆 HOSTINGER DEPLOYMENT READY${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${YELLOW}📋 RECOMMENDED NEXT STEPS:${NC}"
echo ""
echo "1. ${CYAN}Upload files to Hostinger${NC}"
echo "2. ${CYAN}Configure DNS for all domains${NC}"
echo "3. ${CYAN}Enable SSL certificates${NC}"
echo "4. ${CYAN}Set up professional email accounts${NC}"
echo "5. ${CYAN}Test all domains load correctly${NC}"
echo ""
echo -e "${GREEN}🌐 Your TerraFusion Empire:${NC}"
echo "   • https://terrafusionmarket.io (main site)"
echo "   • https://terrafusionmarket.org (redirects)"
echo "   • https://terrafusionmarket.com (redirects)"
echo ""
echo -e "${YELLOW}📧 Professional Emails:${NC}"
echo "   • admin@terrafusionmarket.io"
echo "   • sales@terrafusionmarket.io"
echo "   • support@terrafusionmarket.io"
echo ""
echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}⚡ Infrastructure Intelligence, Infinite Scale${NC}"
echo -e "${GREEN}🏆 TerraFusion Ready for Global Deployment${NC}"
echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"