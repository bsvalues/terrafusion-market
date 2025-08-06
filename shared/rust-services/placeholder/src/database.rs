//! Memory-safe database operations with connection pooling
//! 
//! Tesla-grade database layer - NO UNSAFE GLOBAL STATE

use crate::{Result, TerraFusionError, MetricsCollector};
use sqlx::{
    sqlite::{SqlitePool, SqlitePoolOptions, SqliteConnectOptions},
    Row, Executor,
};
use std::sync::Arc;
use std::time::Duration;
use tokio::sync::RwLock;
use tracing::{info, warn, error, debug};

/// Database error types for precise error handling
#[derive(thiserror::Error, Debug)]
pub enum DatabaseError {
    #[error("Connection pool exhausted - max connections: {max_connections}")]
    PoolExhausted { max_connections: u32 },
    
    #[error("Query timeout after {timeout_ms}ms: {query}")]
    QueryTimeout { query: String, timeout_ms: u64 },
    
    #[error("Transaction failed: {reason}")]
    TransactionFailed { reason: String },
    
    #[error("Schema migration failed: {version} -> {target_version}")]
    MigrationFailed { version: u32, target_version: u32 },
    
    #[error("Database connection failed: {reason}")]
    ConnectionFailed { reason: String },
    
    #[error("Query execution failed: {query} - {reason}")]
    QueryFailed { query: String, reason: String },
}

/// Memory-safe database manager with connection pooling
pub struct DatabaseManager {
    /// Connection pool - no global state, memory safe
    pool: SqlitePool,
    /// Metrics collector for performance monitoring
    metrics: Arc<MetricsCollector>,
    /// Database configuration
    config: DatabaseConfig,
    /// Connection health tracking
    health_status: RwLock<bool>,
}

#[derive(Debug, Clone)]
pub struct DatabaseConfig {
    pub max_connections: u32,
    pub min_connections: u32,
    pub connection_timeout: Duration,
    pub idle_timeout: Duration,
    pub max_lifetime: Duration,
    pub query_timeout: Duration,
    pub enable_wal: bool,
    pub enable_foreign_keys: bool,
}

impl Default for DatabaseConfig {
    fn default() -> Self {
        Self {
            max_connections: 10,     // Tesla standard: conservative but scalable
            min_connections: 2,      // Always keep minimum connections ready
            connection_timeout: Duration::from_secs(30),
            idle_timeout: Duration::from_secs(600),   // 10 minutes
            max_lifetime: Duration::from_secs(1800),  // 30 minutes
            query_timeout: Duration::from_millis(10), // Tesla standard: 10ms max
            enable_wal: true,        // Write-Ahead Logging for performance
            enable_foreign_keys: true, // Data integrity
        }
    }
}

impl DatabaseManager {
    /// Initialize database manager with Tesla-grade configuration
    pub async fn new() -> Result<Self> {
        Self::with_config(DatabaseConfig::default()).await
    }
    
    /// Initialize with custom configuration
    pub async fn with_config(config: DatabaseConfig) -> Result<Self> {
        let metrics = Arc::new(MetricsCollector::new());
        let _timer = metrics.start_timer("database.initialize");
        
        info!("Initializing database with Tesla-grade configuration");
        
        // Create app data directory
        let app_data_dir = dirs::data_dir()
            .ok_or_else(|| TerraFusionError::Configuration {
                message: "Failed to get system data directory".to_string(),
            })?
            .join("TerraFusion");
        
        tokio::fs::create_dir_all(&app_data_dir).await?;
        
        let db_path = app_data_dir.join("terrafusion.db");
        debug!("Database path: {}", db_path.display());
        
        // Configure SQLite connection options
        let mut connect_options = SqliteConnectOptions::new()
            .filename(&db_path)
            .create_if_missing(true);
        
        if config.enable_wal {
            connect_options = connect_options.journal_mode(sqlx::sqlite::SqliteJournalMode::Wal);
        }
        
        if config.enable_foreign_keys {
            connect_options = connect_options.foreign_keys(true);
        }
        
        // Configure connection pool with Tesla standards
        let pool = SqlitePoolOptions::new()
            .max_connections(config.max_connections)
            .min_connections(config.min_connections)
            .acquire_timeout(config.connection_timeout)
            .idle_timeout(config.idle_timeout)
            .max_lifetime(config.max_lifetime)
            .connect_with(connect_options)
            .await
            .map_err(|e| TerraFusionError::database_with_source(
                "Failed to create connection pool",
                Box::new(e)
            ))?;
        
        let manager = Self {
            pool,
            metrics,
            config,
            health_status: RwLock::new(true),
        };
        
        // Initialize database schema
        manager.initialize_schema().await?;
        
        info!("Database initialized successfully with {} max connections", 
              manager.config.max_connections);
        
        Ok(manager)
    }
    
    /// Initialize database schema with versioning
    async fn initialize_schema(&self) -> Result<()> {
        let _timer = self.metrics.start_timer("database.schema_init");
        
        // Create schema version table
        sqlx::query(
            r#"
            CREATE TABLE IF NOT EXISTS schema_version (
                version INTEGER PRIMARY KEY,
                applied_at DATETIME DEFAULT CURRENT_TIMESTAMP
            )
            "#
        )
        .execute(&self.pool)
        .await?;
        
        // Create core application data table
        sqlx::query(
            r#"
            CREATE TABLE IF NOT EXISTS app_data (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                app_id TEXT NOT NULL,
                key TEXT NOT NULL,
                value TEXT NOT NULL,
                created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
                updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
                UNIQUE(app_id, key)
            )
            "#
        )
        .execute(&self.pool)
        .await?;
        
        // Create workflow execution table
        sqlx::query(
            r#"
            CREATE TABLE IF NOT EXISTS workflows (
                id TEXT PRIMARY KEY,
                app_id TEXT NOT NULL,
                name TEXT NOT NULL,
                status TEXT NOT NULL,
                input_data TEXT,
                output_data TEXT,
                error_message TEXT,
                created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
                updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
                completed_at DATETIME
            )
            "#
        )
        .execute(&self.pool)
        .await?;
        
        // Create audit results table
        sqlx::query(
            r#"
            CREATE TABLE IF NOT EXISTS audits (
                id TEXT PRIMARY KEY,
                url TEXT NOT NULL,
                status TEXT NOT NULL,
                score INTEGER NOT NULL,
                issues TEXT, -- JSON array
                created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
                completed_at DATETIME
            )
            "#
        )
        .execute(&self.pool)
        .await?;
        
        // Create performance metrics table
        sqlx::query(
            r#"
            CREATE TABLE IF NOT EXISTS performance_metrics (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                operation TEXT NOT NULL,
                duration_ms REAL NOT NULL,
                memory_usage_bytes INTEGER,
                cpu_usage_percent REAL,
                timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
                INDEX idx_operation_timestamp (operation, timestamp)
            )
            "#
        )
        .execute(&self.pool)
        .await?;
        
        // Set current schema version
        sqlx::query("INSERT OR REPLACE INTO schema_version (version) VALUES (1)")
            .execute(&self.pool)
            .await?;
        
        info!("Database schema initialized to version 1");
        Ok(())
    }
    
    /// Execute query with automatic timeout and metrics
    pub async fn execute_query<T>(&self, query: &str, params: T) -> Result<sqlx::sqlite::SqliteQueryResult>
    where
        T: Send + for<'q> sqlx::Encode<'q, sqlx::Sqlite> + for<'q> sqlx::IntoArguments<'q, sqlx::Sqlite>,
    {
        let _timer = self.metrics.start_timer("database.query");
        
        debug!("Executing query: {}", query);
        
        let result = tokio::time::timeout(
            self.config.query_timeout,
            sqlx::query(query).bind_all(params).execute(&self.pool)
        )
        .await
        .map_err(|_| DatabaseError::QueryTimeout {
            query: query.to_string(),
            timeout_ms: self.config.query_timeout.as_millis() as u64,
        })?
        .map_err(|e| DatabaseError::QueryFailed {
            query: query.to_string(),
            reason: e.to_string(),
        })?;
        
        self.metrics.increment_counter("database_queries_total");
        
        Ok(result)
    }
    
    /// Fetch single row with timeout
    pub async fn fetch_one(&self, query: &str) -> Result<sqlx::sqlite::SqliteRow> {
        let _timer = self.metrics.start_timer("database.fetch_one");
        
        let result = tokio::time::timeout(
            self.config.query_timeout,
            sqlx::query(query).fetch_one(&self.pool)
        )
        .await
        .map_err(|_| DatabaseError::QueryTimeout {
            query: query.to_string(),
            timeout_ms: self.config.query_timeout.as_millis() as u64,
        })?
        .map_err(|e| DatabaseError::QueryFailed {
            query: query.to_string(),
            reason: e.to_string(),
        })?;
        
        Ok(result)
    }
    
    /// Fetch multiple rows with timeout
    pub async fn fetch_all(&self, query: &str) -> Result<Vec<sqlx::sqlite::SqliteRow>> {
        let _timer = self.metrics.start_timer("database.fetch_all");
        
        let result = tokio::time::timeout(
            self.config.query_timeout,
            sqlx::query(query).fetch_all(&self.pool)
        )
        .await
        .map_err(|_| DatabaseError::QueryTimeout {
            query: query.to_string(),
            timeout_ms: self.config.query_timeout.as_millis() as u64,
        })?
        .map_err(|e| DatabaseError::QueryFailed {
            query: query.to_string(),
            reason: e.to_string(),
        })?;
        
        Ok(result)
    }
    
    /// Execute transaction with automatic rollback on error
    pub async fn execute_transaction<F, R>(&self, transaction_fn: F) -> Result<R>
    where
        F: FnOnce(&mut sqlx::Transaction<'_, sqlx::Sqlite>) -> std::pin::Pin<Box<dyn std::future::Future<Output = Result<R>> + Send + '_>> + Send,
        R: Send,
    {
        let _timer = self.metrics.start_timer("database.transaction");
        
        let mut tx = self.pool.begin().await
            .map_err(|e| DatabaseError::TransactionFailed {
                reason: format!("Failed to begin transaction: {}", e),
            })?;
        
        match transaction_fn(&mut tx).await {
            Ok(result) => {
                tx.commit().await
                    .map_err(|e| DatabaseError::TransactionFailed {
                        reason: format!("Failed to commit transaction: {}", e),
                    })?;
                
                self.metrics.increment_counter("database_transactions_committed");
                Ok(result)
            }
            Err(e) => {
                if let Err(rollback_err) = tx.rollback().await {
                    error!("Failed to rollback transaction: {}", rollback_err);
                }
                
                self.metrics.increment_counter("database_transactions_rolled_back");
                Err(e)
            }
        }
    }
    
    /// Health check - ensure database is operational
    pub async fn health_check(&self) -> Result<()> {
        let _timer = self.metrics.start_timer("database.health_check");
        
        match sqlx::query("SELECT 1").fetch_one(&self.pool).await {
            Ok(_) => {
                *self.health_status.write().await = true;
                self.metrics.update_gauge("database_health", 1.0);
                Ok(())
            }
            Err(e) => {
                *self.health_status.write().await = false;
                self.metrics.update_gauge("database_health", 0.0);
                self.metrics.record_error("health_check_failed", "database");
                
                Err(TerraFusionError::database_with_source(
                    "Database health check failed",
                    Box::new(e)
                ))
            }
        }
    }
    
    /// Get connection pool statistics
    pub fn pool_stats(&self) -> PoolStats {
        PoolStats {
            max_connections: self.config.max_connections,
            active_connections: self.pool.num_idle() as u32, // This is an approximation
            idle_connections: self.pool.num_idle() as u32,
        }
    }
    
    /// Save application data with automatic upsert
    pub async fn save_app_data(&self, app_id: &str, key: &str, value: &serde_json::Value) -> Result<()> {
        let _timer = self.metrics.start_timer("database.save_app_data");
        
        let value_str = serde_json::to_string(value)?;
        
        sqlx::query(
            r#"
            INSERT INTO app_data (app_id, key, value, updated_at)
            VALUES (?, ?, ?, CURRENT_TIMESTAMP)
            ON CONFLICT(app_id, key) DO UPDATE SET
                value = excluded.value,
                updated_at = CURRENT_TIMESTAMP
            "#
        )
        .bind(app_id)
        .bind(key)
        .bind(value_str)
        .execute(&self.pool)
        .await?;
        
        Ok(())
    }
    
    /// Load application data
    pub async fn load_app_data(&self, app_id: &str, key: &str) -> Result<Option<serde_json::Value>> {
        let _timer = self.metrics.start_timer("database.load_app_data");
        
        let row = sqlx::query(
            "SELECT value FROM app_data WHERE app_id = ? AND key = ?"
        )
        .bind(app_id)
        .bind(key)
        .fetch_optional(&self.pool)
        .await?;
        
        match row {
            Some(row) => {
                let value_str: String = row.get("value");
                let value: serde_json::Value = serde_json::from_str(&value_str)?;
                Ok(Some(value))
            }
            None => Ok(None),
        }
    }
}

#[derive(Debug, Clone)]
pub struct PoolStats {
    pub max_connections: u32,
    pub active_connections: u32,
    pub idle_connections: u32,
}

// Convert database errors to TerraFusion errors
impl From<DatabaseError> for TerraFusionError {
    fn from(err: DatabaseError) -> Self {
        TerraFusionError::Database {
            message: err.to_string(),
            source: Some(Box::new(err)),
        }
    }
}