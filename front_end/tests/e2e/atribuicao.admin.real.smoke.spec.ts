import { test, expect } from '@playwright/test'

test('admin abre Atribuição com os BFFs reais', async ({ page }) => {
  const serverErrors: string[] = []

  page.on('response', (response) => {
    if (response.url().includes('/api/atribuicao') && response.status() >= 500) {
      serverErrors.push(`${response.status()} ${response.url()}`)
    }
  })

  await page.goto('/atribuicao', { waitUntil: 'domcontentloaded' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Programa / Oferta')).toBeVisible({ timeout: 30_000 })

  expect(serverErrors, serverErrors.join('\n')).toEqual([])
})
