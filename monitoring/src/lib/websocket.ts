import { useMonitoringStore } from '@/stores/monitoring-store';
import { AppMetrics, SystemMetrics, Alert, LogEntry, HealthCheck } from '@/types/monitoring';

class MonitoringWebSocket {
  private ws: WebSocket | null = null;
  private reconnectAttempts = 0;
  private maxReconnectAttempts = 10;
  private reconnectInterval = 5000;
  private reconnectTimer: NodeJS.Timeout | null = null;

  connect() {
    try {
      this.ws = new WebSocket('ws://localhost:8081');
      
      this.ws.onopen = () => {
        console.log('Connected to monitoring WebSocket');
        this.reconnectAttempts = 0;
        useMonitoringStore.getState().setConnectionStatus(true);
      };

      this.ws.onmessage = (event) => {
        try {
          const data = JSON.parse(event.data);
          this.handleMessage(data);
        } catch (error) {
          console.error('Error parsing WebSocket message:', error);
        }
      };

      this.ws.onclose = () => {
        console.log('Disconnected from monitoring WebSocket');
        useMonitoringStore.getState().setConnectionStatus(false);
        this.scheduleReconnect();
      };

      this.ws.onerror = (error) => {
        console.error('WebSocket error:', error);
        useMonitoringStore.getState().setConnectionStatus(false);
      };
    } catch (error) {
      console.error('Error connecting to WebSocket:', error);
      this.scheduleReconnect();
    }
  }

  private handleMessage(data: any) {
    const store = useMonitoringStore.getState();

    switch (data.type) {
      case 'app_metrics':
        store.updateAppMetrics(data.appId, data.metrics as AppMetrics);
        break;
      
      case 'system_metrics':
        store.updateSystemMetrics(data.metrics as SystemMetrics);
        break;
      
      case 'alert':
        store.addAlert(data.alert as Alert);
        break;
      
      case 'log_entry':
        store.addLogEntry(data.entry as LogEntry);
        break;
      
      case 'health_check':
        store.updateHealthCheck(data.appId, data.check as HealthCheck);
        break;
      
      default:
        console.warn('Unknown message type:', data.type);
    }
  }

  private scheduleReconnect() {
    if (this.reconnectAttempts >= this.maxReconnectAttempts) {
      console.error('Max reconnection attempts reached');
      return;
    }

    if (this.reconnectTimer) {
      clearTimeout(this.reconnectTimer);
    }

    this.reconnectTimer = setTimeout(() => {
      console.log(`Attempting to reconnect (${this.reconnectAttempts + 1}/${this.maxReconnectAttempts})`);
      this.reconnectAttempts++;
      this.connect();
    }, this.reconnectInterval);
  }

  disconnect() {
    if (this.reconnectTimer) {
      clearTimeout(this.reconnectTimer);
    }
    if (this.ws) {
      this.ws.close();
      this.ws = null;
    }
  }

  send(data: any) {
    if (this.ws && this.ws.readyState === WebSocket.OPEN) {
      this.ws.send(JSON.stringify(data));
    }
  }
}

export const monitoringWS = new MonitoringWebSocket();