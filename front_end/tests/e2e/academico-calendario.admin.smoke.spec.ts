import { test, expect } from '@playwright/test'

test('admin percorre as abas do calendário acadêmico', async ({ page }) => {
  await page.route('**/api/calendario/**', async (route) => {
    const url = new URL(route.request().url())

    if (url.pathname.endsWith('/feriados')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({ success: true, itens: [] }),
      })
      return
    }

    if (url.pathname.endsWith('/eventos')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({ success: true, itens: [] }),
      })
      return
    }

    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({ success: true, itens: [] }),
    })
  })

  await page.route('**/api/programas**', async (route) => {
    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({ success: true, itens: [] }),
    })
  })

  await page.goto('/academico_calendario?tab=feriados')
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Nenhum feriado cadastrado')).toBeVisible()

  await page.goto('/academico_calendario?tab=eventos')
  await expect(page.getByText(/Nenhum evento neste mês/)).toHaveCount(12)

  await page.goto('/academico_calendario?tab=calendario')
  await expect(page.getByText('Nenhum programa encontrado')).toBeVisible()
})
