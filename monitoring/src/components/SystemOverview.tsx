import React from 'react';
import { useMonitoringStore, useAppMetricsArray } from '@/stores/monitoring-store';
import { Card, CardContent, CardHeader, CardTitle } from './ui/card';
import { Badge } from './ui/badge';

export function SystemOverview() {
  const systemMetrics = useMonitoringStore((state) => state.systemMetrics);
  const appMetrics = useAppMetricsArray();
  const isConnected = useMonitoringStore((state) => state.isConnected);

  const healthyApps = appMetrics.filter(app => app.status === 'healthy').length;
  const warningApps = appMetrics.filter(app => app.status === 'warning').length;
  const criticalApps = appMetrics.filter(app => app.status === 'critical').length;
  const offlineApps = appMetrics.filter(app => app.status === 'offline').length;

  const totalRequests = appMetrics.reduce((sum, app) => sum + app.requests.total, 0);
  const avgResponseTime = appMetrics.length > 0 
    ? appMetrics.reduce((sum, app) => sum + app.responseTime, 0) / appMetrics.length 
    : 0;

  return (
    <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
      <Card>
        <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
          <CardTitle className="text-sm font-medium">Connection Status</CardTitle>
          <div className={`w-3 h-3 rounded-full ${isConnected ? 'bg-green-500' : 'bg-red-500'}`} />
        </CardHeader>
        <CardContent>
          <div className="text-2xl font-bold">
            {isConnected ? 'Connected' : 'Disconnected'}
          </div>
          <p className="text-xs text-muted-foreground">
            Real-time monitoring
          </p>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
          <CardTitle className="text-sm font-medium">System Health</CardTitle>
          <Badge variant={systemMetrics ? 'default' : 'destructive'}>
            {systemMetrics ? 'Active' : 'No Data'}
          </Badge>
        </CardHeader>
        <CardContent>
          <div className="text-2xl font-bold">
            {systemMetrics ? `${systemMetrics.totalCpu.toFixed(1)}%` : 'N/A'}
          </div>
          <p className="text-xs text-muted-foreground">
            CPU Usage
          </p>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
          <CardTitle className="text-sm font-medium">Applications</CardTitle>
          <Badge variant="outline">{appMetrics.length} / 14</Badge>
        </CardHeader>
        <CardContent>
          <div className="flex gap-2 mb-2">
            <Badge variant="default" className="bg-green-500">{healthyApps}</Badge>
            <Badge variant="default" className="bg-yellow-500">{warningApps}</Badge>
            <Badge variant="default" className="bg-red-500">{criticalApps}</Badge>
            <Badge variant="secondary">{offlineApps}</Badge>
          </div>
          <p className="text-xs text-muted-foreground">
            Healthy / Warning / Critical / Offline
          </p>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
          <CardTitle className="text-sm font-medium">Performance</CardTitle>
          <Badge variant={avgResponseTime < 500 ? 'default' : avgResponseTime < 1000 ? 'secondary' : 'destructive'}>
            {avgResponseTime.toFixed(0)}ms
          </Badge>
        </CardHeader>
        <CardContent>
          <div className="text-2xl font-bold">
            {totalRequests.toLocaleString()}
          </div>
          <p className="text-xs text-muted-foreground">
            Total Requests
          </p>
        </CardContent>
      </Card>
    </div>
  );
}