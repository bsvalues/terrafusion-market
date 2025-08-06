import { useEffect, useCallback } from 'react';
import { listen, UnlistenFn } from '@tauri-apps/api/event';
import { useAppStore } from '../stores/AppStore';

export interface IPCMessage {
  messageType: string;
  payload: any;
  sourceApp: string;
  timestamp: string;
}

export interface UseIPCOptions {
  messageTypes?: string[];
  onMessage?: (message: IPCMessage) => void;
  autoSubscribe?: boolean;
}

export function useIPC(options: UseIPCOptions = {}) {
  const {
    messageTypes = [],
    onMessage,
    autoSubscribe = true,
  } = options;

  const { broadcastMessage, sendTargetedMessage } = useAppStore();

  const handleIPCMessage = useCallback((message: IPCMessage) => {
    if (messageTypes.length === 0 || messageTypes.includes(message.messageType)) {
      onMessage?.(message);
    }
  }, [messageTypes, onMessage]);

  useEffect(() => {
    if (!autoSubscribe) return;

    let unlisten: UnlistenFn | null = null;

    const setupListener = async () => {
      try {
        unlisten = await listen<IPCMessage>('ipc_message', (event) => {
          handleIPCMessage(event.payload);
        });
      } catch (error) {
        console.error('Failed to set up IPC listener:', error);
      }
    };

    setupListener();

    return () => {
      if (unlisten) {
        unlisten();
      }
    };
  }, [autoSubscribe, handleIPCMessage]);

  const broadcast = useCallback(async (messageType: string, payload: any) => {
    await broadcastMessage(messageType, payload);
  }, [broadcastMessage]);

  const sendTo = useCallback(async (targetApp: string, messageType: string, payload: any) => {
    await sendTargetedMessage(targetApp, messageType, payload);
  }, [sendTargetedMessage]);

  return {
    broadcast,
    sendTo,
  };
}

// Common message types for TerraFusion ecosystem
export const MessageTypes = {
  PROPERTY_SELECTED: 'property_selected',
  USER_AUTHENTICATED: 'user_authenticated',
  DATA_UPDATED: 'data_updated',
  APP_STATUS_CHANGED: 'app_status_changed',
  WORKFLOW_STARTED: 'workflow_started',
  WORKFLOW_COMPLETED: 'workflow_completed',
  NOTIFICATION_SENT: 'notification_sent',
  CONFIG_UPDATED: 'config_updated',
} as const;

// Predefined message handlers
export const usePropertySync = () => {
  return useIPC({
    messageTypes: [MessageTypes.PROPERTY_SELECTED],
    onMessage: (message) => {
      console.log('Property selected:', message.payload);
      // Handle property selection across apps
    },
  });
};

export const useUserSync = () => {
  const { setUser } = useAppStore();

  return useIPC({
    messageTypes: [MessageTypes.USER_AUTHENTICATED],
    onMessage: (message) => {
      if (message.payload.user) {
        setUser(message.payload.user);
      }
    },
  });
};

export const useDataSync = () => {
  return useIPC({
    messageTypes: [MessageTypes.DATA_UPDATED],
    onMessage: (message) => {
      console.log('Data updated:', message.payload);
      // Refresh relevant data in the current app
    },
  });
};