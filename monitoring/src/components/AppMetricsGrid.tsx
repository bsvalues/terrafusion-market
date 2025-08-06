import React from 'react';
import { useAppMetricsArray, useMonitoringStore } from '@/stores/monitoring-store';
import { Card, CardContent, CardHeader, CardTitle } from './ui/card';
import { Badge } from './ui/badge';
import { Button } from './ui/button';
import { AppMetrics } from '@/types/monitoring';

interface AppMetricCardProps {
  metrics: AppMetrics;
  onClick: () => void;
}

function AppMetricCard({ metrics, onClick }: AppMetricCardProps) {
  const getStatusColor = (status: string) => {
    switch (status) {
      case 'healthy': return 'bg-green-500';
      case 'warning': return 'bg-yellow-500';
      case 'critical': return 'bg-red-500';
      case 'offline': return 'bg-gray-500';
      default: return 'bg-gray-500';
    }
  };

  const getStatusVariant = (status: string) => {
    switch (status) {
      case 'healthy': return 'default';
      case 'warning': return 'secondary';
      case 'critical': return 'destructive';
      case 'offline': return 'outline';
      default: return 'outline';
    }
  };

  const formatUptime = (uptime: number) => {
    const hours = Math.floor(uptime / 3600);
    const minutes = Math.floor((uptime % 3600) / 60);
    return `${hours}h ${minutes}m`;
  };

  return (
    <Card className="hover:shadow-lg transition-shadow cursor-pointer" onClick={onClick}>
      <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
        <CardTitle className="text-sm font-medium truncate">{metrics.appName}</CardTitle>
        <div className="flex items-center gap-2">
          <div className={`w-3 h-3 rounded-full ${getStatusColor(metrics.status)}`} />
          <Badge variant={getStatusVariant(metrics.status)} className="text-xs">
            {metrics.status.toUpperCase()}
          </Badge>
        </div>
      </CardHeader>
      <CardContent>
        <div className="space-y-2">
          <div className="flex justify-between text-sm">
            <span className="text-muted-foreground">CPU:</span>
            <span className={metrics.cpu > 80 ? 'text-red-500 font-semibold' : metrics.cpu > 60 ? 'text-yellow-500' : ''}>
              {metrics.cpu.toFixed(1)}%
            </span>
          </div>
          <div className="flex justify-between text-sm">
            <span className="text-muted-foreground">Memory:</span>
            <span className={metrics.memory > 80 ? 'text-red-500 font-semibold' : metrics.memory > 60 ? 'text-yellow-500' : ''}>
              {metrics.memory.toFixed(1)}%
            </span>
          </div>
          <div className="flex justify-between text-sm">
            <span className="text-muted-foreground">Response:</span>
            <span className={metrics.responseTime > 1000 ? 'text-red-500 font-semibold' : metrics.responseTime > 500 ? 'text-yellow-500' : ''}>
              {metrics.responseTime.toFixed(0)}ms
            </span>
          </div>
          <div className="flex justify-between text-sm">
            <span className="text-muted-foreground">Uptime:</span>
            <span>{formatUptime(metrics.uptime)}</span>
          </div>
          <div className="flex justify-between text-sm">
            <span className="text-muted-foreground">Requests:</span>
            <span>{metrics.requests.total.toLocaleString()}</span>
          </div>
          <div className="flex justify-between text-sm">
            <span className="text-muted-foreground">Error Rate:</span>
            <span className={metrics.errorRate > 5 ? 'text-red-500 font-semibold' : metrics.errorRate > 1 ? 'text-yellow-500' : ''}>
              {metrics.errorRate.toFixed(2)}%
            </span>
          </div>
        </div>
      </CardContent>
    </Card>
  );
}

export function AppMetricsGrid() {
  const appMetrics = useAppMetricsArray();
  const setSelectedApp = useMonitoringStore((state) => state.setSelectedApp);

  // Sort apps by status priority (critical first) and then by name
  const sortedApps = [...appMetrics].sort((a, b) => {
    const statusPriority = { critical: 0, warning: 1, offline: 2, healthy: 3 };
    const aPriority = statusPriority[a.status as keyof typeof statusPriority] || 4;
    const bPriority = statusPriority[b.status as keyof typeof statusPriority] || 4;
    
    if (aPriority !== bPriority) {
      return aPriority - bPriority;
    }
    
    return a.appName.localeCompare(b.appName);
  });

  if (appMetrics.length === 0) {
    return (
      <Card>
        <CardContent className="flex items-center justify-center h-64">
          <div className="text-center">
            <p className="text-lg font-semibold text-muted-foreground mb-2">No Application Data</p>
            <p className="text-sm text-muted-foreground">
              Waiting for applications to connect to the monitoring system...
            </p>
          </div>
        </CardContent>
      </Card>
    );
  }

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between">
        <h2 className="text-2xl font-bold">Application Metrics</h2>
        <Badge variant="outline" className="text-sm">
          {appMetrics.length} / 14 Applications
        </Badge>
      </div>
      
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4">
        {sortedApps.map((metrics) => (
          <AppMetricCard 
            key={metrics.appId} 
            metrics={metrics} 
            onClick={() => setSelectedApp(metrics.appId)}
          />
        ))}
      </div>
    </div>
  );
}