import { test, expect } from '@playwright/test'

test('admin abre as abas do calendário com BFFs reais', async ({ page }) => {
  const serverErrors: string[] = []

  page.on('response', (response) => {
    const url = response.url()
    if (
      (url.includes('/api/calendario') || url.includes('/api/programas')) &&
      response.status() >= 500
    ) {
      serverErrors.push(`${response.status()} ${url}`)
    }
  })

  await page.goto('/academico_calendario?tab=feriados', {
    waitUntil: 'domcontentloaded',
  })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByRole('button', { name: 'Feriados' })).toBeVisible()

  await page.goto('/academico_calendario?tab=eventos', {
    waitUntil: 'domcontentloaded',
  })
  await expect(page.getByRole('button', { name: 'Eventos' })).toBeVisible()

  await page.goto('/academico_calendario?tab=calendario', {
    waitUntil: 'domcontentloaded',
  })
  await expect(page.getByRole('button', { name: 'Calendário' })).toBeVisible()

  expect(serverErrors, serverErrors.join('\n')).toEqual([])
})
