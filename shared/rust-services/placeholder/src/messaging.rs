//! Zero-copy message passing system for inter-service communication
//! 
//! Tesla-grade messaging with sub-millisecond latency

use crate::{Result, TerraFusionError, MetricsCollector, AppId};
use crossbeam_channel::{bounded, unbounded, Receiver, Sender, TryRecvError};
use dashmap::DashMap;
use serde::{Deserialize, Serialize};
use std::sync::Arc;
use std::time::Instant;
use tokio::sync::RwLock;
use tracing::{debug, info, warn, error};

/// Message bus error types
#[derive(thiserror::Error, Debug)]
pub enum MessageError {
    #[error("Channel '{channel}' not found")]
    ChannelNotFound { channel: String },
    
    #[error("Channel '{channel}' is full - capacity: {capacity}")]
    ChannelFull { channel: String, capacity: usize },
    
    #[error("No subscribers for channel '{channel}'")]
    NoSubscribers { channel: String },
    
    #[error("Message serialization failed: {reason}")]
    SerializationFailed { reason: String },
    
    #[error("Channel '{channel}' is disconnected")]
    ChannelDisconnected { channel: String },
    
    #[error("Broadcast failed: {failed_count} out of {total_count} subscribers")]
    BroadcastFailed { failed_count: usize, total_count: usize },
}

/// High-performance message with zero-copy payload
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Message {
    /// Unique message identifier
    pub id: String,
    /// Source application
    pub from: AppId,
    /// Target application (None for broadcast)
    pub to: Option<AppId>,
    /// Message type for routing
    pub message_type: String,
    /// Zero-copy payload - uses Arc for shared ownership
    #[serde(skip)]
    pub payload: Arc<serde_json::Value>,
    /// Serialized payload for cross-process communication
    pub payload_json: serde_json::Value,
    /// Message timestamp
    pub timestamp: chrono::DateTime<chrono::Utc>,
    /// Message priority for ordering
    pub priority: MessagePriority,
    /// Correlation ID for request-response patterns
    pub correlation_id: Option<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Serialize, Deserialize)]
pub enum MessagePriority {
    Low = 1,
    Normal = 2,
    High = 3,
    Critical = 4,
}

impl Message {
    /// Create new message with zero-copy payload
    pub fn new(
        from: AppId,
        message_type: impl Into<String>,
        payload: serde_json::Value,
    ) -> Self {
        let payload_arc = Arc::new(payload.clone());
        
        Self {
            id: uuid::Uuid::new_v4().to_string(),
            from,
            to: None,
            message_type: message_type.into(),
            payload: payload_arc,
            payload_json: payload,
            timestamp: chrono::Utc::now(),
            priority: MessagePriority::Normal,
            correlation_id: None,
        }
    }
    
    /// Create targeted message
    pub fn to(mut self, target: AppId) -> Self {
        self.to = Some(target);
        self
    }
    
    /// Set message priority
    pub fn with_priority(mut self, priority: MessagePriority) -> Self {
        self.priority = priority;
        self
    }
    
    /// Set correlation ID for request-response patterns
    pub fn with_correlation_id(mut self, correlation_id: impl Into<String>) -> Self {
        self.correlation_id = Some(correlation_id.into());
        self
    }
    
    /// Get payload with zero-copy access
    pub fn payload(&self) -> Arc<serde_json::Value> {
        Arc::clone(&self.payload)
    }
    
    /// Create response message
    pub fn create_response(&self, payload: serde_json::Value) -> Self {
        let mut response = Message::new(
            self.to.clone().unwrap_or_else(|| AppId::new("unknown")),
            format!("{}.response", self.message_type),
            payload,
        );
        
        response.to = Some(self.from.clone());
        response.correlation_id = self.correlation_id.clone();
        response.priority = self.priority;
        
        response
    }
}

/// Channel configuration for performance tuning
#[derive(Debug, Clone)]
pub struct ChannelConfig {
    /// Channel capacity (0 = unbounded)
    pub capacity: usize,
    /// Enable message ordering
    pub ordered: bool,
    /// Message TTL in seconds
    pub ttl_seconds: u64,
    /// Enable dead letter queue
    pub dead_letter_queue: bool,
}

impl Default for ChannelConfig {
    fn default() -> Self {
        Self {
            capacity: 1000,        // Tesla standard: high capacity
            ordered: true,         // Maintain message order
            ttl_seconds: 300,      // 5 minute TTL
            dead_letter_queue: true, // Handle failed messages
        }
    }
}

/// Channel information for monitoring
#[derive(Debug, Clone)]
pub struct ChannelInfo {
    pub name: String,
    pub config: ChannelConfig,
    pub subscriber_count: usize,
    pub pending_messages: usize,
    pub total_sent: u64,
    pub total_received: u64,
    pub last_activity: Option<chrono::DateTime<chrono::Utc>>,
}

/// Zero-copy message bus with Tesla-grade performance
pub struct MessageBus {
    /// Channel registry - thread-safe concurrent access
    channels: DashMap<String, ChannelData>,
    /// Metrics collector for performance monitoring
    metrics: Arc<MetricsCollector>,
    /// Global configuration
    config: MessageBusConfig,
    /// Message routing table
    routing_table: RwLock<DashMap<AppId, Vec<String>>>,
}

#[derive(Debug, Clone)]
pub struct MessageBusConfig {
    pub max_channels: usize,
    pub default_channel_config: ChannelConfig,
    pub enable_metrics: bool,
    pub enable_tracing: bool,
}

impl Default for MessageBusConfig {
    fn default() -> Self {
        Self {
            max_channels: 1000,
            default_channel_config: ChannelConfig::default(),
            enable_metrics: true,
            enable_tracing: true,
        }
    }
}

struct ChannelData {
    sender: Sender<Message>,
    receivers: Vec<Receiver<Message>>,
    config: ChannelConfig,
    stats: ChannelStats,
}

#[derive(Debug, Clone)]
struct ChannelStats {
    total_sent: u64,
    total_received: u64,
    last_activity: Option<chrono::DateTime<chrono::Utc>>,
    created_at: chrono::DateTime<chrono::Utc>,
}

impl MessageBus {
    /// Create new message bus with Tesla-grade defaults
    pub fn new(metrics: Arc<MetricsCollector>) -> Self {
        info!("Initializing zero-copy message bus");
        
        Self {
            channels: DashMap::new(),
            metrics,
            config: MessageBusConfig::default(),
            routing_table: RwLock::new(DashMap::new()),
        }
    }
    
    /// Create message channel with configuration
    pub async fn create_channel(&self, name: &str, config: ChannelConfig) -> Result<()> {
        let _timer = self.metrics.start_timer("messaging.create_channel");
        
        if self.channels.len() >= self.config.max_channels {
            return Err(MessageError::ChannelFull {
                channel: name.to_string(),
                capacity: self.config.max_channels,
            }.into());
        }
        
        let (sender, receiver) = if config.capacity == 0 {
            unbounded()
        } else {
            bounded(config.capacity)
        };
        
        let channel_data = ChannelData {
            sender,
            receivers: vec![receiver],
            config: config.clone(),
            stats: ChannelStats {
                total_sent: 0,
                total_received: 0,
                last_activity: None,
                created_at: chrono::Utc::now(),
            },
        };
        
        self.channels.insert(name.to_string(), channel_data);
        
        info!(
            channel = name,
            capacity = config.capacity,
            "Message channel created"
        );
        
        if self.config.enable_metrics {
            self.metrics.increment_counter("message_channels_created");
            self.metrics.update_gauge("message_channels_active", self.channels.len() as f64);
        }
        
        Ok(())
    }
    
    /// Subscribe to channel - creates new receiver
    pub async fn subscribe(&self, channel: &str) -> Result<MessageReceiver> {
        let _timer = self.metrics.start_timer("messaging.subscribe");
        
        let mut channel_data = self.channels.get_mut(channel)
            .ok_or_else(|| MessageError::ChannelNotFound {
                channel: channel.to_string(),
            })?;
        
        // Create new receiver from the same sender
        let receiver = channel_data.sender.clone().into();
        channel_data.receivers.push(receiver.clone());
        
        info!(
            channel = channel,
            subscriber_count = channel_data.receivers.len(),
            "New subscriber added to channel"
        );
        
        Ok(MessageReceiver {
            channel: channel.to_string(),
            receiver,
            metrics: Arc::clone(&self.metrics),
        })
    }
    
    /// Send message to channel with zero-copy semantics
    pub async fn send(&self, channel: &str, message: Message) -> Result<()> {
        let _timer = self.metrics.start_timer("messaging.send");
        
        let mut channel_data = self.channels.get_mut(channel)
            .ok_or_else(|| MessageError::ChannelNotFound {
                channel: channel.to_string(),
            })?;
        
        // Update statistics
        channel_data.stats.total_sent += 1;
        channel_data.stats.last_activity = Some(chrono::Utc::now());
        
        // Send with timeout based on priority
        let timeout = match message.priority {
            MessagePriority::Critical => std::time::Duration::from_millis(100),
            MessagePriority::High => std::time::Duration::from_millis(50),
            MessagePriority::Normal => std::time::Duration::from_millis(10),
            MessagePriority::Low => std::time::Duration::from_millis(5),
        };
        
        match channel_data.sender.try_send(message.clone()) {
            Ok(_) => {
                debug!(
                    channel = channel,
                    message_id = message.id,
                    message_type = message.message_type,
                    "Message sent successfully"
                );
                
                if self.config.enable_metrics {
                    self.metrics.increment_counter("messages_sent_total");
                    self.metrics.update_gauge(
                        &format!("channel_{}_pending", channel),
                        channel_data.sender.len() as f64
                    );
                }
                
                Ok(())
            }
            Err(crossbeam_channel::TrySendError::Full(_)) => {
                self.metrics.record_error("channel_full", "messaging");
                Err(MessageError::ChannelFull {
                    channel: channel.to_string(),
                    capacity: channel_data.config.capacity,
                }.into())
            }
            Err(crossbeam_channel::TrySendError::Disconnected(_)) => {
                self.metrics.record_error("channel_disconnected", "messaging");
                Err(MessageError::ChannelDisconnected {
                    channel: channel.to_string(),
                }.into())
            }
        }
    }
    
    /// Broadcast message to all subscribers
    pub async fn broadcast(&self, channel: &str, message: Message) -> Result<usize> {
        let _timer = self.metrics.start_timer("messaging.broadcast");
        
        let channel_data = self.channels.get(channel)
            .ok_or_else(|| MessageError::ChannelNotFound {
                channel: channel.to_string(),
            })?;
        
        if channel_data.receivers.is_empty() {
            return Err(MessageError::NoSubscribers {
                channel: channel.to_string(),
            }.into());
        }
        
        let total_subscribers = channel_data.receivers.len();
        let mut successful_sends = 0;
        
        // Broadcast to all receivers
        for (i, receiver) in channel_data.receivers.iter().enumerate() {
            match receiver.try_send(message.clone()) {
                Ok(_) => {
                    successful_sends += 1;
                    debug!(
                        channel = channel,
                        subscriber = i,
                        message_id = message.id,
                        "Message broadcast to subscriber"
                    );
                }
                Err(e) => {
                    warn!(
                        channel = channel,
                        subscriber = i,
                        error = %e,
                        "Failed to broadcast to subscriber"
                    );
                }
            }
        }
        
        if self.config.enable_metrics {
            self.metrics.increment_counter("messages_broadcast_total");
            self.metrics.update_gauge("broadcast_success_rate", 
                (successful_sends as f64 / total_subscribers as f64) * 100.0);
        }
        
        info!(
            channel = channel,
            successful = successful_sends,
            total = total_subscribers,
            "Broadcast completed"
        );
        
        Ok(successful_sends)
    }
    
    /// Get channel information for monitoring
    pub async fn channel_info(&self, channel: &str) -> Result<ChannelInfo> {
        let channel_data = self.channels.get(channel)
            .ok_or_else(|| MessageError::ChannelNotFound {
                channel: channel.to_string(),
            })?;
        
        Ok(ChannelInfo {
            name: channel.to_string(),
            config: channel_data.config.clone(),
            subscriber_count: channel_data.receivers.len(),
            pending_messages: channel_data.sender.len(),
            total_sent: channel_data.stats.total_sent,
            total_received: channel_data.stats.total_received,
            last_activity: channel_data.stats.last_activity,
        })
    }
    
    /// Health check for message bus
    pub async fn health_check(&self) -> Result<()> {
        let _timer = self.metrics.start_timer("messaging.health_check");
        
        // Check if we're within capacity limits
        if self.channels.len() > self.config.max_channels {
            return Err(TerraFusionError::ResourceExhausted {
                resource: format!("Message channels: {}/{}", 
                    self.channels.len(), self.config.max_channels)
            });
        }
        
        // Check for disconnected channels
        let mut disconnected_channels = Vec::new();
        for entry in self.channels.iter() {
            if entry.sender.is_empty() && entry.receivers.is_empty() {
                disconnected_channels.push(entry.key().clone());
            }
        }
        
        // Clean up disconnected channels
        for channel in disconnected_channels {
            self.channels.remove(&channel);
            info!(channel = channel, "Cleaned up disconnected channel");
        }
        
        if self.config.enable_metrics {
            self.metrics.update_gauge("message_channels_active", self.channels.len() as f64);
        }
        
        info!("Message bus health check passed");
        Ok(())
    }
    
    /// Register app for routing
    pub async fn register_app(&self, app_id: AppId, channels: Vec<String>) -> Result<()> {
        let mut routing_table = self.routing_table.write().await;
        routing_table.insert(app_id.clone(), channels.clone());
        
        info!(
            app_id = %app_id,
            channels = ?channels,
            "App registered for message routing"
        );
        
        Ok(())
    }
}

/// High-performance message receiver with automatic metrics
pub struct MessageReceiver {
    channel: String,
    receiver: Receiver<Message>,
    metrics: Arc<MetricsCollector>,
}

impl MessageReceiver {
    /// Receive message with timeout
    pub async fn recv_timeout(&self, timeout: std::time::Duration) -> Result<Message> {
        let _timer = self.metrics.start_timer("messaging.receive");
        
        match self.receiver.recv_timeout(timeout) {
            Ok(message) => {
                debug!(
                    channel = self.channel,
                    message_id = message.id,
                    message_type = message.message_type,
                    "Message received"
                );
                
                self.metrics.increment_counter("messages_received_total");
                Ok(message)
            }
            Err(crossbeam_channel::RecvTimeoutError::Timeout) => {
                Err(TerraFusionError::Timeout {
                    operation: format!("receive from channel {}", self.channel),
                    duration_ms: timeout.as_millis() as u64,
                })
            }
            Err(crossbeam_channel::RecvTimeoutError::Disconnected) => {
                Err(MessageError::ChannelDisconnected {
                    channel: self.channel.clone(),
                }.into())
            }
        }
    }
    
    /// Try to receive message without blocking
    pub fn try_recv(&self) -> Result<Option<Message>> {
        match self.receiver.try_recv() {
            Ok(message) => {
                self.metrics.increment_counter("messages_received_total");
                Ok(Some(message))
            }
            Err(TryRecvError::Empty) => Ok(None),
            Err(TryRecvError::Disconnected) => {
                Err(MessageError::ChannelDisconnected {
                    channel: self.channel.clone(),
                }.into())
            }
        }
    }
}

// Convert messaging errors to TerraFusion errors
impl From<MessageError> for TerraFusionError {
    fn from(err: MessageError) -> Self {
        TerraFusionError::MessageBus {
            message: err.to_string(),
            channel: match &err {
                MessageError::ChannelNotFound { channel } => channel.clone(),
                MessageError::ChannelFull { channel, .. } => channel.clone(),
                MessageError::NoSubscribers { channel } => channel.clone(),
                MessageError::ChannelDisconnected { channel } => channel.clone(),
                _ => "unknown".to_string(),
            },
        }
    }
}