import { test as setup, expect } from '@playwright/test'
import fs from 'node:fs'
import path from 'node:path'

const authDir = path.resolve('playwright/.auth')

type Role = 'admin' | 'aluno' | 'docente'

const credentials: Record<Role, { email: string | undefined; password: string | undefined }> = {
  admin: {
    email: process.env.EDUCLICK_E2E_ADMIN_EMAIL,
    password: process.env.EDUCLICK_E2E_ADMIN_PASSWORD,
  },
  aluno: {
    email: process.env.EDUCLICK_E2E_ALUNO_EMAIL,
    password: process.env.EDUCLICK_E2E_ALUNO_PASSWORD,
  },
  docente: {
    email: process.env.EDUCLICK_E2E_DOCENTE_EMAIL,
    password: process.env.EDUCLICK_E2E_DOCENTE_PASSWORD,
  },
}

async function authenticate(page: Parameters<Parameters<typeof setup>[1]>[0]['page'], role: Role) {
  const { email, password } = credentials[role]

  if (!email || !password) {
    throw new Error(`Credenciais ausentes para ${role}. Verifique ~/.env_secrets.`)
  }

  const brandingReady = page.waitForResponse((response) => {
    return new URL(response.url()).pathname === '/api/entidade/dominio'
  }, { timeout: 15_000 }).catch(() => null)

  await page.goto('/auth/login', { waitUntil: 'domcontentloaded' })
  await brandingReady

  const emailInput = page.locator('input[type="email"]')
  const passwordInput = page.locator('input[type="password"]')
  const loginButton = page.getByRole('button', { name: 'Entrar' })
  await expect(loginButton).toBeVisible()
  await expect(loginButton).toBeEnabled()
  await page.waitForTimeout(500)

  await emailInput.fill(email)
  await expect(emailInput).toHaveValue(email)
  await passwordInput.fill(password)
  await expect(passwordInput).toHaveValue(password)
  await loginButton.click()

  await page.waitForTimeout(1_000)
  const loginError = await page.locator('div[class*="bg-red-500"]').allTextContents()
  if (loginError.length > 0) {
    throw new Error(`Login de ${role} rejeitado: ${loginError.join(' ').trim()}`)
  }

  await expect(page).not.toHaveURL(/\/auth\/login/, { timeout: 30_000 })

  fs.mkdirSync(authDir, { recursive: true })
  await page.context().storageState({
    path: path.join(authDir, `${role}.json`),
  })
}

setup('autenticar admin', async ({ page }) => {
  await authenticate(page, 'admin')
})

setup('autenticar aluno', async ({ page }) => {
  await authenticate(page, 'aluno')
})

setup('autenticar docente', async ({ page }) => {
  await authenticate(page, 'docente')
})
