#!/bin/bash

# TerraFusion Dynasty Installer Creator
# Creates a complete installer package with launcher + all 14 apps

echo "🏆 Creating TerraFusion Dynasty Installer Package"
echo "==============================================="

# Configuration
WORKSPACE="/mnt/e/TerraFusion_Tauri_Master_Workspace"
DIST_DIR="$WORKSPACE/dist"
INSTALLER_DIR="$DIST_DIR/terrafusion-dynasty-installer"
VERSION="1.0.0"
DATE=$(date +"%Y%m%d")

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Create distribution directory structure
echo -e "${BLUE}Creating distribution structure...${NC}"
mkdir -p "$INSTALLER_DIR"/{apps,launcher,resources,scripts}

# Function to collect app binaries
collect_binaries() {
    echo -e "\n${BLUE}Collecting application binaries...${NC}"
    
    local apps=(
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
    
    for app in "${apps[@]}"; do
        echo "Processing $app..."
        
        # Linux binary
        if [ -f "$WORKSPACE/apps/$app/src-tauri/target/release/${app#*-}" ]; then
            cp "$WORKSPACE/apps/$app/src-tauri/target/release/${app#*-}" "$INSTALLER_DIR/apps/"
            echo -e "${GREEN}✓ Found Linux binary for $app${NC}"
        fi
        
        # Windows binary
        if [ -f "$WORKSPACE/apps/$app/src-tauri/target/release/${app#*-}.exe" ]; then
            cp "$WORKSPACE/apps/$app/src-tauri/target/release/${app#*-}.exe" "$INSTALLER_DIR/apps/"
            echo -e "${GREEN}✓ Found Windows binary for $app${NC}"
        fi
        
        # macOS binary
        if [ -d "$WORKSPACE/apps/$app/src-tauri/target/release/bundle/macos" ]; then
            cp -r "$WORKSPACE/apps/$app/src-tauri/target/release/bundle/macos/"*.app "$INSTALLER_DIR/apps/" 2>/dev/null
            echo -e "${GREEN}✓ Found macOS bundle for $app${NC}"
        fi
    done
}

# Create installer script
create_installer_script() {
    echo -e "\n${BLUE}Creating installer script...${NC}"
    
    cat > "$INSTALLER_DIR/install.sh" << 'EOF'
#!/bin/bash

# TerraFusion Dynasty Installer
echo "🏆 TerraFusion Dynasty Installer"
echo "================================"

# Detect OS
OS="unknown"
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    OS="linux"
elif [[ "$OSTYPE" == "darwin"* ]]; then
    OS="macos"
elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" ]]; then
    OS="windows"
fi

echo "Detected OS: $OS"

# Installation directory
INSTALL_DIR="$HOME/TerraFusion"
mkdir -p "$INSTALL_DIR"/{apps,launcher,data}

# Copy files
echo "Installing TerraFusion applications..."
cp -r apps/* "$INSTALL_DIR/apps/"
cp -r launcher/* "$INSTALL_DIR/launcher/"

# Make executables
if [ "$OS" == "linux" ] || [ "$OS" == "macos" ]; then
    chmod +x "$INSTALL_DIR/apps/"*
    chmod +x "$INSTALL_DIR/launcher/"*
fi

# Create desktop shortcuts
if [ "$OS" == "linux" ]; then
    cat > "$HOME/.local/share/applications/terrafusion-launcher.desktop" << DESKTOP
[Desktop Entry]
Name=TerraFusion Launcher
Comment=Launch TerraFusion Applications
Exec=$INSTALL_DIR/launcher/terrafusion-launcher
Icon=$INSTALL_DIR/resources/icon.png
Terminal=false
Type=Application
Categories=Office;Development;
DESKTOP
fi

# Create start menu entries for Windows
if [ "$OS" == "windows" ]; then
    # PowerShell script to create shortcuts
    cat > create-shortcuts.ps1 << 'PS1'
$WshShell = New-Object -comObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut("$env:APPDATA\Microsoft\Windows\Start Menu\Programs\TerraFusion Launcher.lnk")
$Shortcut.TargetPath = "$env:USERPROFILE\TerraFusion\launcher\terrafusion-launcher.exe"
$Shortcut.Save()
PS1
    powershell -ExecutionPolicy Bypass -File create-shortcuts.ps1
    rm create-shortcuts.ps1
fi

echo ""
echo "✅ Installation complete!"
echo ""
echo "TerraFusion has been installed to: $INSTALL_DIR"
echo ""
echo "To start TerraFusion:"
echo "  - Linux/macOS: $INSTALL_DIR/launcher/terrafusion-launcher"
echo "  - Windows: Use the Start Menu shortcut or run launcher from $INSTALL_DIR"
echo ""
echo "Enjoy the Dynasty! 🚀"
EOF
    
    chmod +x "$INSTALLER_DIR/install.sh"
}

# Create Windows installer script
create_windows_installer() {
    echo -e "\n${BLUE}Creating Windows installer...${NC}"
    
    cat > "$INSTALLER_DIR/install.bat" << 'EOF'
@echo off
echo =======================================
echo  TerraFusion Dynasty Installer
echo =======================================
echo.

set INSTALL_DIR=%USERPROFILE%\TerraFusion

echo Creating installation directory...
mkdir "%INSTALL_DIR%\apps" 2>nul
mkdir "%INSTALL_DIR%\launcher" 2>nul
mkdir "%INSTALL_DIR%\data" 2>nul

echo Installing applications...
xcopy /E /Y apps\* "%INSTALL_DIR%\apps\"
xcopy /E /Y launcher\* "%INSTALL_DIR%\launcher\"

echo Creating Start Menu shortcuts...
powershell -Command "& {$WshShell = New-Object -comObject WScript.Shell; $Shortcut = $WshShell.CreateShortcut('%APPDATA%\Microsoft\Windows\Start Menu\Programs\TerraFusion Launcher.lnk'); $Shortcut.TargetPath = '%INSTALL_DIR%\launcher\terrafusion-launcher.exe'; $Shortcut.Save()}"

echo.
echo =====================================
echo  Installation Complete!
echo =====================================
echo.
echo TerraFusion has been installed to:
echo %INSTALL_DIR%
echo.
echo You can launch TerraFusion from the Start Menu
echo or run: %INSTALL_DIR%\launcher\terrafusion-launcher.exe
echo.
echo Enjoy the Dynasty!
pause
EOF
}

# Create README
create_readme() {
    echo -e "\n${BLUE}Creating README...${NC}"
    
    cat > "$INSTALLER_DIR/README.md" << EOF
# 🏆 TerraFusion Dynasty Installation Package

**Version**: $VERSION  
**Build Date**: $(date)

## What's Included

### TerraFusion Launcher
The main hub for all TerraFusion applications with:
- Beautiful desktop interface
- One-click app launching
- Application status monitoring
- Automatic updates
- Official TerraFusion branding

### 14 Desktop Applications

#### Foundation Apps
1. **TerraAgent** - AI-Powered Government Assistant
2. **TerraFlow** - Workflow Automation System
3. **WebAuditTracker** - Compliance & Audit Management

#### Core Services
4. **TerraLevy** - Tax Assessment & Management
5. **TerraMiner** - ML-Powered Data Mining
6. **TerraFusionSync** - Real-time Data Synchronization

#### Professional Tools
7. **GISPRO** - Professional GIS & Mapping Suite
8. **CostForgeAI** - Quantum-Enhanced Property Valuation
9. **PropertyWorkbench** - Complete Property Management
10. **TerraInsight** - Advanced Analytics Dashboard

#### Master Control
11. **TerraFusion Dashboard** - Master Control Center
12. **TerraFusion Assessor** - Property Assessment System
13. **Marketplace** - App Store & Control
14. **TerraCollections** - Revenue Management System

## Installation

### Automatic Installation

#### Linux/macOS
\`\`\`bash
./install.sh
\`\`\`

#### Windows
\`\`\`batch
install.bat
\`\`\`

### Manual Installation

1. Copy the \`apps\` folder to your desired location
2. Copy the \`launcher\` folder to your desired location
3. Run the launcher executable

## System Requirements

- **OS**: Windows 10+, macOS 10.15+, Ubuntu 20.04+
- **RAM**: 8GB minimum, 16GB recommended
- **Storage**: 2GB free space
- **Display**: 1920x1080 or higher recommended

## First Run

1. Launch the TerraFusion Launcher
2. Click "Show Desktop Apps" to see all 14 applications
3. Click any app to launch it as a native desktop application
4. Apps run independently - close and reopen as needed

## Support

- Documentation: [docs.terrafusion.io](https://docs.terrafusion.io)
- Support: support@terrafusion.io
- GitHub: github.com/terrafusion

## License

TerraFusion Dynasty is proprietary software.
© 2025 TerraFusion. All rights reserved.

---

**Built with Excellence. Powered by Innovation.**

The TerraFusion Dynasty - 14 Apps. One Platform. Infinite Possibilities.
EOF
}

# Create app catalog
create_app_catalog() {
    echo -e "\n${BLUE}Creating app catalog...${NC}"
    
    cat > "$INSTALLER_DIR/resources/app-catalog.json" << EOF
{
  "version": "$VERSION",
  "buildDate": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "applications": [
    {
      "id": "terra-agent",
      "name": "TerraAgent",
      "version": "1.0.0",
      "category": "ai",
      "executable": {
        "windows": "terra-agent.exe",
        "linux": "terra-agent",
        "macos": "TerraAgent.app"
      }
    },
    {
      "id": "terra-flow",
      "name": "TerraFlow", 
      "version": "1.0.0",
      "category": "automation",
      "executable": {
        "windows": "terra-flow.exe",
        "linux": "terra-flow",
        "macos": "TerraFlow.app"
      }
    },
    {
      "id": "web-audit-tracker",
      "name": "WebAuditTracker",
      "version": "1.0.0", 
      "category": "compliance",
      "executable": {
        "windows": "web-audit-tracker.exe",
        "linux": "web-audit-tracker",
        "macos": "WebAuditTracker.app"
      }
    },
    {
      "id": "terra-levy",
      "name": "TerraLevy",
      "version": "1.0.0",
      "category": "finance",
      "executable": {
        "windows": "terra-levy.exe",
        "linux": "terra-levy",
        "macos": "TerraLevy.app"
      }
    },
    {
      "id": "terra-miner",
      "name": "TerraMiner",
      "version": "1.0.0",
      "category": "analytics",
      "executable": {
        "windows": "terra-miner.exe",
        "linux": "terra-miner",
        "macos": "TerraMiner.app"
      }
    },
    {
      "id": "terra-fusion-sync",
      "name": "TerraFusionSync",
      "version": "1.0.0",
      "category": "infrastructure",
      "executable": {
        "windows": "terra-fusion-sync.exe",
        "linux": "terra-fusion-sync",
        "macos": "TerraFusionSync.app"
      }
    },
    {
      "id": "gispro",
      "name": "GISPRO",
      "version": "1.0.0",
      "category": "mapping",
      "executable": {
        "windows": "gispro.exe",
        "linux": "gispro",
        "macos": "GISPRO.app"
      }
    },
    {
      "id": "costforge-ai",
      "name": "CostForgeAI",
      "version": "1.0.0",
      "category": "valuation",
      "executable": {
        "windows": "costforge-ai.exe",
        "linux": "costforge-ai",
        "macos": "CostForgeAI.app"
      }
    },
    {
      "id": "property-workbench",
      "name": "PropertyWorkbench",
      "version": "1.0.0",
      "category": "property",
      "executable": {
        "windows": "property-workbench.exe",
        "linux": "property-workbench",
        "macos": "PropertyWorkbench.app"
      }
    },
    {
      "id": "terra-insight",
      "name": "TerraInsight",
      "version": "1.0.0",
      "category": "analytics",
      "executable": {
        "windows": "terra-insight.exe",
        "linux": "terra-insight",
        "macos": "TerraInsight.app"
      }
    },
    {
      "id": "terra-fusion-dashboard",
      "name": "TerraFusion Dashboard",
      "version": "1.0.0",
      "category": "control",
      "executable": {
        "windows": "terra-fusion-dashboard.exe",
        "linux": "terra-fusion-dashboard",
        "macos": "TerraFusionDashboard.app"
      }
    },
    {
      "id": "terra-fusion-assessor",
      "name": "TerraFusion Assessor",
      "version": "1.0.0",
      "category": "assessment",
      "executable": {
        "windows": "terra-fusion-assessor.exe",
        "linux": "terra-fusion-assessor",
        "macos": "TerraFusionAssessor.app"
      }
    },
    {
      "id": "marketplace",
      "name": "Marketplace",
      "version": "1.0.0",
      "category": "store",
      "executable": {
        "windows": "marketplace.exe",
        "linux": "marketplace",
        "macos": "Marketplace.app"
      }
    },
    {
      "id": "terra-collections",
      "name": "TerraCollections",
      "version": "1.0.0",
      "category": "revenue",
      "executable": {
        "windows": "terra-collections.exe",
        "linux": "terra-collections",
        "macos": "TerraCollections.app"
      }
    }
  ]
}
EOF
}

# Package everything
create_package() {
    echo -e "\n${BLUE}Creating final package...${NC}"
    
    cd "$DIST_DIR"
    
    # Create tarball for Linux/macOS
    tar -czf "terrafusion-dynasty-${VERSION}-${DATE}.tar.gz" terrafusion-dynasty-installer/
    echo -e "${GREEN}✓ Created terrafusion-dynasty-${VERSION}-${DATE}.tar.gz${NC}"
    
    # Create zip for Windows
    zip -r "terrafusion-dynasty-${VERSION}-${DATE}.zip" terrafusion-dynasty-installer/
    echo -e "${GREEN}✓ Created terrafusion-dynasty-${VERSION}-${DATE}.zip${NC}"
}

# Main execution
main() {
    echo -e "${YELLOW}This script will create the TerraFusion Dynasty installer package${NC}"
    echo -e "${YELLOW}Make sure all apps have been built first!${NC}"
    echo ""
    
    # Check if binaries exist (at least check for one)
    if [ ! -f "$WORKSPACE/apps/01-terra-agent/src-tauri/target/release/terra-agent" ] && \
       [ ! -f "$WORKSPACE/apps/01-terra-agent/src-tauri/target/release/terra-agent.exe" ]; then
        echo -e "${RED}No binaries found! Please build all apps first.${NC}"
        echo "Run: ./scripts/build-all-apps.sh"
        exit 1
    fi
    
    # Create distribution
    collect_binaries
    create_installer_script
    create_windows_installer
    create_readme
    create_app_catalog
    
    # Copy launcher
    echo -e "\n${BLUE}Copying launcher...${NC}"
    if [ -f "/mnt/e/TerraFusion_Master_Workspace/launcher-v3/src-tauri/target/release/terrafusion-launcher" ]; then
        cp "/mnt/e/TerraFusion_Master_Workspace/launcher-v3/src-tauri/target/release/terrafusion-launcher" "$INSTALLER_DIR/launcher/"
        echo -e "${GREEN}✓ Copied Linux launcher${NC}"
    fi
    
    if [ -f "/mnt/e/TerraFusion_Master_Workspace/launcher-v3/src-tauri/target/release/terrafusion-launcher.exe" ]; then
        cp "/mnt/e/TerraFusion_Master_Workspace/launcher-v3/src-tauri/target/release/terrafusion-launcher.exe" "$INSTALLER_DIR/launcher/"
        echo -e "${GREEN}✓ Copied Windows launcher${NC}"
    fi
    
    # Package everything
    create_package
    
    echo -e "\n${GREEN}🏆 Dynasty Installer Package Created Successfully!${NC}"
    echo -e "Packages available in: ${BLUE}$DIST_DIR${NC}"
    echo ""
    echo "Distribution packages:"
    echo "  - Linux/macOS: terrafusion-dynasty-${VERSION}-${DATE}.tar.gz"
    echo "  - Windows: terrafusion-dynasty-${VERSION}-${DATE}.zip"
    echo ""
    echo "The Dynasty is ready for distribution! 🚀"
}

# Run main
main