module.exports = {
  projects: [
    {
      displayName: 'unit',
      testMatch: ['<rootDir>/apps/*/src/**/*.{spec,test}.{ts,tsx}'],
      testEnvironment: 'jsdom',
      transform: {
        '^.+\\.(ts|tsx)$': ['ts-jest', {
          tsconfig: { jsx: 'react' }
        }]
      },
      moduleNameMapper: {
        '\\.(css|less|scss|sass)$': 'identity-obj-proxy',
        '^@tauri-apps/api/(.*)$': '<rootDir>/test-utils/tauri-mocks.ts',
        '^../../shared/rust-services/(.*)$': '<rootDir>/shared/rust-services/mock.ts'
      },
      setupFilesAfterEnv: ['<rootDir>/test-utils/jest-setup.ts']
    },
    {
      displayName: 'integration',
      testMatch: ['<rootDir>/tests/integration/**/*.{spec,test}.{ts,tsx}'],
      testEnvironment: 'jsdom',
      transform: {
        '^.+\\.ts$': 'ts-jest'
      },
      moduleNameMapper: {
        '^@tauri-apps/api/(.*)$': '<rootDir>/test-utils/tauri-mocks.ts',
        '^../../shared/rust-services/placeholder/src/(.*)$': '<rootDir>/shared/rust-services/mock.ts'
      },
      setupFilesAfterEnv: ['<rootDir>/test-utils/jest-setup.ts']
    }
  ],
  collectCoverageFrom: [
    'apps/*/src/**/*.{ts,tsx}',
    'shared/**/*.{ts,tsx}',
    '!**/*.d.ts',
    '!**/node_modules/**',
    '!**/dist/**'
  ],
  coverageReporters: ['text', 'lcov', 'html', 'json-summary']
};
