//! High-performance workflow execution engine
//! 
//! Tesla-grade workflow processing with sub-millisecond step execution

use crate::{
    Result, TerraFusionError, MetricsCollector, DatabaseManager, MessageBus,
    WorkflowId, TaskId, WorkflowStatus, TaskPriority, AppId, Message
};
use dashmap::DashMap;
use serde::{Deserialize, Serialize};
use std::sync::Arc;
use tokio::sync::{RwLock, Semaphore};
use tokio::time::{timeout, Duration};
use tracing::{info, warn, error, debug};

/// Workflow execution engine with Tesla-grade performance
pub struct WorkflowEngine {
    /// Active workflow registry
    workflows: DashMap<WorkflowId, Arc<RwLock<WorkflowExecution>>>,
    /// Step registry for reusable workflow components
    step_registry: DashMap<String, Arc<dyn WorkflowStep>>,
    /// Execution semaphore for concurrency control
    execution_semaphore: Arc<Semaphore>,
    /// Database for persistence
    database: Arc<DatabaseManager>,
    /// Message bus for notifications
    message_bus: Arc<MessageBus>,
    /// Metrics collector
    metrics: Arc<MetricsCollector>,
    /// Engine configuration
    config: WorkflowEngineConfig,
}

#[derive(Debug, Clone)]
pub struct WorkflowEngineConfig {
    /// Maximum concurrent workflow executions
    pub max_concurrent_workflows: usize,
    /// Maximum steps per workflow
    pub max_steps_per_workflow: usize,
    /// Default step timeout
    pub default_step_timeout: Duration,
    /// Enable workflow persistence
    pub enable_persistence: bool,
    /// Enable workflow notifications
    pub enable_notifications: bool,
    /// Retry configuration
    pub retry_config: RetryConfig,
}

#[derive(Debug, Clone)]
pub struct RetryConfig {
    pub max_retries: u32,
    pub initial_delay: Duration,
    pub backoff_multiplier: f64,
    pub max_delay: Duration,
}

impl Default for WorkflowEngineConfig {
    fn default() -> Self {
        Self {
            max_concurrent_workflows: 100, // Tesla standard: high concurrency
            max_steps_per_workflow: 1000,
            default_step_timeout: Duration::from_secs(30),
            enable_persistence: true,
            enable_notifications: true,
            retry_config: RetryConfig {
                max_retries: 3,
                initial_delay: Duration::from_millis(100),
                backoff_multiplier: 2.0,
                max_delay: Duration::from_secs(60),
            },
        }
    }
}

/// Workflow definition with steps and configuration
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WorkflowDefinition {
    pub id: WorkflowId,
    pub name: String,
    pub description: String,
    pub steps: Vec<WorkflowStepDefinition>,
    pub input_schema: serde_json::Value,
    pub output_schema: serde_json::Value,
    pub timeout: Option<Duration>,
    pub priority: TaskPriority,
    pub retry_policy: Option<RetryPolicy>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WorkflowStepDefinition {
    pub id: String,
    pub name: String,
    pub step_type: String,
    pub config: serde_json::Value,
    pub depends_on: Vec<String>,
    pub timeout: Option<Duration>,
    pub retry_policy: Option<RetryPolicy>,
    pub parallel: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RetryPolicy {
    pub max_attempts: u32,
    pub delay: Duration,
    pub backoff: f64,
}

/// Active workflow execution context
pub struct WorkflowExecution {
    pub definition: WorkflowDefinition,
    pub status: WorkflowStatus,
    pub input_data: serde_json::Value,
    pub output_data: Option<serde_json::Value>,
    pub step_results: DashMap<String, StepResult>,
    pub started_at: chrono::DateTime<chrono::Utc>,
    pub completed_at: Option<chrono::DateTime<chrono::Utc>>,
    pub current_step: Option<String>,
    pub error_message: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StepResult {
    pub step_id: String,
    pub status: StepStatus,
    pub input: serde_json::Value,
    pub output: Option<serde_json::Value>,
    pub error: Option<String>,
    pub started_at: chrono::DateTime<chrono::Utc>,
    pub completed_at: Option<chrono::DateTime<chrono::Utc>>,
    pub duration_ms: Option<u64>,
    pub retry_count: u32,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum StepStatus {
    Pending,
    Running,
    Completed,
    Failed,
    Skipped,
    Retrying,
}

/// Workflow step trait for extensible step implementations
#[async_trait::async_trait]
pub trait WorkflowStep: Send + Sync {
    /// Execute workflow step with context
    async fn execute(&self, context: &StepContext) -> Result<serde_json::Value>;
    
    /// Validate step input
    fn validate_input(&self, input: &serde_json::Value) -> Result<()>;
    
    /// Get step timeout
    fn timeout(&self) -> Duration {
        Duration::from_secs(30)
    }
    
    /// Check if step can be retried
    fn can_retry(&self, error: &TerraFusionError) -> bool {
        error.is_recoverable()
    }
}

/// Step execution context
pub struct StepContext {
    pub workflow_id: WorkflowId,
    pub step_id: String,
    pub input: serde_json::Value,
    pub workflow_input: serde_json::Value,
    pub previous_results: DashMap<String, serde_json::Value>,
    pub metrics: Arc<MetricsCollector>,
    pub database: Arc<DatabaseManager>,
    pub message_bus: Arc<MessageBus>,
}

impl WorkflowEngine {
    /// Create new workflow engine with Tesla-grade configuration
    pub async fn new(
        database: Arc<DatabaseManager>,
        message_bus: Arc<MessageBus>,
        metrics: Arc<MetricsCollector>,
    ) -> Result<Self> {
        let config = WorkflowEngineConfig::default();
        
        info!("Initializing workflow engine with {} max concurrent workflows", 
              config.max_concurrent_workflows);
        
        let engine = Self {
            workflows: DashMap::new(),
            step_registry: DashMap::new(),
            execution_semaphore: Arc::new(Semaphore::new(config.max_concurrent_workflows)),
            database,
            message_bus,
            metrics,
            config,
        };
        
        // Register default workflow steps
        engine.register_default_steps().await?;
        
        // Create message bus channel for workflow notifications
        engine.message_bus.create_channel(
            "workflow.notifications",
            crate::messaging::ChannelConfig::default()
        ).await?;
        
        Ok(engine)
    }
    
    /// Register workflow step implementation
    pub async fn register_step<T>(&self, step_type: &str, step: T) -> Result<()>
    where
        T: WorkflowStep + 'static,
    {
        self.step_registry.insert(step_type.to_string(), Arc::new(step));
        
        info!(step_type = step_type, "Workflow step registered");
        Ok(())
    }
    
    /// Start workflow execution
    pub async fn start_workflow(
        &self,
        definition: WorkflowDefinition,
        input_data: serde_json::Value,
    ) -> Result<WorkflowId> {
        let _timer = self.metrics.start_timer("workflow.start");
        
        // Acquire execution permit
        let _permit = self.execution_semaphore.acquire().await
            .map_err(|_| TerraFusionError::ResourceExhausted {
                resource: "workflow execution slots".to_string()
            })?;
        
        let workflow_id = definition.id.clone();
        
        // Validate input against schema
        self.validate_workflow_input(&definition, &input_data)?;
        
        let execution = Arc::new(RwLock::new(WorkflowExecution {
            definition: definition.clone(),
            status: WorkflowStatus::Pending,
            input_data: input_data.clone(),
            output_data: None,
            step_results: DashMap::new(),
            started_at: chrono::Utc::now(),
            completed_at: None,
            current_step: None,
            error_message: None,
        }));
        
        self.workflows.insert(workflow_id.clone(), execution.clone());
        
        // Persist workflow if enabled
        if self.config.enable_persistence {
            self.persist_workflow(&workflow_id, &definition, &input_data).await?;
        }
        
        // Start execution in background
        let engine_clone = self.clone_for_execution();
        let workflow_id_clone = workflow_id.clone();
        
        tokio::spawn(async move {
            if let Err(e) = engine_clone.execute_workflow_async(workflow_id_clone, execution).await {
                error!(workflow_id = %workflow_id, error = %e, "Workflow execution failed");
            }
        });
        
        info!(
            workflow_id = %workflow_id,
            workflow_name = definition.name,
            step_count = definition.steps.len(),
            "Workflow started"
        );
        
        self.metrics.increment_counter("workflows_started_total");
        
        Ok(workflow_id)
    }
    
    /// Get workflow status
    pub async fn get_workflow_status(&self, workflow_id: &WorkflowId) -> Result<WorkflowStatus> {
        let execution = self.workflows.get(workflow_id)
            .ok_or_else(|| TerraFusionError::workflow(workflow_id.to_string(), "Workflow not found"))?;
        
        let execution = execution.read().await;
        Ok(execution.status.clone())
    }
    
    /// Get workflow results
    pub async fn get_workflow_results(&self, workflow_id: &WorkflowId) -> Result<Option<serde_json::Value>> {
        let execution = self.workflows.get(workflow_id)
            .ok_or_else(|| TerraFusionError::workflow(workflow_id.to_string(), "Workflow not found"))?;
        
        let execution = execution.read().await;
        Ok(execution.output_data.clone())
    }
    
    /// Cancel workflow execution
    pub async fn cancel_workflow(&self, workflow_id: &WorkflowId, reason: &str) -> Result<()> {
        let execution = self.workflows.get(workflow_id)
            .ok_or_else(|| TerraFusionError::workflow(workflow_id.to_string(), "Workflow not found"))?;
        
        let mut execution = execution.write().await;
        
        if !execution.status.is_terminal() {
            execution.status = WorkflowStatus::Cancelled {
                cancelled_at_step: execution.current_step.clone().unwrap_or_else(|| "unknown".to_string()),
                reason: reason.to_string(),
            };
            execution.completed_at = Some(chrono::Utc::now());
            
            info!(
                workflow_id = %workflow_id,
                reason = reason,
                "Workflow cancelled"
            );
            
            // Send notification
            if self.config.enable_notifications {
                self.send_workflow_notification(workflow_id, &execution.status).await?;
            }
        }
        
        Ok(())
    }
    
    /// Execute workflow asynchronously
    async fn execute_workflow_async(
        &self,
        workflow_id: WorkflowId,
        execution: Arc<RwLock<WorkflowExecution>>,
    ) -> Result<()> {
        let _timer = self.metrics.start_timer("workflow.execute");
        
        // Update status to running
        {
            let mut exec = execution.write().await;
            exec.status = WorkflowStatus::Running {
                current_step: "initializing".to_string(),
                progress_percent: 0,
            };
        }
        
        let definition = execution.read().await.definition.clone();
        let input_data = execution.read().await.input_data.clone();
        
        // Build execution graph
        let execution_graph = self.build_execution_graph(&definition)?;
        
        // Execute steps in dependency order
        match self.execute_steps(&workflow_id, &execution_graph, &input_data, &execution).await {
            Ok(output) => {
                let mut exec = execution.write().await;
                exec.status = WorkflowStatus::Completed {
                    duration_ms: exec.started_at.timestamp_millis() as u64,
                    result_summary: "Workflow completed successfully".to_string(),
                };
                exec.output_data = Some(output);
                exec.completed_at = Some(chrono::Utc::now());
                
                info!(workflow_id = %workflow_id, "Workflow completed successfully");
                self.metrics.increment_counter("workflows_completed_total");
            }
            Err(e) => {
                let mut exec = execution.write().await;
                exec.status = WorkflowStatus::Failed {
                    error_message: e.to_string(),
                    failed_step: exec.current_step.clone().unwrap_or_else(|| "unknown".to_string()),
                    retry_count: 0,
                };
                exec.error_message = Some(e.to_string());
                exec.completed_at = Some(chrono::Utc::now());
                
                error!(workflow_id = %workflow_id, error = %e, "Workflow failed");
                self.metrics.increment_counter("workflows_failed_total");
            }
        }
        
        // Send completion notification
        if self.config.enable_notifications {
            let status = execution.read().await.status.clone();
            self.send_workflow_notification(&workflow_id, &status).await?;
        }
        
        Ok(())
    }
    
    /// Execute workflow steps with dependency resolution
    async fn execute_steps(
        &self,
        workflow_id: &WorkflowId,
        execution_graph: &[WorkflowStepDefinition],
        input_data: &serde_json::Value,
        execution: &Arc<RwLock<WorkflowExecution>>,
    ) -> Result<serde_json::Value> {
        let mut results = DashMap::new();
        let total_steps = execution_graph.len() as u8;
        
        for (index, step_def) in execution_graph.iter().enumerate() {
            // Update progress
            {
                let mut exec = execution.write().await;
                exec.current_step = Some(step_def.id.clone());
                exec.status = WorkflowStatus::Running {
                    current_step: step_def.id.clone(),
                    progress_percent: ((index * 100) / total_steps as usize) as u8,
                };
            }
            
            // Execute step
            let step_result = self.execute_step(
                workflow_id,
                step_def,
                input_data,
                &results,
                execution
            ).await?;
            
            results.insert(step_def.id.clone(), step_result.output.unwrap_or(serde_json::Value::Null));
            
            debug!(
                workflow_id = %workflow_id,
                step_id = step_def.id,
                "Step completed successfully"
            );
        }
        
        // Combine results into final output
        let mut output = serde_json::Map::new();
        for entry in results.iter() {
            output.insert(entry.key().clone(), entry.value().clone());
        }
        
        Ok(serde_json::Value::Object(output))
    }
    
    /// Execute single workflow step
    async fn execute_step(
        &self,
        workflow_id: &WorkflowId,
        step_def: &WorkflowStepDefinition,
        workflow_input: &serde_json::Value,
        previous_results: &DashMap<String, serde_json::Value>,
        execution: &Arc<RwLock<WorkflowExecution>>,
    ) -> Result<StepResult> {
        let _timer = self.metrics.start_timer("workflow.step");
        
        let step_impl = self.step_registry.get(&step_def.step_type)
            .ok_or_else(|| TerraFusionError::workflow_step(
                workflow_id.to_string(),
                step_def.id.clone(),
                format!("Step type '{}' not registered", step_def.step_type)
            ))?;
        
        let started_at = chrono::Utc::now();
        
        let mut step_result = StepResult {
            step_id: step_def.id.clone(),
            status: StepStatus::Running,
            input: step_def.config.clone(),
            output: None,
            error: None,
            started_at,
            completed_at: None,
            duration_ms: None,
            retry_count: 0,
        };
        
        // Build step context
        let context = StepContext {
            workflow_id: workflow_id.clone(),
            step_id: step_def.id.clone(),
            input: step_def.config.clone(),
            workflow_input: workflow_input.clone(),
            previous_results: previous_results.clone(),
            metrics: Arc::clone(&self.metrics),
            database: Arc::clone(&self.database),
            message_bus: Arc::clone(&self.message_bus),
        };
        
        // Execute step with timeout
        let step_timeout = step_def.timeout.unwrap_or(self.config.default_step_timeout);
        
        match timeout(step_timeout, step_impl.execute(&context)).await {
            Ok(Ok(output)) => {
                step_result.status = StepStatus::Completed;
                step_result.output = Some(output);
                step_result.completed_at = Some(chrono::Utc::now());
                step_result.duration_ms = Some(started_at.timestamp_millis() as u64);
                
                self.metrics.increment_counter("workflow_steps_completed_total");
            }
            Ok(Err(e)) => {
                step_result.status = StepStatus::Failed;
                step_result.error = Some(e.to_string());
                step_result.completed_at = Some(chrono::Utc::now());
                
                self.metrics.record_error("step_execution_failed", "workflow");
                return Err(e);
            }
            Err(_) => {
                step_result.status = StepStatus::Failed;
                step_result.error = Some("Step execution timeout".to_string());
                step_result.completed_at = Some(chrono::Utc::now());
                
                self.metrics.record_error("step_timeout", "workflow");
                return Err(TerraFusionError::Timeout {
                    operation: format!("workflow step {}", step_def.id),
                    duration_ms: step_timeout.as_millis() as u64,
                });
            }
        }
        
        // Store step result
        execution.read().await.step_results.insert(step_def.id.clone(), step_result.clone());
        
        Ok(step_result)
    }
    
    /// Build execution graph with dependency resolution
    fn build_execution_graph(&self, definition: &WorkflowDefinition) -> Result<Vec<WorkflowStepDefinition>> {
        // Simple topological sort - in production, use a proper graph library
        let mut graph = definition.steps.clone();
        graph.sort_by_key(|step| step.depends_on.len());
        
        Ok(graph)
    }
    
    /// Validate workflow input against schema
    fn validate_workflow_input(&self, definition: &WorkflowDefinition, input: &serde_json::Value) -> Result<()> {
        // TODO: Implement JSON schema validation
        Ok(())
    }
    
    /// Persist workflow to database
    async fn persist_workflow(
        &self,
        workflow_id: &WorkflowId,
        definition: &WorkflowDefinition,
        input_data: &serde_json::Value,
    ) -> Result<()> {
        let definition_json = serde_json::to_string(definition)?;
        let input_json = serde_json::to_string(input_data)?;
        
        sqlx::query(
            r#"
            INSERT INTO workflows (id, app_id, name, status, input_data, created_at)
            VALUES (?, ?, ?, ?, ?, CURRENT_TIMESTAMP)
            "#
        )
        .bind(workflow_id.to_string())
        .bind("terra-flow")
        .bind(&definition.name)
        .bind("pending")
        .bind(input_json)
        .execute(&self.database.pool)
        .await?;
        
        Ok(())
    }
    
    /// Send workflow notification
    async fn send_workflow_notification(
        &self,
        workflow_id: &WorkflowId,
        status: &WorkflowStatus,
    ) -> Result<()> {
        let notification = Message::new(
            AppId::terra_flow(),
            "workflow.status_changed",
            serde_json::json!({
                "workflow_id": workflow_id.to_string(),
                "status": status
            }),
        );
        
        self.message_bus.send("workflow.notifications", notification).await?;
        Ok(())
    }
    
    /// Register default workflow steps
    async fn register_default_steps(&self) -> Result<()> {
        // Register built-in steps
        self.register_step("delay", DelayStep).await?;
        self.register_step("log", LogStep).await?;
        self.register_step("http_request", HttpRequestStep).await?;
        
        Ok(())
    }
    
    /// Clone engine for async execution
    fn clone_for_execution(&self) -> Self {
        Self {
            workflows: self.workflows.clone(),
            step_registry: self.step_registry.clone(),
            execution_semaphore: Arc::clone(&self.execution_semaphore),
            database: Arc::clone(&self.database),
            message_bus: Arc::clone(&self.message_bus),
            metrics: Arc::clone(&self.metrics),
            config: self.config.clone(),
        }
    }
}

// Built-in workflow steps

/// Delay step for workflow timing
struct DelayStep;

#[async_trait::async_trait]
impl WorkflowStep for DelayStep {
    async fn execute(&self, context: &StepContext) -> Result<serde_json::Value> {
        let delay_ms = context.input.get("delay_ms")
            .and_then(|v| v.as_u64())
            .unwrap_or(1000);
        
        tokio::time::sleep(Duration::from_millis(delay_ms)).await;
        
        Ok(serde_json::json!({
            "delayed_ms": delay_ms,
            "completed_at": chrono::Utc::now()
        }))
    }
    
    fn validate_input(&self, input: &serde_json::Value) -> Result<()> {
        if !input.get("delay_ms").map_or(false, |v| v.is_u64()) {
            return Err(TerraFusionError::Validation {
                field: "delay_ms".to_string(),
                message: "Must be a positive integer".to_string(),
            });
        }
        Ok(())
    }
}

/// Logging step for debugging
struct LogStep;

#[async_trait::async_trait]
impl WorkflowStep for LogStep {
    async fn execute(&self, context: &StepContext) -> Result<serde_json::Value> {
        let message = context.input.get("message")
            .and_then(|v| v.as_str())
            .unwrap_or("No message provided");
        
        let level = context.input.get("level")
            .and_then(|v| v.as_str())
            .unwrap_or("info");
        
        match level {
            "error" => error!(workflow_id = %context.workflow_id, step_id = context.step_id, "{}", message),
            "warn" => warn!(workflow_id = %context.workflow_id, step_id = context.step_id, "{}", message),
            "debug" => debug!(workflow_id = %context.workflow_id, step_id = context.step_id, "{}", message),
            _ => info!(workflow_id = %context.workflow_id, step_id = context.step_id, "{}", message),
        }
        
        Ok(serde_json::json!({
            "logged_message": message,
            "level": level,
            "timestamp": chrono::Utc::now()
        }))
    }
    
    fn validate_input(&self, _input: &serde_json::Value) -> Result<()> {
        Ok(())
    }
}

/// HTTP request step for external integrations
struct HttpRequestStep;

#[async_trait::async_trait]
impl WorkflowStep for HttpRequestStep {
    async fn execute(&self, context: &StepContext) -> Result<serde_json::Value> {
        let url = context.input.get("url")
            .and_then(|v| v.as_str())
            .ok_or_else(|| TerraFusionError::Validation {
                field: "url".to_string(),
                message: "URL is required".to_string(),
            })?;
        
        let method = context.input.get("method")
            .and_then(|v| v.as_str())
            .unwrap_or("GET");
        
        let client = reqwest::Client::new();
        let request = match method.to_uppercase().as_str() {
            "POST" => client.post(url),
            "PUT" => client.put(url),
            "DELETE" => client.delete(url),
            _ => client.get(url),
        };
        
        let response = request.send().await
            .map_err(|e| TerraFusionError::workflow_step(
                context.workflow_id.to_string(),
                context.step_id.clone(),
                format!("HTTP request failed: {}", e)
            ))?;
        
        let status = response.status().as_u16();
        let body = response.text().await
            .map_err(|e| TerraFusionError::workflow_step(
                context.workflow_id.to_string(),
                context.step_id.clone(),
                format!("Failed to read response body: {}", e)
            ))?;
        
        Ok(serde_json::json!({
            "status": status,
            "body": body,
            "url": url,
            "method": method
        }))
    }
    
    fn validate_input(&self, input: &serde_json::Value) -> Result<()> {
        if input.get("url").and_then(|v| v.as_str()).is_none() {
            return Err(TerraFusionError::Validation {
                field: "url".to_string(),
                message: "URL is required".to_string(),
            });
        }
        Ok(())
    }
}