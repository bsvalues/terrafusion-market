// TypeScript declarations for Rust services
declare module '@terrafusion/rust-services' {
  export interface DatabaseManager {
    connect(): Promise<void>;
    query(sql: string, params?: any[]): Promise<any[]>;
    close(): Promise<void>;
  }

  export interface MessageBus {
    send(channel: string, message: any): Promise<void>;
    subscribe(channel: string, callback: (message: any) => void): void;
    unsubscribe(channel: string): void;
  }

  export interface MetricsCollector {
    track(event: string, properties?: Record<string, any>): void;
    getMetrics(): Promise<Record<string, any>>;
  }

  export const database: DatabaseManager;
  export const messageBus: MessageBus;
  export const metrics: MetricsCollector;
}
