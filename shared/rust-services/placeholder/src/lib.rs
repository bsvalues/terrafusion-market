//! TerraFusion Core - High-Performance Shared Services
//! 
//! Tesla-grade infrastructure for bulletproof Rust backends
//! 
//! Features:
//! - Zero-copy message passing
//! - Memory-safe connection pooling  
//! - Sub-millisecond response times
//! - Bulletproof error handling
//! - Real-time performance monitoring
//! - Local AI processing with Altman safety standards

pub mod database;
pub mod messaging;
pub mod metrics;
pub mod error;
pub mod types;
pub mod workflow;
pub mod compliance;
pub mod ai_service;
pub mod ai_safety_audit;

// Re-export common types and traits
pub use database::{DatabaseManager, DatabaseError};
pub use messaging::{MessageBus, Message, MessageError};
pub use metrics::{MetricsCollector, PerformanceTimer};
pub use error::{TerraFusionError, Result};
pub use types::{AppId, WorkflowId, AuditId, TaskId};
pub use ai_service::{AIService, AIRequest, AIResponse, AITaskType, SafetyLevel};
pub use ai_safety_audit::{AISafetyAuditor, AISafetyAuditReport};

use std::sync::Arc;
use tokio::sync::RwLock;

/// Core TerraFusion runtime - Tesla-grade architecture with AI
pub struct TerraFusionCore {
    database: Arc<DatabaseManager>,
    message_bus: Arc<MessageBus>,
    metrics: Arc<MetricsCollector>,
    ai_service: Arc<AIService>,
    ai_safety_auditor: Arc<AISafetyAuditor>,
}

impl TerraFusionCore {
    /// Initialize TerraFusion core with bulletproof defaults and AI
    pub async fn new() -> Result<Self> {
        tracing::info!("Initializing TerraFusion Core with Tesla standards and Altman AI safety");
        
        let metrics = Arc::new(MetricsCollector::new());
        let database = Arc::new(DatabaseManager::new().await?);
        let message_bus = Arc::new(MessageBus::new(metrics.clone()));
        let ai_service = Arc::new(AIService::new(metrics.clone()).await?);
        let ai_safety_auditor = Arc::new(AISafetyAuditor::new(metrics.clone()));
        
        Ok(Self {
            database,
            message_bus,
            metrics,
            ai_service,
            ai_safety_auditor,
        })
    }
    
    /// Get database manager - memory-safe, no global state
    pub fn database(&self) -> Arc<DatabaseManager> {
        Arc::clone(&self.database)
    }
    
    /// Get message bus for zero-copy communication
    pub fn message_bus(&self) -> Arc<MessageBus> {
        Arc::clone(&self.message_bus)
    }
    
    /// Get metrics collector for real-time monitoring
    pub fn metrics(&self) -> Arc<MetricsCollector> {
        Arc::clone(&self.metrics)
    }
    
    /// Get AI service for local processing
    pub fn ai_service(&self) -> Arc<AIService> {
        Arc::clone(&self.ai_service)
    }
    
    /// Get AI safety auditor for comprehensive safety assessment
    pub fn ai_safety_auditor(&self) -> Arc<AISafetyAuditor> {
        Arc::clone(&self.ai_safety_auditor)
    }
    
    /// Health check - ensure all systems operational
    pub async fn health_check(&self) -> Result<()> {
        let _timer = self.metrics.start_timer("core.health_check");
        
        // Check database connectivity
        self.database.health_check().await?;
        
        // Check message bus capacity
        self.message_bus.health_check().await?;
        
        // Check AI service status
        let ai_status = self.ai_service.health_check().await?;
        tracing::info!("AI Service status: {:?}", ai_status);
        
        // Check AI safety auditor status
        let safety_status = self.ai_safety_auditor.health_check().await?;
        tracing::info!("AI Safety Auditor status: {:?}", safety_status);
        
        tracing::info!("TerraFusion Core health check: PASSED");
        Ok(())
    }
}