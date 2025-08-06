// CHAMPIONSHIP LOAD TESTING CONFIGURATION MODULE
// Configuration Management for Load Testing Framework

use crate::LoadTestConfig;
use anyhow::{anyhow, Result};
use serde::{Deserialize, Serialize};
use std::fs;
use std::path::Path;
use std::time::Duration;

/// Extended load test configuration with environment-specific settings
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ExtendedLoadTestConfig {
    pub base_config: LoadTestConfig,
    pub environment: TestEnvironment,
    pub monitoring: MonitoringConfig,
    pub reporting: ReportingConfig,
    pub thresholds: PerformanceThresholds,
    pub automation: AutomationConfig,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TestEnvironment {
    pub name: String, // "development", "staging", "production"
    pub base_urls: Vec<String>,
    pub database_urls: Vec<String>,
    pub authentication: AuthenticationConfig,
    pub network_conditions: NetworkConditions,
    pub resource_limits: ResourceLimits,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AuthenticationConfig {
    pub enabled: bool,
    pub auth_type: String, // "bearer", "basic", "oauth2"
    pub credentials: Option<String>, // Path to credentials file
    pub token_refresh_interval: Duration,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NetworkConditions {
    pub latency_ms: u32,
    pub bandwidth_mbps: u32,
    pub packet_loss_percent: f64,
    pub jitter_ms: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResourceLimits {
    pub max_cpu_percent: f64,
    pub max_memory_mb: u64,
    pub max_disk_io_mb_per_sec: f64,
    pub max_network_io_mb_per_sec: f64,
    pub max_file_descriptors: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MonitoringConfig {
    pub enabled: bool,
    pub sampling_interval_seconds: u32,
    pub metrics_retention_hours: u32,
    pub alert_thresholds: AlertThresholds,
    pub export_formats: Vec<String>, // "prometheus", "grafana", "json"
    pub real_time_dashboard: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AlertThresholds {
    pub cpu_warning_percent: f64,
    pub cpu_critical_percent: f64,
    pub memory_warning_mb: u64,
    pub memory_critical_mb: u64,
    pub response_time_warning_ms: u64,
    pub response_time_critical_ms: u64,
    pub error_rate_warning_percent: f64,
    pub error_rate_critical_percent: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ReportingConfig {
    pub output_directory: String,
    pub formats: Vec<String>, // "html", "json", "csv", "pdf"
    pub include_raw_data: bool,
    pub generate_charts: bool,
    pub auto_upload: Option<String>, // S3, GCS, etc.
    pub notification_webhooks: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PerformanceThresholds {
    pub min_requests_per_second: f64,
    pub max_average_response_time_ms: u64,
    pub max_p95_response_time_ms: u64,
    pub max_p99_response_time_ms: u64,
    pub min_success_rate_percent: f64,
    pub max_error_rate_percent: f64,
    pub max_cpu_utilization_percent: f64,
    pub max_memory_utilization_mb: u64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AutomationConfig {
    pub enabled: bool,
    pub schedule: Option<String>, // Cron expression
    pub auto_scale: AutoScaleConfig,
    pub failure_handling: FailureHandlingConfig,
    pub integration: IntegrationConfig,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AutoScaleConfig {
    pub enabled: bool,
    pub min_instances: u32,
    pub max_instances: u32,
    pub scale_up_threshold: f64,
    pub scale_down_threshold: f64,
    pub cooldown_seconds: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FailureHandlingConfig {
    pub auto_retry: bool,
    pub max_retries: u32,
    pub backoff_strategy: String, // "linear", "exponential"
    pub circuit_breaker: bool,
    pub fallback_configuration: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IntegrationConfig {
    pub ci_cd_integration: bool,
    pub quality_gates: Vec<QualityGate>,
    pub deployment_triggers: Vec<String>,
    pub notification_channels: Vec<NotificationChannel>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct QualityGate {
    pub name: String,
    pub metric: String,
    pub operator: String, // ">=", "<=", "==", "!=", ">", "<"
    pub threshold: f64,
    pub failure_action: String, // "block", "warn", "ignore"
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NotificationChannel {
    pub name: String,
    pub channel_type: String, // "slack", "email", "webhook", "teams"
    pub endpoint: String,
    pub conditions: Vec<String>,
}

impl Default for ExtendedLoadTestConfig {
    fn default() -> Self {
        Self {
            base_config: LoadTestConfig::default(),
            environment: TestEnvironment {
                name: "development".to_string(),
                base_urls: vec!["http://localhost:3000".to_string()],
                database_urls: vec!["sqlite://./test.db".to_string()],
                authentication: AuthenticationConfig {
                    enabled: false,
                    auth_type: "bearer".to_string(),
                    credentials: None,
                    token_refresh_interval: Duration::from_secs(3600),
                },
                network_conditions: NetworkConditions {
                    latency_ms: 10,
                    bandwidth_mbps: 1000,
                    packet_loss_percent: 0.0,
                    jitter_ms: 5,
                },
                resource_limits: ResourceLimits {
                    max_cpu_percent: 90.0,
                    max_memory_mb: 16384,
                    max_disk_io_mb_per_sec: 500.0,
                    max_network_io_mb_per_sec: 1000.0,
                    max_file_descriptors: 65536,
                },
            },
            monitoring: MonitoringConfig {
                enabled: true,
                sampling_interval_seconds: 1,
                metrics_retention_hours: 24,
                alert_thresholds: AlertThresholds {
                    cpu_warning_percent: 80.0,
                    cpu_critical_percent: 95.0,
                    memory_warning_mb: 12000,
                    memory_critical_mb: 15000,
                    response_time_warning_ms: 1000,
                    response_time_critical_ms: 5000,
                    error_rate_warning_percent: 5.0,
                    error_rate_critical_percent: 10.0,
                },
                export_formats: vec!["json".to_string(), "prometheus".to_string()],
                real_time_dashboard: true,
            },
            reporting: ReportingConfig {
                output_directory: "./load-test-results".to_string(),
                formats: vec!["html".to_string(), "json".to_string(), "csv".to_string()],
                include_raw_data: true,
                generate_charts: true,
                auto_upload: None,
                notification_webhooks: vec![],
            },
            thresholds: PerformanceThresholds {
                min_requests_per_second: 1000.0,
                max_average_response_time_ms: 500,
                max_p95_response_time_ms: 2000,
                max_p99_response_time_ms: 5000,
                min_success_rate_percent: 99.0,
                max_error_rate_percent: 1.0,
                max_cpu_utilization_percent: 85.0,
                max_memory_utilization_mb: 12000,
            },
            automation: AutomationConfig {
                enabled: false,
                schedule: None,
                auto_scale: AutoScaleConfig {
                    enabled: false,
                    min_instances: 1,
                    max_instances: 10,
                    scale_up_threshold: 80.0,
                    scale_down_threshold: 30.0,
                    cooldown_seconds: 300,
                },
                failure_handling: FailureHandlingConfig {
                    auto_retry: true,
                    max_retries: 3,
                    backoff_strategy: "exponential".to_string(),
                    circuit_breaker: true,
                    fallback_configuration: None,
                },
                integration: IntegrationConfig {
                    ci_cd_integration: false,
                    quality_gates: vec![
                        QualityGate {
                            name: "Response Time Gate".to_string(),
                            metric: "avg_response_time_ms".to_string(),
                            operator: "<=".to_string(),
                            threshold: 500.0,
                            failure_action: "block".to_string(),
                        },
                        QualityGate {
                            name: "Success Rate Gate".to_string(),
                            metric: "success_rate_percent".to_string(),
                            operator: ">=".to_string(),
                            threshold: 99.0,
                            failure_action: "block".to_string(),
                        },
                    ],
                    deployment_triggers: vec![],
                    notification_channels: vec![],
                },
            },
        }
    }
}

/// Configuration manager for load testing
pub struct ConfigManager {
    config_path: String,
    config: ExtendedLoadTestConfig,
}

impl ConfigManager {
    /// Create new configuration manager
    pub fn new(config_path: String) -> Self {
        let config = if Path::new(&config_path).exists() {
            Self::load_from_file(&config_path).unwrap_or_default()
        } else {
            ExtendedLoadTestConfig::default()
        };

        Self { config_path, config }
    }

    /// Load configuration from file
    pub fn load_from_file(path: &str) -> Result<ExtendedLoadTestConfig> {
        let content = fs::read_to_string(path)
            .map_err(|e| anyhow!("Failed to read config file {}: {}", path, e))?;

        let config: ExtendedLoadTestConfig = if path.ends_with(".json") {
            serde_json::from_str(&content)
                .map_err(|e| anyhow!("Failed to parse JSON config: {}", e))?
        } else if path.ends_with(".toml") {
            toml::from_str(&content)
                .map_err(|e| anyhow!("Failed to parse TOML config: {}", e))?
        } else if path.ends_with(".yaml") || path.ends_with(".yml") {
            serde_yaml::from_str(&content)
                .map_err(|e| anyhow!("Failed to parse YAML config: {}", e))?
        } else {
            return Err(anyhow!("Unsupported config file format"));
        };

        Ok(config)
    }

    /// Save configuration to file
    pub fn save_to_file(&self, path: Option<&str>) -> Result<()> {
        let target_path = path.unwrap_or(&self.config_path);

        let content = if target_path.ends_with(".json") {
            serde_json::to_string_pretty(&self.config)?
        } else if target_path.ends_with(".toml") {
            toml::to_string_pretty(&self.config)?
        } else if target_path.ends_with(".yaml") || target_path.ends_with(".yml") {
            serde_yaml::to_string(&self.config)?
        } else {
            return Err(anyhow!("Unsupported config file format"));
        };

        fs::write(target_path, content)
            .map_err(|e| anyhow!("Failed to write config file {}: {}", target_path, e))?;

        Ok(())
    }

    /// Get current configuration
    pub fn get_config(&self) -> &ExtendedLoadTestConfig {
        &self.config
    }

    /// Get mutable configuration
    pub fn get_config_mut(&mut self) -> &mut ExtendedLoadTestConfig {
        &mut self.config
    }

    /// Update configuration
    pub fn update_config(&mut self, new_config: ExtendedLoadTestConfig) {
        self.config = new_config;
    }

    /// Validate configuration
    pub fn validate(&self) -> Result<()> {
        let config = &self.config;

        // Validate base configuration
        if config.base_config.virtual_users == 0 {
            return Err(anyhow!("Virtual users must be greater than 0"));
        }

        if config.base_config.duration.as_secs() == 0 {
            return Err(anyhow!("Test duration must be greater than 0"));
        }

        if config.base_config.target_apps.is_empty() {
            return Err(anyhow!("At least one target app must be specified"));
        }

        // Validate environment configuration
        if config.environment.base_urls.is_empty() {
            return Err(anyhow!("At least one base URL must be specified"));
        }

        for url in &config.environment.base_urls {
            if !url.starts_with("http://") && !url.starts_with("https://") {
                return Err(anyhow!("Invalid URL format: {}", url));
            }
        }

        // Validate resource limits
        if config.environment.resource_limits.max_cpu_percent > 100.0 {
            return Err(anyhow!("Max CPU percent cannot exceed 100%"));
        }

        if config.environment.resource_limits.max_memory_mb == 0 {
            return Err(anyhow!("Max memory must be greater than 0"));
        }

        // Validate thresholds
        if config.thresholds.min_success_rate_percent > 100.0 {
            return Err(anyhow!("Min success rate cannot exceed 100%"));
        }

        if config.thresholds.max_error_rate_percent > 100.0 {
            return Err(anyhow!("Max error rate cannot exceed 100%"));
        }

        // Validate monitoring configuration
        if config.monitoring.sampling_interval_seconds == 0 {
            return Err(anyhow!("Sampling interval must be greater than 0"));
        }

        // Validate reporting configuration
        if !Path::new(&config.reporting.output_directory).exists() {
            fs::create_dir_all(&config.reporting.output_directory)?;
        }

        Ok(())
    }

    /// Generate configuration templates
    pub fn generate_templates() -> Result<()> {
        let templates = vec![
            ("development", Self::create_development_config()),
            ("staging", Self::create_staging_config()),
            ("production", Self::create_production_config()),
            ("championship", Self::create_championship_config()),
        ];

        for (env_name, config) in templates {
            let file_path = format!("load-test-config-{}.json", env_name);
            let content = serde_json::to_string_pretty(&config)?;
            fs::write(&file_path, content)?;
            println!("Generated template: {}", file_path);
        }

        Ok(())
    }

    fn create_development_config() -> ExtendedLoadTestConfig {
        let mut config = ExtendedLoadTestConfig::default();
        config.environment.name = "development".to_string();
        config.base_config.virtual_users = 10;
        config.base_config.duration = Duration::from_secs(60);
        config.base_config.championship_multiplier = 1;
        config
    }

    fn create_staging_config() -> ExtendedLoadTestConfig {
        let mut config = ExtendedLoadTestConfig::default();
        config.environment.name = "staging".to_string();
        config.base_config.virtual_users = 100;
        config.base_config.duration = Duration::from_secs(300);
        config.base_config.championship_multiplier = 10;
        config
    }

    fn create_production_config() -> ExtendedLoadTestConfig {
        let mut config = ExtendedLoadTestConfig::default();
        config.environment.name = "production".to_string();
        config.base_config.virtual_users = 500;
        config.base_config.duration = Duration::from_secs(600);
        config.base_config.championship_multiplier = 100;
        config
    }

    fn create_championship_config() -> ExtendedLoadTestConfig {
        let mut config = ExtendedLoadTestConfig::default();
        config.environment.name = "championship".to_string();
        config.base_config.virtual_users = 1000;
        config.base_config.duration = Duration::from_secs(300);
        config.base_config.championship_multiplier = 1000;
        config.base_config.memory_stress_mb = 16384;
        config.base_config.database_connections = 1000;
        config.base_config.ipc_message_rate = 10000;
        config
    }

    /// Apply environment-specific overrides
    pub fn apply_environment_overrides(&mut self, env: &str) -> Result<()> {
        match env.to_lowercase().as_str() {
            "development" | "dev" => {
                self.config.base_config.virtual_users = 10;
                self.config.base_config.championship_multiplier = 1;
                self.config.base_config.duration = Duration::from_secs(60);
            }
            "staging" | "stage" => {
                self.config.base_config.virtual_users = 100;
                self.config.base_config.championship_multiplier = 10;
                self.config.base_config.duration = Duration::from_secs(300);
            }
            "production" | "prod" => {
                self.config.base_config.virtual_users = 500;
                self.config.base_config.championship_multiplier = 100;
                self.config.base_config.duration = Duration::from_secs(600);
            }
            "championship" | "brady" => {
                self.config.base_config.virtual_users = 1000;
                self.config.base_config.championship_multiplier = 1000;
                self.config.base_config.duration = Duration::from_secs(300);
                self.config.base_config.memory_stress_mb = 16384;
                self.config.base_config.database_connections = 1000;
            }
            _ => return Err(anyhow!("Unknown environment: {}", env)),
        }

        self.config.environment.name = env.to_string();
        Ok(())
    }

    /// Merge configurations
    pub fn merge_with(&mut self, other: &ExtendedLoadTestConfig) {
        // This is a simplified merge - in practice, you'd want more sophisticated merging logic
        if other.base_config.virtual_users > 0 {
            self.config.base_config.virtual_users = other.base_config.virtual_users;
        }
        
        if other.base_config.duration.as_secs() > 0 {
            self.config.base_config.duration = other.base_config.duration;
        }

        if !other.environment.base_urls.is_empty() {
            self.config.environment.base_urls = other.environment.base_urls.clone();
        }

        // Merge other fields as needed...
    }
}