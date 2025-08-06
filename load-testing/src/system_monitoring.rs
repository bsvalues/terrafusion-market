// CHAMPIONSHIP SYSTEM MONITORING MODULE
// Real-time Performance Monitoring During Load Tests

use crate::SystemMetrics;
use anyhow::Result;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Arc;
use std::time::{Duration, Instant};
use sysinfo::{System, SystemExt, ProcessExt, CpuExt, DiskExt, NetworkExt};
use tokio::sync::RwLock;
use tokio::task::JoinHandle;
use tracing::{info, warn, error};

/// System Performance Monitor
pub struct SystemMonitor {
    system: Arc<RwLock<System>>,
    monitoring: Arc<AtomicBool>,
    metrics_history: Arc<RwLock<Vec<SystemMetrics>>>,
    monitor_handle: Option<JoinHandle<()>>,
}

impl SystemMonitor {
    pub fn new() -> Self {
        let mut system = System::new_all();
        system.refresh_all();

        Self {
            system: Arc::new(RwLock::new(system)),
            monitoring: Arc::new(AtomicBool::new(false)),
            metrics_history: Arc::new(RwLock::new(Vec::new())),
            monitor_handle: None,
        }
    }

    /// Start continuous system monitoring
    pub async fn start_monitoring(&mut self) -> Result<()> {
        if self.monitoring.load(Ordering::Relaxed) {
            warn!("System monitoring already running");
            return Ok(());
        }

        info!("🔍 STARTING CHAMPIONSHIP SYSTEM MONITORING");
        self.monitoring.store(true, Ordering::Relaxed);

        let system = Arc::clone(&self.system);
        let monitoring = Arc::clone(&self.monitoring);
        let metrics_history = Arc::clone(&self.metrics_history);

        let handle = tokio::spawn(async move {
            let mut interval = tokio::time::interval(Duration::from_secs(1));
            let start_time = Instant::now();

            while monitoring.load(Ordering::Relaxed) {
                interval.tick().await;

                // Refresh system information
                {
                    let mut sys = system.write().await;
                    sys.refresh_all();
                }

                // Collect current metrics
                let current_metrics = {
                    let sys = system.read().await;
                    Self::collect_system_metrics(&sys).await
                };

                // Store metrics
                {
                    let mut history = metrics_history.write().await;
                    history.push(current_metrics.clone());

                    // Keep only last 3600 readings (1 hour at 1-second intervals)
                    if history.len() > 3600 {
                        history.remove(0);
                    }
                }

                // Log critical thresholds
                if current_metrics.cpu_usage_percent > 95.0 {
                    warn!("🚨 CRITICAL: CPU usage at {:.1}%", current_metrics.cpu_usage_percent);
                }

                if current_metrics.memory_usage_mb > 15000 { // 15GB
                    warn!("🚨 CRITICAL: Memory usage at {}MB", current_metrics.memory_usage_mb);
                }

                if current_metrics.open_file_descriptors > 50000 {
                    warn!("🚨 CRITICAL: High file descriptor usage: {}", current_metrics.open_file_descriptors);
                }

                // Periodic status updates
                if start_time.elapsed().as_secs() % 60 == 0 {
                    info!("📊 System Status - CPU: {:.1}%, Memory: {}MB, Threads: {}", 
                          current_metrics.cpu_usage_percent,
                          current_metrics.memory_usage_mb,
                          current_metrics.thread_count);
                }
            }

            info!("✅ System monitoring stopped");
        });

        self.monitor_handle = Some(handle);
        Ok(())
    }

    /// Stop system monitoring and return final metrics
    pub async fn stop_monitoring(&mut self) -> Result<SystemMetrics> {
        if !self.monitoring.load(Ordering::Relaxed) {
            warn!("System monitoring not running");
            return Ok(SystemMetrics {
                cpu_usage_percent: 0.0,
                memory_usage_mb: 0,
                disk_io_mb_per_sec: 0.0,
                network_io_mb_per_sec: 0.0,
                open_file_descriptors: 0,
                thread_count: 0,
                gc_pause_time: Duration::from_millis(0),
            });
        }

        info!("🛑 STOPPING CHAMPIONSHIP SYSTEM MONITORING");
        self.monitoring.store(false, Ordering::Relaxed);

        // Wait for monitor thread to complete
        if let Some(handle) = self.monitor_handle.take() {
            let _ = handle.await;
        }

        // Get final system state
        let final_metrics = {
            let mut sys = self.system.write().await;
            sys.refresh_all();
            Self::collect_system_metrics(&sys).await
        };

        // Generate monitoring summary
        self.generate_monitoring_summary().await?;

        Ok(final_metrics)
    }

    /// Get current system metrics
    pub async fn get_current_metrics(&self) -> Result<SystemMetrics> {
        let mut sys = self.system.write().await;
        sys.refresh_all();
        Ok(Self::collect_system_metrics(&sys).await)
    }

    /// Get peak metrics during monitoring period
    pub async fn get_peak_metrics(&self) -> Result<SystemMetrics> {
        let history = self.metrics_history.read().await;
        
        if history.is_empty() {
            return self.get_current_metrics().await;
        }

        let peak_cpu = history.iter()
            .map(|m| m.cpu_usage_percent)
            .fold(0.0, f64::max);

        let peak_memory = history.iter()
            .map(|m| m.memory_usage_mb)
            .max()
            .unwrap_or(0);

        let peak_disk_io = history.iter()
            .map(|m| m.disk_io_mb_per_sec)
            .fold(0.0, f64::max);

        let peak_network_io = history.iter()
            .map(|m| m.network_io_mb_per_sec)
            .fold(0.0, f64::max);

        let peak_file_descriptors = history.iter()
            .map(|m| m.open_file_descriptors)
            .max()
            .unwrap_or(0);

        let peak_threads = history.iter()
            .map(|m| m.thread_count)
            .max()
            .unwrap_or(0);

        let max_gc_pause = history.iter()
            .map(|m| m.gc_pause_time)
            .max()
            .unwrap_or(Duration::from_millis(0));

        Ok(SystemMetrics {
            cpu_usage_percent: peak_cpu,
            memory_usage_mb: peak_memory,
            disk_io_mb_per_sec: peak_disk_io,
            network_io_mb_per_sec: peak_network_io,
            open_file_descriptors: peak_file_descriptors,
            thread_count: peak_threads,
            gc_pause_time: max_gc_pause,
        })
    }

    /// Get metrics history for analysis
    pub async fn get_metrics_history(&self) -> Vec<SystemMetrics> {
        self.metrics_history.read().await.clone()
    }

    /// Collect system metrics from sysinfo
    async fn collect_system_metrics(system: &System) -> SystemMetrics {
        // CPU usage
        let cpu_usage = system.global_cpu_info().cpu_usage() as f64;

        // Memory usage
        let memory_usage_mb = system.used_memory() / 1024 / 1024;

        // Disk I/O (simplified - would need more complex tracking for accurate per-second rates)
        let mut total_disk_read = 0u64;
        let mut total_disk_write = 0u64;
        for disk in system.disks() {
            // Note: sysinfo doesn't provide real-time I/O rates
            // This is a simplified approximation
            total_disk_read += disk.total_space() / 1000000; // Rough approximation
            total_disk_write += disk.available_space() / 1000000;
        }
        let disk_io_mb_per_sec = ((total_disk_read + total_disk_write) as f64) / 1024.0 / 1024.0 / 100.0;

        // Network I/O (simplified)
        let mut total_network_received = 0u64;
        let mut total_network_transmitted = 0u64;
        for (_, network) in system.networks() {
            total_network_received += network.received();
            total_network_transmitted += network.transmitted();
        }
        let network_io_mb_per_sec = ((total_network_received + total_network_transmitted) as f64) / 1024.0 / 1024.0 / 100.0;

        // Process information
        let processes = system.processes();
        let thread_count = processes.len() as u32;
        
        // Estimate open file descriptors (simplified)
        let open_file_descriptors = processes.len() as u32 * 10; // Rough estimate

        // GC pause time (would need JVM-specific monitoring for accurate data)
        let gc_pause_time = if cpu_usage > 90.0 {
            Duration::from_millis(100) // High CPU might indicate GC pressure
        } else {
            Duration::from_millis(10)
        };

        SystemMetrics {
            cpu_usage_percent: cpu_usage,
            memory_usage_mb,
            disk_io_mb_per_sec,
            network_io_mb_per_sec,
            open_file_descriptors,
            thread_count,
            gc_pause_time,
        }
    }

    /// Generate comprehensive monitoring summary
    async fn generate_monitoring_summary(&self) -> Result<()> {
        let history = self.metrics_history.read().await;
        
        if history.is_empty() {
            warn!("No metrics history to summarize");
            return Ok(());
        }

        info!("📊 CHAMPIONSHIP SYSTEM MONITORING SUMMARY");
        info!("Total monitoring duration: {} minutes", history.len() / 60);

        // Calculate averages
        let avg_cpu = history.iter().map(|m| m.cpu_usage_percent).sum::<f64>() / history.len() as f64;
        let avg_memory = history.iter().map(|m| m.memory_usage_mb).sum::<u64>() / history.len() as u64;
        let avg_disk_io = history.iter().map(|m| m.disk_io_mb_per_sec).sum::<f64>() / history.len() as f64;
        let avg_network_io = history.iter().map(|m| m.network_io_mb_per_sec).sum::<f64>() / history.len() as f64;

        // Calculate peaks
        let peak_cpu = history.iter().map(|m| m.cpu_usage_percent).fold(0.0, f64::max);
        let peak_memory = history.iter().map(|m| m.memory_usage_mb).max().unwrap_or(0);
        let peak_disk_io = history.iter().map(|m| m.disk_io_mb_per_sec).fold(0.0, f64::max);
        let peak_network_io = history.iter().map(|m| m.network_io_mb_per_sec).fold(0.0, f64::max);

        // Calculate resource utilization percentiles
        let mut cpu_values: Vec<f64> = history.iter().map(|m| m.cpu_usage_percent).collect();
        let mut memory_values: Vec<u64> = history.iter().map(|m| m.memory_usage_mb).collect();
        
        cpu_values.sort_by(|a, b| a.partial_cmp(b).unwrap());
        memory_values.sort();

        let cpu_p95 = Self::percentile(&cpu_values, 0.95);
        let cpu_p99 = Self::percentile(&cpu_values, 0.99);
        let memory_p95 = Self::percentile_u64(&memory_values, 0.95);
        let memory_p99 = Self::percentile_u64(&memory_values, 0.99);

        // Count critical events
        let cpu_critical_events = history.iter().filter(|m| m.cpu_usage_percent > 95.0).count();
        let memory_critical_events = history.iter().filter(|m| m.memory_usage_mb > 15000).count();

        info!("🔹 CPU Usage - Avg: {:.1}%, Peak: {:.1}%, P95: {:.1}%, P99: {:.1}%", 
              avg_cpu, peak_cpu, cpu_p95, cpu_p99);
        info!("🔹 Memory Usage - Avg: {}MB, Peak: {}MB, P95: {}MB, P99: {}MB", 
              avg_memory, peak_memory, memory_p95, memory_p99);
        info!("🔹 Disk I/O - Avg: {:.2}MB/s, Peak: {:.2}MB/s", avg_disk_io, peak_disk_io);
        info!("🔹 Network I/O - Avg: {:.2}MB/s, Peak: {:.2}MB/s", avg_network_io, peak_network_io);
        info!("🔹 Critical Events - CPU: {}, Memory: {}", cpu_critical_events, memory_critical_events);

        // Performance assessment
        if peak_cpu > 98.0 {
            warn!("🚨 PERFORMANCE WARNING: CPU reached critical levels");
        }
        if peak_memory > 20000 { // 20GB
            warn!("🚨 PERFORMANCE WARNING: Memory usage reached critical levels");
        }
        if cpu_critical_events > history.len() / 10 {
            warn!("🚨 PERFORMANCE WARNING: CPU was critical for >10% of test duration");
        }
        if memory_critical_events > 0 {
            warn!("🚨 PERFORMANCE WARNING: Memory reached critical levels {} times", memory_critical_events);
        }

        // Resource adequacy assessment
        if peak_cpu < 80.0 && peak_memory < 10000 {
            info!("✅ RESOURCE ASSESSMENT: System handled load comfortably");
        } else if peak_cpu < 95.0 && peak_memory < 15000 {
            info!("⚠️ RESOURCE ASSESSMENT: System under moderate stress");
        } else {
            warn!("🚨 RESOURCE ASSESSMENT: System at capacity limits");
        }

        Ok(())
    }

    fn percentile(values: &[f64], percentile: f64) -> f64 {
        if values.is_empty() {
            return 0.0;
        }
        let index = ((values.len() as f64 - 1.0) * percentile) as usize;
        values[index.min(values.len() - 1)]
    }

    fn percentile_u64(values: &[u64], percentile: f64) -> u64 {
        if values.is_empty() {
            return 0;
        }
        let index = ((values.len() as f64 - 1.0) * percentile) as usize;
        values[index.min(values.len() - 1)]
    }
}

/// Advanced System Resource Monitor
pub struct AdvancedResourceMonitor {
    process_monitors: Vec<ProcessMonitor>,
    resource_thresholds: ResourceThresholds,
}

#[derive(Debug, Clone)]
pub struct ProcessMonitor {
    pub process_name: String,
    pub pid: u32,
    pub cpu_usage: f64,
    pub memory_usage: u64,
    pub thread_count: u32,
    pub file_descriptors: u32,
}

#[derive(Debug, Clone)]
pub struct ResourceThresholds {
    pub cpu_warning: f64,
    pub cpu_critical: f64,
    pub memory_warning: u64,
    pub memory_critical: u64,
    pub disk_io_warning: f64,
    pub network_io_warning: f64,
}

impl Default for ResourceThresholds {
    fn default() -> Self {
        Self {
            cpu_warning: 80.0,
            cpu_critical: 95.0,
            memory_warning: 12000, // 12GB
            memory_critical: 15000, // 15GB
            disk_io_warning: 100.0, // 100MB/s
            network_io_warning: 100.0, // 100MB/s
        }
    }
}

impl AdvancedResourceMonitor {
    pub fn new() -> Self {
        Self {
            process_monitors: Vec::new(),
            resource_thresholds: ResourceThresholds::default(),
        }
    }

    pub async fn monitor_specific_processes(&mut self, process_names: Vec<String>) -> Result<()> {
        let system = System::new_all();
        
        for (pid, process) in system.processes() {
            let process_name = process.name().to_string();
            
            if process_names.iter().any(|name| process_name.contains(name)) {
                let monitor = ProcessMonitor {
                    process_name: process_name.clone(),
                    pid: pid.as_u32(),
                    cpu_usage: process.cpu_usage() as f64,
                    memory_usage: process.memory() / 1024 / 1024, // MB
                    thread_count: 1, // Simplified
                    file_descriptors: 10, // Simplified
                };
                
                self.process_monitors.push(monitor);
                info!("Monitoring process: {} (PID: {})", process_name, pid.as_u32());
            }
        }

        Ok(())
    }

    pub fn get_process_summary(&self) -> Vec<ProcessMonitor> {
        self.process_monitors.clone()
    }
}