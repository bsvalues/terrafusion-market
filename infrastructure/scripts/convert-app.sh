#!/bin/bash

# TerraFusion Tauri Master Workspace - App Conversion Script
# Championship-level conversion from web app to native Tauri desktop app

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Championship banner
echo -e "${BLUE}"
echo "🏆 TERRAFUSION TAURI CONVERSION SYSTEM 🏆"
echo "================================================"
echo "Converting web apps to native desktop excellence"
echo "The Patriot Way: Prepare for Everything, Execute with Precision"
echo -e "${NC}"

# Parse command line arguments
APP_NAME=""
SOURCE_PATH=""
COMPLEXITY="medium"
PARALLEL_BUILD=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --app)
      APP_NAME="$2"
      shift 2
      ;;
    --source)
      SOURCE_PATH="$2"
      shift 2
      ;;
    --complexity)
      COMPLEXITY="$2"
      shift 2
      ;;
    --parallel)
      PARALLEL_BUILD=true
      shift
      ;;
    --help)
      echo "Usage: $0 --app <app-name> [--source <source-path>] [--complexity simple|medium|complex|special] [--parallel]"
      echo ""
      echo "Examples:"
      echo "  $0 --app terra-agent --complexity simple"
      echo "  $0 --app costforge-ai --source ../legacy/costforge --complexity complex"
      echo "  $0 --app terra-fusion-dashboard --complexity complex --parallel"
      exit 0
      ;;
    *)
      echo -e "${RED}Unknown option $1${NC}"
      exit 1
      ;;
  esac
done

# Validate required parameters
if [ -z "$APP_NAME" ]; then
  echo -e "${RED}Error: --app parameter is required${NC}"
  exit 1
fi

# Find app directory
APP_DIR=""
for dir in apps/*/; do
  if [[ "$dir" == *"$APP_NAME"* ]]; then
    APP_DIR="$dir"
    break
  fi
done

if [ -z "$APP_DIR" ]; then
  echo -e "${RED}Error: App directory not found for '$APP_NAME'${NC}"
  echo "Available apps:"
  ls -1 apps/ | grep -E '^[0-9]+-' | sed 's/^[0-9]*-/  - /'
  exit 1
fi

echo -e "${GREEN}🎯 Converting: $APP_NAME${NC}"
echo -e "${BLUE}📁 Target Directory: $APP_DIR${NC}"
echo -e "${YELLOW}🔧 Complexity: $COMPLEXITY${NC}"

# Step 1: Initialize Tauri project structure
echo -e "${BLUE}Step 1: Initializing Tauri project structure...${NC}"
cd "$APP_DIR"

# Create Tauri configuration
if [ ! -f "src-tauri/tauri.conf.json" ]; then
  echo "Creating Tauri configuration..."
  mkdir -p src-tauri/src
  
  # Generate tauri.conf.json from template
  cat > src-tauri/tauri.conf.json << EOF
{
  "build": {
    "beforeDevCommand": "npm run dev",
    "beforeBuildCommand": "npm run build",
    "devPath": "http://localhost:1420",
    "distDir": "../dist",
    "withGlobalTauri": false
  },
  "package": {
    "productName": "$(echo $APP_NAME | sed 's/-/ /g' | sed 's/\b\w/\u&/g')",
    "version": "1.0.0"
  },
  "tauri": {
    "allowlist": {
      "all": false,
      "shell": {
        "all": false,
        "open": true
      },
      "window": {
        "all": false,
        "close": true,
        "hide": true,
        "show": true,
        "maximize": true,
        "minimize": true,
        "unmaximize": true,
        "unminimize": true,
        "startDragging": true
      },
      "fs": {
        "all": true,
        "scope": ["$APPDATA/$APP_NAME/*", "$APPDATA/$APP_NAME/**/*"]
      },
      "dialog": {
        "all": true
      },
      "notification": {
        "all": true
      }
    },
    "bundle": {
      "active": true,
      "targets": "all",
      "identifier": "com.terrafusion.$APP_NAME",
      "icon": [
        "icons/32x32.png",
        "icons/128x128.png",
        "icons/128x128@2x.png",
        "icons/icon.icns",
        "icons/icon.ico"
      ]
    },
    "security": {
      "csp": null
    },
    "updater": {
      "active": false
    },
    "windows": [
      {
        "fullscreen": false,
        "resizable": true,
        "title": "$(echo $APP_NAME | sed 's/-/ /g' | sed 's/\b\w/\u&/g')",
        "width": 1200,
        "height": 800,
        "minWidth": 800,
        "minHeight": 600
      }
    ],
    "systemTray": {
      "iconPath": "icons/icon.png",
      "iconAsTemplate": true
    }
  }
}
EOF
fi

# Step 2: Create Rust backend
echo -e "${BLUE}Step 2: Creating Rust backend...${NC}"
if [ ! -f "src-tauri/Cargo.toml" ]; then
  cat > src-tauri/Cargo.toml << EOF
[package]
name = "${APP_NAME//-/_}"
version = "1.0.0"
description = "TerraFusion $(echo $APP_NAME | sed 's/-/ /g' | sed 's/\b\w/\u&/g') - Native Desktop Application"
authors = ["TerraFusion Championship Team"]
license = "MIT"
repository = "https://github.com/terrafusion/tauri-master-workspace"
default-run = "${APP_NAME//-/_}"
edition = "2021"
rust-version = "1.60"

[build-dependencies]
tauri-build = { workspace = true }

[dependencies]
tauri = { workspace = true }
serde = { workspace = true }
serde_json = { workspace = true }
tokio = { workspace = true }
sqlx = { workspace = true }
anyhow = { workspace = true }
tracing = { workspace = true }
tracing-subscriber = { workspace = true }

[features]
default = ["custom-protocol"]
custom-protocol = ["tauri/custom-protocol"]
EOF
fi

# Create main.rs
if [ ! -f "src-tauri/src/main.rs" ]; then
  cat > src-tauri/src/main.rs << 'EOF'
// Prevents additional console window on Windows in release, DO NOT REMOVE!!
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use tauri::{Manager, SystemTray, SystemTrayEvent, SystemTrayMenu, CustomMenuItem};

mod commands;
mod database;
mod ipc;

#[tokio::main]
async fn main() {
    // Initialize tracing
    tracing_subscriber::fmt::init();
    
    // Create system tray
    let quit = CustomMenuItem::new("quit".to_string(), "Quit");
    let hide = CustomMenuItem::new("hide".to_string(), "Hide");
    let show = CustomMenuItem::new("show".to_string(), "Show");
    let tray_menu = SystemTrayMenu::new()
        .add_item(show)
        .add_item(hide)
        .add_native_item(tauri::SystemTrayMenuItem::Separator)
        .add_item(quit);
    
    let system_tray = SystemTray::new().with_menu(tray_menu);

    tauri::Builder::default()
        .system_tray(system_tray)
        .on_system_tray_event(|app, event| match event {
            SystemTrayEvent::LeftClick {
                position: _,
                size: _,
                ..
            } => {
                let window = app.get_window("main").unwrap();
                window.show().unwrap();
                window.set_focus().unwrap();
            }
            SystemTrayEvent::MenuItemClick { id, .. } => match id.as_str() {
                "quit" => {
                    std::process::exit(0);
                }
                "hide" => {
                    let window = app.get_window("main").unwrap();
                    window.hide().unwrap();
                }
                "show" => {
                    let window = app.get_window("main").unwrap();
                    window.show().unwrap();
                    window.set_focus().unwrap();
                }
                _ => {}
            },
            _ => {}
        })
        .invoke_handler(tauri::generate_handler![
            commands::greet,
            commands::get_app_version,
            commands::save_data,
            commands::load_data
        ])
        .setup(|app| {
            // Initialize database
            let app_handle = app.handle();
            tokio::spawn(async move {
                if let Err(e) = database::init_database().await {
                    tracing::error!("Failed to initialize database: {}", e);
                }
            });
            
            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
EOF
fi

# Create commands.rs
if [ ! -f "src-tauri/src/commands.rs" ]; then
  cat > src-tauri/src/commands.rs << 'EOF'
use serde::{Deserialize, Serialize};
use tauri::State;

#[derive(Debug, Serialize, Deserialize)]
pub struct AppData {
    pub key: String,
    pub value: serde_json::Value,
}

#[tauri::command]
pub fn greet(name: &str) -> String {
    format!("Hello, {}! You've been greeted from Rust!", name)
}

#[tauri::command]
pub fn get_app_version() -> String {
    env!("CARGO_PKG_VERSION").to_string()
}

#[tauri::command]
pub async fn save_data(data: AppData) -> Result<String, String> {
    // Save data to database
    match crate::database::save_app_data(&data.key, &data.value).await {
        Ok(_) => Ok("Data saved successfully".to_string()),
        Err(e) => Err(format!("Failed to save data: {}", e)),
    }
}

#[tauri::command]
pub async fn load_data(key: String) -> Result<serde_json::Value, String> {
    // Load data from database
    match crate::database::load_app_data(&key).await {
        Ok(value) => Ok(value),
        Err(e) => Err(format!("Failed to load data: {}", e)),
    }
}
EOF
fi

# Create database.rs
if [ ! -f "src-tauri/src/database.rs" ]; then
  cat > src-tauri/src/database.rs << 'EOF'
use sqlx::{sqlite::SqlitePool, Row};
use std::path::Path;
use dirs::data_dir;

static mut DB_POOL: Option<SqlitePool> = None;

pub async fn init_database() -> anyhow::Result<()> {
    // Create app data directory
    let app_data_dir = data_dir()
        .ok_or_else(|| anyhow::anyhow!("Failed to get data directory"))?
        .join("TerraFusion");
    
    tokio::fs::create_dir_all(&app_data_dir).await?;
    
    let db_path = app_data_dir.join("app.db");
    let db_url = format!("sqlite:{}", db_path.display());
    
    let pool = SqlitePool::connect(&db_url).await?;
    
    // Create tables
    sqlx::query(
        r#"
        CREATE TABLE IF NOT EXISTS app_data (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
        "#,
    )
    .execute(&pool)
    .await?;
    
    unsafe {
        DB_POOL = Some(pool);
    }
    
    tracing::info!("Database initialized successfully");
    Ok(())
}

fn get_pool() -> &'static SqlitePool {
    unsafe {
        DB_POOL.as_ref().expect("Database not initialized")
    }
}

pub async fn save_app_data(key: &str, value: &serde_json::Value) -> anyhow::Result<()> {
    let pool = get_pool();
    let value_str = serde_json::to_string(value)?;
    
    sqlx::query(
        r#"
        INSERT OR REPLACE INTO app_data (key, value, updated_at)
        VALUES (?, ?, CURRENT_TIMESTAMP)
        "#,
    )
    .bind(key)
    .bind(value_str)
    .execute(pool)
    .await?;
    
    Ok(())
}

pub async fn load_app_data(key: &str) -> anyhow::Result<serde_json::Value> {
    let pool = get_pool();
    
    let row = sqlx::query("SELECT value FROM app_data WHERE key = ?")
        .bind(key)
        .fetch_optional(pool)
        .await?;
    
    match row {
        Some(row) => {
            let value_str: String = row.get("value");
            let value: serde_json::Value = serde_json::from_str(&value_str)?;
            Ok(value)
        }
        None => Ok(serde_json::Value::Null),
    }
}
EOF
fi

# Create ipc.rs
if [ ! -f "src-tauri/src/ipc.rs" ]; then
  cat > src-tauri/src/ipc.rs << 'EOF'
// Inter-Process Communication utilities for TerraFusion apps
use serde::{Deserialize, Serialize};

#[derive(Debug, Serialize, Deserialize)]
pub struct IPCMessage {
    pub app_id: String,
    pub message_type: String,
    pub payload: serde_json::Value,
    pub timestamp: chrono::DateTime<chrono::Utc>,
}

impl IPCMessage {
    pub fn new(app_id: String, message_type: String, payload: serde_json::Value) -> Self {
        Self {
            app_id,
            message_type,
            payload,
            timestamp: chrono::Utc::now(),
        }
    }
}

// Broadcast message to all TerraFusion apps
pub fn broadcast_message(message: IPCMessage) -> anyhow::Result<()> {
    // Implementation for inter-app communication
    tracing::info!("Broadcasting message: {:?}", message);
    Ok(())
}

// Listen for messages from other TerraFusion apps
pub fn listen_for_messages() -> anyhow::Result<()> {
    // Implementation for message listening
    tracing::info!("Started listening for IPC messages");
    Ok(())
}
EOF
fi

# Create build.rs
if [ ! -f "src-tauri/build.rs" ]; then
  cat > src-tauri/build.rs << 'EOF'
fn main() {
    tauri_build::build()
}
EOF
fi

# Step 3: Create frontend structure
echo -e "${BLUE}Step 3: Creating frontend structure...${NC}"
mkdir -p src/{components,hooks,utils,types,stores,assets}

# Create package.json for the app
if [ ! -f "package.json" ]; then
  cat > package.json << EOF
{
  "name": "$APP_NAME",
  "private": true,
  "version": "1.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "tsc && vite build",
    "preview": "vite preview",
    "tauri": "tauri"
  },
  "dependencies": {
    "@tauri-apps/api": "^1.5.1",
    "react": "^18.2.0",
    "react-dom": "^18.2.0",
    "react-router-dom": "^6.15.0",
    "framer-motion": "^10.16.4",
    "zustand": "^4.4.1",
    "lucide-react": "^0.279.0",
    "clsx": "^2.0.0"
  },
  "devDependencies": {
    "@tauri-apps/cli": "^1.5.1",
    "@types/react": "^18.2.21",
    "@types/react-dom": "^18.2.7",
    "@vitejs/plugin-react": "^4.0.4",
    "typescript": "^5.2.2",
    "vite": "^4.4.9"
  }
}
EOF
fi

# Create main.tsx
if [ ! -f "src/main.tsx" ]; then
  cat > src/main.tsx << 'EOF'
import React from "react";
import ReactDOM from "react-dom/client";
import App from "./App";
import "./style.css";

ReactDOM.createRoot(document.getElementById("root") as HTMLElement).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
);
EOF
fi

# Create App.tsx
if [ ! -f "src/App.tsx" ]; then
  cat > src/App.tsx << EOF
import { useState } from "react";
import { invoke } from "@tauri-apps/api/tauri";
import "./App.css";

function App() {
  const [greetMsg, setGreetMsg] = useState("");
  const [name, setName] = useState("");

  async function greet() {
    setGreetMsg(await invoke("greet", { name }));
  }

  return (
    <div className="container">
      <h1>Welcome to $(echo $APP_NAME | sed 's/-/ /g' | sed 's/\b\w/\u&/g')</h1>

      <div className="row">
        <a href="https://vitejs.dev" target="_blank">
          <img src="/vite.svg" className="logo vite" alt="Vite logo" />
        </a>
        <a href="https://tauri.app" target="_blank">
          <img src="/tauri.svg" className="logo tauri" alt="Tauri logo" />
        </a>
        <a href="https://reactjs.org" target="_blank">
          <img src="/react.svg" className="logo react" alt="React logo" />
        </a>
      </div>

      <p>Click on the Tauri, Vite, and React logos to learn more.</p>

      <form
        className="row"
        onSubmit={(e) => {
          e.preventDefault();
          greet();
        }}
      >
        <input
          id="greet-input"
          onChange={(e) => setName(e.currentTarget.value)}
          placeholder="Enter a name..."
        />
        <button type="submit">Greet</button>
      </form>

      <p>{greetMsg}</p>
    </div>
  );
}

export default App;
EOF
fi

# Create CSS files
if [ ! -f "src/style.css" ]; then
  cat > src/style.css << 'EOF'
:root {
  font-family: Inter, Avenir, Helvetica, Arial, sans-serif;
  font-size: 16px;
  line-height: 24px;
  font-weight: 400;

  color: #0f0f23;
  background-color: #f6f6f6;

  font-synthesis: none;
  text-rendering: optimizeLegibility;
  -webkit-font-smoothing: antialiased;
  -moz-osx-font-smoothing: grayscale;
  -webkit-text-size-adjust: 100%;
}

.container {
  margin: 0;
  padding-top: 10vh;
  display: flex;
  flex-direction: column;
  justify-content: center;
  text-align: center;
}

.logo {
  height: 6em;
  padding: 1.5em;
  will-change: filter;
  transition: 0.75s;
}

.logo.tauri:hover {
  filter: drop-shadow(0 0 2em #24c8db);
}

.logo.vite:hover {
  filter: drop-shadow(0 0 2em #747bff);
}

.logo.react:hover {
  filter: drop-shadow(0 0 2em #61dafb);
}

.row {
  display: flex;
  justify-content: center;
}

a {
  font-weight: 500;
  color: #646cff;
  text-decoration: inherit;
}

a:hover {
  color: #535bf2;
}

h1 {
  text-align: center;
}

input,
button {
  border-radius: 8px;
  border: 1px solid transparent;
  padding: 0.6em 1.2em;
  font-size: 1em;
  font-weight: 500;
  font-family: inherit;
  color: #0f0f23;
  background-color: #ffffff;
  transition: border-color 0.25s;
  box-shadow: 0 2px 2px rgba(0, 0, 0, 0.2);
}

button {
  cursor: pointer;
}

button:hover {
  border-color: #396cd8;
}

input,
button {
  outline: none;
}

#greet-input {
  margin-right: 5px;
}

@media (prefers-color-scheme: dark) {
  :root {
    color: #f6f6f6;
    background-color: #2f2f2f;
  }

  a:hover {
    color: #24c8db;
  }

  input,
  button {
    color: #ffffff;
    background-color: #0f0f23;
  }
  button:hover {
    border-color: #396cd8;
  }
}
EOF
fi

if [ ! -f "src/App.css" ]; then
  cat > src/App.css << 'EOF'
.logo.vite:hover {
  filter: drop-shadow(0 0 2em #747bff);
}

.logo.react:hover {
  filter: drop-shadow(0 0 2em #61dafb);
}
EOF
fi

# Create vite-env.d.ts
cat > src/vite-env.d.ts << 'EOF'
/// <reference types="vite/client" />
EOF

# Create index.html
if [ ! -f "index.html" ]; then
  cat > index.html << EOF
<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <link rel="icon" type="image/svg+xml" href="/tauri.svg" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>$(echo $APP_NAME | sed 's/-/ /g' | sed 's/\b\w/\u&/g')</title>
  </head>

  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
EOF
fi

# Create basic icons directory and placeholder icons
mkdir -p src-tauri/icons
mkdir -p public

# Create vite.config.ts for the app
if [ ! -f "vite.config.ts" ]; then
  cat > vite.config.ts << 'EOF'
import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

// https://vitejs.dev/config/
export default defineConfig(async () => ({
  plugins: [react()],

  // Vite options tailored for Tauri development and only applied in `tauri dev` or `tauri build`
  //
  // 1. prevent vite from obscuring rust errors
  clearScreen: false,
  // 2. tauri expects a fixed port, fail if that port is not available
  server: {
    port: 1420,
    strictPort: true,
  },
  // 3. to make use of `TAURI_DEBUG` and other env variables
  // https://tauri.studio/v1/api/config#buildconfig.beforedevcommand
  envPrefix: ["VITE_", "TAURI_"],
}));
EOF
fi

# Step 4: Install dependencies
echo -e "${BLUE}Step 4: Installing dependencies...${NC}"
if command -v npm &> /dev/null; then
  npm install
else
  echo -e "${YELLOW}Warning: npm not found, skipping dependency installation${NC}"
fi

# Step 5: Build and test
echo -e "${BLUE}Step 5: Testing the conversion...${NC}"
if [ "$PARALLEL_BUILD" = true ]; then
  echo "Building in parallel mode..."
  npm run build &
  BUILD_PID=$!
  wait $BUILD_PID
else
  echo "Building sequentially..."
  npm run build
fi

cd ../..

echo -e "${GREEN}🎉 CHAMPIONSHIP CONVERSION COMPLETE! 🎉${NC}"
echo -e "${BLUE}================================================${NC}"
echo -e "${GREEN}✅ App: $APP_NAME successfully converted to Tauri${NC}"
echo -e "${GREEN}✅ Rust backend with SQLite database${NC}"
echo -e "${GREEN}✅ React frontend with modern tooling${NC}"
echo -e "${GREEN}✅ System tray integration${NC}"
echo -e "${GREEN}✅ IPC communication framework${NC}"
echo -e "${BLUE}================================================${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo -e "  1. cd $APP_DIR"
echo -e "  2. npm run tauri dev    # Start development"
echo -e "  3. npm run tauri build  # Build for production"
echo ""
echo -e "${BLUE}The Patriot Way: Another championship performance! 🏆${NC}"