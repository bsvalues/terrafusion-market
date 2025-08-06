const express = require('express');
const WebSocket = require('ws');
const http = require('http');
const axios = require('axios');
const si = require('systeminformation');
const pidusage = require('pidusage');
const fs = require('fs').promises;
const path = require('path');

class AppMetricsCollector {
  constructor() {
    this.app = express();
    this.server = http.createServer(this.app);
    this.wss = new WebSocket.Server({ server: this.server, path: '/ws' });
    this.clients = new Set();
    this.appConfigs = this.loadAppConfigurations();
    this.metricsCache = new Map();
    
    this.setupMiddleware();
    this.setupWebSocket();
    this.setupRoutes();
    this.startMetricsCollection();
  }

  loadAppConfigurations() {
    return {
      '01-terra-agent': {
        name: 'Terra Agent',
        port: 3001,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/terra-agent.log'
      },
      '02-terra-flow': {
        name: 'Terra Flow',
        port: 3002,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/terra-flow.log'
      },
      '03-web-audit-tracker': {
        name: 'Web Audit Tracker',
        port: 3003,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/web-audit-tracker.log'
      },
      '04-terra-levy': {
        name: 'Terra Levy',
        port: 3004,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/terra-levy.log'
      },
      '05-terra-miner': {
        name: 'Terra Miner',
        port: 3005,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/terra-miner.log'
      },
      '06-terra-fusion-sync': {
        name: 'Terra Fusion Sync',
        port: 3006,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/terra-fusion-sync.log'
      },
      '07-gispro': {
        name: 'GIS Pro',
        port: 3007,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/gispro.log'
      },
      '08-costforge-ai': {
        name: 'CostForge AI',
        port: 3008,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/costforge-ai.log'
      },
      '09-property-workbench': {
        name: 'Property Workbench',
        port: 3009,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/property-workbench.log'
      },
      '10-terra-insight': {
        name: 'Terra Insight',
        port: 3010,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/terra-insight.log'
      },
      '11-terra-fusion-dashboard': {
        name: 'Terra Fusion Dashboard',
        port: 3011,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/terra-fusion-dashboard.log'
      },
      '12-terra-fusion-assessor': {
        name: 'Terra Fusion Assessor',
        port: 3012,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/terra-fusion-assessor.log'
      },
      '13-marketplace': {
        name: 'Marketplace',
        port: 3013,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/marketplace.log'
      },
      '14-terra-collections': {
        name: 'Terra Collections',
        port: 3014,
        healthEndpoint: '/health',
        metricsEndpoint: '/metrics',
        logPath: './logs/terra-collections.log'
      }
    };
  }

  setupMiddleware() {
    this.app.use(express.json());
    this.app.use((req, res, next) => {
      res.header('Access-Control-Allow-Origin', '*');
      res.header('Access-Control-Allow-Headers', 'Origin, X-Requested-With, Content-Type, Accept');
      next();
    });
  }

  setupWebSocket() {
    this.wss.on('connection', (ws) => {
      console.log('Client connected to metrics WebSocket');
      this.clients.add(ws);

      ws.on('close', () => {
        console.log('Client disconnected from metrics WebSocket');
        this.clients.delete(ws);
      });

      ws.on('error', (error) => {
        console.error('WebSocket error:', error);
        this.clients.delete(ws);
      });

      // Send current metrics to new client
      this.sendCurrentMetricsToClient(ws);
    });
  }

  setupRoutes() {
    this.app.get('/api/metrics', (req, res) => {
      const allMetrics = Array.from(this.metricsCache.values());
      res.json(allMetrics);
    });

    this.app.get('/api/metrics/:appId', (req, res) => {
      const metrics = this.metricsCache.get(req.params.appId);
      if (metrics) {
        res.json(metrics);
      } else {
        res.status(404).json({ error: 'App not found' });
      }
    });

    this.app.get('/api/system', async (req, res) => {
      try {
        const systemMetrics = await this.collectSystemMetrics();
        res.json(systemMetrics);
      } catch (error) {
        res.status(500).json({ error: error.message });
      }
    });

    this.app.post('/api/metrics/:appId', (req, res) => {
      const { appId } = req.params;
      const metrics = req.body;
      
      this.updateAppMetrics(appId, metrics);
      res.json({ success: true });
    });
  }

  async sendCurrentMetricsToClient(ws) {
    try {
      // Send all cached metrics
      for (const [appId, metrics] of this.metricsCache.entries()) {
        if (ws.readyState === WebSocket.OPEN) {
          ws.send(JSON.stringify({
            type: 'app_metrics',
            appId,
            metrics
          }));
        }
      }

      // Send system metrics
      const systemMetrics = await this.collectSystemMetrics();
      if (ws.readyState === WebSocket.OPEN) {
        ws.send(JSON.stringify({
          type: 'system_metrics',
          metrics: systemMetrics
        }));
      }
    } catch (error) {
      console.error('Error sending current metrics:', error);
    }
  }

  broadcastToClients(message) {
    const messageStr = JSON.stringify(message);
    this.clients.forEach(client => {
      if (client.readyState === WebSocket.OPEN) {
        client.send(messageStr);
      }
    });
  }

  async collectSystemMetrics() {
    try {
      const [cpu, mem, disk, network] = await Promise.all([
        si.currentLoad(),
        si.mem(),
        si.fsSize(),
        si.networkStats()
      ]);

      const totalRequests = Array.from(this.metricsCache.values())
        .reduce((sum, app) => sum + (app.requests?.total || 0), 0);

      const avgResponseTime = this.metricsCache.size > 0
        ? Array.from(this.metricsCache.values())
            .reduce((sum, app) => sum + (app.responseTime || 0), 0) / this.metricsCache.size
        : 0;

      const totalErrors = Array.from(this.metricsCache.values())
        .reduce((sum, app) => sum + (app.requests?.failed || 0), 0);

      return {
        timestamp: Date.now(),
        totalCpu: cpu.currentLoad || 0,
        totalMemory: mem.total || 0,
        availableMemory: mem.available || 0,
        diskUsage: disk.length > 0 ? (disk[0].used / disk[0].size) * 100 : 0,
        networkTraffic: {
          in: network.length > 0 ? network[0].rx_bytes : 0,
          out: network.length > 0 ? network[0].tx_bytes : 0
        },
        activeApps: this.metricsCache.size,
        totalRequests,
        avgResponseTime,
        totalErrors
      };
    } catch (error) {
      console.error('Error collecting system metrics:', error);
      return {
        timestamp: Date.now(),
        totalCpu: 0,
        totalMemory: 0,
        availableMemory: 0,
        diskUsage: 0,
        networkTraffic: { in: 0, out: 0 },
        activeApps: 0,
        totalRequests: 0,
        avgResponseTime: 0,
        totalErrors: 0
      };
    }
  }

  async collectAppMetrics(appId, config) {
    try {
      const startTime = Date.now();
      
      // Try to get metrics from app's endpoint
      let appSpecificMetrics = {};
      let status = 'offline';
      let responseTime = 0;

      try {
        const response = await axios.get(
          `http://localhost:${config.port}${config.metricsEndpoint}`,
          { timeout: 5000 }
        );
        responseTime = Date.now() - startTime;
        appSpecificMetrics = response.data;
        status = 'healthy';
      } catch (error) {
        responseTime = Date.now() - startTime;
        console.log(`App ${appId} not responding, using system metrics`);
        status = 'offline';
      }

      // Get process metrics if available
      const processMetrics = await this.getProcessMetrics(config.port);

      // Create comprehensive metrics object
      const metrics = {
        appId,
        appName: config.name,
        timestamp: Date.now(),
        cpu: processMetrics.cpu || appSpecificMetrics.cpu || 0,
        memory: processMetrics.memory || appSpecificMetrics.memory || 0,
        disk: processMetrics.disk || appSpecificMetrics.disk || 0,
        network: {
          in: appSpecificMetrics.network?.in || 0,
          out: appSpecificMetrics.network?.out || 0
        },
        uptime: processMetrics.uptime || appSpecificMetrics.uptime || 0,
        responseTime,
        errorRate: appSpecificMetrics.errorRate || 0,
        activeUsers: appSpecificMetrics.activeUsers || 0,
        requests: {
          total: appSpecificMetrics.requests?.total || 0,
          successful: appSpecificMetrics.requests?.successful || 0,
          failed: appSpecificMetrics.requests?.failed || 0
        },
        status: this.determineAppStatus(metrics, responseTime),
        version: appSpecificMetrics.version || '1.0.0',
        environment: process.env.NODE_ENV || 'development'
      };

      return metrics;
    } catch (error) {
      console.error(`Error collecting metrics for ${appId}:`, error);
      return this.createFallbackMetrics(appId, config);
    }
  }

  async getProcessMetrics(port) {
    try {
      // Try to find process by port (simplified approach)
      const stats = await pidusage(process.pid); // This is a placeholder
      return {
        cpu: stats.cpu || 0,
        memory: (stats.memory / 1024 / 1024 / 1024) * 100 || 0, // Convert to percentage
        uptime: Date.now() / 1000 - (stats.ctime || 0)
      };
    } catch (error) {
      return { cpu: 0, memory: 0, uptime: 0 };
    }
  }

  determineAppStatus(metrics, responseTime) {
    if (responseTime > 5000) return 'offline';
    if (metrics.cpu > 90 || metrics.memory > 90 || responseTime > 2000) return 'critical';
    if (metrics.cpu > 70 || metrics.memory > 70 || responseTime > 1000) return 'warning';
    return 'healthy';
  }

  createFallbackMetrics(appId, config) {
    return {
      appId,
      appName: config.name,
      timestamp: Date.now(),
      cpu: 0,
      memory: 0,
      disk: 0,
      network: { in: 0, out: 0 },
      uptime: 0,
      responseTime: 0,
      errorRate: 0,
      activeUsers: 0,
      requests: { total: 0, successful: 0, failed: 0 },
      status: 'offline',
      version: '1.0.0',
      environment: 'development'
    };
  }

  updateAppMetrics(appId, metrics) {
    this.metricsCache.set(appId, metrics);
    
    // Broadcast to all connected clients
    this.broadcastToClients({
      type: 'app_metrics',
      appId,
      metrics
    });
  }

  async startMetricsCollection() {
    console.log('Starting metrics collection for all 14 apps...');

    // Collect metrics every 10 seconds
    setInterval(async () => {
      try {
        // Collect app metrics in parallel
        const metricPromises = Object.entries(this.appConfigs).map(async ([appId, config]) => {
          const metrics = await this.collectAppMetrics(appId, config);
          this.updateAppMetrics(appId, metrics);
          return metrics;
        });

        await Promise.all(metricPromises);

        // Collect and broadcast system metrics
        const systemMetrics = await this.collectSystemMetrics();
        this.broadcastToClients({
          type: 'system_metrics',
          metrics: systemMetrics
        });

      } catch (error) {
        console.error('Error in metrics collection cycle:', error);
      }
    }, 10000); // 10 seconds

    console.log('Metrics collection started');
  }

  start(port = 8080) {
    this.server.listen(port, () => {
      console.log(`TerraFusion Metrics Collector running on port ${port}`);
      console.log(`WebSocket server running on ws://localhost:${port}/ws`);
      console.log('Monitoring all 14 TerraFusion applications');
    });
  }
}

// Start the collector
const collector = new AppMetricsCollector();
collector.start(8080);