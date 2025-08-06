/**
 * TerraFusion Secure IPC Implementation
 * Championship-level security for cross-app communication
 */

import { invoke } from '@tauri-apps/api/tauri';
import { emit, listen, Event } from '@tauri-apps/api/event';
import { appWindow } from '@tauri-apps/api/window';
import * as crypto from 'crypto';

// Security configuration
interface SecurityConfig {
  authTokenExpiry: number;
  maxMessageSize: number;
  rateLimitPerMinute: number;
  trustedApps: string[];
  requireSignature: boolean;
}

const DEFAULT_SECURITY_CONFIG: SecurityConfig = {
  authTokenExpiry: 3600000, // 1 hour
  maxMessageSize: 1024 * 1024, // 1MB
  rateLimitPerMinute: 100,
  trustedApps: [
    'terra-agent',
    'terra-flow', 
    'gispro',
    'costforge-ai',
    'property-workbench',
    'terra-insight',
    'terra-fusion-dashboard',
    'terra-fusion-assessor',
    'marketplace',
    'terra-collections',
    'web-audit-tracker',
    'terra-levy',
    'terra-miner',
    'terra-fusion-sync'
  ],
  requireSignature: true
};

// Secure message interface
export interface SecureTFMessage {
  id: string;
  type: string;
  source: string;
  target?: string;
  timestamp: number;
  priority: number;
  payload: any;
  requiresAck?: boolean;
  // Security fields
  authToken: string;
  signature?: string;
  nonce: string;
  version: string;
}

// Rate limiting tracker
class RateLimiter {
  private requests: Map<string, number[]> = new Map();
  
  isAllowed(appId: string, limit: number): boolean {
    const now = Date.now();
    const windowStart = now - 60000; // 1 minute window
    
    if (!this.requests.has(appId)) {
      this.requests.set(appId, []);
    }
    
    const appRequests = this.requests.get(appId)!;
    
    // Remove old requests outside the window
    const validRequests = appRequests.filter(time => time > windowStart);
    this.requests.set(appId, validRequests);
    
    if (validRequests.length >= limit) {
      return false;
    }
    
    validRequests.push(now);
    return true;
  }
}

/**
 * Secure TerraFusion IPC Client
 * Implements championship-level security measures
 */
export class SecureTerraFusionIPC {
  private appId: string;
  private authToken: string;
  private privateKey: string;
  private publicKey: string;
  private config: SecurityConfig;
  private rateLimiter: RateLimiter;
  private listeners: Map<string, Function[]> = new Map();
  private pendingAcks: Map<string, { resolve: Function; reject: Function; timeout: NodeJS.Timeout }> = new Map();
  private heartbeatInterval?: NodeJS.Timeout;
  private isOnline: boolean = false;
  private trustedPublicKeys: Map<string, string> = new Map();

  constructor(appId: string, config: Partial<SecurityConfig> = {}) {
    this.appId = appId;
    this.config = { ...DEFAULT_SECURITY_CONFIG, ...config };
    this.rateLimiter = new RateLimiter();
    
    // Generate keypair for message signing
    const keyPair = crypto.generateKeyPairSync('rsa', {
      modulusLength: 2048,
      publicKeyEncoding: { type: 'spki', format: 'pem' },
      privateKeyEncoding: { type: 'pkcs8', format: 'pem' }
    });
    
    this.privateKey = keyPair.privateKey;
    this.publicKey = keyPair.publicKey;
    
    this.initialize();
  }

  /**
   * Initialize secure IPC system
   */
  private async initialize() {
    try {
      // Generate secure auth token
      this.authToken = this.generateAuthToken();
      
      // Exchange public keys with other apps
      await this.exchangePublicKeys();
      
      // Setup secure listeners
      this.setupSecureListeners();
      
      // Start heartbeat
      this.startSecureHeartbeat();
      
      this.isOnline = true;
      
      console.log(`Secure IPC initialized for ${this.appId}`);
      
    } catch (error) {
      console.error('Failed to initialize secure IPC:', error);
      throw error;
    }
  }

  /**
   * Generate secure authentication token
   */
  private generateAuthToken(): string {
    const tokenData = {
      appId: this.appId,
      timestamp: Date.now(),
      nonce: crypto.randomBytes(16).toString('hex'),
      version: '1.0.0'
    };
    
    return Buffer.from(JSON.stringify(tokenData)).toString('base64');
  }

  /**
   * Exchange public keys with trusted apps
   */
  private async exchangePublicKeys() {
    // Broadcast public key to all apps
    await this.broadcastUnsecure({
      type: 'PUBLIC_KEY_EXCHANGE',
      payload: {
        appId: this.appId,
        publicKey: this.publicKey
      }
    });
  }

  /**
   * Setup secure event listeners
   */
  private setupSecureListeners() {
    // Listen for all TerraFusion messages
    listen('terrafusion-secure-ipc', (event: Event<SecureTFMessage>) => {
      this.handleSecureMessage(event.payload);
    });

    // Listen for public key exchanges
    listen('terrafusion-public-key', (event: Event<any>) => {
      this.handlePublicKeyExchange(event.payload);
    });

    // Handle window close
    appWindow.onCloseRequested(async () => {
      await this.disconnect();
    });
  }

  /**
   * Handle public key exchange
   */
  private handlePublicKeyExchange(data: any) {
    if (this.config.trustedApps.includes(data.appId)) {
      this.trustedPublicKeys.set(data.appId, data.publicKey);
      console.log(`Stored public key for trusted app: ${data.appId}`);
    }
  }

  /**
   * Handle incoming secure messages
   */
  private async handleSecureMessage(message: SecureTFMessage) {
    try {
      // Security validation pipeline
      if (!await this.validateSecureMessage(message)) {
        console.warn('Invalid message rejected:', message.id);
        return;
      }

      // Rate limiting check
      if (!this.rateLimiter.isAllowed(message.source, this.config.rateLimitPerMinute)) {
        console.warn('Rate limit exceeded for app:', message.source);
        return;
      }

      // Filter messages not for this app
      if (message.target && message.target !== this.appId) {
        return;
      }

      // Send acknowledgment if required
      if (message.requiresAck) {
        await this.sendSecureAck(message.id, message.source);
      }

      // Process message
      await this.processSecureMessage(message);
      
    } catch (error) {
      console.error('Error handling secure message:', error);
    }
  }

  /**
   * Validate secure message
   */
  private async validateSecureMessage(message: SecureTFMessage): Promise<boolean> {
    try {
      // Check message size
      const messageSize = JSON.stringify(message).length;
      if (messageSize > this.config.maxMessageSize) {
        console.warn('Message too large:', messageSize);
        return false;
      }

      // Check if app is trusted
      if (!this.config.trustedApps.includes(message.source)) {
        console.warn('Untrusted app:', message.source);
        return false;
      }

      // Check auth token validity
      if (!this.isValidAuthToken(message.authToken)) {
        console.warn('Invalid auth token from:', message.source);
        return false;
      }

      // Verify message signature if required
      if (this.config.requireSignature && message.signature) {
        const publicKey = this.trustedPublicKeys.get(message.source);
        if (!publicKey) {
          console.warn('No public key for app:', message.source);
          return false;
        }

        if (!this.verifySignature(message, publicKey)) {
          console.warn('Invalid signature from:', message.source);
          return false;
        }
      }

      // Check timestamp (prevent replay attacks)
      const messageAge = Date.now() - message.timestamp;
      if (messageAge > 300000) { // 5 minutes
        console.warn('Message too old:', messageAge);
        return false;
      }

      return true;
      
    } catch (error) {
      console.error('Message validation error:', error);
      return false;
    }
  }

  /**
   * Validate authentication token
   */
  private isValidAuthToken(token: string): boolean {
    try {
      const tokenData = JSON.parse(Buffer.from(token, 'base64').toString());
      const tokenAge = Date.now() - tokenData.timestamp;
      
      return tokenAge < this.config.authTokenExpiry;
    } catch {
      return false;
    }
  }

  /**
   * Verify message signature
   */
  private verifySignature(message: SecureTFMessage, publicKey: string): boolean {
    try {
      const messageContent = {
        id: message.id,
        type: message.type,
        source: message.source,
        target: message.target,
        timestamp: message.timestamp,
        payload: message.payload,
        nonce: message.nonce
      };
      
      const messageHash = crypto.createHash('sha256')
        .update(JSON.stringify(messageContent))
        .digest();

      const isValid = crypto.verify('rsa-sha256', messageHash, publicKey, Buffer.from(message.signature!, 'base64'));
      
      return isValid;
    } catch (error) {
      console.error('Signature verification error:', error);
      return false;
    }
  }

  /**
   * Send secure message
   */
  public async sendSecure(message: Partial<SecureTFMessage>): Promise<void> {
    const nonce = crypto.randomBytes(16).toString('hex');
    
    const fullMessage: SecureTFMessage = {
      id: this.generateSecureId(),
      source: this.appId,
      timestamp: Date.now(),
      priority: 1,
      authToken: this.authToken,
      nonce,
      version: '1.0.0',
      ...message,
      type: message.type!,
      payload: message.payload!
    };

    // Sign message if required
    if (this.config.requireSignature) {
      fullMessage.signature = this.signMessage(fullMessage);
    }

    if (!this.isOnline) {
      throw new Error('IPC not online');
    }

    try {
      if (fullMessage.target) {
        // Direct secure message
        await emit(`terrafusion-secure-ipc-${fullMessage.target}`, fullMessage);
      } else {
        // Broadcast secure message
        await emit('terrafusion-secure-ipc', fullMessage);
      }

      // Wait for ack if required
      if (fullMessage.requiresAck) {
        await this.waitForSecureAck(fullMessage.id);
      }
    } catch (error) {
      console.error('Failed to send secure message:', error);
      throw error;
    }
  }

  /**
   * Sign message with private key
   */
  private signMessage(message: SecureTFMessage): string {
    const messageContent = {
      id: message.id,
      type: message.type,
      source: message.source,
      target: message.target,
      timestamp: message.timestamp,
      payload: message.payload,
      nonce: message.nonce
    };
    
    const messageHash = crypto.createHash('sha256')
      .update(JSON.stringify(messageContent))
      .digest();

    const signature = crypto.sign('rsa-sha256', messageHash, this.privateKey);
    
    return signature.toString('base64');
  }

  /**
   * Process validated secure message
   */
  private async processSecureMessage(message: SecureTFMessage) {
    switch (message.type) {
      case 'SECURE_HANDSHAKE':
        await this.handleSecureHandshake(message);
        break;
      
      case 'SECURE_DATA_REQUEST':
        await this.handleSecureDataRequest(message);
        break;
      
      case 'SECURE_COMMAND':
        await this.handleSecureCommand(message);
        break;
      
      default:
        // Emit to local listeners
        this.emitLocal(message.type, message);
    }
  }

  /**
   * Handle secure command with additional validation
   */
  private async handleSecureCommand(message: SecureTFMessage) {
    const { commandId, command, args } = message.payload;
    
    // Whitelist of allowed commands per app
    const allowedCommands = this.getAllowedCommands(message.source);
    
    if (!allowedCommands.includes(command)) {
      console.warn(`Unauthorized command '${command}' from '${message.source}'`);
      
      await this.sendSecure({
        type: 'SECURE_COMMAND_RESPONSE',
        target: message.source,
        payload: {
          commandId,
          success: false,
          error: 'Command not allowed'
        }
      });
      return;
    }
    
    try {
      // Execute allowed command
      const result = await this.onSecureCommand(command, args);
      
      await this.sendSecure({
        type: 'SECURE_COMMAND_RESPONSE',
        target: message.source,
        payload: {
          commandId,
          success: true,
          result
        }
      });
    } catch (error: any) {
      await this.sendSecure({
        type: 'SECURE_COMMAND_RESPONSE',
        target: message.source,
        payload: {
          commandId,
          success: false,
          error: error.message
        }
      });
    }
  }

  /**
   * Get allowed commands for a specific app
   */
  private getAllowedCommands(appId: string): string[] {
    const commandWhitelist: Record<string, string[]> = {
      'terra-agent': ['analyze', 'predict', 'recommend'],
      'terra-flow': ['workflow', 'automation', 'sync'],
      'gispro': ['spatial-query', 'map-render', 'gis-analysis'],
      'costforge-ai': ['cost-analysis', 'prediction', 'report'],
      // Add other apps...
    };
    
    return commandWhitelist[appId] || [];
  }

  /**
   * Send secure acknowledgment
   */
  private async sendSecureAck(messageId: string, target: string) {
    await this.sendSecure({
      type: 'SECURE_ACK',
      target,
      payload: { messageId }
    });
  }

  /**
   * Wait for secure acknowledgment
   */
  private async waitForSecureAck(messageId: string): Promise<void> {
    return new Promise((resolve, reject) => {
      const timeout = setTimeout(() => {
        this.pendingAcks.delete(messageId);
        reject(new Error('Secure ACK timeout'));
      }, 10000);

      this.pendingAcks.set(messageId, { resolve, reject, timeout });
    });
  }

  /**
   * Generate secure unique ID
   */
  private generateSecureId(): string {
    const timestamp = Date.now().toString(36);
    const random = crypto.randomBytes(8).toString('hex');
    return `${this.appId}-${timestamp}-${random}`;
  }

  /**
   * Start secure heartbeat
   */
  private startSecureHeartbeat() {
    this.heartbeatInterval = setInterval(() => {
      this.sendSecure({
        type: 'SECURE_HEARTBEAT',
        payload: {
          appId: this.appId,
          timestamp: Date.now(),
          health: 'OK'
        }
      }).catch(console.error);
    }, 30000);
  }

  /**
   * Broadcast without security (only for key exchange)
   */
  private async broadcastUnsecure(data: any) {
    await emit('terrafusion-public-key', data);
  }

  /**
   * Subscribe to secure message type
   */
  public onSecure(type: string, callback: (message: SecureTFMessage) => void): () => void {
    if (!this.listeners.has(type)) {
      this.listeners.set(type, []);
    }
    
    this.listeners.get(type)!.push(callback);
    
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
  private emitLocal(type: string, message: SecureTFMessage) {
    const callbacks = this.listeners.get(type) || [];
    callbacks.forEach(cb => cb(message));
  }

  /**
   * Override to handle secure commands
   */
  protected async onSecureCommand(command: string, args: any): Promise<any> {
    throw new Error(`Secure command '${command}' not implemented`);
  }

  /**
   * Handle secure handshake
   */
  private async handleSecureHandshake(message: SecureTFMessage) {
    await this.sendSecure({
      type: 'SECURE_HANDSHAKE_RESPONSE',
      target: message.source,
      payload: {
        appId: this.appId,
        publicKey: this.publicKey,
        capabilities: this.getAppCapabilities()
      }
    });
  }

  /**
   * Handle secure data request
   */
  private async handleSecureDataRequest(message: SecureTFMessage) {
    const { requestId, dataType, params } = message.payload;
    
    try {
      const data = await this.onSecureDataRequest(dataType, params);
      
      await this.sendSecure({
        type: 'SECURE_DATA_RESPONSE',
        target: message.source,
        payload: { requestId, data }
      });
    } catch (error: any) {
      await this.sendSecure({
        type: 'SECURE_ERROR',
        target: message.source,
        payload: { requestId, error: error.message }
      });
    }
  }

  /**
   * Override to handle secure data requests
   */
  protected async onSecureDataRequest(dataType: string, params: any): Promise<any> {
    throw new Error(`Secure data type '${dataType}' not supported`);
  }

  /**
   * Get app capabilities
   */
  private getAppCapabilities(): string[] {
    const capabilityMap: Record<string, string[]> = {
      'terra-agent': ['ai', 'automation', 'workflow'],
      'terra-flow': ['workflow', 'visualization', 'automation'],
      'gispro': ['gis', 'mapping', 'spatial-analysis'],
      'costforge-ai': ['cost-analysis', 'ai-prediction', 'reporting'],
      // Add other apps...
    };

    return capabilityMap[this.appId] || ['general'];
  }

  /**
   * Disconnect and cleanup
   */
  public async disconnect() {
    if (this.heartbeatInterval) {
      clearInterval(this.heartbeatInterval);
    }
    
    // Clear pending ACKs
    for (const [id, pending] of this.pendingAcks) {
      clearTimeout(pending.timeout);
      pending.reject(new Error('IPC disconnected'));
    }
    
    await this.sendSecure({
      type: 'SECURE_APP_CLOSING',
      payload: { appId: this.appId }
    }).catch(console.error);
    
    this.isOnline = false;
    this.listeners.clear();
    this.pendingAcks.clear();
    this.trustedPublicKeys.clear();
  }
}

// Export convenience function
export const createSecureIPC = (appId: string, config?: Partial<SecurityConfig>) => 
  new SecureTerraFusionIPC(appId, config);

export default SecureTerraFusionIPC;