/// <reference types="node" />

import { defineConfig, devices } from '@playwright/test'

const baseURL = process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000'
const useExistingServer = Boolean(process.env.EDUCLICK_E2E_BASE_URL)

export default defineConfig({
  testDir: './tests/e2e',
  timeout: 45_000,
  expect: {
    timeout: 10_000,
  },
  fullyParallel: false,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  reporter: [
    ['list'],
    ['html', { outputFolder: 'playwright-report', open: 'never' }],
  ],
  outputDir: 'test-results',
  use: {
    baseURL,
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
    video: 'retain-on-failure',
  },
  ...(useExistingServer
    ? {}
    : {
        webServer: {
          command: 'npm run dev -- --host 127.0.0.1 --port 3000',
          url: baseURL,
          reuseExistingServer: !process.env.CI,
          timeout: 120_000,
        },
      }),
  projects: [
    {
      name: 'public',
      use: {
        ...devices['Desktop Chrome'],
      },
      testMatch: /oferta\.smoke\.spec\.ts/,
    },
    {
      name: 'auth-public',
      use: {
        ...devices['Desktop Chrome'],
      },
      testMatch: /auth\.public\.smoke\.spec\.ts/,
    },
    {
      name: 'authenticated-public',
      use: {
        ...devices['Desktop Chrome'],
        storageState: 'playwright/.auth/aluno.json',
      },
      dependencies: ['setup'],
      testMatch: /oferta\.auth\.smoke\.spec\.ts/,
    },
    {
      name: 'setup',
      testMatch: /auth\.setup\.ts/,
    },
    {
      name: 'admin',
      use: {
        ...devices['Desktop Chrome'],
        storageState: 'playwright/.auth/admin.json',
      },
      dependencies: ['setup'],
      testMatch: /admin(?:\.real)?\.smoke\.spec\.ts/,
    },
    {
      name: 'aluno',
      use: {
        ...devices['Desktop Chrome'],
        storageState: 'playwright/.auth/aluno.json',
      },
      dependencies: ['setup'],
      testMatch: /aluno\.smoke\.spec\.ts/,
    },
    {
      name: 'docente',
      use: {
        ...devices['Desktop Chrome'],
        storageState: 'playwright/.auth/docente.json',
      },
      dependencies: ['setup'],
      testMatch: /docente\.smoke\.spec\.ts/,
    },
  ],
})
