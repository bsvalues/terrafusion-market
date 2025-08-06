# TerraFusion Tauri API Reference

## Overview

This document provides comprehensive API reference for the TerraFusion Tauri Master Workspace, including shared services, IPC communication, and application-specific commands following championship-level documentation standards.

## Core Tauri Commands

### Application Lifecycle

#### `get_app_version`
Returns the current application version.

```rust
#[tauri::command]
pub fn get_app_version() -> String
```

**Returns:** `String` - The application version from Cargo.toml

**Example:**
```javascript
import { invoke } from '@tauri-apps/api/tauri';

const version = await invoke('get_app_version');
console.log(`App version: ${version}`);
```

#### `get_app_info`
Returns comprehensive application information.

```rust
#[tauri::command]
pub fn get_app_info() -> AppInfo

#[derive(Serialize)]
pub struct AppInfo {
    pub name: String,
    pub version: String,
    pub description: String,
    pub authors: Vec<String>,
    pub build_date: String,
    pub commit_hash: Option<String>,
}
```

**Example:**
```javascript
const appInfo = await invoke('get_app_info');
console.log(`Running ${appInfo.name} v${appInfo.version}`);
```

### Data Management

#### `save_data`
Saves application data to the local database.

```rust
#[tauri::command]
pub async fn save_data(key: String, value: serde_json::Value) -> Result<String, String>
```

**Parameters:**
- `key: String` - Unique identifier for the data
- `value: serde_json::Value` - JSON serializable data

**Returns:** `Result<String, String>` - Success message or error

**Example:**
```javascript
const userData = {
  name: 'John Doe',
  email: 'john@example.com',
  preferences: { theme: 'dark', notifications: true }
};

try {
  const result = await invoke('save_data', {
    key: 'user_profile',
    value: userData
  });
  console.log(result); // "Data saved successfully"
} catch (error) {
  console.error('Save failed:', error);
}
```

#### `load_data`
Loads application data from the local database.

```rust
#[tauri::command]
pub async fn load_data(key: String) -> Result<serde_json::Value, String>
```

**Parameters:**
- `key: String` - Unique identifier for the data

**Returns:** `Result<serde_json::Value, String>` - The stored data or error

**Example:**
```javascript
try {
  const userData = await invoke('load_data', { key: 'user_profile' });
  if (userData) {
    console.log('User name:', userData.name);
  }
} catch (error) {
  console.error('Load failed:', error);
}
```

#### `delete_data`
Deletes data from the local database.

```rust
#[tauri::command]
pub async fn delete_data(key: String) -> Result<String, String>
```

**Example:**
```javascript
await invoke('delete_data', { key: 'user_profile' });
```

#### `list_data_keys`
Lists all available data keys.

```rust
#[tauri::command]
pub async fn list_data_keys() -> Result<Vec<String>, String>
```

**Example:**
```javascript
const keys = await invoke('list_data_keys');
console.log('Available data keys:', keys);
```

### File System Operations

#### `read_file_contents`
Reads the contents of a file.

```rust
#[tauri::command]
pub async fn read_file_contents(file_path: String) -> Result<String, String>
```

**Parameters:**
- `file_path: String` - Path to the file to read

**Security:** File path must be within the allowed scope defined in tauri.conf.json

**Example:**
```javascript
try {
  const contents = await invoke('read_file_contents', {
    filePath: 'documents/report.txt'
  });
  console.log('File contents:', contents);
} catch (error) {
  console.error('Failed to read file:', error);
}
```

#### `write_file_contents`
Writes content to a file.

```rust
#[tauri::command]
pub async fn write_file_contents(
    file_path: String, 
    contents: String
) -> Result<String, String>
```

**Example:**
```javascript
await invoke('write_file_contents', {
  filePath: 'documents/output.txt',
  contents: 'Hello, World!'
});
```

#### `create_directory`
Creates a directory and all parent directories.

```rust
#[tauri::command]
pub async fn create_directory(dir_path: String) -> Result<String, String>
```

#### `list_directory`
Lists contents of a directory.

```rust
#[tauri::command]
pub async fn list_directory(dir_path: String) -> Result<Vec<FileInfo>, String>

#[derive(Serialize)]
pub struct FileInfo {
    pub name: String,
    pub is_directory: bool,
    pub size: Option<u64>,
    pub modified: Option<String>,
}
```

### Database Operations

#### `execute_query`
Executes a SQL query against the application database.

```rust
#[tauri::command]
pub async fn execute_query(
    query: String, 
    params: Vec<serde_json::Value>
) -> Result<Vec<serde_json::Value>, String>
```

**Security Note:** Only SELECT queries are allowed. Use specific commands for modifications.

**Example:**
```javascript
const results = await invoke('execute_query', {
  query: 'SELECT * FROM users WHERE active = ?',
  params: [true]
});
```

#### `get_database_schema`
Returns the current database schema.

```rust
#[tauri::command]
pub async fn get_database_schema() -> Result<Vec<TableSchema>, String>

#[derive(Serialize)]
pub struct TableSchema {
    pub name: String,
    pub columns: Vec<ColumnInfo>,
}

#[derive(Serialize)]
pub struct ColumnInfo {
    pub name: String,
    pub data_type: String,
    pub nullable: bool,
    pub primary_key: bool,
}
```

## IPC Communication API

### Message Broadcasting

#### `broadcast_message`
Broadcasts a message to all listening applications.

```rust
#[tauri::command]
pub async fn broadcast_message(
    message_type: String,
    payload: serde_json::Value
) -> Result<String, String>
```

**Example:**
```javascript
// Broadcast property selection to all apps
await invoke('broadcast_message', {
  messageType: 'property_selected',
  payload: {
    propertyId: 'PROP-12345',
    address: '123 Main St',
    coordinates: { lat: 40.7128, lng: -74.0060 }
  }
});
```

#### `send_targeted_message`
Sends a message to a specific application.

```rust
#[tauri::command]
pub async fn send_targeted_message(
    target_app: String,
    message_type: String,
    payload: serde_json::Value
) -> Result<String, String>
```

**Example:**
```javascript
// Send data specifically to TerraInsight
await invoke('send_targeted_message', {
  targetApp: 'terra-insight',
  messageType: 'analyze_property',
  payload: { propertyId: 'PROP-12345' }
});
```

#### `subscribe_to_messages`
Subscribes to specific message types.

```rust
#[tauri::command]
pub async fn subscribe_to_messages(
    message_types: Vec<String>
) -> Result<String, String>
```

**Example:**
```javascript
// Subscribe to property and user events
await invoke('subscribe_to_messages', {
  messageTypes: ['property_selected', 'user_authenticated', 'data_updated']
});

// Listen for incoming messages
import { listen } from '@tauri-apps/api/event';

const unlisten = await listen('ipc_message', (event) => {
  const { messageType, payload, sourceApp } = event.payload;
  console.log(`Received ${messageType} from ${sourceApp}:`, payload);
  
  // Handle message based on type
  switch (messageType) {
    case 'property_selected':
      handlePropertySelection(payload);
      break;
    case 'user_authenticated':
      handleUserAuthentication(payload);
      break;
  }
});
```

### Authentication & Security

#### `authenticate_user`
Authenticates a user and stores credentials securely.

```rust
#[tauri::command]
pub async fn authenticate_user(
    username: String,
    password: String
) -> Result<AuthResult, String>

#[derive(Serialize)]
pub struct AuthResult {
    pub success: bool,
    pub user_id: Option<String>,
    pub display_name: Option<String>,
    pub permissions: Vec<String>,
    pub token: Option<String>,
}
```

**Example:**
```javascript
try {
  const authResult = await invoke('authenticate_user', {
    username: 'john.doe@terrafusion.com',
    password: 'secure_password'
  });
  
  if (authResult.success) {
    console.log(`Welcome, ${authResult.display_name}!`);
    // Store authentication state
    setUser({
      id: authResult.user_id,
      name: authResult.display_name,
      permissions: authResult.permissions
    });
  }
} catch (error) {
  console.error('Authentication failed:', error);
}
```

#### `logout_user`
Logs out the current user and clears credentials.

```rust
#[tauri::command]
pub async fn logout_user() -> Result<String, String>
```

#### `get_current_user`
Returns information about the currently authenticated user.

```rust
#[tauri::command]
pub async fn get_current_user() -> Result<Option<UserInfo>, String>

#[derive(Serialize)]
pub struct UserInfo {
    pub id: String,
    pub username: String,
    pub display_name: String,
    pub email: String,
    pub permissions: Vec<String>,
    pub last_login: String,
}
```

## Shared Service APIs

### Notification Service

#### `show_notification`
Displays a native system notification.

```rust
#[tauri::command]
pub async fn show_notification(
    title: String,
    body: String,
    icon: Option<String>
) -> Result<String, String>
```

**Example:**
```javascript
await invoke('show_notification', {
  title: 'Task Completed',
  body: 'Property analysis has finished successfully.',
  icon: 'success.png'
});
```

#### `show_toast`
Shows an in-app toast notification.

```rust
#[tauri::command]
pub async fn show_toast(
    message: String,
    toast_type: String, // "info", "success", "warning", "error"
    duration: Option<u32> // milliseconds
) -> Result<String, String>
```

### Configuration Service

#### `get_app_config`
Retrieves application configuration.

```rust
#[tauri::command]
pub async fn get_app_config() -> Result<AppConfig, String>

#[derive(Serialize, Deserialize)]
pub struct AppConfig {
    pub theme: String,
    pub language: String,
    pub auto_save: bool,
    pub notification_settings: NotificationSettings,
    pub performance_settings: PerformanceSettings,
}
```

#### `update_app_config`
Updates application configuration.

```rust
#[tauri::command]
pub async fn update_app_config(config: AppConfig) -> Result<String, String>
```

#### `reset_app_config`
Resets configuration to defaults.

```rust
#[tauri::command]
pub async fn reset_app_config() -> Result<AppConfig, String>
```

### Performance Monitoring

#### `get_performance_metrics`
Returns current performance metrics.

```rust
#[tauri::command]
pub async fn get_performance_metrics() -> Result<PerformanceMetrics, String>

#[derive(Serialize)]
pub struct PerformanceMetrics {
    pub memory_usage_mb: f64,
    pub cpu_usage_percent: f64,
    pub startup_time_ms: u64,
    pub database_query_count: u64,
    pub average_response_time_ms: f64,
    pub error_count: u64,
}
```

#### `start_performance_monitoring`
Begins collecting performance metrics.

```rust
#[tauri::command]
pub async fn start_performance_monitoring(
    interval_ms: u64
) -> Result<String, String>
```

#### `export_performance_report`
Exports performance data to a file.

```rust
#[tauri::command]
pub async fn export_performance_report(
    file_path: String,
    format: String // "json", "csv", "html"
) -> Result<String, String>
```

## Error Handling

### Standard Error Types

All Tauri commands follow consistent error handling patterns:

```rust
#[derive(Debug, thiserror::Error)]
pub enum TerraFusionError {
    #[error("Database error: {0}")]
    Database(#[from] sqlx::Error),
    
    #[error("IO error: {0}")]
    Io(#[from] std::io::Error),
    
    #[error("Serialization error: {0}")]
    Serialization(#[from] serde_json::Error),
    
    #[error("Authentication error: {message}")]
    Authentication { message: String },
    
    #[error("Permission denied: {resource}")]
    PermissionDenied { resource: String },
    
    #[error("Validation error: {field} - {message}")]
    Validation { field: String, message: String },
    
    #[error("Not found: {resource}")]
    NotFound { resource: String },
}
```

### Error Response Format

Errors are returned as strings with structured information:

```javascript
try {
  await invoke('some_command', { param: 'value' });
} catch (error) {
  // Error format: "ErrorType: description"
  console.error('Command failed:', error);
  
  // Parse error type
  const [errorType, ...messageParts] = error.split(': ');
  const message = messageParts.join(': ');
  
  switch (errorType) {
    case 'ValidationError':
      showValidationError(message);
      break;
    case 'PermissionDenied':
      showPermissionError(message);
      break;
    default:
      showGenericError(message);
  }
}
```

## Event System

### Application Events

Applications can emit and listen to custom events:

```rust
// Emit an event
use tauri::{Manager, Window};

#[tauri::command]
pub async fn trigger_event(
    window: Window,
    event_name: String,
    payload: serde_json::Value
) -> Result<(), String> {
    window.emit(&event_name, payload)
        .map_err(|e| e.to_string())?;
    Ok(())
}
```

```javascript
// Listen for events
import { listen } from '@tauri-apps/api/event';

const unlisten = await listen('data-updated', (event) => {
  console.log('Data updated:', event.payload);
  // Refresh UI with new data
  refreshData();
});

// Emit events
import { emit } from '@tauri-apps/api/event';

await emit('user-action', {
  action: 'property_selected',
  data: { propertyId: 'PROP-12345' }
});
```

### System Events

Listen to system-level events:

```javascript
import { listen } from '@tauri-apps/api/event';

// Window events
await listen('tauri://window-resized', (event) => {
  console.log('Window resized:', event.payload);
});

await listen('tauri://focus', () => {
  console.log('Window focused');
});

await listen('tauri://blur', () => {
  console.log('Window lost focus');
});

// Application events
await listen('tauri://close-requested', async () => {
  const confirmed = await confirm('Are you sure you want to exit?');
  if (!confirmed) {
    // Prevent close
    return false;
  }
});
```

## Best Practices

### 1. Error Handling
Always handle errors gracefully and provide meaningful feedback:

```javascript
async function safeInvoke(command, params = {}) {
  try {
    return await invoke(command, params);
  } catch (error) {
    console.error(`Command ${command} failed:`, error);
    
    // Show user-friendly error message
    await invoke('show_toast', {
      message: 'An error occurred. Please try again.',
      toastType: 'error'
    });
    
    // Report error for monitoring
    await invoke('log_error', {
      command,
      error: error.toString(),
      timestamp: new Date().toISOString()
    });
    
    throw error;
  }
}
```

### 2. Performance Optimization
Use efficient data structures and minimize command calls:

```javascript
// Bad: Multiple individual calls
for (const item of items) {
  await invoke('process_item', { item });
}

// Good: Batch processing
await invoke('process_items', { items });
```

### 3. Security Considerations
- Always validate input data
- Use parameterized queries
- Implement proper authentication
- Follow principle of least privilege

```rust
#[tauri::command]
pub async fn secure_command(
    user_id: String,
    data: InputData
) -> Result<OutputData, String> {
    // Validate user permissions
    if !has_permission(&user_id, "required_permission") {
        return Err("Permission denied".to_string());
    }
    
    // Validate input data
    data.validate()
        .map_err(|e| format!("Validation error: {}", e))?;
    
    // Process securely
    process_data(data).await
}
```

### 4. Logging and Monitoring
Implement comprehensive logging for debugging and monitoring:

```rust
use tracing::{info, warn, error, instrument};

#[instrument]
#[tauri::command]
pub async fn monitored_command(param: String) -> Result<String, String> {
    info!("Processing command with param: {}", param);
    
    match process_data(param).await {
        Ok(result) => {
            info!("Command completed successfully");
            Ok(result)
        }
        Err(e) => {
            error!("Command failed: {}", e);
            Err(e.to_string())
        }
    }
}
```

This API reference provides the foundation for building championship-level TerraFusion desktop applications with consistent, reliable, and high-performance interfaces.