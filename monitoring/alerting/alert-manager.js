const WebSocket = require('ws');
const nodemailer = require('nodemailer');
const axios = require('axios');
const { Telegraf } = require('telegraf');
const EventEmitter = require('events');

class AlertManager extends EventEmitter {
  constructor() {
    super();
    this.rules = this.loadAlertRules();
    this.activeAlerts = new Map();
    this.alertHistory = [];
    this.clients = new Set();
    this.suppressedAlerts = new Set();
    
    this.emailTransporter = this.setupEmailTransporter();
    this.telegramBot = this.setupTelegramBot();
    this.setupWebSocket();
    this.startAlertProcessing();
    
    console.log('Alert Manager initialized');
  }

  loadAlertRules() {
    return {
      // CPU Usage Rules
      high_cpu: {
        metric: 'cpu',
        operator: '>',
        threshold: 80,
        duration: 120, // 2 minutes
        severity: 'warning',
        message: 'High CPU usage detected'
      },
      critical_cpu: {
        metric: 'cpu',
        operator: '>',
        threshold: 95,
        duration: 60, // 1 minute
        severity: 'critical',
        message: 'Critical CPU usage detected'
      },
      
      // Memory Usage Rules
      high_memory: {
        metric: 'memory',
        operator: '>',
        threshold: 80,
        duration: 120,
        severity: 'warning',
        message: 'High memory usage detected'
      },
      critical_memory: {
        metric: 'memory',
        operator: '>',
        threshold: 95,
        duration: 60,
        severity: 'critical',
        message: 'Critical memory usage detected'
      },
      
      // Response Time Rules
      slow_response: {
        metric: 'responseTime',
        operator: '>',
        threshold: 2000,
        duration: 180,
        severity: 'warning',
        message: 'Slow response time detected'
      },
      very_slow_response: {
        metric: 'responseTime',
        operator: '>',
        threshold: 5000,
        duration: 60,
        severity: 'critical',
        message: 'Very slow response time detected'
      },
      
      // Error Rate Rules
      high_error_rate: {
        metric: 'errorRate',
        operator: '>',
        threshold: 5,
        duration: 120,
        severity: 'warning',
        message: 'High error rate detected'
      },
      critical_error_rate: {
        metric: 'errorRate',
        operator: '>',
        threshold: 15,
        duration: 60,
        severity: 'critical',
        message: 'Critical error rate detected'
      },
      
      // App Status Rules
      app_offline: {
        metric: 'status',
        operator: '==',
        threshold: 'offline',
        duration: 30,
        severity: 'critical',
        message: 'Application is offline'
      },
      
      // Disk Usage Rules
      high_disk: {
        metric: 'disk',
        operator: '>',
        threshold: 85,
        duration: 300, // 5 minutes
        severity: 'warning',
        message: 'High disk usage detected'
      },
      critical_disk: {
        metric: 'disk',
        operator: '>',
        threshold: 95,
        duration: 120,
        severity: 'critical',
        message: 'Critical disk usage detected'
      }
    };
  }

  setupEmailTransporter() {
    if (!process.env.SMTP_HOST) {
      console.log('Email notifications disabled - no SMTP configuration');
      return null;
    }

    return nodemailer.createTransporter({
      host: process.env.SMTP_HOST,
      port: process.env.SMTP_PORT || 587,
      secure: process.env.SMTP_SECURE === 'true',
      auth: {
        user: process.env.SMTP_USER,
        pass: process.env.SMTP_PASS
      }
    });
  }

  setupTelegramBot() {
    if (!process.env.TELEGRAM_BOT_TOKEN) {
      console.log('Telegram notifications disabled - no bot token');
      return null;
    }

    const bot = new Telegraf(process.env.TELEGRAM_BOT_TOKEN);
    
    bot.command('start', (ctx) => {
      ctx.reply('TerraFusion Alert Bot is now active! You will receive alerts for all 14 applications.');
    });

    bot.command('status', async (ctx) => {
      const activeCount = this.activeAlerts.size;
      const criticalCount = Array.from(this.activeAlerts.values())
        .filter(alert => alert.level === 'critical').length;
      
      ctx.reply(`🔍 Alert Status:\n` +
                `Active Alerts: ${activeCount}\n` +
                `Critical Alerts: ${criticalCount}\n` +
                `Total Apps Monitored: 14`);
    });

    bot.command('suppress', (ctx) => {
      const args = ctx.message.text.split(' ');
      if (args.length > 1) {
        const appId = args[1];
        this.suppressedAlerts.add(appId);
        ctx.reply(`🔇 Alerts suppressed for ${appId}`);
      } else {
        ctx.reply('Usage: /suppress <app-id>');
      }
    });

    bot.command('unsuppress', (ctx) => {
      const args = ctx.message.text.split(' ');
      if (args.length > 1) {
        const appId = args[1];
        this.suppressedAlerts.delete(appId);
        ctx.reply(`🔊 Alerts enabled for ${appId}`);
      } else {
        ctx.reply('Usage: /unsuppress <app-id>');
      }
    });

    bot.launch().catch(error => {
      console.error('Telegram bot error:', error);
    });

    return bot;
  }

  setupWebSocket() {
    // Connect to metrics collector WebSocket
    this.metricsWS = new WebSocket('ws://localhost:8080/ws');
    
    this.metricsWS.on('open', () => {
      console.log('Connected to metrics collector WebSocket');
    });

    this.metricsWS.on('message', (data) => {
      try {
        const message = JSON.parse(data);
        if (message.type === 'app_metrics') {
          this.processAppMetrics(message.appId, message.metrics);
        } else if (message.type === 'system_metrics') {
          this.processSystemMetrics(message.metrics);
        }
      } catch (error) {
        console.error('Error processing metrics message:', error);
      }
    });

    this.metricsWS.on('close', () => {
      console.log('Disconnected from metrics collector WebSocket');
      // Attempt to reconnect
      setTimeout(() => this.setupWebSocket(), 5000);
    });

    this.metricsWS.on('error', (error) => {
      console.error('Metrics WebSocket error:', error);
    });

    // Setup alert broadcasting WebSocket server
    this.alertWS = new WebSocket.Server({ port: 8081 });
    
    this.alertWS.on('connection', (ws) => {
      console.log('Client connected to alert WebSocket');
      this.clients.add(ws);

      ws.on('close', () => {
        console.log('Client disconnected from alert WebSocket');
        this.clients.delete(ws);
      });

      // Send current active alerts to new client
      this.sendActiveAlertsToClient(ws);
    });
  }

  sendActiveAlertsToClient(ws) {
    for (const alert of this.activeAlerts.values()) {
      if (ws.readyState === WebSocket.OPEN) {
        ws.send(JSON.stringify({
          type: 'alert',
          alert
        }));
      }
    }
  }

  broadcastAlert(alert) {
    const message = JSON.stringify({
      type: 'alert',
      alert
    });

    this.clients.forEach(client => {
      if (client.readyState === WebSocket.OPEN) {
        client.send(message);
      }
    });
  }

  processAppMetrics(appId, metrics) {
    // Check each alert rule against the metrics
    Object.entries(this.rules).forEach(([ruleName, rule]) => {
      this.evaluateRule(ruleName, rule, appId, metrics);
    });
  }

  processSystemMetrics(metrics) {
    // Process system-wide alerts
    // For now, we'll focus on individual app metrics
    // but this can be extended for system-wide thresholds
  }

  evaluateRule(ruleName, rule, appId, metrics) {
    if (this.suppressedAlerts.has(appId)) {
      return; // Skip suppressed apps
    }

    const metricValue = this.getMetricValue(metrics, rule.metric);
    const isTriggered = this.evaluateCondition(metricValue, rule.operator, rule.threshold);
    
    const alertKey = `${ruleName}_${appId}`;

    if (isTriggered) {
      if (!this.activeAlerts.has(alertKey)) {
        // New alert condition detected
        const alert = {
          id: `alert_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`,
          timestamp: Date.now(),
          level: this.mapSeverityToLevel(rule.severity),
          appId,
          appName: metrics.appName,
          title: `${rule.message} - ${metrics.appName}`,
          message: `${rule.metric} is ${metricValue} (threshold: ${rule.threshold})`,
          metric: rule.metric,
          value: metricValue,
          threshold: rule.threshold,
          acknowledged: false,
          resolved: false,
          ruleName,
          firstSeen: Date.now()
        };

        this.activeAlerts.set(alertKey, alert);
        
        // Start duration timer
        setTimeout(() => {
          this.checkAlertDuration(alertKey, rule.duration);
        }, rule.duration * 1000);

      } else {
        // Update existing alert
        const existingAlert = this.activeAlerts.get(alertKey);
        existingAlert.value = metricValue;
        existingAlert.timestamp = Date.now();
      }
    } else {
      // Condition no longer met, resolve alert if it exists
      if (this.activeAlerts.has(alertKey)) {
        const alert = this.activeAlerts.get(alertKey);
        alert.resolved = true;
        alert.timestamp = Date.now();
        
        this.broadcastAlert(alert);
        this.alertHistory.push(alert);
        this.activeAlerts.delete(alertKey);
        
        console.log(`✅ Alert resolved: ${alert.title}`);
      }
    }
  }

  checkAlertDuration(alertKey, requiredDuration) {
    const alert = this.activeAlerts.get(alertKey);
    if (!alert) return;

    const durationMet = (Date.now() - alert.firstSeen) >= (requiredDuration * 1000);
    
    if (durationMet && !alert.fired) {
      alert.fired = true;
      this.fireAlert(alert);
    }
  }

  async fireAlert(alert) {
    console.log(`🚨 ALERT FIRED: ${alert.title}`);
    
    // Broadcast to connected clients
    this.broadcastAlert(alert);
    
    // Send notifications
    await this.sendNotifications(alert);
    
    // Add to history
    this.alertHistory.push({ ...alert });
    
    // Emit event for other components
    this.emit('alert', alert);
  }

  async sendNotifications(alert) {
    const notifications = [];

    // Email notification
    if (this.emailTransporter && process.env.ALERT_EMAIL_RECIPIENTS) {
      notifications.push(this.sendEmailAlert(alert));
    }

    // Telegram notification
    if (this.telegramBot && process.env.TELEGRAM_CHAT_ID) {
      notifications.push(this.sendTelegramAlert(alert));
    }

    // Slack notification (if configured)
    if (process.env.SLACK_WEBHOOK_URL) {
      notifications.push(this.sendSlackAlert(alert));
    }

    try {
      await Promise.all(notifications);
    } catch (error) {
      console.error('Error sending notifications:', error);
    }
  }

  async sendEmailAlert(alert) {
    const mailOptions = {
      from: process.env.SMTP_FROM || 'alerts@terrafusion.com',
      to: process.env.ALERT_EMAIL_RECIPIENTS,
      subject: `🚨 TerraFusion Alert: ${alert.level.toUpperCase()} - ${alert.appName}`,
      html: `
        <h2>TerraFusion Championship Monitoring Alert</h2>
        <div style="background: ${alert.level === 'critical' ? '#fee' : '#fef0cd'}; padding: 20px; border-radius: 5px;">
          <h3>${alert.title}</h3>
          <p><strong>Application:</strong> ${alert.appName}</p>
          <p><strong>Level:</strong> ${alert.level.toUpperCase()}</p>
          <p><strong>Message:</strong> ${alert.message}</p>
          <p><strong>Metric:</strong> ${alert.metric}</p>
          <p><strong>Current Value:</strong> ${alert.value}</p>
          <p><strong>Threshold:</strong> ${alert.threshold}</p>
          <p><strong>Time:</strong> ${new Date(alert.timestamp).toLocaleString()}</p>
        </div>
        <p>This alert was generated by the TerraFusion Championship Monitoring System.</p>
      `
    };

    return this.emailTransporter.sendMail(mailOptions);
  }

  async sendTelegramAlert(alert) {
    const emoji = alert.level === 'critical' ? '🚨' : '⚠️';
    const message = `${emoji} *TerraFusion Alert*\n\n` +
                   `*App:* ${alert.appName}\n` +
                   `*Level:* ${alert.level.toUpperCase()}\n` +
                   `*Issue:* ${alert.message}\n` +
                   `*Metric:* ${alert.metric}\n` +
                   `*Value:* ${alert.value}\n` +
                   `*Threshold:* ${alert.threshold}\n` +
                   `*Time:* ${new Date(alert.timestamp).toLocaleString()}`;

    return this.telegramBot.telegram.sendMessage(
      process.env.TELEGRAM_CHAT_ID,
      message,
      { parse_mode: 'Markdown' }
    );
  }

  async sendSlackAlert(alert) {
    const color = alert.level === 'critical' ? 'danger' : 'warning';
    const payload = {
      text: `TerraFusion Alert: ${alert.appName}`,
      attachments: [{
        color,
        fields: [
          { title: 'Application', value: alert.appName, short: true },
          { title: 'Level', value: alert.level.toUpperCase(), short: true },
          { title: 'Metric', value: alert.metric, short: true },
          { title: 'Value', value: alert.value.toString(), short: true },
          { title: 'Threshold', value: alert.threshold.toString(), short: true },
          { title: 'Message', value: alert.message, short: false }
        ],
        timestamp: Math.floor(alert.timestamp / 1000)
      }]
    };

    return axios.post(process.env.SLACK_WEBHOOK_URL, payload);
  }

  getMetricValue(metrics, metricPath) {
    // Handle nested metric paths like 'network.in'
    const parts = metricPath.split('.');
    let value = metrics;
    
    for (const part of parts) {
      if (value && typeof value === 'object' && part in value) {
        value = value[part];
      } else {
        return null;
      }
    }
    
    return value;
  }

  evaluateCondition(value, operator, threshold) {
    if (value === null || value === undefined) return false;

    switch (operator) {
      case '>': return value > threshold;
      case '<': return value < threshold;
      case '>=': return value >= threshold;
      case '<=': return value <= threshold;
      case '==': return value === threshold;
      case '!=': return value !== threshold;
      default: return false;
    }
  }

  mapSeverityToLevel(severity) {
    const mapping = {
      'info': 'info',
      'warning': 'warning',
      'error': 'error',
      'critical': 'critical'
    };
    return mapping[severity] || 'info';
  }

  startAlertProcessing() {
    console.log('Alert processing started');
    
    // Clean up old resolved alerts every hour
    setInterval(() => {
      const oneHourAgo = Date.now() - (60 * 60 * 1000);
      this.alertHistory = this.alertHistory.filter(alert => 
        alert.timestamp > oneHourAgo || !alert.resolved
      );
    }, 60 * 60 * 1000); // 1 hour

    // Log alert statistics every 5 minutes
    setInterval(() => {
      const activeCount = this.activeAlerts.size;
      const criticalCount = Array.from(this.activeAlerts.values())
        .filter(alert => alert.level === 'critical').length;
      
      console.log(`📊 Alert Stats - Active: ${activeCount}, Critical: ${criticalCount}`);
    }, 5 * 60 * 1000); // 5 minutes
  }

  // API methods for external access
  getActiveAlerts() {
    return Array.from(this.activeAlerts.values());
  }

  getAlertHistory(limit = 100) {
    return this.alertHistory.slice(-limit);
  }

  acknowledgeAlert(alertId) {
    for (const [key, alert] of this.activeAlerts.entries()) {
      if (alert.id === alertId) {
        alert.acknowledged = true;
        alert.timestamp = Date.now();
        this.broadcastAlert(alert);
        return true;
      }
    }
    return false;
  }

  resolveAlert(alertId) {
    for (const [key, alert] of this.activeAlerts.entries()) {
      if (alert.id === alertId) {
        alert.resolved = true;
        alert.timestamp = Date.now();
        this.broadcastAlert(alert);
        this.alertHistory.push(alert);
        this.activeAlerts.delete(key);
        return true;
      }
    }
    return false;
  }
}

// Start the alert manager
const alertManager = new AlertManager();

// Graceful shutdown
process.on('SIGINT', () => {
  console.log('Shutting down Alert Manager...');
  if (alertManager.telegramBot) {
    alertManager.telegramBot.stop();
  }
  process.exit(0);
});

module.exports = AlertManager;