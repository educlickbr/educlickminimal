import { test, expect } from '@playwright/test'

test('docente acessa o Portal Docente', async ({ page }) => {
  await page.goto('/portal-docente/entregas')

  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText(/Atividades e Entregas/).first()).toBeVisible()
})
