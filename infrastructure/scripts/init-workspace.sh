#!/bin/bash

# TerraFusion Tauri Master Workspace - Initialization Script
# Championship-level workspace setup

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Championship banner
echo -e "${BLUE}"
echo "🏆 TERRAFUSION TAURI MASTER WORKSPACE INITIALIZATION 🏆"
echo "========================================================"
echo "Setting up championship-level development environment"
echo "The Patriot Way: Prepare for Everything, Execute with Precision"
echo -e "${NC}"

# Check prerequisites
echo -e "${BLUE}Step 1: Checking prerequisites...${NC}"

# Check Rust
if ! command -v rustc &> /dev/null; then
  echo -e "${RED}❌ Rust not found. Installing Rust...${NC}"
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
  source ~/.cargo/env
else
  echo -e "${GREEN}✅ Rust found: $(rustc --version)${NC}"
fi

# Check Node.js
if ! command -v node &> /dev/null; then
  echo -e "${RED}❌ Node.js not found. Please install Node.js 18+ manually${NC}"
  exit 1
else
  node_version=$(node --version | sed 's/v//')
  echo -e "${GREEN}✅ Node.js found: v$node_version${NC}"
fi

# Check npm
if ! command -v npm &> /dev/null; then
  echo -e "${RED}❌ npm not found${NC}"
  exit 1
else
  echo -e "${GREEN}✅ npm found: $(npm --version)${NC}"
fi

# Install Tauri CLI
echo -e "${BLUE}Step 2: Installing Tauri CLI...${NC}"
if ! command -v cargo-tauri &> /dev/null; then
  echo "Installing Tauri CLI..."
  cargo install tauri-cli --locked
else
  echo -e "${GREEN}✅ Tauri CLI already installed${NC}"
fi

# Install workspace dependencies
echo -e "${BLUE}Step 3: Installing workspace dependencies...${NC}"
npm install

# Set up Rust workspace
echo -e "${BLUE}Step 4: Setting up Rust workspace...${NC}"
if [ ! -f "Cargo.lock" ]; then
  cargo check
fi

# Create shared directories and files
echo -e "${BLUE}Step 5: Setting up shared components...${NC}"

# Shared IPC module
mkdir -p shared/tauri-ipc/src
cat > shared/tauri-ipc/Cargo.toml << 'EOF'
[package]
name = "terrafusion-ipc"
version = "1.0.0"
edition = "2021"

[dependencies]
serde = { workspace = true }
serde_json = { workspace = true }
tokio = { workspace = true }
anyhow = { workspace = true }
tracing = { workspace = true }
chrono = { version = "0.4", features = ["serde"] }
EOF

cat > shared/tauri-ipc/src/lib.rs << 'EOF'
//! TerraFusion Inter-Process Communication Library
//! Championship-level communication between desktop applications

use serde::{Deserialize, Serialize};
use std::collections::HashMap;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IPCMessage {
    pub id: String,
    pub source_app: String,
    pub target_app: Option<String>, // None for broadcast
    pub message_type: String,
    pub payload: serde_json::Value,
    pub timestamp: chrono::DateTime<chrono::Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IPCResponse {
    pub message_id: String,
    pub success: bool,
    pub payload: serde_json::Value,
    pub error: Option<String>,
}

pub struct IPCBus {
    subscribers: HashMap<String, Vec<String>>, // message_type -> app_ids
}

impl IPCBus {
    pub fn new() -> Self {
        Self {
            subscribers: HashMap::new(),
        }
    }
    
    pub fn subscribe(&mut self, app_id: String, message_types: Vec<String>) {
        for message_type in message_types {
            self.subscribers
                .entry(message_type)
                .or_insert_with(Vec::new)
                .push(app_id.clone());
        }
    }
    
    pub fn broadcast(&self, message: &IPCMessage) -> Vec<String> {
        self.subscribers
            .get(&message.message_type)
            .map(|subscribers| subscribers.clone())
            .unwrap_or_default()
    }
}

// Common message types for TerraFusion ecosystem
pub mod messages {
    pub const PROPERTY_SELECTED: &str = "property_selected";
    pub const USER_AUTHENTICATED: &str = "user_authenticated";
    pub const DATA_UPDATED: &str = "data_updated";
    pub const APP_STATUS_CHANGED: &str = "app_status_changed";
    pub const WORKFLOW_STARTED: &str = "workflow_started";
    pub const WORKFLOW_COMPLETED: &str = "workflow_completed";
}
EOF

# Shared UI components
mkdir -p shared/ui-components/src/components
cat > shared/ui-components/package.json << 'EOF'
{
  "name": "@terrafusion/ui-components",
  "version": "1.0.0",
  "type": "module",
  "main": "dist/index.js",
  "types": "dist/index.d.ts",
  "scripts": {
    "build": "tsc && vite build",
    "dev": "vite",
    "storybook": "storybook dev -p 6006",
    "build-storybook": "storybook build"
  },
  "dependencies": {
    "react": "^18.2.0",
    "react-dom": "^18.2.0",
    "framer-motion": "^10.16.4",
    "lucide-react": "^0.279.0",
    "clsx": "^2.0.0",
    "class-variance-authority": "^0.7.0"
  },
  "devDependencies": {
    "@types/react": "^18.2.21",
    "@types/react-dom": "^18.2.7",
    "@vitejs/plugin-react": "^4.0.4",
    "typescript": "^5.2.2",
    "vite": "^4.4.9",
    "@storybook/react": "^7.4.0",
    "@storybook/addon-essentials": "^7.4.0"
  },
  "peerDependencies": {
    "react": "^18.0.0",
    "react-dom": "^18.0.0"
  }
}
EOF

# Create basic shared components
cat > shared/ui-components/src/components/Button.tsx << 'EOF'
import React from 'react';
import { motion } from 'framer-motion';
import { cva, type VariantProps } from 'class-variance-authority';
import { clsx } from 'clsx';

const buttonVariants = cva(
  'inline-flex items-center justify-center rounded-md text-sm font-medium transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 disabled:opacity-50 disabled:pointer-events-none ring-offset-background',
  {
    variants: {
      variant: {
        default: 'bg-primary text-primary-foreground hover:bg-primary/90',
        destructive: 'bg-destructive text-destructive-foreground hover:bg-destructive/90',
        outline: 'border border-input hover:bg-accent hover:text-accent-foreground',
        secondary: 'bg-secondary text-secondary-foreground hover:bg-secondary/80',
        ghost: 'hover:bg-accent hover:text-accent-foreground',
        link: 'underline-offset-4 hover:underline text-primary',
      },
      size: {
        default: 'h-10 py-2 px-4',
        sm: 'h-9 px-3 rounded-md',
        lg: 'h-11 px-8 rounded-md',
        icon: 'h-10 w-10',
      },
    },
    defaultVariants: {
      variant: 'default',
      size: 'default',
    },
  }
);

export interface ButtonProps
  extends React.ButtonHTMLAttributes<HTMLButtonElement>,
    VariantProps<typeof buttonVariants> {
  asChild?: boolean;
  loading?: boolean;
}

const Button = React.forwardRef<HTMLButtonElement, ButtonProps>(
  ({ className, variant, size, loading, children, disabled, ...props }, ref) => {
    return (
      <motion.button
        className={clsx(buttonVariants({ variant, size, className }))}
        ref={ref}
        disabled={disabled || loading}
        whileHover={{ scale: 1.02 }}
        whileTap={{ scale: 0.98 }}
        {...props}
      >
        {loading ? (
          <div className="flex items-center space-x-2">
            <div className="animate-spin rounded-full h-4 w-4 border-b-2 border-current" />
            <span>Loading...</span>
          </div>
        ) : (
          children
        )}
      </motion.button>
    );
  }
);

Button.displayName = 'Button';

export { Button, buttonVariants };
EOF

cat > shared/ui-components/src/index.ts << 'EOF'
export { Button } from './components/Button';
EOF

# Create championship conversion playbook
echo -e "${BLUE}Step 6: Creating championship playbooks...${NC}"
mkdir -p championship/playbook

cat > championship/playbook/app-conversion-playbook.md << 'EOF'
# TerraFusion App Conversion Playbook

## The Patriot Way: Championship Conversion Process

### Phase 1: Assessment (Game Film Study)
1. **Analyze Current Application**
   - [ ] Review codebase architecture
   - [ ] Identify technology stack
   - [ ] Map data flows and dependencies
   - [ ] Document user workflows
   - [ ] Assess complexity level (Simple/Medium/Complex/Special)

2. **Plan Conversion Strategy**
   - [ ] Choose appropriate conversion approach
   - [ ] Identify reusable components
   - [ ] Plan data migration strategy
   - [ ] Design native integrations

### Phase 2: Setup (Training Camp)
1. **Initialize Tauri Project**
   - [ ] Run conversion script
   - [ ] Verify project structure
   - [ ] Test basic functionality
   - [ ] Configure build pipeline

2. **Backend Development**
   - [ ] Implement Rust commands
   - [ ] Set up database layer
   - [ ] Create IPC handlers
   - [ ] Add system integrations

### Phase 3: Implementation (Regular Season)
1. **Frontend Migration**
   - [ ] Port React/Vue components
   - [ ] Implement Tauri APIs
   - [ ] Add native features
   - [ ] Optimize performance

2. **Testing & Quality Assurance**
   - [ ] Unit tests (>95% coverage)
   - [ ] Integration tests
   - [ ] Performance benchmarks
   - [ ] Security audit

### Phase 4: Championship (Playoffs)
1. **Optimization**
   - [ ] Performance tuning
   - [ ] Memory optimization
   - [ ] Bundle size reduction
   - [ ] Startup time improvement

2. **Release Preparation**
   - [ ] Build configurations
   - [ ] Cross-platform testing
   - [ ] Documentation
   - [ ] Deployment scripts

### Success Criteria
- [ ] Startup time < 2 seconds
- [ ] Memory usage < 50MB
- [ ] 3-5x performance improvement
- [ ] Zero external dependencies
- [ ] Full feature parity
- [ ] Championship-level quality

### The Dynasty Continues
Every conversion follows this proven playbook for consistent championship results.
EOF

# Create git configuration
echo -e "${BLUE}Step 7: Setting up version control...${NC}"
if [ ! -f ".gitignore" ]; then
  cat > .gitignore << 'EOF'
# Dependencies
node_modules/
target/
dist/
build/

# Logs
*.log
npm-debug.log*
yarn-debug.log*
yarn-error.log*
lerna-debug.log*

# Runtime data
pids
*.pid
*.seed
*.pid.lock

# Coverage directory used by tools like istanbul
coverage/
*.lcov

# nyc test coverage
.nyc_output

# Dependency directories
node_modules/
jspm_packages/

# Optional npm cache directory
.npm

# Optional eslint cache
.eslintcache

# Output of 'npm pack'
*.tgz

# Yarn Integrity file
.yarn-integrity

# dotenv environment variables file
.env
.env.test
.env.local
.env.production.local

# Stores VSCode versions used for testing VSCode extensions
.vscode-test

# Tauri
src-tauri/target/
src-tauri/Cargo.lock
src-tauri/gen/

# OS
.DS_Store
Thumbs.db

# Build outputs
/build_logs/
*.tmp

# IDE
.vscode/
.idea/
*.swp
*.swo
*~

# Championship build artifacts
championship/scoreboard/metrics/
championship/game-film/recordings/
EOF
fi

# Create development configuration
cat > .env.example << 'EOF'
# TerraFusion Development Configuration
TAURI_DEBUG=true
RUST_LOG=debug
VITE_APP_NAME=TerraFusion
VITE_APP_VERSION=1.0.0
VITE_API_BASE_URL=http://localhost:3000
EOF

echo -e "${BLUE}Step 8: Final workspace validation...${NC}"

# Validate workspace structure
REQUIRED_DIRS=(
  "docs"
  "infrastructure/templates"
  "infrastructure/scripts"
  "apps"
  "ai-swarms"
  "shared"
  "championship"
)

for dir in "${REQUIRED_DIRS[@]}"; do
  if [ -d "$dir" ]; then
    echo -e "${GREEN}✅ $dir${NC}"
  else
    echo -e "${RED}❌ $dir${NC}"
  fi
done

echo ""
echo -e "${GREEN}🎉 CHAMPIONSHIP WORKSPACE INITIALIZATION COMPLETE! 🎉${NC}"
echo -e "${BLUE}======================================================${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo -e "  1. Review the README.md for full documentation"
echo -e "  2. Start converting your first app:"
echo -e "     ./infrastructure/scripts/convert-app.sh --app terra-agent"
echo -e "  3. Build all apps in parallel:"
echo -e "     ./infrastructure/scripts/build-all-apps.sh --parallel 4"
echo ""
echo -e "${BLUE}The Patriot Way: Workspace ready for championship development! 🏆${NC}"