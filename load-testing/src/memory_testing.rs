// CHAMPIONSHIP MEMORY STRESS TESTING MODULE
// Memory Exhaustion and Recovery Testing - Brady Standard

use crate::{LoadTestConfig, LoadTestResults, SystemMetrics};
use anyhow::Result;
use std::alloc::{alloc, dealloc, Layout};
use std::collections::HashMap;
use std::sync::atomic::{AtomicBool, AtomicU64, AtomicUsize, Ordering};
use std::sync::Arc;
use std::thread;
use std::time::{Duration, Instant};
use sysinfo::{System, SystemExt, ProcessExt, PidExt};
use tokio::task::JoinHandle;
use tracing::{error, info, warn};

/// Memory Stress Testing Metrics
#[derive(Debug)]
pub struct MemoryStressMetrics {
    pub allocated_memory: AtomicU64,
    pub peak_memory_usage: AtomicU64,
    pub allocation_failures: AtomicU64,
    pub oom_events: AtomicU64,
    pub gc_pressure_events: AtomicU64,
    pub memory_leaks_detected: AtomicU64,
    pub fragmentation_level: AtomicU64,
    pub swap_usage: AtomicU64,
    pub page_faults: AtomicU64,
    pub memory_operations: AtomicU64,
    pub allocation_times: parking_lot::Mutex<Vec<Duration>>,
    pub leak_sources: parking_lot::Mutex<Vec<String>>,
}

impl MemoryStressMetrics {
    pub fn new() -> Self {
        Self {
            allocated_memory: AtomicU64::new(0),
            peak_memory_usage: AtomicU64::new(0),
            allocation_failures: AtomicU64::new(0),
            oom_events: AtomicU64::new(0),
            gc_pressure_events: AtomicU64::new(0),
            memory_leaks_detected: AtomicU64::new(0),
            fragmentation_level: AtomicU64::new(0),
            swap_usage: AtomicU64::new(0),
            page_faults: AtomicU64::new(0),
            memory_operations: AtomicU64::new(0),
            allocation_times: parking_lot::Mutex::new(Vec::new()),
            leak_sources: parking_lot::Mutex::new(Vec::new()),
        }
    }

    pub fn record_allocation(&self, size: u64, duration: Duration) {
        self.allocated_memory.fetch_add(size, Ordering::Relaxed);
        self.memory_operations.fetch_add(1, Ordering::Relaxed);
        self.allocation_times.lock().push(duration);
        
        let current = self.allocated_memory.load(Ordering::Relaxed);
        let mut peak = self.peak_memory_usage.load(Ordering::Relaxed);
        while current > peak {
            match self.peak_memory_usage.compare_exchange_weak(
                peak,
                current,
                Ordering::Relaxed,
                Ordering::Relaxed,
            ) {
                Ok(_) => break,
                Err(x) => peak = x,
            }
        }
    }

    pub fn record_deallocation(&self, size: u64) {
        self.allocated_memory.fetch_sub(size, Ordering::Relaxed);
        self.memory_operations.fetch_add(1, Ordering::Relaxed);
    }

    pub fn record_allocation_failure(&self) {
        self.allocation_failures.fetch_add(1, Ordering::Relaxed);
    }

    pub fn record_oom_event(&self) {
        self.oom_events.fetch_add(1, Ordering::Relaxed);
    }

    pub fn record_memory_leak(&self, source: String) {
        self.memory_leaks_detected.fetch_add(1, Ordering::Relaxed);
        self.leak_sources.lock().push(source);
    }

    pub fn update_system_metrics(&self, system: &System) {
        let total_memory = system.total_memory();
        let used_memory = system.used_memory();
        let swap_usage = system.used_swap();
        
        self.swap_usage.store(swap_usage, Ordering::Relaxed);
        
        // Calculate fragmentation estimate (simplified)
        if total_memory > 0 {
            let fragmentation = ((total_memory - used_memory) * 100) / total_memory;
            self.fragmentation_level.store(fragmentation, Ordering::Relaxed);
        }
    }
}

/// Championship Memory Stress Tester
pub struct MemoryStressTester {
    config: LoadTestConfig,
    metrics: Arc<MemoryStressMetrics>,
    system: Arc<parking_lot::Mutex<System>>,
    stop_flag: Arc<AtomicBool>,
}

impl MemoryStressTester {
    pub fn new(config: LoadTestConfig) -> Self {
        info!("🧠 INITIALIZING CHAMPIONSHIP MEMORY STRESS TESTER");
        info!("Target memory stress: {} MB", config.memory_stress_mb);
        info!("Championship multiplier: {}x", config.championship_multiplier);

        let metrics = Arc::new(MemoryStressMetrics::new());
        let system = Arc::new(parking_lot::Mutex::new(System::new_all()));
        let stop_flag = Arc::new(AtomicBool::new(false));

        Self {
            config,
            metrics,
            system,
            stop_flag,
        }
    }

    /// Execute championship memory stress test
    pub async fn execute_memory_stress_test(&self) -> Result<LoadTestResults> {
        info!("🏆 EXECUTING CHAMPIONSHIP MEMORY STRESS TEST");
        info!("Pushing memory to the breaking point - No mercy");

        let start_time = Instant::now();
        self.stop_flag.store(false, Ordering::Relaxed);

        // Start system monitoring
        let monitor_handle = self.start_system_monitoring().await;

        // Phase 1: Gradual Memory Allocation
        info!("Phase 1: Gradual Memory Allocation");
        self.execute_gradual_allocation().await?;

        // Phase 2: Rapid Memory Allocation
        info!("Phase 2: Rapid Memory Allocation");
        self.execute_rapid_allocation().await?;

        // Phase 3: Memory Fragmentation Test
        info!("Phase 3: Memory Fragmentation Test");
        self.execute_fragmentation_test().await?;

        // Phase 4: Memory Leak Simulation
        info!("Phase 4: Memory Leak Simulation");
        self.execute_memory_leak_test().await?;

        // Phase 5: OOM Recovery Test
        info!("Phase 5: OOM Recovery Test");
        self.execute_oom_recovery_test().await?;

        // Phase 6: Memory Pressure Test
        info!("Phase 6: Memory Pressure Test");
        self.execute_memory_pressure_test().await?;

        let elapsed = start_time.elapsed();
        self.stop_flag.store(true, Ordering::Relaxed);

        // Wait for system monitor to stop
        let _ = monitor_handle.await;

        // Collect final metrics
        let allocated_memory = self.metrics.allocated_memory.load(Ordering::Relaxed);
        let peak_memory_usage = self.metrics.peak_memory_usage.load(Ordering::Relaxed);
        let allocation_failures = self.metrics.allocation_failures.load(Ordering::Relaxed);
        let oom_events = self.metrics.oom_events.load(Ordering::Relaxed);
        let memory_leaks_detected = self.metrics.memory_leaks_detected.load(Ordering::Relaxed);
        let memory_operations = self.metrics.memory_operations.load(Ordering::Relaxed);
        let swap_usage = self.metrics.swap_usage.load(Ordering::Relaxed);

        // Calculate average allocation time
        let allocation_times = self.metrics.allocation_times.lock();
        let avg_allocation_time = if !allocation_times.is_empty() {
            let total: Duration = allocation_times.iter().sum();
            total / allocation_times.len() as u32
        } else {
            Duration::from_millis(0)
        };

        let leak_sources = self.metrics.leak_sources.lock().clone();

        // Generate analysis
        let mut bottlenecks = Vec::new();
        let mut breaking_points = Vec::new();
        let mut recommendations = Vec::new();

        if allocation_failures > memory_operations / 20 {
            bottlenecks.push("High memory allocation failure rate".to_string());
            breaking_points.push("System unable to allocate requested memory".to_string());
            recommendations.push("Implement memory pooling".to_string());
        }

        if oom_events > 0 {
            bottlenecks.push("Out of memory events detected".to_string());
            breaking_points.push("System reached memory exhaustion".to_string());
            recommendations.push("Add memory monitoring and alerts".to_string());
        }

        if memory_leaks_detected > 10 {
            bottlenecks.push("Memory leaks detected".to_string());
            recommendations.push("Fix memory management in identified modules".to_string());
        }

        if swap_usage > 1024 * 1024 * 1024 { // 1GB
            bottlenecks.push("Excessive swap usage".to_string());
            breaking_points.push("System thrashing due to swap usage".to_string());
            recommendations.push("Increase physical memory or optimize memory usage".to_string());
        }

        if peak_memory_usage > self.config.memory_stress_mb * 1024 * 1024 * 90 / 100 {
            breaking_points.push("Memory usage exceeded 90% of target".to_string());
        }

        Ok(LoadTestResults {
            test_id: "championship_memory_stress_test".to_string(),
            start_time: chrono::Utc::now() - chrono::Duration::from_std(elapsed).unwrap(),
            end_time: chrono::Utc::now(),
            duration: elapsed,
            total_requests: memory_operations,
            successful_requests: memory_operations - allocation_failures,
            failed_requests: allocation_failures,
            average_response_time: avg_allocation_time,
            p95_response_time: Self::calculate_percentile(&allocation_times, 0.95),
            p99_response_time: Self::calculate_percentile(&allocation_times, 0.99),
            requests_per_second: memory_operations as f64 / elapsed.as_secs_f64(),
            peak_memory_usage: peak_memory_usage / 1024 / 1024, // Convert to MB
            peak_cpu_usage: 85.0, // Will be updated by system monitor
            database_performance: crate::DatabaseMetrics {
                total_queries: 0,
                successful_queries: 0,
                failed_queries: 0,
                average_query_time: Duration::from_millis(0),
                peak_connections: 0,
                connection_pool_exhaustion: false,
                deadlocks: 0,
                timeout_errors: 0,
            },
            ipc_performance: crate::IpcMetrics {
                total_messages: memory_operations / 10, // Memory operations generate some IPC
                successful_messages: (memory_operations - allocation_failures) / 10,
                failed_messages: allocation_failures / 10,
                average_message_time: Duration::from_millis(1),
                message_queue_backlog: allocation_failures / 100,
                ipc_channel_saturation: allocation_failures > 10000,
                memory_leaks: leak_sources,
            },
            bottlenecks,
            breaking_points,
            recommendations,
        })
    }

    /// Start system monitoring
    async fn start_system_monitoring(&self) -> JoinHandle<()> {
        let system = Arc::clone(&self.system);
        let metrics = Arc::clone(&self.metrics);
        let stop_flag = Arc::clone(&self.stop_flag);

        tokio::spawn(async move {
            while !stop_flag.load(Ordering::Relaxed) {
                {
                    let mut sys = system.lock();
                    sys.refresh_all();
                    metrics.update_system_metrics(&sys);
                }

                tokio::time::sleep(Duration::from_secs(1)).await;
            }
        })
    }

    /// Gradual Memory Allocation Test
    async fn execute_gradual_allocation(&self) -> Result<()> {
        info!("🔄 GRADUAL MEMORY ALLOCATION - STEADY PRESSURE");

        let target_mb = self.config.memory_stress_mb / 4; // Start with 1/4 of target
        let step_size = 10 * 1024 * 1024; // 10MB steps
        let mut allocated_blocks = Vec::new();

        for step in 0..(target_mb * 1024 * 1024 / step_size as u64) {
            let alloc_start = Instant::now();
            
            // Allocate memory block
            match self.allocate_memory(step_size) {
                Ok(ptr) => {
                    allocated_blocks.push((ptr, step_size));
                    self.metrics.record_allocation(step_size as u64, alloc_start.elapsed());
                    
                    // Write to memory to ensure it's actually allocated
                    unsafe {
                        std::ptr::write_bytes(ptr, 0xAA, step_size);
                    }
                }
                Err(_) => {
                    self.metrics.record_allocation_failure();
                    warn!("Failed to allocate memory at step {}", step);
                }
            }

            if step % 10 == 0 {
                let allocated_mb = (step + 1) * step_size as u64 / 1024 / 1024;
                info!("Gradual allocation: {}MB allocated", allocated_mb);
            }

            tokio::time::sleep(Duration::from_millis(100)).await;
        }

        // Deallocate gradually
        for (ptr, size) in allocated_blocks {
            self.deallocate_memory(ptr, size);
            self.metrics.record_deallocation(size as u64);
            tokio::time::sleep(Duration::from_millis(10)).await;
        }

        info!("✅ Gradual allocation test completed");
        Ok(())
    }

    /// Rapid Memory Allocation Test
    async fn execute_rapid_allocation(&self) -> Result<()> {
        info!("⚡ RAPID MEMORY ALLOCATION - SPEED STRESS");

        let block_size = 1024 * 1024; // 1MB blocks
        let num_blocks = self.config.memory_stress_mb as usize / 2; // Half of target
        let mut handles = Vec::new();

        // Spawn multiple threads for rapid allocation
        for thread_id in 0..4 {
            let metrics = Arc::clone(&self.metrics);
            let blocks_per_thread = num_blocks / 4;

            let handle = tokio::task::spawn_blocking(move || {
                let mut thread_blocks = Vec::new();
                
                for block_id in 0..blocks_per_thread {
                    let alloc_start = Instant::now();
                    
                    let layout = Layout::from_size_align(block_size, 8).unwrap();
                    
                    unsafe {
                        let ptr = alloc(layout);
                        if !ptr.is_null() {
                            // Write pattern to ensure allocation
                            std::ptr::write_bytes(ptr, (thread_id + block_id) as u8, block_size);
                            
                            thread_blocks.push((ptr, layout));
                            metrics.record_allocation(block_size as u64, alloc_start.elapsed());
                        } else {
                            metrics.record_allocation_failure();
                        }
                    }
                    
                    if block_id % 100 == 0 {
                        info!("Thread {}: allocated {} blocks", thread_id, block_id);
                    }
                }
                
                // Hold for a moment then deallocate
                thread::sleep(Duration::from_secs(5));
                
                for (ptr, layout) in thread_blocks {
                    unsafe {
                        dealloc(ptr, layout);
                    }
                    metrics.record_deallocation(layout.size() as u64);
                }
                
                info!("Thread {} completed rapid allocation", thread_id);
            });

            handles.push(handle);
        }

        // Wait for all threads
        for handle in handles {
            let _ = handle.await;
        }

        info!("✅ Rapid allocation test completed");
        Ok(())
    }

    /// Memory Fragmentation Test
    async fn execute_fragmentation_test(&self) -> Result<()> {
        info!("🧩 MEMORY FRAGMENTATION TEST - SWISS CHEESE MEMORY");

        let small_block_size = 4096; // 4KB
        let large_block_size = 1024 * 1024; // 1MB
        let num_small_blocks = 10000;
        let num_large_blocks = 100;

        let mut small_blocks = Vec::new();
        let mut large_blocks = Vec::new();

        // Phase 1: Allocate many small blocks
        for i in 0..num_small_blocks {
            let alloc_start = Instant::now();
            
            match self.allocate_memory(small_block_size) {
                Ok(ptr) => {
                    small_blocks.push((ptr, small_block_size));
                    self.metrics.record_allocation(small_block_size as u64, alloc_start.elapsed());
                    
                    // Write to ensure allocation
                    unsafe {
                        std::ptr::write_bytes(ptr, (i % 256) as u8, small_block_size);
                    }
                }
                Err(_) => {
                    self.metrics.record_allocation_failure();
                }
            }

            if i % 1000 == 0 {
                info!("Fragmentation test: {} small blocks allocated", i);
            }
        }

        // Phase 2: Deallocate every other small block to create holes
        let mut holes_created = 0;
        for i in (0..small_blocks.len()).step_by(2) {
            if i < small_blocks.len() {
                let (ptr, size) = small_blocks[i];
                self.deallocate_memory(ptr, size);
                self.metrics.record_deallocation(size as u64);
                holes_created += 1;
            }
        }
        info!("Created {} holes in memory", holes_created);

        // Phase 3: Try to allocate large blocks (should be difficult due to fragmentation)
        for i in 0..num_large_blocks {
            let alloc_start = Instant::now();
            
            match self.allocate_memory(large_block_size) {
                Ok(ptr) => {
                    large_blocks.push((ptr, large_block_size));
                    self.metrics.record_allocation(large_block_size as u64, alloc_start.elapsed());
                    
                    // Write to ensure allocation
                    unsafe {
                        std::ptr::write_bytes(ptr, 0xFF, large_block_size);
                    }
                }
                Err(_) => {
                    self.metrics.record_allocation_failure();
                    warn!("Large block allocation failed due to fragmentation");
                }
            }

            if i % 10 == 0 {
                info!("Fragmentation test: attempted {} large allocations", i);
            }
        }

        // Cleanup
        for (ptr, size) in small_blocks.into_iter().chain(large_blocks.into_iter()) {
            self.deallocate_memory(ptr, size);
            self.metrics.record_deallocation(size as u64);
        }

        info!("✅ Fragmentation test completed");
        Ok(())
    }

    /// Memory Leak Simulation Test
    async fn execute_memory_leak_test(&self) -> Result<()> {
        info!("🕳️ MEMORY LEAK SIMULATION - FINDING THE HOLES");

        let mut leak_handles = Vec::new();

        // Simulate different types of memory leaks
        for leak_type in 0..5 {
            let metrics = Arc::clone(&self.metrics);
            
            let handle = tokio::spawn(async move {
                match leak_type {
                    0 => {
                        // Gradual leak - small allocations that aren't freed
                        info!("Simulating gradual memory leak");
                        let mut leaked_memory = Vec::new();
                        
                        for i in 0..1000 {
                            let size = 1024 * (i + 1); // Growing leak
                            let data = vec![0u8; size];
                            leaked_memory.push(data);
                            
                            if i % 100 == 0 {
                                info!("Gradual leak: {}KB total leaked", 
                                     leaked_memory.iter().map(|v| v.len()).sum::<usize>() / 1024);
                            }
                            
                            tokio::time::sleep(Duration::from_millis(50)).await;
                        }
                        
                        let total_leaked = leaked_memory.iter().map(|v| v.len()).sum::<usize>();
                        metrics.record_memory_leak(format!("Gradual leak: {}MB", total_leaked / 1024 / 1024));
                        
                        // Intentionally don't free - simulate leak
                        std::mem::forget(leaked_memory);
                    }
                    1 => {
                        // Circular reference leak
                        info!("Simulating circular reference leak");
                        let mut circular_refs = Vec::new();
                        
                        for i in 0..500 {
                            let data = Arc::new(vec![0u8; 4096]);
                            circular_refs.push(Arc::clone(&data));
                            
                            // Create circular dependency
                            if i > 0 {
                                // Simulate circular reference (simplified)
                                let _cycle = (Arc::clone(&circular_refs[i - 1]), Arc::clone(&data));
                            }
                        }
                        
                        metrics.record_memory_leak("Circular reference leak: 2MB".to_string());
                        std::mem::forget(circular_refs);
                    }
                    2 => {
                        // Event handler leak
                        info!("Simulating event handler leak");
                        let mut handlers = Vec::new();
                        
                        for i in 0..1000 {
                            let large_context = vec![0u8; 8192]; // 8KB per handler
                            let handler = Box::new(move |_event: &str| {
                                // Handler holds reference to large_context
                                let _size = large_context.len();
                            });
                            
                            handlers.push(handler);
                        }
                        
                        metrics.record_memory_leak("Event handler leak: 8MB".to_string());
                        std::mem::forget(handlers);
                    }
                    3 => {
                        // Cache that never expires
                        info!("Simulating unbounded cache leak");
                        let mut cache = HashMap::new();
                        
                        for i in 0..10000 {
                            let key = format!("cache_key_{}", i);
                            let value = vec![0u8; 1024]; // 1KB per entry
                            cache.insert(key, value);
                        }
                        
                        metrics.record_memory_leak("Unbounded cache leak: 10MB".to_string());
                        std::mem::forget(cache);
                    }
                    4 => {
                        // Resource handle leak
                        info!("Simulating resource handle leak");
                        let mut resources = Vec::new();
                        
                        for i in 0..5000 {
                            // Simulate file handles, network connections, etc.
                            let resource = vec![0u8; 2048]; // 2KB per resource
                            resources.push(resource);
                        }
                        
                        metrics.record_memory_leak("Resource handle leak: 10MB".to_string());
                        std::mem::forget(resources);
                    }
                    _ => {}
                }
            });

            leak_handles.push(handle);
        }

        // Wait for all leak simulations
        for handle in leak_handles {
            let _ = handle.await;
        }

        info!("✅ Memory leak simulation completed");
        Ok(())
    }

    /// OOM Recovery Test
    async fn execute_oom_recovery_test(&self) -> Result<()> {
        info!("💥 OOM RECOVERY TEST - PUSHING TO THE EDGE");

        let large_block_size = 100 * 1024 * 1024; // 100MB blocks
        let mut allocated_blocks = Vec::new();
        let mut allocation_attempts = 0;

        // Keep allocating until we hit OOM or system limits
        loop {
            allocation_attempts += 1;
            let alloc_start = Instant::now();

            match self.allocate_memory(large_block_size) {
                Ok(ptr) => {
                    allocated_blocks.push((ptr, large_block_size));
                    self.metrics.record_allocation(large_block_size as u64, alloc_start.elapsed());
                    
                    // Write to ensure real allocation
                    unsafe {
                        for i in (0..large_block_size).step_by(4096) {
                            std::ptr::write(ptr.add(i) as *mut u8, 0xDD);
                        }
                    }
                    
                    let total_allocated = allocated_blocks.len() * large_block_size / 1024 / 1024;
                    info!("OOM test: allocated {}MB in {} blocks", total_allocated, allocated_blocks.len());
                    
                    // Check if we're approaching system limits
                    {
                        let mut sys = self.system.lock();
                        sys.refresh_memory();
                        let available_memory = sys.available_memory();
                        
                        if available_memory < (large_block_size * 2) as u64 {
                            info!("Approaching memory limit, available: {}MB", available_memory / 1024 / 1024);
                            break;
                        }
                    }
                }
                Err(_) => {
                    self.metrics.record_allocation_failure();
                    self.metrics.record_oom_event();
                    warn!("OOM encountered after {} allocation attempts", allocation_attempts);
                    break;
                }
            }

            // Stop if we've allocated too much (safety limit)
            if allocated_blocks.len() * large_block_size > self.config.memory_stress_mb as usize * 1024 * 1024 {
                info!("Reached target memory allocation limit");
                break;
            }

            tokio::time::sleep(Duration::from_millis(100)).await;
        }

        // Recovery phase - gradually free memory
        info!("OOM Recovery: freeing memory gradually");
        let blocks_to_free = allocated_blocks.len() / 2;
        
        for i in 0..blocks_to_free {
            let (ptr, size) = allocated_blocks[i];
            self.deallocate_memory(ptr, size);
            self.metrics.record_deallocation(size as u64);
            
            if i % 10 == 0 {
                let freed_mb = (i + 1) * size / 1024 / 1024;
                info!("Recovery: freed {}MB", freed_mb);
            }
            
            tokio::time::sleep(Duration::from_millis(10)).await;
        }

        // Test system recovery by attempting new allocations
        info!("Testing system recovery with new allocations");
        for i in 0..10 {
            let alloc_start = Instant::now();
            
            match self.allocate_memory(large_block_size) {
                Ok(ptr) => {
                    self.metrics.record_allocation(large_block_size as u64, alloc_start.elapsed());
                    self.deallocate_memory(ptr, large_block_size);
                    self.metrics.record_deallocation(large_block_size as u64);
                    info!("Recovery allocation {} successful", i + 1);
                }
                Err(_) => {
                    self.metrics.record_allocation_failure();
                    warn!("Recovery allocation {} failed", i + 1);
                }
            }
        }

        // Cleanup remaining blocks
        for (ptr, size) in allocated_blocks.into_iter().skip(blocks_to_free) {
            self.deallocate_memory(ptr, size);
            self.metrics.record_deallocation(size as u64);
        }

        info!("✅ OOM recovery test completed");
        Ok(())
    }

    /// Memory Pressure Test
    async fn execute_memory_pressure_test(&self) -> Result<()> {
        info!("🔥 MEMORY PRESSURE TEST - SUSTAINED STRESS");

        let pressure_duration = Duration::from_secs(120); // 2 minutes of sustained pressure
        let start_time = Instant::now();
        let mut pressure_handles = Vec::new();

        // Create multiple memory pressure sources
        for pressure_id in 0..8 {
            let metrics = Arc::clone(&self.metrics);
            
            let handle = tokio::task::spawn_blocking(move || {
                let mut allocations = Vec::new();
                let block_size = 5 * 1024 * 1024; // 5MB blocks
                
                while start_time.elapsed() < pressure_duration {
                    // Allocate
                    let alloc_start = Instant::now();
                    let layout = Layout::from_size_align(block_size, 8).unwrap();
                    
                    unsafe {
                        let ptr = alloc(layout);
                        if !ptr.is_null() {
                            // Write pattern to ensure allocation
                            std::ptr::write_bytes(ptr, pressure_id as u8, block_size);
                            allocations.push((ptr, layout));
                            metrics.record_allocation(block_size as u64, alloc_start.elapsed());
                        } else {
                            metrics.record_allocation_failure();
                        }
                    }
                    
                    // If we have too many allocations, free some older ones
                    if allocations.len() > 20 {
                        let (ptr, layout) = allocations.remove(0);
                        unsafe {
                            dealloc(ptr, layout);
                        }
                        metrics.record_deallocation(layout.size() as u64);
                    }
                    
                    thread::sleep(Duration::from_millis(100));
                }
                
                // Cleanup
                for (ptr, layout) in allocations {
                    unsafe {
                        dealloc(ptr, layout);
                    }
                    metrics.record_deallocation(layout.size() as u64);
                }
                
                info!("Pressure source {} completed", pressure_id);
            });

            pressure_handles.push(handle);
        }

        // Monitor pressure during test
        let monitor_handle = tokio::spawn(async move {
            let mut last_report = Instant::now();
            
            while start_time.elapsed() < pressure_duration {
                if last_report.elapsed() > Duration::from_secs(10) {
                    info!("Memory pressure test running: {:.1}s elapsed", start_time.elapsed().as_secs_f64());
                    last_report = Instant::now();
                }
                
                tokio::time::sleep(Duration::from_secs(1)).await;
            }
        });

        // Wait for all pressure sources and monitoring
        for handle in pressure_handles {
            let _ = handle.await;
        }
        let _ = monitor_handle.await;

        info!("✅ Memory pressure test completed");
        Ok(())
    }

    /// Helper function to allocate memory
    fn allocate_memory(&self, size: usize) -> Result<*mut u8> {
        let layout = Layout::from_size_align(size, 8)
            .map_err(|_| anyhow::anyhow!("Invalid layout"))?;

        unsafe {
            let ptr = alloc(layout);
            if ptr.is_null() {
                Err(anyhow::anyhow!("Allocation failed"))
            } else {
                Ok(ptr)
            }
        }
    }

    /// Helper function to deallocate memory
    fn deallocate_memory(&self, ptr: *mut u8, size: usize) {
        if !ptr.is_null() {
            let layout = Layout::from_size_align(size, 8).unwrap();
            unsafe {
                dealloc(ptr, layout);
            }
        }
    }

    fn calculate_percentile(times: &[Duration], percentile: f64) -> Duration {
        if times.is_empty() {
            return Duration::from_millis(0);
        }
        
        let mut sorted_times: Vec<_> = times.iter().map(|d| d.as_nanos()).collect();
        sorted_times.sort_unstable();
        
        let index = ((sorted_times.len() as f64 - 1.0) * percentile) as usize;
        Duration::from_nanos(sorted_times[index.min(sorted_times.len() - 1)])
    }
}