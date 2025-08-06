import { create } from 'zustand';
import { subscribeWithSelector } from 'zustand/middleware';
import { AppMetrics, SystemMetrics, Alert, LogEntry, HealthCheck } from '@/types/monitoring';

interface MonitoringState {
  // Real-time data
  appMetrics: Map<string, AppMetrics>;
  systemMetrics: SystemMetrics | null;
  alerts: Alert[];
  logs: LogEntry[];
  healthChecks: Map<string, HealthCheck>;
  
  // UI state
  selectedApp: string | null;
  selectedTimeRange: '1h' | '6h' | '24h' | '7d';
  alertFilter: 'all' | 'unresolved' | 'critical';
  logFilter: {
    app: string | null;
    level: string | null;
    search: string;
  };
  
  // Connection status
  isConnected: boolean;
  lastUpdate: number;
  
  // Actions
  updateAppMetrics: (appId: string, metrics: AppMetrics) => void;
  updateSystemMetrics: (metrics: SystemMetrics) => void;
  addAlert: (alert: Alert) => void;
  acknowledgeAlert: (alertId: string) => void;
  resolveAlert: (alertId: string) => void;
  addLogEntry: (entry: LogEntry) => void;
  updateHealthCheck: (appId: string, check: HealthCheck) => void;
  setSelectedApp: (appId: string | null) => void;
  setSelectedTimeRange: (range: '1h' | '6h' | '24h' | '7d') => void;
  setAlertFilter: (filter: 'all' | 'unresolved' | 'critical') => void;
  setLogFilter: (filter: Partial<{ app: string | null; level: string | null; search: string }>) => void;
  setConnectionStatus: (connected: boolean) => void;
  clearOldData: () => void;
}

export const useMonitoringStore = create<MonitoringState>()(
  subscribeWithSelector((set, get) => ({
    // Initial state
    appMetrics: new Map(),
    systemMetrics: null,
    alerts: [],
    logs: [],
    healthChecks: new Map(),
    selectedApp: null,
    selectedTimeRange: '1h',
    alertFilter: 'all',
    logFilter: {
      app: null,
      level: null,
      search: '',
    },
    isConnected: false,
    lastUpdate: 0,

    // Actions
    updateAppMetrics: (appId: string, metrics: AppMetrics) => {
      set((state) => {
        const newMetrics = new Map(state.appMetrics);
        newMetrics.set(appId, metrics);
        return {
          appMetrics: newMetrics,
          lastUpdate: Date.now(),
        };
      });
    },

    updateSystemMetrics: (metrics: SystemMetrics) => {
      set({
        systemMetrics: metrics,
        lastUpdate: Date.now(),
      });
    },

    addAlert: (alert: Alert) => {
      set((state) => ({
        alerts: [alert, ...state.alerts].slice(0, 1000), // Keep only last 1000 alerts
      }));
    },

    acknowledgeAlert: (alertId: string) => {
      set((state) => ({
        alerts: state.alerts.map((alert) =>
          alert.id === alertId ? { ...alert, acknowledged: true } : alert
        ),
      }));
    },

    resolveAlert: (alertId: string) => {
      set((state) => ({
        alerts: state.alerts.map((alert) =>
          alert.id === alertId ? { ...alert, resolved: true } : alert
        ),
      }));
    },

    addLogEntry: (entry: LogEntry) => {
      set((state) => ({
        logs: [entry, ...state.logs].slice(0, 10000), // Keep only last 10000 log entries
      }));
    },

    updateHealthCheck: (appId: string, check: HealthCheck) => {
      set((state) => {
        const newChecks = new Map(state.healthChecks);
        newChecks.set(appId, check);
        return {
          healthChecks: newChecks,
        };
      });
    },

    setSelectedApp: (appId: string | null) => {
      set({ selectedApp: appId });
    },

    setSelectedTimeRange: (range: '1h' | '6h' | '24h' | '7d') => {
      set({ selectedTimeRange: range });
    },

    setAlertFilter: (filter: 'all' | 'unresolved' | 'critical') => {
      set({ alertFilter: filter });
    },

    setLogFilter: (filter) => {
      set((state) => ({
        logFilter: { ...state.logFilter, ...filter },
      }));
    },

    setConnectionStatus: (connected: boolean) => {
      set({ isConnected: connected });
    },

    clearOldData: () => {
      const now = Date.now();
      const oneDayAgo = now - 24 * 60 * 60 * 1000;
      
      set((state) => ({
        alerts: state.alerts.filter((alert) => alert.timestamp > oneDayAgo),
        logs: state.logs.filter((log) => log.timestamp > oneDayAgo),
      }));
    },
  }))
);

// Selectors
export const useAppMetricsArray = () => useMonitoringStore((state) => Array.from(state.appMetrics.values()));
export const useHealthChecksArray = () => useMonitoringStore((state) => Array.from(state.healthChecks.values()));
export const useFilteredAlerts = () => useMonitoringStore((state) => {
  const { alerts, alertFilter } = state;
  
  switch (alertFilter) {
    case 'unresolved':
      return alerts.filter((alert) => !alert.resolved);
    case 'critical':
      return alerts.filter((alert) => alert.level === 'critical');
    default:
      return alerts;
  }
});

export const useFilteredLogs = () => useMonitoringStore((state) => {
  const { logs, logFilter } = state;
  
  return logs.filter((log) => {
    if (logFilter.app && log.appId !== logFilter.app) return false;
    if (logFilter.level && log.level !== logFilter.level) return false;
    if (logFilter.search && !log.message.toLowerCase().includes(logFilter.search.toLowerCase())) return false;
    return true;
  });
});