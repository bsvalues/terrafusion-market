/**
 * TerraFusion Cross-App Communication Protocol
 * Championship-level inter-process communication
 * "The best interface is no interface" - Golden rule of UX
 */

import { invoke } from '@tauri-apps/api/tauri';
import { emit, listen, Event } from '@tauri-apps/api/event';
import { appWindow } from '@tauri-apps/api/window';

// Message types for cross-app communication
export enum MessageType {
  // Core messages
  HANDSHAKE = 'tf:handshake',
  HEARTBEAT = 'tf:heartbeat',
  DATA_SYNC = 'tf:data_sync',
  
  // App state
  APP_READY = 'tf:app_ready',
  APP_CLOSING = 'tf:app_closing',
  STATE_UPDATE = 'tf:state_update',
  
  // Data operations
  DATA_REQUEST = 'tf:data_request',
  DATA_RESPONSE = 'tf:data_response',
  DATA_UPDATE = 'tf:data_update',
  
  // Notifications
  NOTIFICATION = 'tf:notification',
  ALERT = 'tf:alert',
  ERROR = 'tf:error',
  
  // Commands
  COMMAND = 'tf:command',
  COMMAND_RESPONSE = 'tf:command_response',
}

// Message priority levels
export enum Priority {
  LOW = 0,
  NORMAL = 1,
  HIGH = 2,
  CRITICAL = 3,
}

// Base message interface
export interface TFMessage {
  id: string;
  type: MessageType;
  source: string;
  target?: string; // Optional: broadcast if not specified
  timestamp: number;
  priority: Priority;
  payload: any;
  requiresAck?: boolean;
}

// App registry entry
export interface AppRegistration {
  id: string;
  name: string;
  version: string;
  capabilities: string[];
  status: 'online' | 'offline' | 'busy';
  lastSeen: number;
}

/**
 * TerraFusion IPC Client
 * Handles cross-app communication with championship reliability
 */
export class TerraFusionIPC {
  private appId: string;
  private listeners: Map<string, Function[]> = new Map();
  private pendingAcks: Map<string, { resolve: Function; reject: Function }> = new Map();
  private heartbeatInterval?: number;
  private messageQueue: TFMessage[] = [];
  private isOnline: boolean = false;

  constructor(appId: string) {
    this.appId = appId;
    this.initialize();
  }

  /**
   * Initialize IPC system
   */
  private async initialize() {
    try {
      // Register app with the ecosystem
      await this.register();
      
      // Setup core listeners
      this.setupCoreListeners();
      
      // Start heartbeat
      this.startHeartbeat();
      
      // Mark as online
      this.isOnline = true;
      
      // Process queued messages
      this.processQueue();
      
    } catch (error) {
      console.error('Failed to initialize TerraFusion IPC:', error);
      throw error;
    }
  }

  /**
   * Register app with the TerraFusion ecosystem
   */
  private async register(): Promise<void> {
    const registration: AppRegistration = {
      id: this.appId,
      name: await appWindow.label,
      version: '1.0.0', // Should come from package.json
      capabilities: this.getAppCapabilities(),
      status: 'online',
      lastSeen: Date.now(),
    };

    await this.broadcast({
      type: MessageType.APP_READY,
      payload: registration,
      priority: Priority.HIGH,
    });
  }

  /**
   * Get app-specific capabilities
   */
  private getAppCapabilities(): string[] {
    // Map app IDs to capabilities
    const capabilityMap: Record<string, string[]> = {
      'terra-agent': ['ai', 'automation', 'workflow'],
      'terra-flow': ['workflow', 'visualization', 'automation'],
      'gispro': ['gis', 'mapping', 'spatial-analysis'],
      'costforge-ai': ['cost-analysis', 'ai-prediction', 'reporting'],
      'property-workbench': ['property-management', 'valuation'],
      // Add other apps...
    };

    return capabilityMap[this.appId] || ['general'];
  }

  /**
   * Setup core event listeners
   */
  private setupCoreListeners() {
    // Listen for all TerraFusion messages
    listen('terrafusion-ipc', (event: Event<TFMessage>) => {
      this.handleIncomingMessage(event.payload);
    });

    // Handle window close
    appWindow.onCloseRequested(async () => {
      await this.disconnect();
    });
  }

  /**
   * Handle incoming messages
   */
  private async handleIncomingMessage(message: TFMessage) {
    // Filter messages not for this app
    if (message.target && message.target !== this.appId) {
      return;
    }

    // Send acknowledgment if required
    if (message.requiresAck) {
      await this.sendAck(message.id);
    }

    // Process by type
    switch (message.type) {
      case MessageType.HANDSHAKE:
        await this.handleHandshake(message);
        break;
      
      case MessageType.DATA_REQUEST:
        await this.handleDataRequest(message);
        break;
      
      case MessageType.COMMAND:
        await this.handleCommand(message);
        break;
      
      default:
        // Emit to local listeners
        this.emitLocal(message.type, message);
    }
  }

  /**
   * Send a message to another app or broadcast
   */
  public async send(message: Partial<TFMessage>): Promise<void> {
    const fullMessage: TFMessage = {
      id: this.generateId(),
      source: this.appId,
      timestamp: Date.now(),
      priority: Priority.NORMAL,
      ...message,
      type: message.type!,
      payload: message.payload!,
    };

    if (!this.isOnline) {
      this.messageQueue.push(fullMessage);
      return;
    }

    try {
      if (fullMessage.target) {
        // Direct message
        await emit(`terrafusion-ipc-${fullMessage.target}`, fullMessage);
      } else {
        // Broadcast
        await emit('terrafusion-ipc', fullMessage);
      }

      // Wait for ack if required
      if (fullMessage.requiresAck) {
        await this.waitForAck(fullMessage.id);
      }
    } catch (error) {
      console.error('Failed to send message:', error);
      throw error;
    }
  }

  /**
   * Broadcast message to all apps
   */
  public async broadcast(message: Partial<TFMessage>): Promise<void> {
    return this.send({ ...message, target: undefined });
  }

  /**
   * Request data from another app
   */
  public async requestData<T = any>(
    target: string,
    dataType: string,
    params?: any
  ): Promise<T> {
    const requestId = this.generateId();
    
    // Setup response listener
    const responsePromise = new Promise<T>((resolve, reject) => {
      const timeout = setTimeout(() => {
        reject(new Error('Request timeout'));
      }, 5000);

      const cleanup = this.on(MessageType.DATA_RESPONSE, (message) => {
        if (message.payload.requestId === requestId) {
          clearTimeout(timeout);
          cleanup();
          resolve(message.payload.data);
        }
      });
    });

    // Send request
    await this.send({
      type: MessageType.DATA_REQUEST,
      target,
      payload: {
        requestId,
        dataType,
        params,
      },
      priority: Priority.HIGH,
      requiresAck: true,
    });

    return responsePromise;
  }

  /**
   * Execute command on another app
   */
  public async executeCommand<T = any>(
    target: string,
    command: string,
    args?: any
  ): Promise<T> {
    const commandId = this.generateId();
    
    // Setup response listener
    const responsePromise = new Promise<T>((resolve, reject) => {
      const timeout = setTimeout(() => {
        reject(new Error('Command timeout'));
      }, 10000);

      const cleanup = this.on(MessageType.COMMAND_RESPONSE, (message) => {
        if (message.payload.commandId === commandId) {
          clearTimeout(timeout);
          cleanup();
          
          if (message.payload.success) {
            resolve(message.payload.result);
          } else {
            reject(new Error(message.payload.error));
          }
        }
      });
    });

    // Send command
    await this.send({
      type: MessageType.COMMAND,
      target,
      payload: {
        commandId,
        command,
        args,
      },
      priority: Priority.HIGH,
      requiresAck: true,
    });

    return responsePromise;
  }

  /**
   * Subscribe to message type
   */
  public on(type: MessageType | string, callback: (message: TFMessage) => void): () => void {
    if (!this.listeners.has(type)) {
      this.listeners.set(type, []);
    }
    
    this.listeners.get(type)!.push(callback);
    
    // Return unsubscribe function
    return () => {
      const callbacks = this.listeners.get(type);
      if (callbacks) {
        const index = callbacks.indexOf(callback);
        if (index > -1) {
          callbacks.splice(index, 1);
        }
      }
    };
  }

  /**
   * Emit to local listeners
   */
  private emitLocal(type: string, message: TFMessage) {
    const callbacks = this.listeners.get(type) || [];
    callbacks.forEach(cb => cb(message));
  }

  /**
   * Handle handshake request
   */
  private async handleHandshake(message: TFMessage) {
    await this.send({
      type: MessageType.HANDSHAKE,
      target: message.source,
      payload: {
        appId: this.appId,
        capabilities: this.getAppCapabilities(),
      },
    });
  }

  /**
   * Handle data request
   */
  private async handleDataRequest(message: TFMessage) {
    const { requestId, dataType, params } = message.payload;
    
    try {
      // Let app handle data request
      const data = await this.onDataRequest(dataType, params);
      
      await this.send({
        type: MessageType.DATA_RESPONSE,
        target: message.source,
        payload: {
          requestId,
          data,
        },
      });
    } catch (error: any) {
      await this.send({
        type: MessageType.ERROR,
        target: message.source,
        payload: {
          requestId,
          error: error.message,
        },
      });
    }
  }

  /**
   * Handle command execution
   */
  private async handleCommand(message: TFMessage) {
    const { commandId, command, args } = message.payload;
    
    try {
      // Let app handle command
      const result = await this.onCommand(command, args);
      
      await this.send({
        type: MessageType.COMMAND_RESPONSE,
        target: message.source,
        payload: {
          commandId,
          success: true,
          result,
        },
      });
    } catch (error: any) {
      await this.send({
        type: MessageType.COMMAND_RESPONSE,
        target: message.source,
        payload: {
          commandId,
          success: false,
          error: error.message,
        },
      });
    }
  }

  /**
   * Override to handle data requests
   */
  protected async onDataRequest(dataType: string, params: any): Promise<any> {
    throw new Error(`Data type '${dataType}' not supported`);
  }

  /**
   * Override to handle commands
   */
  protected async onCommand(command: string, args: any): Promise<any> {
    throw new Error(`Command '${command}' not supported`);
  }

  /**
   * Start heartbeat
   */
  private startHeartbeat() {
    this.heartbeatInterval = window.setInterval(() => {
      this.broadcast({
        type: MessageType.HEARTBEAT,
        payload: {
          appId: this.appId,
          timestamp: Date.now(),
        },
        priority: Priority.LOW,
      });
    }, 30000); // Every 30 seconds
  }

  /**
   * Stop heartbeat
   */
  private stopHeartbeat() {
    if (this.heartbeatInterval) {
      clearInterval(this.heartbeatInterval);
    }
  }

  /**
   * Process queued messages
   */
  private async processQueue() {
    while (this.messageQueue.length > 0) {
      const message = this.messageQueue.shift()!;
      await this.send(message);
    }
  }

  /**
   * Send acknowledgment
   */
  private async sendAck(messageId: string) {
    // Implementation depends on backend
  }

  /**
   * Wait for acknowledgment
   */
  private async waitForAck(messageId: string): Promise<void> {
    // Implementation depends on backend
  }

  /**
   * Generate unique ID
   */
  private generateId(): string {
    return `${this.appId}-${Date.now()}-${Math.random().toString(36).substr(2, 9)}`;
  }

  /**
   * Disconnect and cleanup
   */
  public async disconnect() {
    this.stopHeartbeat();
    
    await this.broadcast({
      type: MessageType.APP_CLOSING,
      payload: { appId: this.appId },
      priority: Priority.HIGH,
    });
    
    this.isOnline = false;
    this.listeners.clear();
    this.pendingAcks.clear();
  }
}

// Export convenience functions
export const createIPC = (appId: string) => new TerraFusionIPC(appId);

export default TerraFusionIPC;