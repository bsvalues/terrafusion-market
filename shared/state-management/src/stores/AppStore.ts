import { create } from 'zustand';
import { immer } from 'zustand/middleware/immer';
import { persist } from 'zustand/middleware';
import { invoke } from '@tauri-apps/api/tauri';

export interface User {
  id: string;
  username: string;
  displayName: string;
  email: string;
  permissions: string[];
  lastLogin: string;
}

export interface AppConfig {
  theme: 'light' | 'dark' | 'system';
  language: string;
  autoSave: boolean;
  notifications: boolean;
}

export interface AppState {
  // Authentication
  user: User | null;
  isAuthenticated: boolean;
  
  // Configuration
  config: AppConfig;
  
  // UI State
  isLoading: boolean;
  error: string | null;
  
  // IPC State
  connectedApps: string[];
  lastIPCMessage: any;

  // Actions
  setUser: (user: User | null) => void;
  setLoading: (loading: boolean) => void;
  setError: (error: string | null) => void;
  updateConfig: (config: Partial<AppConfig>) => void;
  
  // Authentication actions
  login: (username: string, password: string) => Promise<boolean>;
  logout: () => Promise<void>;
  
  // IPC actions
  broadcastMessage: (messageType: string, payload: any) => Promise<void>;
  sendTargetedMessage: (targetApp: string, messageType: string, payload: any) => Promise<void>;
  
  // Data persistence
  saveData: (key: string, value: any) => Promise<void>;
  loadData: (key: string) => Promise<any>;
}

export const useAppStore = create<AppState>()(
  persist(
    immer((set, _get) => ({
      // Initial state
      user: null,
      isAuthenticated: false,
      config: {
        theme: 'system',
        language: 'en',
        autoSave: true,
        notifications: true,
      },
      isLoading: false,
      error: null,
      connectedApps: [],
      lastIPCMessage: null,

      // Basic setters
      setUser: (user) =>
        set((state) => {
          state.user = user;
          state.isAuthenticated = !!user;
        }),

      setLoading: (loading) =>
        set((state) => {
          state.isLoading = loading;
        }),

      setError: (error) =>
        set((state) => {
          state.error = error;
        }),

      updateConfig: (newConfig) =>
        set((state) => {
          state.config = { ...state.config, ...newConfig };
        }),

      // Authentication actions
      login: async (username, password) => {
        try {
          set((state) => {
            state.isLoading = true;
            state.error = null;
          });

          const authResult = await invoke<{
            success: boolean;
            user_id?: string;
            display_name?: string;
            permissions?: string[];
            token?: string;
          }>('authenticate_user', { username, password });

          if (authResult.success && authResult.user_id) {
            const user: User = {
              id: authResult.user_id,
              username,
              displayName: authResult.display_name || username,
              email: username,
              permissions: authResult.permissions || [],
              lastLogin: new Date().toISOString(),
            };

            set((state) => {
              state.user = user;
              state.isAuthenticated = true;
              state.isLoading = false;
            });

            return true;
          } else {
            set((state) => {
              state.error = 'Authentication failed';
              state.isLoading = false;
            });
            return false;
          }
        } catch (error) {
          set((state) => {
            state.error = error as string;
            state.isLoading = false;
          });
          return false;
        }
      },

      logout: async () => {
        try {
          await invoke('logout_user');
          set((state) => {
            state.user = null;
            state.isAuthenticated = false;
            state.error = null;
          });
        } catch (error) {
          console.error('Logout failed:', error);
          // Force logout even if server call fails
          set((state) => {
            state.user = null;
            state.isAuthenticated = false;
          });
        }
      },

      // IPC actions
      broadcastMessage: async (messageType, payload) => {
        try {
          await invoke('broadcast_message', {
            messageType,
            payload,
          });
        } catch (error) {
          console.error('Failed to broadcast message:', error);
          set((state) => {
            state.error = `Failed to broadcast message: ${error}`;
          });
        }
      },

      sendTargetedMessage: async (targetApp, messageType, payload) => {
        try {
          await invoke('send_targeted_message', {
            targetApp,
            messageType,
            payload,
          });
        } catch (error) {
          console.error('Failed to send targeted message:', error);
          set((state) => {
            state.error = `Failed to send message to ${targetApp}: ${error}`;
          });
        }
      },

      // Data persistence
      saveData: async (key, value) => {
        try {
          await invoke('save_data', { key, value });
        } catch (error) {
          console.error('Failed to save data:', error);
          set((state) => {
            state.error = `Failed to save data: ${error}`;
          });
        }
      },

      loadData: async (key) => {
        try {
          return await invoke('load_data', { key });
        } catch (error) {
          console.error('Failed to load data:', error);
          set((state) => {
            state.error = `Failed to load data: ${error}`;
          });
          return null;
        }
      },
    })),
    {
      name: 'terrafusion-app-state',
      partialize: (state) => ({
        user: state.user,
        config: state.config,
        isAuthenticated: state.isAuthenticated,
      }),
    }
  )
);