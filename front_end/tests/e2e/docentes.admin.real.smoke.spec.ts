import { test, expect } from '@playwright/test'

test('admin abre Docentes com BFF e RPC reais', async ({ page }) => {
  const serverErrors: string[] = []

  page.on('response', (response) => {
    const url = response.url()
    if (url.includes('/api/docentes') && response.status() >= 500) {
      serverErrors.push(`${response.status()} ${url}`)
    }
  })

  await page.goto('/docentes', { waitUntil: 'domcontentloaded' })
  await expect(page).not.toHaveURL(/\/auth\/login/)

  await expect(page.getByText('Editais de Seleção')).toBeVisible({ timeout: 30_000 })
  expect(serverErrors, serverErrors.join('\n')).toEqual([])
})
