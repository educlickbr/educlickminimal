import { test, expect, request as playwrightRequest } from '@playwright/test'

const cicloId = '11111111-1111-4111-8111-111111111111'
const moduloComponenteId = '22222222-2222-4222-8222-222222222222'

test('admin percorre a atribuição com BFFs mockados', async ({ page }) => {
  const hydrationErrors: string[] = []
  page.on('console', (message) => {
    if (/hydration|mismatch|server rendered/i.test(message.text())) {
      hydrationErrors.push(message.text())
    }
  })

  await page.route('**/api/atribuicao**', async (route) => {
    const url = new URL(route.request().url())

    if (url.pathname.endsWith('/dashboard')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          resumo: {
            total_ciclos: 1,
            total_slots: 1,
            slots_cobertos: 0,
            slots_sem_titular: 1,
            slots_pendentes: 1,
            taxa_cobertura: 0,
            total_atribuicoes: 0,
            titulares: 0,
            substitutos: 0,
            auxiliares: 0,
          },
          por_docente: [],
          por_programa: [],
          escala: [],
        }),
      })
      return
    }

    if (url.pathname.endsWith('/programa')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          itens: [{
            id_ciclo: cicloId,
            ciclo_descricao: 'Ciclo demonstrativo',
            modulo_nome: 'Módulo demonstrativo',
            data_ini: '2026-01-01',
            data_fim: '2026-06-30',
            componentes: [{
              id_modulo_componente: moduloComponenteId,
              id_componente: '33333333-3333-4333-8333-333333333333',
              componente_nome: 'Componente demonstrativo',
              carga_horaria: 60,
              obrigatorio: true,
              docentes: [],
            }],
          }],
          vinculos: [],
        }),
      })
      return
    }

    if (route.request().method() === 'GET') {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          programas: [{ id: '44444444-4444-4444-8444-444444444444', descricao: 'Programa demonstrativo' }],
          ano_semestres: [],
          docentes: [{ id: '55555555-5555-4555-8555-555555555555', nome: 'Docente demonstrativo', email: 'docente@example.com' }],
        }),
      })
      return
    }

    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({ success: true, id: '66666666-6666-4666-8666-666666666666' }),
    })
  })

  await page.goto('/atribuicao')
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Programa / Oferta')).toBeVisible()
  await expect(page.getByText('Ciclo demonstrativo')).toBeVisible()
  await expect(page.getByText('Componente demonstrativo')).toBeVisible()

  expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})

test('BFFs de atribuição recusam chamada sem sessão', async () => {
  const anonymous = await playwrightRequest.newContext({
    baseURL: process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000',
    storageState: { cookies: [], origins: [] },
  })

  for (const path of ['/api/atribuicao', '/api/atribuicao/programa?id_programa=00000000-0000-0000-0000-000000000000']) {
    const response = await anonymous.get(path)
    expect(response.status(), path).toBe(401)
  }

  await anonymous.dispose()
})

test('BFF de atribuição recusa entidade divergente', async ({ request }) => {
  const response = await request.get(
    '/api/atribuicao?id_entidade=00000000-0000-0000-0000-000000000000',
  )
  expect(response.status()).toBe(403)
})
