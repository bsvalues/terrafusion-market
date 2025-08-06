# 🔗 TerraFusion Cross-App Communication Protocol

## Championship-Level Inter-Process Communication

> "The best interface is no interface. The best communication is seamless." - UX Principle

### 🚀 Quick Start

```typescript
import { createIPC, MessageType } from '@terrafusion/ipc-protocol';

// Initialize IPC for your app
const ipc = createIPC('terra-agent');

// Listen for messages
ipc.on(MessageType.DATA_UPDATE, (message) => {
  console.log('Received data update:', message.payload);
});

// Send data to another app
await ipc.send({
  type: MessageType.DATA_UPDATE,
  target: 'gispro',
  payload: { coordinates: [lat, lng] }
});

// Request data from another app
const costData = await ipc.requestData('costforge-ai', 'property-cost', {
  propertyId: '12345'
});

// Execute command on another app
const result = await ipc.executeCommand('terra-flow', 'run-workflow', {
  workflowId: 'data-sync'
});
```

### 🏗️ Architecture

#### Message Flow
```
App A                    IPC Bus                    App B
  |                         |                         |
  |-- Send Message -------->|                         |
  |                         |-- Route to Target ----->|
  |                         |                         |-- Process
  |                         |<-- Send Response -------|
  |<-- Deliver Response ----|                         |
```

#### Message Types
- **HANDSHAKE**: Initial app connection
- **HEARTBEAT**: Keep-alive signals
- **DATA_SYNC**: Synchronize data between apps
- **DATA_REQUEST/RESPONSE**: Request/reply pattern
- **COMMAND**: Execute actions on other apps
- **NOTIFICATION**: Broadcast updates

### 📡 Communication Patterns

#### 1. Direct Messaging
```typescript
// Send to specific app
await ipc.send({
  type: MessageType.DATA_UPDATE,
  target: 'property-workbench',
  payload: { status: 'updated' }
});
```

#### 2. Broadcasting
```typescript
// Send to all apps
await ipc.broadcast({
  type: MessageType.NOTIFICATION,
  payload: { 
    title: 'System Update',
    message: 'New data available'
  }
});
```

#### 3. Request/Response
```typescript
// Request with automatic response handling
const data = await ipc.requestData(
  'terra-insight',     // target app
  'analytics-report',  // data type
  { dateRange: 'last-30-days' }  // params
);
```

#### 4. Command Execution
```typescript
// Execute command and wait for result
const result = await ipc.executeCommand(
  'terra-miner',      // target app
  'start-analysis',   // command
  { dataset: 'sales-2024' }  // args
);
```

### 🛡️ Security & Reliability

#### Message Priority
```typescript
export enum Priority {
  LOW = 0,      // Heartbeats, status updates
  NORMAL = 1,   // Regular data exchange
  HIGH = 2,     // Important operations
  CRITICAL = 3  // System-critical messages
}
```

#### Acknowledgments
```typescript
// Require acknowledgment for critical messages
await ipc.send({
  type: MessageType.COMMAND,
  target: 'terra-levy',
  payload: { action: 'process-taxes' },
  priority: Priority.CRITICAL,
  requiresAck: true  // Will timeout if not acknowledged
});
```

### 🔌 App Integration Examples

#### Terra Agent (AI Assistant)
```typescript
class TerraAgentIPC extends TerraFusionIPC {
  protected async onCommand(command: string, args: any) {
    switch (command) {
      case 'analyze-text':
        return await this.aiService.analyze(args.text);
      case 'generate-report':
        return await this.aiService.generateReport(args);
      default:
        throw new Error(`Unknown command: ${command}`);
    }
  }
  
  protected async onDataRequest(dataType: string, params: any) {
    switch (dataType) {
      case 'ai-suggestions':
        return await this.aiService.getSuggestions(params);
      default:
        throw new Error(`Unknown data type: ${dataType}`);
    }
  }
}
```

#### GIS Pro (Mapping)
```typescript
// Listen for coordinate updates from other apps
ipc.on(MessageType.DATA_UPDATE, async (message) => {
  if (message.payload.type === 'coordinates') {
    await mapView.centerOn(message.payload.coordinates);
  }
});

// Broadcast map selections
mapView.on('selection', async (features) => {
  await ipc.broadcast({
    type: MessageType.DATA_UPDATE,
    payload: {
      type: 'map-selection',
      features: features
    }
  });
});
```

### 📊 Performance Considerations

1. **Message Size**: Keep payloads under 1MB
2. **Frequency**: Batch updates when possible
3. **Timeouts**: 5s for data requests, 10s for commands
4. **Queue Size**: Max 1000 messages in offline queue

### 🧪 Testing IPC

```typescript
// Mock IPC for testing
import { MockIPC } from '@terrafusion/ipc-protocol/testing';

const mockIpc = new MockIPC('test-app');

// Simulate incoming message
mockIpc.simulateMessage({
  type: MessageType.DATA_UPDATE,
  source: 'other-app',
  payload: { test: true }
});

// Verify message was sent
expect(mockIpc.sentMessages).toContainEqual(
  expect.objectContaining({
    type: MessageType.DATA_RESPONSE
  })
);
```

### 🚨 Error Handling

```typescript
try {
  const result = await ipc.executeCommand('target-app', 'risky-operation');
} catch (error) {
  if (error.message === 'Command timeout') {
    // Handle timeout
  } else if (error.message === 'App offline') {
    // Handle offline app
  } else {
    // Handle command failure
  }
}
```

### 🔍 Debugging

Enable debug logging:
```typescript
// Set in environment or localStorage
localStorage.setItem('TERRAFUSION_IPC_DEBUG', 'true');

// All IPC messages will be logged to console
```

### 🏆 Best Practices

1. **Always handle offline apps** - Apps may not be running
2. **Use appropriate message types** - Don't abuse CRITICAL priority
3. **Include error handling** - Network/IPC can fail
4. **Clean up listeners** - Prevent memory leaks
5. **Validate payloads** - Don't trust external data
6. **Batch when possible** - Reduce message frequency

### 🚀 Advanced Features

#### Message Routing Rules
```typescript
// Configure routing rules
ipc.addRoutingRule({
  match: { type: MessageType.DATA_UPDATE, payload: { type: 'coordinates' } },
  forward: ['gispro', 'terra-insight']
});
```

#### Message Transformation
```typescript
// Transform messages before sending
ipc.addTransformer({
  match: { target: 'legacy-app' },
  transform: (message) => ({
    ...message,
    payload: legacyAdapter(message.payload)
  })
});
```

---

**Remember:** "Great communication is invisible. It just works." - Championship Standard