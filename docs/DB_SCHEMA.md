# 🗃️ TERRAFUSION TAURI DATABASE SCHEMA

**Version**: 2.0  
**Database Engine**: SQLite with SQLCipher encryption  
**Architecture**: Local-first with optional sync  
**Performance Target**: <10ms query response time

---

## 🎯 DATABASE ARCHITECTURE OVERVIEW

### LOCAL-FIRST DATABASE STRATEGY

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   App-Specific  │    │  Shared Global  │    │   System/Meta   │
│   SQLite DBs    │◄──►│   SQLite DB     │◄──►│   SQLite DB     │
│                 │    │                 │    │                 │
│ - terra-agent   │    │ - users         │    │ - config        │
│ - terra-flow    │    │ - sessions      │    │ - audit_logs    │
│ - gispro        │    │ - ipc_messages  │    │ - security      │
│ - costforge-ai  │    │ - sync_status   │    │ - performance   │
│      ...        │    │ - shared_cache  │    │ - metadata      │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

### DATABASE LAYERS

1. **Application Layer**: App-specific data and state
2. **Shared Layer**: Cross-app data and communication  
3. **System Layer**: Configuration, audit, and metadata
4. **Sync Layer**: Optional cloud synchronization data

---

## 🏗️ CORE SHARED SCHEMA

### User Management

```sql
-- Users table for authentication and profile data
CREATE TABLE users (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    username TEXT UNIQUE NOT NULL,
    email TEXT UNIQUE NOT NULL,
    display_name TEXT NOT NULL,
    password_hash TEXT NOT NULL, -- Argon2id hash
    salt TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    last_login DATETIME,
    is_active BOOLEAN DEFAULT TRUE,
    is_admin BOOLEAN DEFAULT FALSE,
    mfa_enabled BOOLEAN DEFAULT FALSE,
    mfa_secret TEXT, -- Encrypted TOTP secret
    profile_data JSON, -- Flexible profile information
    preferences JSON DEFAULT '{}', -- User preferences
    
    -- Security fields
    failed_login_attempts INTEGER DEFAULT 0,
    locked_until DATETIME NULL,
    password_reset_token TEXT NULL,
    password_reset_expires DATETIME NULL,
    
    -- Audit fields
    created_by TEXT,
    updated_by TEXT,
    
    FOREIGN KEY (created_by) REFERENCES users(id),
    FOREIGN KEY (updated_by) REFERENCES users(id)
);

-- User roles for RBAC
CREATE TABLE user_roles (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    name TEXT UNIQUE NOT NULL,
    description TEXT,
    permissions JSON NOT NULL, -- Array of permission objects
    is_system_role BOOLEAN DEFAULT FALSE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- User role assignments
CREATE TABLE user_role_assignments (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    user_id TEXT NOT NULL,
    role_id TEXT NOT NULL,
    assigned_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    assigned_by TEXT NOT NULL,
    expires_at DATETIME NULL,
    
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (role_id) REFERENCES user_roles(id) ON DELETE CASCADE,
    FOREIGN KEY (assigned_by) REFERENCES users(id),
    
    UNIQUE(user_id, role_id)
);
```

### Session Management

```sql
-- Active user sessions
CREATE TABLE user_sessions (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    user_id TEXT NOT NULL,
    session_token TEXT UNIQUE NOT NULL,
    refresh_token TEXT UNIQUE,
    ip_address TEXT,
    user_agent TEXT,
    device_fingerprint TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    last_activity DATETIME DEFAULT CURRENT_TIMESTAMP,
    expires_at DATETIME NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Security context
    security_level INTEGER DEFAULT 1, -- 1=basic, 2=elevated, 3=admin
    mfa_verified BOOLEAN DEFAULT FALSE,
    device_trusted BOOLEAN DEFAULT FALSE,
    
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Session activity log
CREATE TABLE session_activities (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    session_id TEXT NOT NULL,
    activity_type TEXT NOT NULL, -- 'login', 'logout', 'action', 'error'
    app_name TEXT,
    resource TEXT,
    action TEXT,
    ip_address TEXT,
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    details JSON,
    
    FOREIGN KEY (session_id) REFERENCES user_sessions(id) ON DELETE CASCADE
);
```

### Inter-Process Communication

```sql
-- IPC message queue for app communication
CREATE TABLE ipc_messages (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    message_type TEXT NOT NULL,
    source_app TEXT NOT NULL,
    target_app TEXT, -- NULL for broadcast messages
    priority INTEGER DEFAULT 5, -- 1=highest, 10=lowest
    payload JSON NOT NULL,
    
    -- Message lifecycle
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    delivered_at DATETIME NULL,
    processed_at DATETIME NULL,
    expires_at DATETIME,
    status TEXT DEFAULT 'pending', -- 'pending', 'delivered', 'processed', 'failed', 'expired'
    
    -- Processing metadata
    retry_count INTEGER DEFAULT 0,
    max_retries INTEGER DEFAULT 3,
    error_message TEXT,
    
    -- Correlation and tracing
    correlation_id TEXT,
    trace_id TEXT,
    
    -- Create indexes for performance
    INDEX idx_ipc_target_status ON ipc_messages(target_app, status),
    INDEX idx_ipc_created_at ON ipc_messages(created_at),
    INDEX idx_ipc_expires_at ON ipc_messages(expires_at)
);

-- IPC message acknowledgments
CREATE TABLE ipc_acknowledgments (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    message_id TEXT NOT NULL,
    recipient_app TEXT NOT NULL,
    acknowledged_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    processing_result TEXT, -- 'success', 'error', 'ignored'
    error_details TEXT,
    
    FOREIGN KEY (message_id) REFERENCES ipc_messages(id) ON DELETE CASCADE,
    UNIQUE(message_id, recipient_app)
);
```

### Application Registry

```sql
-- Registry of all TerraFusion applications
CREATE TABLE applications (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    app_name TEXT UNIQUE NOT NULL,
    display_name TEXT NOT NULL,
    description TEXT,
    version TEXT NOT NULL,
    app_type TEXT NOT NULL, -- 'simple', 'medium', 'complex', 'special'
    port_number INTEGER UNIQUE,
    executable_path TEXT,
    config_path TEXT,
    data_path TEXT,
    
    -- Application status
    is_installed BOOLEAN DEFAULT FALSE,
    is_enabled BOOLEAN DEFAULT TRUE,
    is_running BOOLEAN DEFAULT FALSE,
    health_status TEXT DEFAULT 'unknown', -- 'healthy', 'warning', 'critical', 'unknown'
    last_health_check DATETIME,
    
    -- Application metadata
    dependencies JSON DEFAULT '[]', -- Array of dependent app names
    capabilities JSON DEFAULT '[]', -- Array of capability strings
    resource_requirements JSON DEFAULT '{}', -- Memory, CPU requirements
    
    -- Lifecycle timestamps
    installed_at DATETIME,
    last_started DATETIME,
    last_stopped DATETIME,
    
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Application health monitoring
CREATE TABLE app_health_checks (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    app_id TEXT NOT NULL,
    check_type TEXT NOT NULL, -- 'startup', 'periodic', 'shutdown'
    status TEXT NOT NULL, -- 'pass', 'warn', 'fail'
    response_time_ms INTEGER,
    memory_usage_mb INTEGER,
    cpu_usage_percent REAL,
    error_message TEXT,
    details JSON,
    checked_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (app_id) REFERENCES applications(id) ON DELETE CASCADE,
    INDEX idx_health_app_time ON app_health_checks(app_id, checked_at)
);
```

### Configuration Management

```sql
-- System and application configuration
CREATE TABLE configurations (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    app_name TEXT, -- NULL for system-wide config
    config_key TEXT NOT NULL,
    config_value TEXT NOT NULL, -- JSON string for complex values
    value_type TEXT NOT NULL, -- 'string', 'number', 'boolean', 'json', 'encrypted'
    description TEXT,
    is_encrypted BOOLEAN DEFAULT FALSE,
    is_system_config BOOLEAN DEFAULT FALSE,
    
    -- Configuration metadata
    default_value TEXT,
    validation_rules JSON, -- JSON schema for validation
    requires_restart BOOLEAN DEFAULT FALSE,
    
    -- Change tracking
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_by TEXT,
    
    FOREIGN KEY (updated_by) REFERENCES users(id),
    UNIQUE(app_name, config_key)
);

-- Configuration change history
CREATE TABLE configuration_history (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    config_id TEXT NOT NULL,
    old_value TEXT,
    new_value TEXT NOT NULL,
    changed_by TEXT NOT NULL,
    change_reason TEXT,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (config_id) REFERENCES configurations(id) ON DELETE CASCADE,
    FOREIGN KEY (changed_by) REFERENCES users(id)
);
```

---

## 🏛️ APPLICATION-SPECIFIC SCHEMAS

### TerraAgent (AI Assistant)

```sql
-- AI conversation history
CREATE TABLE terra_agent_conversations (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    user_id TEXT NOT NULL,
    session_id TEXT,
    conversation_title TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    is_archived BOOLEAN DEFAULT FALSE,
    
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Individual messages in conversations
CREATE TABLE terra_agent_messages (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    conversation_id TEXT NOT NULL,
    message_type TEXT NOT NULL, -- 'user', 'assistant', 'system'
    content TEXT NOT NULL,
    metadata JSON, -- Token counts, model info, etc.
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (conversation_id) REFERENCES terra_agent_conversations(id) ON DELETE CASCADE
);

-- AI model and performance metrics
CREATE TABLE terra_agent_metrics (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    model_name TEXT NOT NULL,
    query_type TEXT,
    response_time_ms INTEGER,
    token_count INTEGER,
    confidence_score REAL,
    user_feedback INTEGER, -- 1-5 rating
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

### TerraFlow (Workflow Automation)

```sql
-- Workflow definitions
CREATE TABLE terra_flow_workflows (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    name TEXT UNIQUE NOT NULL,
    description TEXT,
    workflow_definition JSON NOT NULL, -- Workflow steps and configuration
    is_active BOOLEAN DEFAULT TRUE,
    created_by TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (created_by) REFERENCES users(id)
);

-- Workflow execution instances
CREATE TABLE terra_flow_executions (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    workflow_id TEXT NOT NULL,
    triggered_by TEXT NOT NULL,
    trigger_type TEXT NOT NULL, -- 'manual', 'scheduled', 'event'
    status TEXT DEFAULT 'running', -- 'running', 'completed', 'failed', 'cancelled'
    input_data JSON,
    output_data JSON,
    error_message TEXT,
    started_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    completed_at DATETIME,
    
    FOREIGN KEY (workflow_id) REFERENCES terra_flow_workflows(id),
    FOREIGN KEY (triggered_by) REFERENCES users(id)
);

-- Individual workflow step executions
CREATE TABLE terra_flow_step_executions (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    execution_id TEXT NOT NULL,
    step_name TEXT NOT NULL,
    step_type TEXT NOT NULL,
    status TEXT DEFAULT 'pending', -- 'pending', 'running', 'completed', 'failed', 'skipped'
    input_data JSON,
    output_data JSON,
    error_message TEXT,
    started_at DATETIME,
    completed_at DATETIME,
    duration_ms INTEGER,
    
    FOREIGN KEY (execution_id) REFERENCES terra_flow_executions(id) ON DELETE CASCADE
);
```

### CostForge AI (Property Valuation)

```sql
-- Property records for valuation
CREATE TABLE costforge_properties (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    property_id TEXT UNIQUE NOT NULL, -- External property identifier
    address TEXT NOT NULL,
    property_type TEXT NOT NULL, -- 'residential', 'commercial', 'industrial', 'mixed'
    square_footage INTEGER,
    lot_size REAL,
    year_built INTEGER,
    bedrooms INTEGER,
    bathrooms REAL,
    
    -- Geographic data
    latitude REAL,
    longitude REAL,
    census_tract TEXT,
    school_district TEXT,
    
    -- Property characteristics
    construction_type TEXT,
    roof_type TEXT,
    heating_type TEXT,
    foundation_type TEXT,
    garage_type TEXT,
    amenities JSON,
    
    -- Valuation data
    current_assessed_value INTEGER,
    last_sale_price INTEGER,
    last_sale_date DATE,
    
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- AI valuation results
CREATE TABLE costforge_valuations (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    property_id TEXT NOT NULL,
    valuation_type TEXT NOT NULL, -- 'assessment', 'market', 'insurance', 'tax'
    valuation_method TEXT NOT NULL, -- 'ai_model', 'comparable_sales', 'cost_approach', 'income_approach'
    estimated_value INTEGER NOT NULL,
    confidence_score REAL, -- 0.0 to 1.0
    value_range_low INTEGER,
    value_range_high INTEGER,
    
    -- Model information
    model_name TEXT,
    model_version TEXT,
    features_used JSON, -- Array of feature names used in valuation
    comparable_properties JSON, -- Array of comparable property IDs
    
    -- Valuation metadata
    valuation_date DATE NOT NULL,
    valid_until DATE,
    created_by TEXT,
    notes TEXT,
    
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (property_id) REFERENCES costforge_properties(id),
    FOREIGN KEY (created_by) REFERENCES users(id)
);

-- Market trends and analytics
CREATE TABLE costforge_market_trends (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    geographic_area TEXT NOT NULL, -- ZIP, city, county, etc.
    area_type TEXT NOT NULL, -- 'zip', 'city', 'county', 'district'
    property_type TEXT NOT NULL,
    time_period TEXT NOT NULL, -- 'monthly', 'quarterly', 'yearly'
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    
    -- Market metrics
    median_price INTEGER,
    mean_price INTEGER,
    price_per_sqft REAL,
    days_on_market REAL,
    sales_volume INTEGER,
    inventory_levels INTEGER,
    price_trend_percent REAL, -- Percentage change from previous period
    
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    UNIQUE(geographic_area, area_type, property_type, time_period, period_start)
);
```

### GISPRO (GIS Mapping)

```sql
-- GIS map layers
CREATE TABLE gispro_layers (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    name TEXT UNIQUE NOT NULL,
    display_name TEXT NOT NULL,
    description TEXT,
    layer_type TEXT NOT NULL, -- 'vector', 'raster', 'tile', 'wms', 'wfs'
    data_source TEXT NOT NULL, -- File path, URL, or connection string
    coordinate_system TEXT DEFAULT 'EPSG:4326',
    
    -- Layer configuration
    style_configuration JSON, -- Styling rules and symbology
    visibility_rules JSON, -- Zoom levels, filters, etc.
    metadata JSON, -- Layer metadata and attribution
    
    -- Layer status
    is_active BOOLEAN DEFAULT TRUE,
    is_base_layer BOOLEAN DEFAULT FALSE,
    load_order INTEGER DEFAULT 0,
    
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    created_by TEXT,
    
    FOREIGN KEY (created_by) REFERENCES users(id)
);

-- GIS feature data (simplified - actual implementation would use spatial extensions)
CREATE TABLE gispro_features (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    layer_id TEXT NOT NULL,
    feature_type TEXT NOT NULL, -- 'point', 'line', 'polygon'
    geometry TEXT NOT NULL, -- WKT or GeoJSON geometry
    properties JSON, -- Feature attributes
    
    -- Spatial bounds (for indexing without spatial extensions)
    bbox_min_x REAL,
    bbox_min_y REAL,
    bbox_max_x REAL,
    bbox_max_y REAL,
    
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (layer_id) REFERENCES gispro_layers(id) ON DELETE CASCADE
);

-- GIS map projects/sessions
CREATE TABLE gispro_projects (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    name TEXT NOT NULL,
    description TEXT,
    owner_id TEXT NOT NULL,
    
    -- Map configuration
    center_x REAL NOT NULL,
    center_y REAL NOT NULL,
    zoom_level REAL NOT NULL,
    active_layers JSON, -- Array of layer IDs
    layer_order JSON, -- Display order of layers
    
    -- Project sharing
    is_public BOOLEAN DEFAULT FALSE,
    shared_with JSON, -- Array of user IDs with access
    
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (owner_id) REFERENCES users(id)
);
```

---

## 🔒 SECURITY AND ENCRYPTION

### Database Encryption

```sql
-- Enable SQLCipher encryption (executed at database creation)
PRAGMA key = 'encryption_key_from_secure_storage';
PRAGMA cipher_page_size = 4096;
PRAGMA kdf_iter = 64000;
PRAGMA cipher_hmac_algorithm = HMAC_SHA512;
PRAGMA cipher_kdf_algorithm = PBKDF2_HMAC_SHA512;
```

### Audit Trail

```sql
-- Comprehensive audit log for all database changes
CREATE TABLE audit_logs (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    table_name TEXT NOT NULL,
    record_id TEXT NOT NULL,
    operation TEXT NOT NULL, -- 'INSERT', 'UPDATE', 'DELETE'
    user_id TEXT,
    session_id TEXT,
    
    -- Change details
    old_values JSON, -- Before values for UPDATE/DELETE
    new_values JSON, -- After values for INSERT/UPDATE
    changed_fields JSON, -- Array of field names that changed
    
    -- Context
    app_name TEXT,
    ip_address TEXT,
    user_agent TEXT,
    
    -- Timestamp
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    -- Integrity
    checksum TEXT, -- SHA-256 hash of record for integrity verification
    
    FOREIGN KEY (user_id) REFERENCES users(id),
    INDEX idx_audit_table_record ON audit_logs(table_name, record_id),
    INDEX idx_audit_timestamp ON audit_logs(timestamp),
    INDEX idx_audit_user ON audit_logs(user_id)
);
```

---

## 🚀 PERFORMANCE OPTIMIZATION

### Indexes for Performance

```sql
-- Critical indexes for query performance
CREATE INDEX idx_users_username ON users(username);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_active ON users(is_active);

CREATE INDEX idx_sessions_user_active ON user_sessions(user_id, is_active);
CREATE INDEX idx_sessions_token ON user_sessions(session_token);
CREATE INDEX idx_sessions_expires ON user_sessions(expires_at);

CREATE INDEX idx_ipc_status_created ON ipc_messages(status, created_at);
CREATE INDEX idx_ipc_target_priority ON ipc_messages(target_app, priority, created_at);

CREATE INDEX idx_apps_running ON applications(is_running, is_enabled);
CREATE INDEX idx_apps_health ON applications(health_status, last_health_check);

CREATE INDEX idx_config_app_key ON configurations(app_name, config_key);
```

### Database Maintenance Procedures

```sql
-- Automatic cleanup procedures (to be run by maintenance tasks)

-- Clean up expired sessions
DELETE FROM user_sessions 
WHERE expires_at < datetime('now', '-1 day') 
   OR (is_active = FALSE AND last_activity < datetime('now', '-7 days'));

-- Clean up processed IPC messages
DELETE FROM ipc_messages 
WHERE status IN ('processed', 'expired') 
  AND created_at < datetime('now', '-1 day');

-- Clean up old audit logs (retain for 1 year)
DELETE FROM audit_logs 
WHERE timestamp < datetime('now', '-1 year');

-- Clean up old health check records (retain for 30 days)
DELETE FROM app_health_checks 
WHERE checked_at < datetime('now', '-30 days');

-- Vacuum databases for optimal performance
VACUUM;
PRAGMA optimize;
```

---

## 📊 DATABASE MONITORING

### Performance Metrics Collection

```sql
-- Database performance metrics
CREATE TABLE db_performance_metrics (
    id TEXT PRIMARY KEY DEFAULT (hex(randomblob(16))),
    metric_name TEXT NOT NULL,
    metric_value REAL NOT NULL,
    measurement_unit TEXT, -- 'ms', 'mb', 'count', 'percent'
    app_name TEXT,
    table_name TEXT,
    query_type TEXT, -- 'SELECT', 'INSERT', 'UPDATE', 'DELETE'
    
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    INDEX idx_metrics_name_time ON db_performance_metrics(metric_name, timestamp),
    INDEX idx_metrics_app_time ON db_performance_metrics(app_name, timestamp)
);
```

---

## 🏆 CHAMPIONSHIP DATABASE STANDARDS

### Performance Targets

- **Query Response Time**: <10ms for 95% of queries
- **Database Startup**: <500ms for all databases
- **Concurrent Users**: Support for 100+ simultaneous users
- **Data Integrity**: 100% ACID compliance with encryption

### Maintenance Schedule

- **Daily**: Cleanup expired sessions and processed messages
- **Weekly**: Performance metric analysis and optimization
- **Monthly**: Full database integrity checks and index optimization
- **Quarterly**: Schema evolution and security audit

---

**"Data is the foundation of government excellence. Our database architecture ensures it's secure, fast, and reliable."**

*This database schema provides the robust foundation for all TerraFusion applications while maintaining championship-level performance and government-grade security.*