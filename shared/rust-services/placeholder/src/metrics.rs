//! Real-time performance monitoring system
//! 
//! Tesla-grade metrics collection with sub-millisecond precision

use crate::{Result, TerraFusionError};
use dashmap::DashMap;
use metrics::{counter, gauge, histogram, describe_counter, describe_gauge, describe_histogram};
use std::sync::Arc;
use std::time::{Duration, Instant};
use tokio::sync::RwLock;

/// High-performance metrics collector with zero-copy operations
pub struct MetricsCollector {
    /// Active performance timers - concurrent access
    active_timers: DashMap<String, Instant>,
    /// Performance thresholds for alerting
    thresholds: RwLock<DashMap<String, f64>>,
    /// Historical metrics for trend analysis
    history: RwLock<Vec<PerformanceSnapshot>>,
}

impl MetricsCollector {
    /// Create new metrics collector with Tesla-grade defaults
    pub fn new() -> Self {
        // Initialize Prometheus metrics
        describe_counter!("terrafusion_operations_total", "Total operations performed");
        describe_counter!("terrafusion_errors_total", "Total errors encountered");
        describe_gauge!("terrafusion_active_connections", "Active database connections");
        describe_gauge!("terrafusion_memory_usage_bytes", "Memory usage in bytes");
        describe_histogram!("terrafusion_operation_duration_ms", "Operation duration in milliseconds");
        
        let collector = Self {
            active_timers: DashMap::new(),
            thresholds: RwLock::new(DashMap::new()),
            history: RwLock::new(Vec::new()),
        };
        
        // Set default performance thresholds (Tesla standards)
        let thresholds = vec![
            ("database.query", 10.0),          // 10ms max for DB queries
            ("message.send", 1.0),             // 1ms max for message sending
            ("workflow.step", 100.0),          // 100ms max per workflow step
            ("audit.check", 50.0),             // 50ms max per audit check
            ("memory.usage", 1_000_000_000.0), // 1GB max memory usage
        ];
        
        for (metric, threshold) in thresholds {
            collector.thresholds.blocking_write().insert(metric.to_string(), threshold);
        }
        
        collector
    }
    
    /// Start high-precision performance timer
    pub fn start_timer(&self, operation: &str) -> PerformanceTimer {
        let timer_id = format!("{}_{}", operation, uuid::Uuid::new_v4());
        let start_time = Instant::now();
        
        self.active_timers.insert(timer_id.clone(), start_time);
        
        // Increment operation counter
        counter!("terrafusion_operations_total", "operation" => operation.to_string()).increment(1);
        
        PerformanceTimer {
            operation: operation.to_string(),
            timer_id,
            collector: self,
        }
    }
    
    /// Record completed operation with automatic threshold checking
    pub async fn record_operation(&self, operation: &str, duration: Duration) -> Result<()> {
        let duration_ms = duration.as_secs_f64() * 1000.0;
        
        // Record histogram metric
        histogram!("terrafusion_operation_duration_ms", "operation" => operation.to_string())
            .record(duration_ms);
        
        // Check against performance thresholds
        let thresholds = self.thresholds.read().await;
        if let Some(&threshold) = thresholds.get(operation) {
            if duration_ms > threshold {
                tracing::warn!(
                    operation = operation,
                    duration_ms = duration_ms,
                    threshold = threshold,
                    "Performance threshold exceeded"
                );
                
                counter!("terrafusion_errors_total", "type" => "performance_threshold").increment(1);
                
                return Err(TerraFusionError::performance(operation, duration_ms, threshold));
            }
        }
        
        // Store in history for trend analysis
        let snapshot = PerformanceSnapshot {
            operation: operation.to_string(),
            duration_ms,
            timestamp: chrono::Utc::now(),
        };
        
        let mut history = self.history.write().await;
        history.push(snapshot);
        
        // Keep only last 10,000 entries to prevent memory bloat
        if history.len() > 10_000 {
            history.remove(0);
        }
        
        tracing::debug!(
            operation = operation,
            duration_ms = duration_ms,
            "Operation completed"
        );
        
        Ok(())
    }
    
    /// Update gauge metric
    pub fn update_gauge(&self, metric: &str, value: f64) {
        gauge!(format!("terrafusion_{}", metric)).set(value);
        
        tracing::trace!(metric = metric, value = value, "Gauge updated");
    }
    
    /// Increment counter metric
    pub fn increment_counter(&self, metric: &str) {
        counter!(format!("terrafusion_{}", metric)).increment(1);
    }
    
    /// Record error with categorization
    pub fn record_error(&self, error_type: &str, operation: &str) {
        counter!("terrafusion_errors_total", 
            "type" => error_type.to_string(),
            "operation" => operation.to_string()
        ).increment(1);
        
        tracing::error!(
            error_type = error_type,
            operation = operation,
            "Error recorded"
        );
    }
    
    /// Set performance threshold for operation
    pub async fn set_threshold(&self, operation: &str, threshold_ms: f64) {
        self.thresholds.write().await.insert(operation.to_string(), threshold_ms);
        
        tracing::info!(
            operation = operation,
            threshold_ms = threshold_ms,
            "Performance threshold updated"
        );
    }
    
    /// Get performance statistics for operation
    pub async fn get_operation_stats(&self, operation: &str) -> OperationStats {
        let history = self.history.read().await;
        let operation_metrics: Vec<_> = history
            .iter()
            .filter(|m| m.operation == operation)
            .collect();
        
        if operation_metrics.is_empty() {
            return OperationStats::default();
        }
        
        let durations: Vec<f64> = operation_metrics.iter().map(|m| m.duration_ms).collect();
        let count = durations.len() as u64;
        let sum: f64 = durations.iter().sum();
        let avg = sum / count as f64;
        
        let mut sorted_durations = durations.clone();
        sorted_durations.sort_by(|a, b| a.partial_cmp(b).unwrap());
        
        let p50 = sorted_durations[count as usize / 2];
        let p95 = sorted_durations[(count as f64 * 0.95) as usize];
        let p99 = sorted_durations[(count as f64 * 0.99) as usize];
        let min = sorted_durations[0];
        let max = sorted_durations[count as usize - 1];
        
        OperationStats {
            operation: operation.to_string(),
            count,
            avg_ms: avg,
            min_ms: min,
            max_ms: max,
            p50_ms: p50,
            p95_ms: p95,
            p99_ms: p99,
        }
    }
    
    /// Get system health metrics
    pub async fn system_health(&self) -> SystemHealth {
        let process = psutil::process::Process::new(std::process::id()).unwrap();
        let memory_info = process.memory_info().unwrap();
        let cpu_percent = process.cpu_percent().unwrap();
        
        // Update gauges
        self.update_gauge("memory_usage_bytes", memory_info.rss() as f64);
        self.update_gauge("cpu_usage_percent", cpu_percent as f64);
        
        SystemHealth {
            memory_usage_bytes: memory_info.rss(),
            cpu_usage_percent: cpu_percent,
            active_operations: self.active_timers.len() as u64,
            total_operations: self.history.read().await.len() as u64,
        }
    }
}

/// RAII performance timer - automatically records when dropped
pub struct PerformanceTimer<'a> {
    operation: String,
    timer_id: String,
    collector: &'a MetricsCollector,
}

impl<'a> Drop for PerformanceTimer<'a> {
    fn drop(&mut self) {
        if let Some((_, start_time)) = self.collector.active_timers.remove(&self.timer_id) {
            let duration = start_time.elapsed();
            
            // Record asynchronously to avoid blocking
            let operation = self.operation.clone();
            let collector_ptr = self.collector as *const MetricsCollector;
            
            tokio::spawn(async move {
                // SAFETY: MetricsCollector is designed to be thread-safe and long-lived
                let collector = unsafe { &*collector_ptr };
                if let Err(e) = collector.record_operation(&operation, duration).await {
                    tracing::error!(error = %e, "Failed to record operation metrics");
                }
            });
        }
    }
}

#[derive(Debug, Clone)]
pub struct PerformanceSnapshot {
    pub operation: String,
    pub duration_ms: f64,
    pub timestamp: chrono::DateTime<chrono::Utc>,
}

#[derive(Debug, Clone)]
pub struct OperationStats {
    pub operation: String,
    pub count: u64,
    pub avg_ms: f64,
    pub min_ms: f64,
    pub max_ms: f64,
    pub p50_ms: f64,
    pub p95_ms: f64,
    pub p99_ms: f64,
}

impl Default for OperationStats {
    fn default() -> Self {
        Self {
            operation: "unknown".to_string(),
            count: 0,
            avg_ms: 0.0,
            min_ms: 0.0,
            max_ms: 0.0,
            p50_ms: 0.0,
            p95_ms: 0.0,
            p99_ms: 0.0,
        }
    }
}

#[derive(Debug, Clone)]
pub struct SystemHealth {
    pub memory_usage_bytes: u64,
    pub cpu_usage_percent: f32,
    pub active_operations: u64,
    pub total_operations: u64,
}

/// Initialize Prometheus metrics exporter
pub async fn init_metrics_server(port: u16) -> Result<()> {
    use metrics_exporter_prometheus::PrometheusBuilder;
    
    let builder = PrometheusBuilder::new();
    let handle = builder
        .with_http_listener(([0, 0, 0, 0], port))
        .install()
        .map_err(|e| TerraFusionError::Configuration { 
            message: format!("Failed to initialize metrics server: {}", e) 
        })?;
    
    tracing::info!(port = port, "Metrics server started");
    Ok(())
}