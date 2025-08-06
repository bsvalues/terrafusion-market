export interface AppMetrics {
  appId: string;
  appName: string;
  timestamp: number;
  cpu: number;
  memory: number;
  disk: number;
  network: {
    in: number;
    out: number;
  };
  uptime: number;
  responseTime: number;
  errorRate: number;
  activeUsers: number;
  requests: {
    total: number;
    successful: number;
    failed: number;
  };
  status: 'healthy' | 'warning' | 'critical' | 'offline';
  version: string;
  environment: string;
}

export interface SystemMetrics {
  timestamp: number;
  totalCpu: number;
  totalMemory: number;
  availableMemory: number;
  diskUsage: number;
  networkTraffic: {
    in: number;
    out: number;
  };
  activeApps: number;
  totalRequests: number;
  avgResponseTime: number;
  totalErrors: number;
}

export interface Alert {
  id: string;
  timestamp: number;
  level: 'info' | 'warning' | 'error' | 'critical';
  appId: string;
  appName: string;
  title: string;
  message: string;
  metric: string;
  value: number;
  threshold: number;
  acknowledged: boolean;
  resolved: boolean;
}

export interface LogEntry {
  id: string;
  timestamp: number;
  appId: string;
  appName: string;
  level: 'debug' | 'info' | 'warn' | 'error' | 'fatal';
  message: string;
  source: string;
  metadata?: Record<string, any>;
}

export interface HealthCheck {
  appId: string;
  appName: string;
  timestamp: number;
  status: 'up' | 'down' | 'degraded';
  responseTime: number;
  checks: {
    database?: boolean;
    api?: boolean;
    external_services?: boolean;
    memory?: boolean;
    disk?: boolean;
  };
  details?: string;
}

export interface MonitoringConfig {
  apps: {
    [key: string]: {
      name: string;
      port: number;
      healthEndpoint: string;
      metricsEndpoint: string;
      logPath: string;
      thresholds: {
        cpu: number;
        memory: number;
        disk: number;
        responseTime: number;
        errorRate: number;
      };
    };
  };
  alerting: {
    email: {
      enabled: boolean;
      recipients: string[];
    };
    slack: {
      enabled: boolean;
      webhook: string;
    };
    telegram: {
      enabled: boolean;
      botToken: string;
      chatId: string;
    };
  };
  dashboard: {
    refreshInterval: number;
    retentionDays: number;
    maxLogEntries: number;
  };
}