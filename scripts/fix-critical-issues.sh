#!/bin/bash

# TerraFusion Dynasty Critical Issues Fixer
# Fixes missing Tauri configs and source files

echo "🔧 Fixing Critical TerraFusion Dynasty Issues"
echo "============================================"

GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

WORKSPACE="/mnt/e/TerraFusion_Tauri_Master_Workspace"

echo -e "${BLUE}Fixing PropertyWorkbench missing files...${NC}"

# Fix PropertyWorkbench missing Tauri config
if [ ! -f "$WORKSPACE/apps/09-property-workbench/src-tauri/tauri.conf.json" ]; then
    mkdir -p "$WORKSPACE/apps/09-property-workbench/src-tauri"
    cat > "$WORKSPACE/apps/09-property-workbench/src-tauri/tauri.conf.json" << 'EOF'
{
  "$schema": "https://tauri.app/v2/schema.json",
  "identifier": "io.terrafusion.property-workbench",
  "productName": "PropertyWorkbench",
  "version": "1.0.0",
  "build": {
    "frontendDist": "../dist",
    "devUrl": "http://localhost:1420"
  },
  "app": {
    "windows": [
      {
        "title": "PropertyWorkbench - TerraFusion",
        "width": 1400,
        "height": 900,
        "center": true,
        "decorations": true,
        "resizable": true
      }
    ],
    "security": {
      "csp": null
    }
  },
  "bundle": {
    "active": true,
    "targets": "all",
    "icon": [
      "icons/32x32.png",
      "icons/128x128.png",
      "icons/128x128@2x.png",
      "icons/icon.icns",
      "icons/icon.ico"
    ]
  },
  "plugins": {}
}
EOF
    echo -e "${GREEN}✅ Created PropertyWorkbench Tauri config${NC}"
fi

# Fix PropertyWorkbench missing App.tsx
if [ ! -f "$WORKSPACE/apps/09-property-workbench/src/App.tsx" ]; then
    mkdir -p "$WORKSPACE/apps/09-property-workbench/src"
    cat > "$WORKSPACE/apps/09-property-workbench/src/App.tsx" << 'EOF'
import "./terrafusion-brand.css";
import { useState, useEffect } from "react";
import { invoke } from "@tauri-apps/api/core";
import "./App.css";

interface Property {
  id: string;
  address: string;
  owner: string;
  value: number;
  status: 'active' | 'pending' | 'sold';
  type: 'residential' | 'commercial' | 'industrial';
}

function App() {
  const [properties, setProperties] = useState<Property[]>([]);
  const [selectedProperty, setSelectedProperty] = useState<Property | null>(null);
  const [searchTerm, setSearchTerm] = useState('');

  useEffect(() => {
    // Load sample properties
    setProperties([
      {
        id: '1',
        address: '123 Main St, Springfield, IL',
        owner: 'John Smith',
        value: 285000,
        status: 'active',
        type: 'residential'
      },
      {
        id: '2',
        address: '456 Oak Ave, Springfield, IL',
        owner: 'Jane Doe',
        value: 450000,
        status: 'pending',
        type: 'commercial'
      }
    ]);
  }, []);

  const filteredProperties = properties.filter(property =>
    property.address.toLowerCase().includes(searchTerm.toLowerCase()) ||
    property.owner.toLowerCase().includes(searchTerm.toLowerCase())
  );

  return (
    <div className="workbench-container">
      <header className="workbench-header">
        <h1 className="tf-gradient-text">🏢 PropertyWorkbench</h1>
        <p>Professional Property Management Platform</p>
      </header>

      <div className="workbench-content">
        <div className="search-panel">
          <input
            type="text"
            placeholder="Search properties..."
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
            className="search-input"
          />
        </div>

        <div className="properties-grid">
          {filteredProperties.map(property => (
            <div
              key={property.id}
              className="tf-card property-card"
              onClick={() => setSelectedProperty(property)}
            >
              <h3>{property.address}</h3>
              <p><strong>Owner:</strong> {property.owner}</p>
              <p><strong>Value:</strong> ${property.value.toLocaleString()}</p>
              <p><strong>Type:</strong> {property.type}</p>
              <span className={`status-badge ${property.status}`}>
                {property.status.toUpperCase()}
              </span>
            </div>
          ))}
        </div>

        {selectedProperty && (
          <div className="property-details">
            <h2>Property Details</h2>
            <p><strong>Address:</strong> {selectedProperty.address}</p>
            <p><strong>Owner:</strong> {selectedProperty.owner}</p>
            <p><strong>Value:</strong> ${selectedProperty.value.toLocaleString()}</p>
            <p><strong>Type:</strong> {selectedProperty.type}</p>
            <p><strong>Status:</strong> {selectedProperty.status}</p>
          </div>
        )}
      </div>
    </div>
  );
}

export default App;
EOF
    echo -e "${GREEN}✅ Created PropertyWorkbench App.tsx${NC}"
fi

echo -e "${BLUE}Fixing TerraCollections missing Tauri structure...${NC}"

# Fix TerraCollections missing Tauri directory
if [ ! -d "$WORKSPACE/apps/14-terra-collections/src-tauri" ]; then
    mkdir -p "$WORKSPACE/apps/14-terra-collections/src-tauri/src"
    
    # Create Tauri config
    cat > "$WORKSPACE/apps/14-terra-collections/src-tauri/tauri.conf.json" << 'EOF'
{
  "$schema": "https://tauri.app/v2/schema.json",
  "identifier": "io.terrafusion.terra-collections",
  "productName": "TerraCollections",
  "version": "1.0.0",
  "build": {
    "frontendDist": "../dist",
    "devUrl": "http://localhost:1420"
  },
  "app": {
    "windows": [
      {
        "title": "TerraCollections - Revenue Management",
        "width": 1400,
        "height": 900,
        "center": true,
        "decorations": true,
        "resizable": true
      }
    ],
    "security": {
      "csp": null
    }
  },
  "bundle": {
    "active": true,
    "targets": "all",
    "icon": [
      "icons/32x32.png",
      "icons/128x128.png",
      "icons/128x128@2x.png",
      "icons/icon.icns",
      "icons/icon.ico"
    ]
  },
  "plugins": {}
}
EOF

    # Create Cargo.toml
    cat > "$WORKSPACE/apps/14-terra-collections/src-tauri/Cargo.toml" << 'EOF'
[package]
name = "terra-collections"
version = "1.0.0"
description = "TerraFusion Revenue Collections Management System"
authors = ["TerraFusion Team"]
edition = "2021"

[build-dependencies]
tauri-build = { version = "2.0", features = [] }

[dependencies]
tauri = { version = "2.0", features = ["shell-open"] }
tauri-plugin-shell = "2.0"
serde = { version = "1", features = ["derive"] }
serde_json = "1"

[features]
default = ["custom-protocol"]
custom-protocol = ["tauri/custom-protocol"]
EOF

    # Create main.rs
    cat > "$WORKSPACE/apps/14-terra-collections/src-tauri/src/main.rs" << 'EOF'
// Prevents additional console window on Windows in release, DO NOT REMOVE!!
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

#[tauri::command]
fn greet(name: &str) -> String {
    format!("Hello, {}! Welcome to TerraCollections!", name)
}

#[tauri::command]
fn get_collection_stats() -> serde_json::Value {
    serde_json::json!({
        "total_due": 525000,
        "total_collected": 380000,
        "collection_rate": 72.4,
        "delinquent_count": 45,
        "pending_count": 120
    })
}

fn main() {
    tauri::Builder::default()
        .plugin(tauri_plugin_shell::init())
        .invoke_handler(tauri::generate_handler![greet, get_collection_stats])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
EOF

    echo -e "${GREEN}✅ Created TerraCollections Tauri structure${NC}"
fi

echo -e "${BLUE}Installing Tauri CLI globally...${NC}"
npm install -g @tauri-apps/cli

echo -e "${BLUE}Creating missing package.json files...${NC}"

# Create package.json for apps that need it
for app in "09-property-workbench" "14-terra-collections"; do
    if [ ! -f "$WORKSPACE/apps/$app/package.json" ]; then
        app_name=$(echo "$app" | sed 's/^[0-9]*-//')
        cat > "$WORKSPACE/apps/$app/package.json" << EOF
{
  "name": "$app_name",
  "version": "1.0.0",
  "description": "TerraFusion $app_name Application",
  "scripts": {
    "dev": "vite",
    "build": "tsc && vite build",
    "preview": "vite preview",
    "tauri": "tauri",
    "tauri dev": "tauri dev",
    "tauri build": "tauri build"
  },
  "dependencies": {
    "@tauri-apps/api": "^2.0.0",
    "react": "^18.2.0",
    "react-dom": "^18.2.0"
  },
  "devDependencies": {
    "@tauri-apps/cli": "^2.0.0",
    "@types/react": "^18.2.0",
    "@types/react-dom": "^18.2.0",
    "@vitejs/plugin-react": "^4.0.0",
    "typescript": "^5.0.0",
    "vite": "^5.0.0"
  }
}
EOF
        echo -e "${GREEN}✅ Created package.json for $app${NC}"
    fi
done

echo -e "${GREEN}🎉 Critical issues fixed!${NC}"
echo ""
echo "Fixed:"
echo "✅ PropertyWorkbench Tauri config and App.tsx"
echo "✅ TerraCollections Tauri structure"
echo "✅ Missing package.json files"
echo "✅ Tauri CLI installation"
echo ""
echo "Ready to re-run tests and proceed with build!"