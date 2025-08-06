//! Real-time compliance engine for web audit processing
//! 
//! Tesla-grade compliance checking with concurrent audit execution

use crate::{
    Result, TerraFusionError, MetricsCollector, DatabaseManager, MessageBus,
    AuditId, AuditStatus, AppId, Message
};
use dashmap::DashMap;
use serde::{Deserialize, Serialize};
use std::sync::Arc;
use tokio::sync::{RwLock, Semaphore};
use tokio::time::{timeout, Duration};
use tracing::{info, warn, error, debug};

/// Real-time compliance engine with concurrent audit processing
pub struct ComplianceEngine {
    /// Active audit registry
    audits: DashMap<AuditId, Arc<RwLock<AuditExecution>>>,
    /// Compliance rule registry
    rule_registry: DashMap<String, Arc<dyn ComplianceRule>>,
    /// Execution semaphore for concurrency control
    execution_semaphore: Arc<Semaphore>,
    /// Database for persistence
    database: Arc<DatabaseManager>,
    /// Message bus for notifications
    message_bus: Arc<MessageBus>,
    /// Metrics collector
    metrics: Arc<MetricsCollector>,
    /// Engine configuration
    config: ComplianceEngineConfig,
}

#[derive(Debug, Clone)]
pub struct ComplianceEngineConfig {
    /// Maximum concurrent audit executions
    pub max_concurrent_audits: usize,
    /// Maximum rules per audit
    pub max_rules_per_audit: usize,
    /// Default audit timeout
    pub default_audit_timeout: Duration,
    /// Default rule timeout
    pub default_rule_timeout: Duration,
    /// Enable audit persistence
    pub enable_persistence: bool,
    /// Enable audit notifications
    pub enable_notifications: bool,
    /// Parallel rule execution
    pub parallel_rules: bool,
    /// HTTP client configuration
    pub http_config: HttpConfig,
}

#[derive(Debug, Clone)]
pub struct HttpConfig {
    pub timeout: Duration,
    pub max_redirects: u32,
    pub user_agent: String,
    pub follow_redirects: bool,
}

impl Default for ComplianceEngineConfig {
    fn default() -> Self {
        Self {
            max_concurrent_audits: 50, // Tesla standard: high concurrency
            max_rules_per_audit: 100,
            default_audit_timeout: Duration::from_secs(300), // 5 minutes
            default_rule_timeout: Duration::from_secs(10),
            enable_persistence: true,
            enable_notifications: true,
            parallel_rules: true,
            http_config: HttpConfig {
                timeout: Duration::from_secs(30),
                max_redirects: 5,
                user_agent: "TerraFusion-ComplianceEngine/1.0".to_string(),
                follow_redirects: true,
            },
        }
    }
}

/// Audit configuration with compliance rules
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AuditConfiguration {
    pub id: AuditId,
    pub name: String,
    pub description: String,
    pub target_url: String,
    pub rules: Vec<String>, // Rule IDs to execute
    pub timeout: Option<Duration>,
    pub parallel_execution: bool,
    pub severity_threshold: ComplianceSeverity,
    pub tags: Vec<String>,
}

/// Active audit execution context
pub struct AuditExecution {
    pub config: AuditConfiguration,
    pub status: AuditStatus,
    pub results: DashMap<String, ComplianceResult>,
    pub started_at: chrono::DateTime<chrono::Utc>,
    pub completed_at: Option<chrono::DateTime<chrono::Utc>>,
    pub current_rule: Option<String>,
    pub error_message: Option<String>,
    pub metadata: AuditMetadata,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AuditMetadata {
    pub user_agent: String,
    pub ip_address: Option<String>,
    pub response_time_ms: Option<u64>,
    pub content_length: Option<u64>,
    pub http_status: Option<u16>,
    pub ssl_info: Option<SslInfo>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SslInfo {
    pub enabled: bool,
    pub version: Option<String>,
    pub certificate_valid: bool,
    pub certificate_expiry: Option<chrono::DateTime<chrono::Utc>>,
    pub certificate_issuer: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ComplianceResult {
    pub rule_id: String,
    pub rule_name: String,
    pub status: ComplianceStatus,
    pub severity: ComplianceSeverity,
    pub message: String,
    pub evidence: Option<serde_json::Value>,
    pub recommendation: Option<String>,
    pub started_at: chrono::DateTime<chrono::Utc>,
    pub completed_at: Option<chrono::DateTime<chrono::Utc>>,
    pub duration_ms: Option<u64>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum ComplianceStatus {
    Pass,
    Fail,
    Warning,
    NotApplicable,
    Error,
}

#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord, Serialize, Deserialize)]
pub enum ComplianceSeverity {
    Info = 1,
    Low = 2,
    Medium = 3,
    High = 4,
    Critical = 5,
}

/// Compliance rule trait for extensible rule implementations
#[async_trait::async_trait]
pub trait ComplianceRule: Send + Sync {
    /// Execute compliance rule
    async fn execute(&self, context: &RuleContext) -> Result<ComplianceResult>;
    
    /// Get rule metadata
    fn metadata(&self) -> RuleMetadata;
    
    /// Check if rule applies to target
    fn applies_to(&self, target_url: &str) -> bool {
        true // Default: apply to all targets
    }
    
    /// Get rule timeout
    fn timeout(&self) -> Duration {
        Duration::from_secs(10)
    }
}

#[derive(Debug, Clone)]
pub struct RuleMetadata {
    pub id: String,
    pub name: String,
    pub description: String,
    pub category: String,
    pub severity: ComplianceSeverity,
    pub tags: Vec<String>,
}

/// Rule execution context
pub struct RuleContext {
    pub audit_id: AuditId,
    pub rule_id: String,
    pub target_url: String,
    pub http_response: Option<HttpResponse>,
    pub page_content: Option<String>,
    pub metadata: AuditMetadata,
    pub metrics: Arc<MetricsCollector>,
    pub database: Arc<DatabaseManager>,
}

#[derive(Debug, Clone)]
pub struct HttpResponse {
    pub status: u16,
    pub headers: std::collections::HashMap<String, String>,
    pub body: String,
    pub response_time_ms: u64,
    pub final_url: String,
}

impl ComplianceEngine {
    /// Create new compliance engine with Tesla-grade configuration
    pub async fn new(
        database: Arc<DatabaseManager>,
        message_bus: Arc<MessageBus>,
        metrics: Arc<MetricsCollector>,
    ) -> Result<Self> {
        let config = ComplianceEngineConfig::default();
        
        info!("Initializing compliance engine with {} max concurrent audits", 
              config.max_concurrent_audits);
        
        let engine = Self {
            audits: DashMap::new(),
            rule_registry: DashMap::new(),
            execution_semaphore: Arc::new(Semaphore::new(config.max_concurrent_audits)),
            database,
            message_bus,
            metrics,
            config,
        };
        
        // Register default compliance rules
        engine.register_default_rules().await?;
        
        // Create message bus channel for audit notifications
        engine.message_bus.create_channel(
            "audit.notifications",
            crate::messaging::ChannelConfig::default()
        ).await?;
        
        Ok(engine)
    }
    
    /// Register compliance rule implementation
    pub async fn register_rule<T>(&self, rule: T) -> Result<()>
    where
        T: ComplianceRule + 'static,
    {
        let metadata = rule.metadata();
        self.rule_registry.insert(metadata.id.clone(), Arc::new(rule));
        
        info!(rule_id = metadata.id, rule_name = metadata.name, "Compliance rule registered");
        Ok(())
    }
    
    /// Start audit execution
    pub async fn start_audit(&self, config: AuditConfiguration) -> Result<AuditId> {
        let _timer = self.metrics.start_timer("compliance.start_audit");
        
        // Acquire execution permit
        let _permit = self.execution_semaphore.acquire().await
            .map_err(|_| TerraFusionError::ResourceExhausted {
                resource: "audit execution slots".to_string()
            })?;
        
        let audit_id = config.id.clone();
        
        // Validate configuration
        self.validate_audit_config(&config)?;
        
        let execution = Arc::new(RwLock::new(AuditExecution {
            config: config.clone(),
            status: AuditStatus::Queued,
            results: DashMap::new(),
            started_at: chrono::Utc::now(),
            completed_at: None,
            current_rule: None,
            error_message: None,
            metadata: AuditMetadata {
                user_agent: self.config.http_config.user_agent.clone(),
                ip_address: None,
                response_time_ms: None,
                content_length: None,
                http_status: None,
                ssl_info: None,
            },
        }));
        
        self.audits.insert(audit_id.clone(), execution.clone());
        
        // Persist audit if enabled
        if self.config.enable_persistence {
            self.persist_audit(&audit_id, &config).await?;
        }
        
        // Start execution in background
        let engine_clone = self.clone_for_execution();
        let audit_id_clone = audit_id.clone();
        
        tokio::spawn(async move {
            if let Err(e) = engine_clone.execute_audit_async(audit_id_clone, execution).await {
                error!(audit_id = %audit_id, error = %e, "Audit execution failed");
            }
        });
        
        info!(
            audit_id = %audit_id,
            target_url = config.target_url,
            rule_count = config.rules.len(),
            "Audit started"
        );
        
        self.metrics.increment_counter("audits_started_total");
        
        Ok(audit_id)
    }
    
    /// Get audit status
    pub async fn get_audit_status(&self, audit_id: &AuditId) -> Result<AuditStatus> {
        let execution = self.audits.get(audit_id)
            .ok_or_else(|| TerraFusionError::compliance(audit_id.to_string(), "Audit not found", crate::error::ComplianceSeverity::Medium))?;
        
        let execution = execution.read().await;
        Ok(execution.status.clone())
    }
    
    /// Get audit results
    pub async fn get_audit_results(&self, audit_id: &AuditId) -> Result<Vec<ComplianceResult>> {
        let execution = self.audits.get(audit_id)
            .ok_or_else(|| TerraFusionError::compliance(audit_id.to_string(), "Audit not found", crate::error::ComplianceSeverity::Medium))?;
        
        let execution = execution.read().await;
        let results: Vec<ComplianceResult> = execution.results.iter()
            .map(|entry| entry.value().clone())
            .collect();
        
        Ok(results)
    }
    
    /// Cancel audit execution
    pub async fn cancel_audit(&self, audit_id: &AuditId) -> Result<()> {
        let execution = self.audits.get(audit_id)
            .ok_or_else(|| TerraFusionError::compliance(audit_id.to_string(), "Audit not found", crate::error::ComplianceSeverity::Medium))?;
        
        let mut execution = execution.write().await;
        
        if !matches!(execution.status, AuditStatus::Completed { .. } | AuditStatus::Failed { .. }) {
            execution.status = AuditStatus::Cancelled;
            execution.completed_at = Some(chrono::Utc::now());
            
            info!(audit_id = %audit_id, "Audit cancelled");
            
            // Send notification
            if self.config.enable_notifications {
                self.send_audit_notification(audit_id, &execution.status).await?;
            }
        }
        
        Ok(())
    }
    
    /// Execute audit asynchronously
    async fn execute_audit_async(
        &self,
        audit_id: AuditId,
        execution: Arc<RwLock<AuditExecution>>,
    ) -> Result<()> {
        let _timer = self.metrics.start_timer("compliance.execute_audit");
        
        // Update status to running
        {
            let mut exec = execution.write().await;
            exec.status = AuditStatus::Running {
                checks_completed: 0,
                total_checks: exec.config.rules.len() as u32,
            };
        }
        
        let config = execution.read().await.config.clone();
        
        // Fetch target URL and analyze
        let http_response = match self.fetch_target_url(&config.target_url).await {
            Ok(response) => {
                // Update metadata
                {
                    let mut exec = execution.write().await;
                    exec.metadata.http_status = Some(response.status);
                    exec.metadata.response_time_ms = Some(response.response_time_ms);
                    exec.metadata.content_length = Some(response.body.len() as u64);
                }
                Some(response)
            }
            Err(e) => {
                warn!(audit_id = %audit_id, error = %e, "Failed to fetch target URL, continuing with available rules");
                None
            }
        };
        
        // Execute compliance rules
        match self.execute_rules(&audit_id, &config, http_response.as_ref(), &execution).await {
            Ok(results) => {
                let total_checks = results.len() as u32;
                let passed_checks = results.iter().filter(|r| r.status == ComplianceStatus::Pass).count() as u32;
                let critical_issues = results.iter().filter(|r| r.severity == ComplianceSeverity::Critical && r.status == ComplianceStatus::Fail).count() as u32;
                
                let mut exec = execution.write().await;
                exec.status = AuditStatus::Completed {
                    score: ((passed_checks * 100) / total_checks.max(1)) as u32,
                    issues_found: total_checks - passed_checks,
                    critical_issues,
                };
                exec.completed_at = Some(chrono::Utc::now());
                
                info!(
                    audit_id = %audit_id,
                    score = (passed_checks * 100) / total_checks.max(1),
                    issues = total_checks - passed_checks,
                    critical = critical_issues,
                    "Audit completed successfully"
                );
                
                self.metrics.increment_counter("audits_completed_total");
            }
            Err(e) => {
                let mut exec = execution.write().await;
                exec.status = AuditStatus::Failed {
                    error_message: e.to_string(),
                    partial_results: !exec.results.is_empty(),
                };
                exec.error_message = Some(e.to_string());
                exec.completed_at = Some(chrono::Utc::now());
                
                error!(audit_id = %audit_id, error = %e, "Audit failed");
                self.metrics.increment_counter("audits_failed_total");
            }
        }
        
        // Send completion notification
        if self.config.enable_notifications {
            let status = execution.read().await.status.clone();
            self.send_audit_notification(&audit_id, &status).await?;
        }
        
        Ok(())
    }
    
    /// Fetch target URL for analysis
    async fn fetch_target_url(&self, url: &str) -> Result<HttpResponse> {
        let _timer = self.metrics.start_timer("compliance.http_fetch");
        
        let client = reqwest::Client::builder()
            .timeout(self.config.http_config.timeout)
            .redirect(if self.config.http_config.follow_redirects {
                reqwest::redirect::Policy::limited(self.config.http_config.max_redirects as usize)
            } else {
                reqwest::redirect::Policy::none()
            })
            .user_agent(&self.config.http_config.user_agent)
            .build()
            .map_err(|e| TerraFusionError::Configuration {
                message: format!("Failed to create HTTP client: {}", e)
            })?;
        
        let start_time = std::time::Instant::now();
        
        let response = client.get(url).send().await
            .map_err(|e| TerraFusionError::compliance(
                "http_fetch".to_string(),
                format!("Failed to fetch URL {}: {}", url, e),
                crate::error::ComplianceSeverity::High
            ))?;
        
        let response_time_ms = start_time.elapsed().as_millis() as u64;
        let status = response.status().as_u16();
        let final_url = response.url().to_string();
        
        // Extract headers
        let mut headers = std::collections::HashMap::new();
        for (name, value) in response.headers() {
            if let Ok(value_str) = value.to_str() {
                headers.insert(name.to_string(), value_str.to_string());
            }
        }
        
        let body = response.text().await
            .map_err(|e| TerraFusionError::compliance(
                "http_fetch".to_string(),
                format!("Failed to read response body: {}", e),
                crate::error::ComplianceSeverity::Medium
            ))?;
        
        Ok(HttpResponse {
            status,
            headers,
            body,
            response_time_ms,
            final_url,
        })
    }
    
    /// Execute compliance rules
    async fn execute_rules(
        &self,
        audit_id: &AuditId,
        config: &AuditConfiguration,
        http_response: Option<&HttpResponse>,
        execution: &Arc<RwLock<AuditExecution>>,
    ) -> Result<Vec<ComplianceResult>> {
        let mut results = Vec::new();
        let total_rules = config.rules.len();
        
        // Create rule execution tasks
        let mut rule_tasks = Vec::new();
        
        for (index, rule_id) in config.rules.iter().enumerate() {
            let rule_impl = self.rule_registry.get(rule_id)
                .ok_or_else(|| TerraFusionError::compliance(
                    audit_id.to_string(),
                    format!("Rule '{}' not registered", rule_id),
                    crate::error::ComplianceSeverity::High
                ))?;
            
            // Update progress
            {
                let mut exec = execution.write().await;
                exec.current_rule = Some(rule_id.clone());
                exec.status = AuditStatus::Running {
                    checks_completed: index as u32,
                    total_checks: total_rules as u32,
                };
            }
            
            let context = RuleContext {
                audit_id: audit_id.clone(),
                rule_id: rule_id.clone(),
                target_url: config.target_url.clone(),
                http_response: http_response.cloned(),
                page_content: http_response.map(|r| r.body.clone()),
                metadata: execution.read().await.metadata.clone(),
                metrics: Arc::clone(&self.metrics),
                database: Arc::clone(&self.database),
            };
            
            if config.parallel_execution && self.config.parallel_rules {
                // Execute rules in parallel
                let rule_impl = Arc::clone(&rule_impl);
                let task = tokio::spawn(async move {
                    rule_impl.execute(&context).await
                });
                rule_tasks.push(task);
            } else {
                // Execute rules sequentially
                let result = timeout(self.config.default_rule_timeout, rule_impl.execute(&context)).await
                    .map_err(|_| TerraFusionError::Timeout {
                        operation: format!("compliance rule {}", rule_id),
                        duration_ms: self.config.default_rule_timeout.as_millis() as u64,
                    })?;
                
                match result {
                    Ok(compliance_result) => {
                        execution.read().await.results.insert(rule_id.clone(), compliance_result.clone());
                        results.push(compliance_result);
                    }
                    Err(e) => {
                        error!(
                            audit_id = %audit_id,
                            rule_id = rule_id,
                            error = %e,
                            "Rule execution failed"
                        );
                        
                        let failed_result = ComplianceResult {
                            rule_id: rule_id.clone(),
                            rule_name: rule_impl.metadata().name,
                            status: ComplianceStatus::Error,
                            severity: ComplianceSeverity::Medium,
                            message: format!("Rule execution failed: {}", e),
                            evidence: None,
                            recommendation: Some("Review rule implementation".to_string()),
                            started_at: chrono::Utc::now(),
                            completed_at: Some(chrono::Utc::now()),
                            duration_ms: None,
                        };
                        
                        results.push(failed_result);
                    }
                }
            }
        }
        
        // Wait for parallel tasks to complete
        if !rule_tasks.is_empty() {
            for task in rule_tasks {
                match task.await {
                    Ok(Ok(compliance_result)) => {
                        execution.read().await.results.insert(compliance_result.rule_id.clone(), compliance_result.clone());
                        results.push(compliance_result);
                    }
                    Ok(Err(e)) => {
                        error!(audit_id = %audit_id, error = %e, "Parallel rule execution failed");
                    }
                    Err(e) => {
                        error!(audit_id = %audit_id, error = %e, "Rule task panicked");
                    }
                }
            }
        }
        
        Ok(results)
    }
    
    /// Validate audit configuration
    fn validate_audit_config(&self, config: &AuditConfiguration) -> Result<()> {
        if config.target_url.is_empty() {
            return Err(TerraFusionError::Validation {
                field: "target_url".to_string(),
                message: "Target URL cannot be empty".to_string(),
            });
        }
        
        if config.rules.len() > self.config.max_rules_per_audit {
            return Err(TerraFusionError::Validation {
                field: "rules".to_string(),
                message: format!("Too many rules: {} > {}", config.rules.len(), self.config.max_rules_per_audit),
            });
        }
        
        // Validate URL format
        url::Url::parse(&config.target_url)
            .map_err(|e| TerraFusionError::Validation {
                field: "target_url".to_string(),
                message: format!("Invalid URL format: {}", e),
            })?;
        
        Ok(())
    }
    
    /// Persist audit to database
    async fn persist_audit(&self, audit_id: &AuditId, config: &AuditConfiguration) -> Result<()> {
        let config_json = serde_json::to_string(config)?;
        
        sqlx::query(
            r#"
            INSERT INTO audits (id, url, status, score, issues, created_at)
            VALUES (?, ?, ?, ?, ?, CURRENT_TIMESTAMP)
            "#
        )
        .bind(audit_id.to_string())
        .bind(&config.target_url)
        .bind("queued")
        .bind(0)
        .bind(config_json)
        .execute(&self.database.pool)
        .await?;
        
        Ok(())
    }
    
    /// Send audit notification
    async fn send_audit_notification(&self, audit_id: &AuditId, status: &AuditStatus) -> Result<()> {
        let notification = Message::new(
            AppId::web_audit_tracker(),
            "audit.status_changed",
            serde_json::json!({
                "audit_id": audit_id.to_string(),
                "status": status
            }),
        );
        
        self.message_bus.send("audit.notifications", notification).await?;
        Ok(())
    }
    
    /// Register default compliance rules
    async fn register_default_rules(&self) -> Result<()> {
        // Register built-in rules
        self.register_rule(HttpsRule).await?;
        self.register_rule(SecurityHeadersRule).await?;
        self.register_rule(ResponseTimeRule).await?;
        self.register_rule(ContentTypeRule).await?;
        
        Ok(())
    }
    
    /// Clone engine for async execution
    fn clone_for_execution(&self) -> Self {
        Self {
            audits: self.audits.clone(),
            rule_registry: self.rule_registry.clone(),
            execution_semaphore: Arc::clone(&self.execution_semaphore),
            database: Arc::clone(&self.database),
            message_bus: Arc::clone(&self.message_bus),
            metrics: Arc::clone(&self.metrics),
            config: self.config.clone(),
        }
    }
}

// Built-in compliance rules

/// HTTPS enforcement rule
struct HttpsRule;

#[async_trait::async_trait]
impl ComplianceRule for HttpsRule {
    async fn execute(&self, context: &RuleContext) -> Result<ComplianceResult> {
        let started_at = chrono::Utc::now();
        
        let is_https = context.target_url.starts_with("https://");
        let status = if is_https { ComplianceStatus::Pass } else { ComplianceStatus::Fail };
        
        Ok(ComplianceResult {
            rule_id: "https_enforcement".to_string(),
            rule_name: "HTTPS Enforcement".to_string(),
            status,
            severity: ComplianceSeverity::High,
            message: if is_https {
                "Site uses HTTPS encryption".to_string()
            } else {
                "Site does not use HTTPS encryption".to_string()
            },
            evidence: Some(serde_json::json!({
                "url": context.target_url,
                "scheme": if is_https { "https" } else { "http" }
            })),
            recommendation: if is_https {
                None
            } else {
                Some("Implement HTTPS encryption to protect user data".to_string())
            },
            started_at,
            completed_at: Some(chrono::Utc::now()),
            duration_ms: Some(started_at.timestamp_millis() as u64),
        })
    }
    
    fn metadata(&self) -> RuleMetadata {
        RuleMetadata {
            id: "https_enforcement".to_string(),
            name: "HTTPS Enforcement".to_string(),
            description: "Checks if the website uses HTTPS encryption".to_string(),
            category: "Security".to_string(),
            severity: ComplianceSeverity::High,
            tags: vec!["security".to_string(), "encryption".to_string()],
        }
    }
}

/// Security headers rule
struct SecurityHeadersRule;

#[async_trait::async_trait]
impl ComplianceRule for SecurityHeadersRule {
    async fn execute(&self, context: &RuleContext) -> Result<ComplianceResult> {
        let started_at = chrono::Utc::now();
        
        let required_headers = vec![
            "strict-transport-security",
            "x-content-type-options",
            "x-frame-options",
            "x-xss-protection",
        ];
        
        let mut missing_headers = Vec::new();
        let mut present_headers = Vec::new();
        
        if let Some(response) = &context.http_response {
            for header in &required_headers {
                if response.headers.contains_key(*header) {
                    present_headers.push(header.to_string());
                } else {
                    missing_headers.push(header.to_string());
                }
            }
        } else {
            missing_headers = required_headers.iter().map(|h| h.to_string()).collect();
        }
        
        let status = if missing_headers.is_empty() {
            ComplianceStatus::Pass
        } else if missing_headers.len() < required_headers.len() {
            ComplianceStatus::Warning
        } else {
            ComplianceStatus::Fail
        };
        
        Ok(ComplianceResult {
            rule_id: "security_headers".to_string(),
            rule_name: "Security Headers".to_string(),
            status,
            severity: ComplianceSeverity::Medium,
            message: format!(
                "Security headers check: {} present, {} missing",
                present_headers.len(),
                missing_headers.len()
            ),
            evidence: Some(serde_json::json!({
                "present_headers": present_headers,
                "missing_headers": missing_headers
            })),
            recommendation: if missing_headers.is_empty() {
                None
            } else {
                Some(format!("Add missing security headers: {}", missing_headers.join(", ")))
            },
            started_at,
            completed_at: Some(chrono::Utc::now()),
            duration_ms: Some(started_at.timestamp_millis() as u64),
        })
    }
    
    fn metadata(&self) -> RuleMetadata {
        RuleMetadata {
            id: "security_headers".to_string(),
            name: "Security Headers".to_string(),
            description: "Checks for presence of important security headers".to_string(),
            category: "Security".to_string(),
            severity: ComplianceSeverity::Medium,
            tags: vec!["security".to_string(), "headers".to_string()],
        }
    }
}

/// Response time rule
struct ResponseTimeRule;

#[async_trait::async_trait]
impl ComplianceRule for ResponseTimeRule {
    async fn execute(&self, context: &RuleContext) -> Result<ComplianceResult> {
        let started_at = chrono::Utc::now();
        
        let threshold_ms = 3000; // 3 seconds
        
        let (status, message, response_time) = if let Some(response) = &context.http_response {
            let response_time = response.response_time_ms;
            let status = if response_time <= threshold_ms {
                ComplianceStatus::Pass
            } else {
                ComplianceStatus::Fail
            };
            
            let message = format!(
                "Response time: {}ms (threshold: {}ms)",
                response_time, threshold_ms
            );
            
            (status, message, Some(response_time))
        } else {
            (ComplianceStatus::NotApplicable, "No HTTP response available".to_string(), None)
        };
        
        Ok(ComplianceResult {
            rule_id: "response_time".to_string(),
            rule_name: "Response Time".to_string(),
            status,
            severity: ComplianceSeverity::Medium,
            message,
            evidence: Some(serde_json::json!({
                "response_time_ms": response_time,
                "threshold_ms": threshold_ms
            })),
            recommendation: if status == ComplianceStatus::Fail {
                Some("Optimize server response time for better user experience".to_string())
            } else {
                None
            },
            started_at,
            completed_at: Some(chrono::Utc::now()),
            duration_ms: Some(started_at.timestamp_millis() as u64),
        })
    }
    
    fn metadata(&self) -> RuleMetadata {
        RuleMetadata {
            id: "response_time".to_string(),
            name: "Response Time".to_string(),
            description: "Checks if the website responds within acceptable time limits".to_string(),
            category: "Performance".to_string(),
            severity: ComplianceSeverity::Medium,
            tags: vec!["performance".to_string(), "speed".to_string()],
        }
    }
}

/// Content type rule
struct ContentTypeRule;

#[async_trait::async_trait]
impl ComplianceRule for ContentTypeRule {
    async fn execute(&self, context: &RuleContext) -> Result<ComplianceResult> {
        let started_at = chrono::Utc::now();
        
        let (status, message, content_type) = if let Some(response) = &context.http_response {
            if let Some(content_type) = response.headers.get("content-type") {
                let status = if content_type.contains("text/html") || content_type.contains("application/json") {
                    ComplianceStatus::Pass
                } else {
                    ComplianceStatus::Warning
                };
                
                let message = format!("Content-Type: {}", content_type);
                (status, message, Some(content_type.clone()))
            } else {
                (ComplianceStatus::Fail, "No Content-Type header found".to_string(), None)
            }
        } else {
            (ComplianceStatus::NotApplicable, "No HTTP response available".to_string(), None)
        };
        
        Ok(ComplianceResult {
            rule_id: "content_type".to_string(),
            rule_name: "Content Type".to_string(),
            status,
            severity: ComplianceSeverity::Low,
            message,
            evidence: Some(serde_json::json!({
                "content_type": content_type
            })),
            recommendation: if status == ComplianceStatus::Fail {
                Some("Add proper Content-Type header to HTTP responses".to_string())
            } else {
                None
            },
            started_at,
            completed_at: Some(chrono::Utc::now()),
            duration_ms: Some(started_at.timestamp_millis() as u64),
        })
    }
    
    fn metadata(&self) -> RuleMetadata {
        RuleMetadata {
            id: "content_type".to_string(),
            name: "Content Type".to_string(),
            description: "Checks for proper Content-Type headers".to_string(),
            category: "Headers".to_string(),
            severity: ComplianceSeverity::Low,
            tags: vec!["headers".to_string(), "content".to_string()],
        }
    }
}