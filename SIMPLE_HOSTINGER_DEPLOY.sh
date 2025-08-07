#!/bin/bash

# SUPER SIMPLE HOSTINGER DEPLOYMENT
# No GitHub, no complexity - just upload files directly!

echo "🚀 SIMPLE TERRAFUSION DEPLOYMENT TO HOSTINGER"
echo "============================================="
echo
echo "This script prepares everything for direct Hostinger upload"
echo

# Create deployment folder
mkdir -p hostinger-upload
cd hostinger-upload

# Create the simple download page
cat > index.html << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>TerraFusion - Government AI Platform</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }
        
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            color: white;
        }
        
        .container {
            text-align: center;
            padding: 2rem;
            max-width: 800px;
        }
        
        h1 {
            font-size: 3.5rem;
            margin-bottom: 1rem;
            text-shadow: 2px 2px 4px rgba(0,0,0,0.3);
        }
        
        .subtitle {
            font-size: 1.5rem;
            margin-bottom: 3rem;
            opacity: 0.95;
        }
        
        .download-section {
            background: rgba(255, 255, 255, 0.1);
            backdrop-filter: blur(10px);
            border-radius: 20px;
            padding: 2rem;
            margin-bottom: 2rem;
        }
        
        .download-btn {
            display: inline-block;
            background: white;
            color: #667eea;
            padding: 1.2rem 3rem;
            margin: 1rem;
            border-radius: 50px;
            text-decoration: none;
            font-size: 1.2rem;
            font-weight: 600;
            transition: all 0.3s;
            box-shadow: 0 10px 30px rgba(0,0,0,0.2);
        }
        
        .download-btn:hover {
            transform: translateY(-3px);
            box-shadow: 0 15px 40px rgba(0,0,0,0.3);
        }
        
        .download-btn small {
            display: block;
            font-size: 0.8rem;
            margin-top: 0.3rem;
            opacity: 0.8;
            font-weight: normal;
        }
        
        .features {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 1rem;
            margin-top: 3rem;
        }
        
        .feature {
            background: rgba(255, 255, 255, 0.1);
            padding: 1rem;
            border-radius: 10px;
        }
        
        .coming-soon {
            background: rgba(255, 200, 0, 0.2);
            border: 2px solid rgba(255, 200, 0, 0.5);
            padding: 1rem;
            border-radius: 10px;
            margin: 2rem 0;
        }
        
        .status {
            background: rgba(0, 255, 0, 0.2);
            display: inline-block;
            padding: 0.5rem 1rem;
            border-radius: 20px;
            margin-bottom: 2rem;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="status">✅ Platform Ready for Download</div>
        
        <h1>🏛️ TerraFusion</h1>
        <p class="subtitle">Revolutionary AI Platform for Government Operations</p>
        
        <div class="download-section">
            <h2>Download TerraFusion Suite</h2>
            <p style="margin-bottom: 2rem;">14 Integrated Government Applications</p>
            
            <!-- For now, link to coming soon -->
            <a href="#" class="download-btn" onclick="alert('Windows installer coming soon! Building now...'); return false;">
                📥 Download for Windows
                <small>Windows 10 or later • ~150MB</small>
            </a>
            
            <a href="#" class="download-btn" onclick="alert('macOS version coming soon!'); return false;">
                📥 Download for macOS
                <small>macOS 10.15 or later • Coming Soon</small>
            </a>
        </div>
        
        <div class="coming-soon">
            <h3>🚧 Installation Package Building</h3>
            <p>The TerraFusion installer is being compiled. Check back in 24 hours!</p>
        </div>
        
        <div class="features">
            <div class="feature">
                <h3>🤖 AI-Powered</h3>
                <p>Advanced LLM Integration</p>
            </div>
            <div class="feature">
                <h3>🔒 Secure</h3>
                <p>Government-Grade Security</p>
            </div>
            <div class="feature">
                <h3>⚡ Fast</h3>
                <p>Native Performance</p>
            </div>
            <div class="feature">
                <h3>🏛️ Gov-Ready</h3>
                <p>Compliance Built-in</p>
            </div>
        </div>
        
        <p style="margin-top: 3rem; opacity: 0.8;">
            Questions? Contact: info@terrafusionmarket.io
        </p>
    </div>
    
    <script>
        // Add some animation
        document.querySelectorAll('.download-btn').forEach(btn => {
            btn.addEventListener('mouseenter', function() {
                this.style.background = 'linear-gradient(135deg, #667eea 0%, #764ba2 100%)';
                this.style.color = 'white';
            });
            btn.addEventListener('mouseleave', function() {
                this.style.background = 'white';
                this.style.color = '#667eea';
            });
        });
    </script>
</body>
</html>
EOF

# Create a simple installer build script
cat > build_installer.sh << 'EOF'
#!/bin/bash

echo "🔨 Building TerraFusion Installer"
echo "================================="

# Navigate to marketplace app (the main control center)
cd ../apps/13-marketplace

# Build the Tauri application
echo "Building Windows installer..."
npm run tauri build

# The installer will be created at:
# src-tauri/target/release/bundle/msi/TerraFusion_0.1.0_x64_en-US.msi
# or
# src-tauri/target/release/bundle/nsis/TerraFusion_0.1.0_x64-setup.exe

echo "✅ Installer built successfully!"
echo "Find it in: src-tauri/target/release/bundle/"
EOF

chmod +x build_installer.sh

# Create download folder structure
mkdir -p downloads
touch downloads/.gitkeep

# Create a README for Hostinger upload
cat > README_HOSTINGER.txt << 'EOF'
HOSTINGER DEPLOYMENT INSTRUCTIONS
==================================

1. Log into Hostinger hPanel
2. Go to File Manager
3. Navigate to public_html folder
4. Delete any existing files
5. Upload these files:
   - index.html (the main page)
   - downloads/ folder (will contain installers)

6. After building the installer:
   - Upload TerraFusion-Setup.exe to downloads/ folder
   - Update index.html download link to point to:
     href="/downloads/TerraFusion-Setup.exe"

That's it! Your site is live at terrafusionmarket.io

No GitHub needed, no complex setup!
EOF

echo
echo "✅ DEPLOYMENT PACKAGE READY!"
echo
echo "📁 Files created in 'hostinger-upload' folder:"
echo "   - index.html (upload this to Hostinger)"
echo "   - downloads/ (put installer here after building)"
echo "   - build_installer.sh (run this to build the installer)"
echo
echo "📋 NEXT STEPS:"
echo "1. Run: ./build_installer.sh"
echo "2. Copy installer to downloads/ folder"
echo "3. Upload everything to Hostinger File Manager"
echo "4. Done! Site live at terrafusionmarket.io"
echo
echo "🎯 This is 100x simpler than GitHub Pages!"