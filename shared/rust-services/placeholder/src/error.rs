//! Bulletproof error handling framework
//! 
//! Tesla-grade error patterns with zero information loss

use thiserror::Error;
use std::fmt;

pub type Result<T> = std::result::Result<T, TerraFusionError>;

/// Comprehensive error types for TerraFusion ecosystem
#[derive(Error, Debug)]
pub enum TerraFusionError {
    #[error("Database operation failed: {message}")]
    Database { 
        message: String,
        source: Option<Box<dyn std::error::Error + Send + Sync>>,
    },
    
    #[error("Message bus error: {message}")]
    MessageBus { 
        message: String,
        channel: String,
    },
    
    #[error("Workflow execution failed: {workflow_id} - {message}")]
    Workflow { 
        workflow_id: String,
        message: String,
        step: Option<String>,
    },
    
    #[error("Compliance check failed: {audit_id} - {message}")]
    Compliance { 
        audit_id: String,
        message: String,
        severity: ComplianceSeverity,
    },
    
    #[error("Configuration error: {message}")]
    Configuration { message: String },
    
    #[error("Performance threshold exceeded: {metric} = {value}, limit = {threshold}")]
    Performance { 
        metric: String,
        value: f64,
        threshold: f64,
    },
    
    #[error("Security violation: {message}")]
    Security { message: String },
    
    #[error("System resource exhausted: {resource}")]
    ResourceExhausted { resource: String },
    
    #[error("Timeout exceeded: {operation} took {duration_ms}ms")]
    Timeout { 
        operation: String,
        duration_ms: u64,
    },
    
    #[error("Invalid input: {field} - {message}")]
    Validation { 
        field: String,
        message: String,
    },
    
    #[error("IO operation failed: {message}")]
    Io { 
        message: String,
        #[source]
        source: std::io::Error,
    },
    
    #[error("Serialization failed: {message}")]
    Serialization { message: String },
    
    #[error("Critical system failure: {message}")]
    Critical { message: String },
}

#[derive(Debug, Clone, Copy)]
pub enum ComplianceSeverity {
    Low,
    Medium,
    High,
    Critical,
}

impl fmt::Display for ComplianceSeverity {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            ComplianceSeverity::Low => write!(f, "LOW"),
            ComplianceSeverity::Medium => write!(f, "MEDIUM"),
            ComplianceSeverity::High => write!(f, "HIGH"),
            ComplianceSeverity::Critical => write!(f, "CRITICAL"),
        }
    }
}

impl TerraFusionError {
    /// Create database error with context
    pub fn database(message: impl Into<String>) -> Self {
        Self::Database {
            message: message.into(),
            source: None,
        }
    }
    
    /// Create database error with source
    pub fn database_with_source(
        message: impl Into<String>, 
        source: Box<dyn std::error::Error + Send + Sync>
    ) -> Self {
        Self::Database {
            message: message.into(),
            source: Some(source),
        }
    }
    
    /// Create workflow error
    pub fn workflow(workflow_id: impl Into<String>, message: impl Into<String>) -> Self {
        Self::Workflow {
            workflow_id: workflow_id.into(),
            message: message.into(),
            step: None,
        }
    }
    
    /// Create workflow error with step context
    pub fn workflow_step(
        workflow_id: impl Into<String>, 
        step: impl Into<String>,
        message: impl Into<String>
    ) -> Self {
        Self::Workflow {
            workflow_id: workflow_id.into(),
            message: message.into(),
            step: Some(step.into()),
        }
    }
    
    /// Create compliance error
    pub fn compliance(
        audit_id: impl Into<String>, 
        message: impl Into<String>,
        severity: ComplianceSeverity
    ) -> Self {
        Self::Compliance {
            audit_id: audit_id.into(),
            message: message.into(),
            severity,
        }
    }
    
    /// Create performance error
    pub fn performance(metric: impl Into<String>, value: f64, threshold: f64) -> Self {
        Self::Performance {
            metric: metric.into(),
            value,
            threshold,
        }
    }
    
    /// Check if error is critical and requires immediate attention
    pub fn is_critical(&self) -> bool {
        matches!(
            self,
            Self::Critical { .. } | 
            Self::Security { .. } |
            Self::ResourceExhausted { .. } |
            Self::Compliance { severity: ComplianceSeverity::Critical, .. }
        )
    }
    
    /// Check if error is recoverable
    pub fn is_recoverable(&self) -> bool {
        !self.is_critical() && !matches!(self, Self::Configuration { .. })
    }
    
    /// Get error severity for logging and alerting
    pub fn severity(&self) -> ErrorSeverity {
        if self.is_critical() {
            ErrorSeverity::Critical
        } else if matches!(self, Self::Performance { .. } | Self::Timeout { .. }) {
            ErrorSeverity::High
        } else if matches!(self, Self::Workflow { .. } | Self::MessageBus { .. }) {
            ErrorSeverity::Medium
        } else {
            ErrorSeverity::Low
        }
    }
}

#[derive(Debug, Clone, Copy)]
pub enum ErrorSeverity {
    Low,
    Medium,
    High,
    Critical,
}

impl fmt::Display for ErrorSeverity {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            ErrorSeverity::Low => write!(f, "LOW"),
            ErrorSeverity::Medium => write!(f, "MEDIUM"),
            ErrorSeverity::High => write!(f, "HIGH"),
            ErrorSeverity::Critical => write!(f, "CRITICAL"),
        }
    }
}

/// Convert from sqlx errors
impl From<sqlx::Error> for TerraFusionError {
    fn from(err: sqlx::Error) -> Self {
        Self::database_with_source(
            format!("SQLx error: {}", err),
            Box::new(err)
        )
    }
}

/// Convert from IO errors
impl From<std::io::Error> for TerraFusionError {
    fn from(err: std::io::Error) -> Self {
        Self::Io {
            message: err.to_string(),
            source: err,
        }
    }
}

/// Convert from serde errors
impl From<serde_json::Error> for TerraFusionError {
    fn from(err: serde_json::Error) -> Self {
        Self::Serialization {
            message: format!("JSON serialization error: {}", err),
        }
    }
}

/// Convert from anyhow errors (for legacy compatibility)
impl From<anyhow::Error> for TerraFusionError {
    fn from(err: anyhow::Error) -> Self {
        Self::Critical {
            message: format!("Anyhow error: {}", err),
        }
    }
}