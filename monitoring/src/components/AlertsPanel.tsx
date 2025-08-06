import React from 'react';
import { useFilteredAlerts, useMonitoringStore } from '@/stores/monitoring-store';
import { Card, CardContent, CardHeader, CardTitle } from './ui/card';
import { Badge } from './ui/badge';
import { Button } from './ui/button';
import { Alert } from '@/types/monitoring';
import { formatDistanceToNow } from 'date-fns';

interface AlertItemProps {
  alert: Alert;
  onAcknowledge: (id: string) => void;
  onResolve: (id: string) => void;
}

function AlertItem({ alert, onAcknowledge, onResolve }: AlertItemProps) {
  const getLevelColor = (level: string) => {
    switch (level) {
      case 'critical': return 'text-red-500 bg-red-50 border-red-200';
      case 'error': return 'text-red-600 bg-red-50 border-red-200';
      case 'warning': return 'text-yellow-600 bg-yellow-50 border-yellow-200';
      case 'info': return 'text-blue-600 bg-blue-50 border-blue-200';
      default: return 'text-gray-600 bg-gray-50 border-gray-200';
    }
  };

  const getLevelVariant = (level: string) => {
    switch (level) {
      case 'critical': return 'destructive';
      case 'error': return 'destructive';
      case 'warning': return 'secondary';
      case 'info': return 'default';
      default: return 'outline';
    }
  };

  return (
    <div className={`p-4 border rounded-lg ${getLevelColor(alert.level)} ${alert.resolved ? 'opacity-60' : ''}`}>
      <div className="flex items-start justify-between mb-2">
        <div className="flex items-center gap-2">
          <Badge variant={getLevelVariant(alert.level)} className="text-xs">
            {alert.level.toUpperCase()}
          </Badge>
          <span className="text-sm font-medium">{alert.appName}</span>
          {alert.acknowledged && <Badge variant="outline" className="text-xs">ACK</Badge>}
          {alert.resolved && <Badge variant="default" className="text-xs bg-green-500">RESOLVED</Badge>}
        </div>
        <span className="text-xs text-muted-foreground">
          {formatDistanceToNow(new Date(alert.timestamp), { addSuffix: true })}
        </span>
      </div>
      
      <h4 className="font-semibold text-sm mb-1">{alert.title}</h4>
      <p className="text-sm text-muted-foreground mb-2">{alert.message}</p>
      
      <div className="flex items-center justify-between text-xs">
        <div className="flex items-center gap-4">
          <span>Metric: <strong>{alert.metric}</strong></span>
          <span>Value: <strong>{alert.value}</strong></span>
          <span>Threshold: <strong>{alert.threshold}</strong></span>
        </div>
        
        {!alert.resolved && (
          <div className="flex gap-2">
            {!alert.acknowledged && (
              <Button 
                variant="outline" 
                size="sm" 
                onClick={() => onAcknowledge(alert.id)}
                className="text-xs"
              >
                Acknowledge
              </Button>
            )}
            <Button 
              variant="default" 
              size="sm" 
              onClick={() => onResolve(alert.id)}
              className="text-xs"
            >
              Resolve
            </Button>
          </div>
        )}
      </div>
    </div>
  );
}

export function AlertsPanel() {
  const alerts = useFilteredAlerts();
  const alertFilter = useMonitoringStore((state) => state.alertFilter);
  const setAlertFilter = useMonitoringStore((state) => state.setAlertFilter);
  const acknowledgeAlert = useMonitoringStore((state) => state.acknowledgeAlert);
  const resolveAlert = useMonitoringStore((state) => state.resolveAlert);

  const unresolvedCount = alerts.filter(alert => !alert.resolved).length;
  const criticalCount = alerts.filter(alert => alert.level === 'critical' && !alert.resolved).length;

  return (
    <Card>
      <CardHeader>
        <div className="flex items-center justify-between">
          <CardTitle className="flex items-center gap-2">
            Alerts
            {unresolvedCount > 0 && (
              <Badge variant="destructive" className="text-xs">
                {unresolvedCount}
              </Badge>
            )}
            {criticalCount > 0 && (
              <Badge variant="destructive" className="text-xs bg-red-600">
                {criticalCount} Critical
              </Badge>
            )}
          </CardTitle>
          
          <div className="flex gap-2">
            <Button
              variant={alertFilter === 'all' ? 'default' : 'outline'}
              size="sm"
              onClick={() => setAlertFilter('all')}
            >
              All ({alerts.length})
            </Button>
            <Button
              variant={alertFilter === 'unresolved' ? 'default' : 'outline'}
              size="sm"
              onClick={() => setAlertFilter('unresolved')}
            >
              Unresolved ({unresolvedCount})
            </Button>
            <Button
              variant={alertFilter === 'critical' ? 'default' : 'outline'}
              size="sm"
              onClick={() => setAlertFilter('critical')}
            >
              Critical ({criticalCount})
            </Button>
          </div>
        </div>
      </CardHeader>
      <CardContent>
        <div className="space-y-3 max-h-96 overflow-y-auto">
          {alerts.length === 0 ? (
            <div className="text-center py-8">
              <p className="text-muted-foreground">No alerts found</p>
            </div>
          ) : (
            alerts.slice(0, 50).map((alert) => (
              <AlertItem
                key={alert.id}
                alert={alert}
                onAcknowledge={acknowledgeAlert}
                onResolve={resolveAlert}
              />
            ))
          )}
        </div>
      </CardContent>
    </Card>
  );
}