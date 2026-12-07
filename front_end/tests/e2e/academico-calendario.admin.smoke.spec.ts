import { test, expect, request as playwrightRequest } from '@playwright/test'

test('admin percorre as abas do calendário acadêmico', async ({ page }) => {
  const hydrationErrors: string[] = []
  page.on('console', (message) => {
    if (/hydration|mismatch|server rendered/i.test(message.text())) {
      hydrationErrors.push(message.text())
    }
  })

  await page.route('**/api/calendario/**', async (route) => {
    const url = new URL(route.request().url())

    if (url.pathname.endsWith('/dashboard')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          resumo: {
            ano: 2026,
            total_aulas: 0,
            aulas_proximos_7d: 0,
            programas_com_aulas: 0,
            total_feriados: 0,
            feriados_recorrentes: 0,
            total_eventos: 0,
            eventos_sobrescrevem: 0,
          },
          por_programa: [],
          proximos_marcos: [],
          lista_feriados: [],
          lista_eventos: [],
        }),
      })
      return
    }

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

  expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})

test('BFFs do calendário recusam chamadas sem sessão', async () => {
  const anonymous = await playwrightRequest.newContext({
    baseURL: process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000',
    storageState: { cookies: [], origins: [] },
  })

  for (const path of [
    '/api/calendario/feriados',
    '/api/calendario/eventos',
    '/api/programas/calendario?id_programa=00000000-0000-0000-0000-000000000000',
    '/api/programas/opcoes_aula',
  ]) {
    const response = await anonymous.get(path)
    expect(response.status(), path).toBe(401)
  }

  await anonymous.dispose()
})

test('BFFs do calendário recusam entidade informada que diverge da sessão', async ({ request }) => {
  const response = await request.get(
    '/api/calendario/feriados?id_entidade=00000000-0000-0000-0000-000000000000',
  )
  expect(response.status()).toBe(403)
})
