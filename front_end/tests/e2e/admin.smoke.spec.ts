import { test, expect } from '@playwright/test'

test('admin acessa Programação de Atividades', async ({ page }) => {
  await page.goto('/programacao_atividades')

  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText(/Programação de Atividades/).first()).toBeVisible()
})
