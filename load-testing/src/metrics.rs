// CHAMPIONSHIP METRICS COLLECTION MODULE
// Real-time Performance Metrics Collection and Analysis

use anyhow::Result;
use std::collections::HashMap;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::Arc;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};
use tokio::sync::RwLock;
use tokio::time::interval;
use tracing::{info, warn, error};

/// Real-time metrics collector
pub struct MetricsCollector {
    metrics: Arc<RwLock<HashMap<String, MetricValue>>>,
    timeseries: Arc<RwLock<HashMap<String, Vec<TimeseriesPoint>>>>,
    start_time: Instant,
    collection_active: Arc<AtomicU64>,
}

#[derive(Debug, Clone)]
pub enum MetricValue {
    Counter(u64),
    Gauge(f64),
    Histogram(Vec<f64>),
    Timer(Duration),
}

#[derive(Debug, Clone)]
pub struct TimeseriesPoint {
    pub timestamp: SystemTime,
    pub value: f64,
}

#[derive(Debug, Clone)]
pub struct MetricSummary {
    pub name: String,
    pub metric_type: String,
    pub current_value: f64,
    pub min_value: f64,
    pub max_value: f64,
    pub avg_value: f64,
    pub p50_value: f64,
    pub p95_value: f64,
    pub p99_value: f64,
    pub sample_count: usize,
    pub rate_per_second: f64,
}

impl MetricsCollector {
    pub fn new() -> Self {
        Self {
            metrics: Arc::new(RwLock::new(HashMap::new())),
            timeseries: Arc::new(RwLock::new(HashMap::new())),
            start_time: Instant::now(),
            collection_active: Arc::new(AtomicU64::new(1)),
        }
    }

    /// Record a counter metric
    pub async fn increment_counter(&self, name: &str, value: u64) {
        let mut metrics = self.metrics.write().await;
        match metrics.get_mut(name) {
            Some(MetricValue::Counter(ref mut counter)) => {
                *counter += value;
            }
            _ => {
                metrics.insert(name.to_string(), MetricValue::Counter(value));
            }
        }

        // Add to timeseries
        self.add_timeseries_point(name, value as f64).await;
    }

    /// Record a gauge metric
    pub async fn set_gauge(&self, name: &str, value: f64) {
        let mut metrics = self.metrics.write().await;
        metrics.insert(name.to_string(), MetricValue::Gauge(value));

        // Add to timeseries
        self.add_timeseries_point(name, value).await;
    }

    /// Record a histogram value
    pub async fn record_histogram(&self, name: &str, value: f64) {
        let mut metrics = self.metrics.write().await;
        match metrics.get_mut(name) {
            Some(MetricValue::Histogram(ref mut values)) => {
                values.push(value);
                // Keep only last 10000 values to prevent memory issues
                if values.len() > 10000 {
                    values.remove(0);
                }
            }
            _ => {
                metrics.insert(name.to_string(), MetricValue::Histogram(vec![value]));
            }
        }

        // Add to timeseries
        self.add_timeseries_point(name, value).await;
    }

    /// Record a timer metric
    pub async fn record_timer(&self, name: &str, duration: Duration) {
        let mut metrics = self.metrics.write().await;
        metrics.insert(name.to_string(), MetricValue::Timer(duration));

        // Add to timeseries as milliseconds
        self.add_timeseries_point(name, duration.as_millis() as f64).await;
    }

    /// Add a point to timeseries
    async fn add_timeseries_point(&self, name: &str, value: f64) {
        let mut timeseries = self.timeseries.write().await;
        let points = timeseries.entry(name.to_string()).or_insert_with(Vec::new);
        
        points.push(TimeseriesPoint {
            timestamp: SystemTime::now(),
            value,
        });

        // Keep only last hour of data (assuming 1-second intervals)
        if points.len() > 3600 {
            points.remove(0);
        }
    }

    /// Get current metric value
    pub async fn get_metric(&self, name: &str) -> Option<MetricValue> {
        let metrics = self.metrics.read().await;
        metrics.get(name).cloned()
    }

    /// Get all metric names
    pub async fn get_metric_names(&self) -> Vec<String> {
        let metrics = self.metrics.read().await;
        metrics.keys().cloned().collect()
    }

    /// Get metric summary with statistics
    pub async fn get_metric_summary(&self, name: &str) -> Option<MetricSummary> {
        let timeseries = self.timeseries.read().await;
        let points = timeseries.get(name)?;

        if points.is_empty() {
            return None;
        }

        let values: Vec<f64> = points.iter().map(|p| p.value).collect();
        let mut sorted_values = values.clone();
        sorted_values.sort_by(|a, b| a.partial_cmp(b).unwrap());

        let min_value = sorted_values.first().copied().unwrap_or(0.0);
        let max_value = sorted_values.last().copied().unwrap_or(0.0);
        let avg_value = values.iter().sum::<f64>() / values.len() as f64;
        
        let p50_index = (sorted_values.len() as f64 * 0.50) as usize;
        let p95_index = (sorted_values.len() as f64 * 0.95) as usize;
        let p99_index = (sorted_values.len() as f64 * 0.99) as usize;
        
        let p50_value = sorted_values.get(p50_index).copied().unwrap_or(avg_value);
        let p95_value = sorted_values.get(p95_index).copied().unwrap_or(max_value);
        let p99_value = sorted_values.get(p99_index).copied().unwrap_or(max_value);

        // Calculate rate per second
        let elapsed_seconds = self.start_time.elapsed().as_secs_f64();
        let rate_per_second = if elapsed_seconds > 0.0 {
            values.len() as f64 / elapsed_seconds
        } else {
            0.0
        };

        let metrics = self.metrics.read().await;
        let metric_type = match metrics.get(name) {
            Some(MetricValue::Counter(_)) => "counter",
            Some(MetricValue::Gauge(_)) => "gauge",
            Some(MetricValue::Histogram(_)) => "histogram",
            Some(MetricValue::Timer(_)) => "timer",
            None => "unknown",
        };

        Some(MetricSummary {
            name: name.to_string(),
            metric_type: metric_type.to_string(),
            current_value: values.last().copied().unwrap_or(0.0),
            min_value,
            max_value,
            avg_value,
            p50_value,
            p95_value,
            p99_value,
            sample_count: values.len(),
            rate_per_second,
        })
    }

    /// Get all metric summaries
    pub async fn get_all_summaries(&self) -> Vec<MetricSummary> {
        let metric_names = self.get_metric_names().await;
        let mut summaries = Vec::new();

        for name in metric_names {
            if let Some(summary) = self.get_metric_summary(&name).await {
                summaries.push(summary);
            }
        }

        summaries.sort_by(|a, b| a.name.cmp(&b.name));
        summaries
    }

    /// Export metrics to Prometheus format
    pub async fn export_prometheus(&self) -> String {
        let summaries = self.get_all_summaries().await;
        let mut output = String::new();

        for summary in summaries {
            match summary.metric_type.as_str() {
                "counter" => {
                    output.push_str(&format!(
                        "# HELP {} A counter metric\n# TYPE {} counter\n{} {}\n\n",
                        summary.name, summary.name, summary.name, summary.current_value
                    ));
                }
                "gauge" => {
                    output.push_str(&format!(
                        "# HELP {} A gauge metric\n# TYPE {} gauge\n{} {}\n\n",
                        summary.name, summary.name, summary.name, summary.current_value
                    ));
                }
                "histogram" => {
                    output.push_str(&format!(
                        "# HELP {} A histogram metric\n# TYPE {} histogram\n",
                        summary.name, summary.name
                    ));
                    output.push_str(&format!("{}_bucket{{le=\"0.5\"}} {}\n", summary.name, summary.p50_value));
                    output.push_str(&format!("{}_bucket{{le=\"0.95\"}} {}\n", summary.name, summary.p95_value));
                    output.push_str(&format!("{}_bucket{{le=\"0.99\"}} {}\n", summary.name, summary.p99_value));
                    output.push_str(&format!("{}_bucket{{le=\"+Inf\"}} {}\n", summary.name, summary.max_value));
                    output.push_str(&format!("{}_count {}\n", summary.name, summary.sample_count));
                    output.push_str(&format!("{}_sum {}\n\n", summary.name, summary.avg_value * summary.sample_count as f64));
                }
                _ => {}
            }
        }

        output
    }

    /// Export metrics to JSON format
    pub async fn export_json(&self) -> Result<String> {
        let summaries = self.get_all_summaries().await;
        Ok(serde_json::to_string_pretty(&summaries)?)
    }

    /// Start background metrics collection
    pub async fn start_background_collection(&self) -> Result<()> {
        info!("🔍 Starting background metrics collection");
        
        let metrics = Arc::clone(&self.metrics);
        let timeseries = Arc::clone(&self.timeseries);
        let collection_active = Arc::clone(&self.collection_active);

        tokio::spawn(async move {
            let mut interval = interval(Duration::from_secs(1));
            
            while collection_active.load(Ordering::Relaxed) == 1 {
                interval.tick().await;
                
                // Collect system metrics
                Self::collect_system_metrics(&metrics, &timeseries).await;
                
                // Perform metric maintenance
                Self::maintain_metrics(&timeseries).await;
            }
            
            info!("📊 Background metrics collection stopped");
        });

        Ok(())
    }

    /// Stop background metrics collection
    pub async fn stop_background_collection(&self) {
        info!("🛑 Stopping background metrics collection");
        self.collection_active.store(0, Ordering::Relaxed);
    }

    /// Collect system-level metrics
    async fn collect_system_metrics(
        metrics: &Arc<RwLock<HashMap<String, MetricValue>>>,
        timeseries: &Arc<RwLock<HashMap<String, Vec<TimeseriesPoint>>>>
    ) {
        use sysinfo::{System, SystemExt, CpuExt};
        
        let mut system = System::new_all();
        system.refresh_all();

        let timestamp = SystemTime::now();

        // CPU metrics
        let cpu_usage = system.global_cpu_info().cpu_usage() as f64;
        {
            let mut metrics = metrics.write().await;
            metrics.insert("system_cpu_usage_percent".to_string(), MetricValue::Gauge(cpu_usage));
        }
        {
            let mut ts = timeseries.write().await;
            let points = ts.entry("system_cpu_usage_percent".to_string()).or_insert_with(Vec::new);
            points.push(TimeseriesPoint { timestamp, value: cpu_usage });
        }

        // Memory metrics
        let memory_used = (system.used_memory() / 1024 / 1024) as f64; // MB
        let memory_total = (system.total_memory() / 1024 / 1024) as f64; // MB
        let memory_usage_percent = if memory_total > 0.0 {
            (memory_used / memory_total) * 100.0
        } else {
            0.0
        };

        {
            let mut metrics = metrics.write().await;
            metrics.insert("system_memory_used_mb".to_string(), MetricValue::Gauge(memory_used));
            metrics.insert("system_memory_usage_percent".to_string(), MetricValue::Gauge(memory_usage_percent));
        }
        {
            let mut ts = timeseries.write().await;
            let points = ts.entry("system_memory_used_mb".to_string()).or_insert_with(Vec::new);
            points.push(TimeseriesPoint { timestamp, value: memory_used });
            let points = ts.entry("system_memory_usage_percent".to_string()).or_insert_with(Vec::new);
            points.push(TimeseriesPoint { timestamp, value: memory_usage_percent });
        }

        // Process count
        let process_count = system.processes().len() as f64;
        {
            let mut metrics = metrics.write().await;
            metrics.insert("system_process_count".to_string(), MetricValue::Gauge(process_count));
        }
        {
            let mut ts = timeseries.write().await;
            let points = ts.entry("system_process_count".to_string()).or_insert_with(Vec::new);
            points.push(TimeseriesPoint { timestamp, value: process_count });
        }

        // Load average (simplified - actual load average requires platform-specific code)
        let load_avg = cpu_usage / 100.0; // Simplified approximation
        {
            let mut metrics = metrics.write().await;
            metrics.insert("system_load_average".to_string(), MetricValue::Gauge(load_avg));
        }
        {
            let mut ts = timeseries.write().await;
            let points = ts.entry("system_load_average".to_string()).or_insert_with(Vec::new);
            points.push(TimeseriesPoint { timestamp, value: load_avg });
        }
    }

    /// Maintain metrics by cleaning old data
    async fn maintain_metrics(timeseries: &Arc<RwLock<HashMap<String, Vec<TimeseriesPoint>>>>) {
        let mut ts = timeseries.write().await;
        let cutoff_time = SystemTime::now() - Duration::from_secs(3600); // Keep 1 hour

        for (_, points) in ts.iter_mut() {
            points.retain(|point| point.timestamp > cutoff_time);
        }
    }

    /// Generate performance report
    pub async fn generate_performance_report(&self) -> Result<String> {
        let summaries = self.get_all_summaries().await;
        let mut report = String::new();

        report.push_str("# 🏆 CHAMPIONSHIP PERFORMANCE METRICS REPORT\n\n");
        report.push_str(&format!("Generated: {}\n", chrono::Utc::now().format("%Y-%m-%d %H:%M:%S UTC")));
        report.push_str(&format!("Test Duration: {:.1} seconds\n\n", self.start_time.elapsed().as_secs_f64()));

        // System Metrics
        report.push_str("## 📊 System Metrics\n\n");
        for summary in &summaries {
            if summary.name.starts_with("system_") {
                report.push_str(&format!(
                    "- **{}**: Current: {:.2}, Avg: {:.2}, Max: {:.2}, P95: {:.2}\n",
                    summary.name.replace("system_", "").replace("_", " "),
                    summary.current_value,
                    summary.avg_value,
                    summary.max_value,
                    summary.p95_value
                ));
            }
        }

        // Application Metrics
        report.push_str("\n## 🎯 Application Metrics\n\n");
        for summary in &summaries {
            if !summary.name.starts_with("system_") {
                report.push_str(&format!(
                    "- **{}** ({}): Current: {:.2}, Rate: {:.1}/sec, P95: {:.2}, Samples: {}\n",
                    summary.name,
                    summary.metric_type,
                    summary.current_value,
                    summary.rate_per_second,
                    summary.p95_value,
                    summary.sample_count
                ));
            }
        }

        // Performance Assessment
        report.push_str("\n## 🏆 Performance Assessment\n\n");
        
        let cpu_summary = summaries.iter().find(|s| s.name == "system_cpu_usage_percent");
        let memory_summary = summaries.iter().find(|s| s.name == "system_memory_usage_percent");
        
        if let Some(cpu) = cpu_summary {
            if cpu.max_value > 95.0 {
                report.push_str("- 🚨 **CRITICAL**: CPU reached critical levels (>95%)\n");
            } else if cpu.max_value > 80.0 {
                report.push_str("- ⚠️ **WARNING**: High CPU usage detected (>80%)\n");
            } else {
                report.push_str("- ✅ **GOOD**: CPU usage within acceptable limits\n");
            }
        }

        if let Some(memory) = memory_summary {
            if memory.max_value > 90.0 {
                report.push_str("- 🚨 **CRITICAL**: Memory usage reached critical levels (>90%)\n");
            } else if memory.max_value > 75.0 {
                report.push_str("- ⚠️ **WARNING**: High memory usage detected (>75%)\n");
            } else {
                report.push_str("- ✅ **GOOD**: Memory usage within acceptable limits\n");
            }
        }

        // Recommendations
        report.push_str("\n## 💡 Recommendations\n\n");
        
        if let Some(cpu) = cpu_summary {
            if cpu.max_value > 90.0 {
                report.push_str("- Scale CPU resources or optimize CPU-intensive operations\n");
            }
        }

        if let Some(memory) = memory_summary {
            if memory.max_value > 85.0 {
                report.push_str("- Increase memory allocation or optimize memory usage\n");
            }
        }

        let total_samples: usize = summaries.iter().map(|s| s.sample_count).sum();
        if total_samples > 100000 {
            report.push_str("- Consider increasing sampling interval to reduce overhead\n");
        }

        report.push_str("\n---\n*Generated by TerraFusion Championship Load Testing Framework*\n");

        Ok(report)
    }

    /// Reset all metrics
    pub async fn reset(&self) {
        let mut metrics = self.metrics.write().await;
        let mut timeseries = self.timeseries.write().await;
        
        metrics.clear();
        timeseries.clear();
        
        info!("🔄 All metrics have been reset");
    }

    /// Get metrics snapshot for external reporting
    pub async fn get_snapshot(&self) -> HashMap<String, MetricValue> {
        let metrics = self.metrics.read().await;
        metrics.clone()
    }
}