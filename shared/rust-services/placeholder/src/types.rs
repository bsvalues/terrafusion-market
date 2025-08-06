//! Strong type system for TerraFusion ecosystem
//! 
//! Tesla-grade type safety with zero runtime overhead

use serde::{Deserialize, Serialize};
use std::fmt;
use uuid::Uuid;

/// Strong app identifier - prevents mixing up different app contexts
#[derive(Debug, Clone, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct AppId(String);

impl AppId {
    pub fn new(id: impl Into<String>) -> Self {
        Self(id.into())
    }
    
    pub fn terra_flow() -> Self {
        Self("terra-flow".to_string())
    }
    
    pub fn web_audit_tracker() -> Self {
        Self("web-audit-tracker".to_string())
    }
    
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

impl fmt::Display for AppId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.0)
    }
}

/// Strong workflow identifier - ensures workflow operations are type-safe
#[derive(Debug, Clone, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct WorkflowId(Uuid);

impl WorkflowId {
    pub fn new() -> Self {
        Self(Uuid::new_v4())
    }
    
    pub fn from_uuid(uuid: Uuid) -> Self {
        Self(uuid)
    }
    
    pub fn as_uuid(&self) -> Uuid {
        self.0
    }
}

impl Default for WorkflowId {
    fn default() -> Self {
        Self::new()
    }
}

impl fmt::Display for WorkflowId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.0)
    }
}

/// Strong audit identifier - prevents audit data corruption
#[derive(Debug, Clone, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct AuditId(Uuid);

impl AuditId {
    pub fn new() -> Self {
        Self(Uuid::new_v4())
    }
    
    pub fn from_uuid(uuid: Uuid) -> Self {
        Self(uuid)
    }
    
    pub fn as_uuid(&self) -> Uuid {
        self.0
    }
}

impl Default for AuditId {
    fn default() -> Self {
        Self::new()
    }
}

impl fmt::Display for AuditId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.0)
    }
}

/// Strong task identifier - ensures task operations are atomic
#[derive(Debug, Clone, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct TaskId(Uuid);

impl TaskId {
    pub fn new() -> Self {
        Self(Uuid::new_v4())
    }
    
    pub fn from_uuid(uuid: Uuid) -> Self {
        Self(uuid)
    }
    
    pub fn as_uuid(&self) -> Uuid {
        self.0
    }
}

impl Default for TaskId {
    fn default() -> Self {
        Self::new()
    }
}

impl fmt::Display for TaskId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.0)
    }
}

/// Workflow execution status with precise states
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum WorkflowStatus {
    /// Workflow created but not started
    Pending,
    /// Workflow currently executing
    Running { 
        current_step: String,
        progress_percent: u8,
    },
    /// Workflow completed successfully
    Completed { 
        duration_ms: u64,
        result_summary: String,
    },
    /// Workflow failed with error
    Failed { 
        error_message: String,
        failed_step: String,
        retry_count: u32,
    },
    /// Workflow paused (can be resumed)
    Paused { 
        paused_at_step: String,
        reason: String,
    },
    /// Workflow cancelled by user
    Cancelled { 
        cancelled_at_step: String,
        reason: String,
    },
}

impl WorkflowStatus {
    pub fn is_terminal(&self) -> bool {
        matches!(
            self,
            Self::Completed { .. } | Self::Failed { .. } | Self::Cancelled { .. }
        )
    }
    
    pub fn is_active(&self) -> bool {
        matches!(self, Self::Running { .. })
    }
    
    pub fn can_retry(&self) -> bool {
        matches!(self, Self::Failed { .. })
    }
}

/// Audit execution status with compliance focus
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum AuditStatus {
    /// Audit queued for execution
    Queued,
    /// Audit currently running
    Running { 
        checks_completed: u32,
        total_checks: u32,
    },
    /// Audit completed with results
    Completed { 
        score: u32,
        issues_found: u32,
        critical_issues: u32,
    },
    /// Audit failed to complete
    Failed { 
        error_message: String,
        partial_results: bool,
    },
    /// Audit cancelled
    Cancelled,
}

impl AuditStatus {
    pub fn is_complete(&self) -> bool {
        matches!(self, Self::Completed { .. })
    }
    
    pub fn has_critical_issues(&self) -> bool {
        match self {
            Self::Completed { critical_issues, .. } => *critical_issues > 0,
            _ => false,
        }
    }
    
    pub fn progress_percent(&self) -> Option<u8> {
        match self {
            Self::Running { checks_completed, total_checks } => {
                if *total_checks > 0 {
                    Some(((*checks_completed * 100) / *total_checks) as u8)
                } else {
                    Some(0)
                }
            }
            Self::Completed { .. } => Some(100),
            _ => None,
        }
    }
}

/// Task priority for workflow scheduling
#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord, Serialize, Deserialize)]
pub enum TaskPriority {
    Low = 1,
    Normal = 2,
    High = 3,
    Critical = 4,
}

impl TaskPriority {
    /// Get timeout based on priority - critical tasks get more time
    pub fn timeout_ms(&self) -> u64 {
        match self {
            Self::Low => 30_000,       // 30 seconds
            Self::Normal => 60_000,    // 1 minute
            Self::High => 120_000,     // 2 minutes
            Self::Critical => 300_000, // 5 minutes
        }
    }
    
    /// Get retry count based on priority
    pub fn max_retries(&self) -> u32 {
        match self {
            Self::Low => 1,
            Self::Normal => 2,
            Self::High => 3,
            Self::Critical => 5,
        }
    }
}

/// Performance metrics data structure
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PerformanceMetrics {
    pub operation: String,
    pub duration_ms: u64,
    pub cpu_usage_percent: f32,
    pub memory_usage_bytes: u64,
    pub timestamp: chrono::DateTime<chrono::Utc>,
}

/// System health status
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum HealthStatus {
    Healthy,
    Degraded { reason: String },
    Unhealthy { reason: String },
    Critical { reason: String },
}

impl HealthStatus {
    pub fn is_operational(&self) -> bool {
        matches!(self, Self::Healthy | Self::Degraded { .. })
    }
    
    pub fn requires_attention(&self) -> bool {
        !matches!(self, Self::Healthy)
    }
}