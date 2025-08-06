// Tauri API mocks for testing
export const invoke = jest.fn().mockResolvedValue({});
export const emit = jest.fn().mockResolvedValue(undefined);
export const listen = jest.fn().mockReturnValue(() => {});
export const appWindow = {
  listen: jest.fn().mockReturnValue(() => {}),
  emit: jest.fn().mockResolvedValue(undefined),
  close: jest.fn().mockResolvedValue(undefined)
};

export const Event = jest.fn();

// Mock window object for Tauri
if (typeof window !== 'undefined') {
  (window as any).__TAURI__ = {
    invoke,
    event: { emit, listen },
    window: { appWindow }
  };
}
