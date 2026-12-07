import { test, expect } from '@playwright/test'

test('admin abre as abas de programação com BFFs reais', async ({ page }) => {
  const serverErrors: string[] = []
  const hydrationErrors: string[] = []

  page.on('response', (response) => {
    if (response.url().includes('/api/programacao_atividades/') && response.status() >= 500) {
      serverErrors.push(`${response.status()} ${response.url()}`)
    }
  })
  page.on('console', (message) => {
    if (/hydration|mismatch|server rendered/i.test(message.text())) {
      hydrationErrors.push(message.text())
    }
  })

  // Aguarda a hidratação do Nuxt antes dos cliques: o HTML SSR já exibe as abas,
  // mas os listeners do EdTabs só existem após a hidratação do cliente.
  await page.goto('/programacao_atividades?tab=repositorio', { waitUntil: 'networkidle' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByRole('tab', { name: 'Repositório', exact: true })).toBeVisible({ timeout: 30_000 })

  await page.getByRole('tab', { name: 'Distribuição', exact: true }).click()
  await expect(page.getByRole('tab', { name: 'Distribuição', exact: true })).toHaveAttribute('aria-selected', 'true')

  await page.getByRole('tab', { name: 'Currículo', exact: true }).click()
  await expect(page.getByRole('tab', { name: 'Currículo', exact: true })).toHaveAttribute('aria-selected', 'true')

  expect(serverErrors, serverErrors.join('\n')).toEqual([])
  expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})
