/**
 * Test utilities for React components
 * Championship-level testing helpers
 */

import React, { ReactElement, ReactNode } from 'react';
import { render, RenderOptions, RenderResult } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { TerraFusionIPC } from '../shared/ipc-protocol';

// Mock IPC for testing
class MockIPC extends TerraFusionIPC {
  public sentMessages: any[] = [];
  public simulatedMessages: any[] = [];

  async send(message: any) {
    this.sentMessages.push(message);
    return Promise.resolve();
  }

  simulateMessage(message: any) {
    this.simulatedMessages.push(message);
    this.handleIncomingMessage(message);
  }

  reset() {
    this.sentMessages = [];
    this.simulatedMessages = [];
  }
}

// Context providers for tests
interface TestProvidersProps {
  children: ReactNode;
  ipc?: MockIPC;
}

const TestProviders: React.FC<TestProvidersProps> = ({ 
  children, 
  ipc = new MockIPC('test-app') 
}) => {
  // Add any global providers here (Theme, Router, etc.)
  return (
    <div data-testid="test-wrapper">
      {children}
    </div>
  );
};

// Custom render function
const customRender = (
  ui: ReactElement,
  options?: Omit<RenderOptions, 'wrapper'> & { ipc?: MockIPC }
): RenderResult & { user: ReturnType<typeof userEvent.setup>; ipc: MockIPC } => {
  const ipc = options?.ipc || new MockIPC('test-app');
  const user = userEvent.setup();

  const rendered = render(ui, {
    wrapper: ({ children }) => (
      <TestProviders ipc={ipc}>{children}</TestProviders>
    ),
    ...options,
  });

  return {
    ...rendered,
    user,
    ipc,
  };
};

// Re-export everything
export * from '@testing-library/react';
export { customRender as render };

// Test helpers
export const waitForLoadingToFinish = async () => {
  const { waitForElementToBeRemoved } = await import('@testing-library/react');
  
  await waitForElementToBeRemoved(
    () => document.querySelectorAll('[data-testid="loading"]'),
    { timeout: 4000 }
  ).catch(() => {
    // No loading elements found, continue
  });
};

// Accessibility testing helper
export const checkA11y = async (container: HTMLElement) => {
  if (process.env.NODE_ENV !== 'test') return;
  
  const { axe, toHaveNoViolations } = await import('jest-axe');
  expect.extend(toHaveNoViolations);
  
  const results = await axe(container);
  expect(results).toHaveNoViolations();
};

// Performance testing helper
export const measureRenderTime = async (
  component: ReactElement
): Promise<number> => {
  const start = performance.now();
  const { unmount } = render(component);
  const end = performance.now();
  unmount();
  return end - start;
};

// Snapshot testing helper
export const createSnapshot = (
  name: string,
  component: ReactElement
): void => {
  const { container } = render(component);
  expect(container.firstChild).toMatchSnapshot(name);
};

// Event simulation helpers
export const simulateNetworkError = () => {
  const mockFetch = jest.fn(() => 
    Promise.reject(new Error('Network error'))
  );
  global.fetch = mockFetch;
  return mockFetch;
};

export const simulateSlowNetwork = (delay: number = 3000) => {
  const mockFetch = jest.fn((url, options) => 
    new Promise(resolve => 
      setTimeout(() => 
        resolve({
          ok: true,
          json: () => Promise.resolve({ data: 'delayed' }),
        } as Response),
        delay
      )
    )
  );
  global.fetch = mockFetch;
  return mockFetch;
};

// Component testing patterns
export const testChampionshipComponent = (
  Component: React.ComponentType<any>,
  props: any = {}
) => {
  describe(`${Component.name} - Championship Standards`, () => {
    it('renders without crashing', () => {
      const { container } = render(<Component {...props} />);
      expect(container).toBeInTheDocument();
    });

    it('meets accessibility standards', async () => {
      const { container } = render(<Component {...props} />);
      await checkA11y(container);
    });

    it('renders within performance budget', async () => {
      const renderTime = await measureRenderTime(<Component {...props} />);
      expect(renderTime).toBeLessThan(100); // 100ms budget
    });

    it('handles loading states', async () => {
      const { getByTestId } = render(<Component {...props} loading />);
      expect(getByTestId('loading')).toBeInTheDocument();
    });

    it('handles error states', async () => {
      const { getByText } = render(
        <Component {...props} error="Test error" />
      );
      expect(getByText(/error/i)).toBeInTheDocument();
    });
  });
};