import { test, expect } from '@playwright/test'

test('aluno acessa Minhas Atividades', async ({ page }) => {
  await page.goto('/minhas_atividades')

  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText(/Minhas Atividades/).first()).toBeVisible()
})
