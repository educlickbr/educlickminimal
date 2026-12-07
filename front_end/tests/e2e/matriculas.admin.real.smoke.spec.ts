import { test, expect } from '@playwright/test'

test('admin abre Matrículas com BFF e RPC reais', async ({ page }) => {
  const serverErrors: string[] = []

  page.on('response', (response) => {
    const url = response.url()
    if (url.includes('/api/matriculas') && response.status() >= 500) {
      serverErrors.push(`${response.status()} ${url}`)
    }
  })

  await page.goto('/matriculas', { waitUntil: 'domcontentloaded' })
  await expect(page).not.toHaveURL(/\/auth\/login/)

  const loadedState = page
    .locator('.ed-filter-box')
    .or(page.getByText('Nenhuma área cadastrada'))
  await expect(loadedState).toBeVisible({ timeout: 30_000 })
  expect(serverErrors, serverErrors.join('\n')).toEqual([])
})
