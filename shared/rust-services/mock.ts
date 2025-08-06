// Mock implementations for testing
export class DatabaseManager {
  async connect() { return Promise.resolve(); }
  async query(sql: string, params?: any[]) { return Promise.resolve([]); }
  async close() { return Promise.resolve(); }
}

export class MessageBus {
  async send(channel: string, message: any) { return Promise.resolve(); }
  subscribe(channel: string, callback: (message: any) => void) {}
  unsubscribe(channel: string) {}
}

export class MetricsCollector {
  track(event: string, properties?: Record<string, any>) {}
  async getMetrics() { return Promise.resolve({}); }
}

export const database = new DatabaseManager();
export const messageBus = new MessageBus();
export const metrics = new MetricsCollector();
