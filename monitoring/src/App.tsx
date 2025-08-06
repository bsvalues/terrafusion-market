import React, { useEffect } from 'react';
import { SystemOverview } from './components/SystemOverview';
import { AppMetricsGrid } from './components/AppMetricsGrid';
import { AlertsPanel } from './components/AlertsPanel';
import { LogsViewer } from './components/LogsViewer';
import { monitoringWS } from './lib/websocket';
import { useMonitoringStore } from './stores/monitoring-store';
import './App.css';

function App() {
  const isConnected = useMonitoringStore((state) => state.isConnected);
  const clearOldData = useMonitoringStore((state) => state.clearOldData);

  useEffect(() => {
    // Connect to WebSocket
    monitoringWS.connect();

    // Clear old data periodically
    const cleanupInterval = setInterval(() => {
      clearOldData();
    }, 60000); // Every minute

    return () => {
      clearInterval(cleanupInterval);
      monitoringWS.disconnect();
    };
  }, [clearOldData]);

  return (
    <div className="min-h-screen bg-gray-50">
      <header className="bg-white shadow-sm border-b">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex justify-between items-center py-6">
            <div className="flex items-center">
              <h1 className="text-3xl font-bold text-gray-900">
                TerraFusion Championship Monitoring
              </h1>
              <div className={`ml-4 w-3 h-3 rounded-full ${isConnected ? 'bg-green-500' : 'bg-red-500'}`} />
            </div>
            <div className="text-sm text-gray-500">
              Real-time monitoring for all 14 applications
            </div>
          </div>
        </div>
      </header>

      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        <SystemOverview />
        
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 mb-8">
          <div className="lg:col-span-2">
            <AppMetricsGrid />
          </div>
          <div>
            <AlertsPanel />
          </div>
        </div>
        
        <LogsViewer />
      </main>
    </div>
  );
}

export default App;