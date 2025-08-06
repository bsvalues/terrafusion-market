import React, { useState } from 'react';
import { useFilteredLogs, useMonitoringStore, useAppMetricsArray } from '@/stores/monitoring-store';
import { Card, CardContent, CardHeader, CardTitle } from './ui/card';
import { Badge } from './ui/badge';
import { Button } from './ui/button';
import { Input } from './ui/input';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from './ui/select';
import { LogEntry } from '@/types/monitoring';
import { formatDistanceToNow } from 'date-fns';

interface LogEntryItemProps {
  entry: LogEntry;
}

function LogEntryItem({ entry }: LogEntryItemProps) {
  const [expanded, setExpanded] = useState(false);

  const getLevelColor = (level: string) => {
    switch (level) {
      case 'fatal': return 'text-red-700 bg-red-100 border-red-300';
      case 'error': return 'text-red-600 bg-red-50 border-red-200';
      case 'warn': return 'text-yellow-600 bg-yellow-50 border-yellow-200';
      case 'info': return 'text-blue-600 bg-blue-50 border-blue-200';
      case 'debug': return 'text-gray-600 bg-gray-50 border-gray-200';
      default: return 'text-gray-600 bg-gray-50 border-gray-200';
    }
  };

  const getLevelVariant = (level: string) => {
    switch (level) {
      case 'fatal': return 'destructive';
      case 'error': return 'destructive';
      case 'warn': return 'secondary';
      case 'info': return 'default';
      case 'debug': return 'outline';
      default: return 'outline';
    }
  };

  return (
    <div className={`p-3 border rounded-lg ${getLevelColor(entry.level)}`}>
      <div className="flex items-start justify-between mb-2">
        <div className="flex items-center gap-2">
          <Badge variant={getLevelVariant(entry.level)} className="text-xs">
            {entry.level.toUpperCase()}
          </Badge>
          <span className="text-sm font-medium">{entry.appName}</span>
          <span className="text-xs text-muted-foreground">({entry.source})</span>
        </div>
        <span className="text-xs text-muted-foreground">
          {formatDistanceToNow(new Date(entry.timestamp), { addSuffix: true })}
        </span>
      </div>
      
      <p className="text-sm mb-2 font-mono">{entry.message}</p>
      
      {entry.metadata && Object.keys(entry.metadata).length > 0 && (
        <div className="mt-2">
          <Button
            variant="ghost"
            size="sm"
            onClick={() => setExpanded(!expanded)}
            className="text-xs p-1"
          >
            {expanded ? 'Hide' : 'Show'} Metadata
          </Button>
          {expanded && (
            <pre className="mt-2 text-xs bg-gray-100 p-2 rounded overflow-x-auto">
              {JSON.stringify(entry.metadata, null, 2)}
            </pre>
          )}
        </div>
      )}
    </div>
  );
}

export function LogsViewer() {
  const logs = useFilteredLogs();
  const logFilter = useMonitoringStore((state) => state.logFilter);
  const setLogFilter = useMonitoringStore((state) => state.setLogFilter);
  const appMetrics = useAppMetricsArray();

  const logLevels = ['debug', 'info', 'warn', 'error', 'fatal'];
  const errorCount = logs.filter(log => log.level === 'error' || log.level === 'fatal').length;
  const warningCount = logs.filter(log => log.level === 'warn').length;

  return (
    <Card>
      <CardHeader>
        <div className="flex items-center justify-between">
          <CardTitle className="flex items-center gap-2">
            Logs
            <Badge variant="outline" className="text-xs">
              {logs.length}
            </Badge>
            {errorCount > 0 && (
              <Badge variant="destructive" className="text-xs">
                {errorCount} Errors
              </Badge>
            )}
            {warningCount > 0 && (
              <Badge variant="secondary" className="text-xs">
                {warningCount} Warnings
              </Badge>
            )}
          </CardTitle>
        </div>
        
        <div className="flex gap-2 mt-4">
          <Input
            placeholder="Search logs..."
            value={logFilter.search}
            onChange={(e) => setLogFilter({ search: e.target.value })}
            className="flex-1"
          />
          
          <Select
            value={logFilter.app || 'all'}
            onValueChange={(value) => setLogFilter({ app: value === 'all' ? null : value })}
          >
            <SelectTrigger className="w-48">
              <SelectValue placeholder="All Applications" />
            </SelectTrigger>
            <SelectContent>
              <SelectItem value="all">All Applications</SelectItem>
              {appMetrics.map((app) => (
                <SelectItem key={app.appId} value={app.appId}>
                  {app.appName}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
          
          <Select
            value={logFilter.level || 'all'}
            onValueChange={(value) => setLogFilter({ level: value === 'all' ? null : value })}
          >
            <SelectTrigger className="w-32">
              <SelectValue placeholder="All Levels" />
            </SelectTrigger>
            <SelectContent>
              <SelectItem value="all">All Levels</SelectItem>
              {logLevels.map((level) => (
                <SelectItem key={level} value={level}>
                  {level.toUpperCase()}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
          
          <Button
            variant="outline"
            onClick={() => setLogFilter({ app: null, level: null, search: '' })}
          >
            Clear
          </Button>
        </div>
      </CardHeader>
      <CardContent>
        <div className="space-y-2 max-h-96 overflow-y-auto">
          {logs.length === 0 ? (
            <div className="text-center py-8">
              <p className="text-muted-foreground">No logs found</p>
            </div>
          ) : (
            logs.slice(0, 100).map((entry) => (
              <LogEntryItem key={entry.id} entry={entry} />
            ))
          )}
        </div>
      </CardContent>
    </Card>
  );
}