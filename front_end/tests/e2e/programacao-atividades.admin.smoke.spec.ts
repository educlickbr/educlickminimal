import { test, expect, request as playwrightRequest } from '@playwright/test'

const ENTITY_ID = '11111111-1111-4111-8111-111111111111'

test('admin percorre as três abas de programação de atividades', async ({ page }) => {
  const hydrationErrors: string[] = []

  page.on('console', (message) => {
    if (/hydration|mismatch|server rendered/i.test(message.text())) {
      hydrationErrors.push(message.text())
    }
  })

  await page.route('**/api/me', async (route) => {
    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({
        user: { id: '22222222-2222-4222-8222-222222222222' },
        entidades: [{ id: ENTITY_ID, tipo: 'empresa', produtos: [{ slug: 'academico' }] }],
        entidade_ativa: { id: ENTITY_ID, nome: 'EduClick' },
        user_expandido_id: '33333333-3333-4333-8333-333333333333',
        papeis: [{ id: 'admin', nome: 'admin' }],
        permissoes: [{ escopo: 'rota', rota: '/programacao_atividades' }],
        is_admin: true,
        sem_acesso: false,
      }),
    })
  })

  await page.route('**/api/programacao_atividades/**', async (route) => {
    const { pathname } = new URL(route.request().url())
    let body: unknown = { success: true, itens: [] }

    if (pathname.endsWith('/dashboard')) {
      body = {
        success: true,
        resumo: {
          total_conteudos: 0,
          materiais: 0,
          atividades: 0,
          avaliacoes: 0,
          total_blocos: 0,
          total_distribuicoes: 0,
          regras_operacionais: 0,
          regras_visiveis: 0,
          regras_ocultas: 0,
          regras_destaque: 0,
        },
        top_blocos: [],
        por_escopo_dist: [],
        lista_conteudos: [],
      }
    } else if (pathname.endsWith('/conteudos')) {
      body = { success: true, itens: [], qtd_total: 0 }
    } else if (pathname.endsWith('/blocos')) {
      body = { success: true, itens: [] }
    } else if (pathname.endsWith('/distribuicao/escopos')) {
      body = { success: true, itens: [] }
    } else if (pathname.endsWith('/curriculo/programas')) {
      body = { success: true, itens: [] }
    }

    await route.fulfill({ contentType: 'application/json', body: JSON.stringify(body) })
  })

  await page.goto('/programacao_atividades?tab=repositorio')
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByRole('tab', { name: 'Repositório', exact: true })).toHaveAttribute('aria-selected', 'true')
  await expect(page.getByText('Nenhum conteúdo encontrado')).toBeVisible()

  await page.getByRole('tab', { name: 'Distribuição', exact: true }).click()
  await expect(page.getByRole('tab', { name: 'Distribuição', exact: true })).toHaveAttribute('aria-selected', 'true')
  await expect(page.getByText('Nenhum item encontrado')).toBeVisible()

  await page.getByRole('tab', { name: 'Currículo', exact: true }).click()
  await expect(page.getByRole('tab', { name: 'Currículo', exact: true })).toHaveAttribute('aria-selected', 'true')
  await expect(page.getByText('Selecione um programa acima')).toBeVisible()

  expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})

test('BFFs de programação recusam chamadas sem sessão', async () => {
  const anonymous = await playwrightRequest.newContext({
    baseURL: process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000',
    storageState: { cookies: [], origins: [] },
  })

  for (const path of [
    `/api/programacao_atividades/conteudos?id_entidade=${ENTITY_ID}`,
    `/api/programacao_atividades/blocos?id_entidade=${ENTITY_ID}`,
    `/api/programacao_atividades/curriculo/programas?id_entidade=${ENTITY_ID}`,
    `/api/programacao_atividades/distribuicao/escopos?tipo_escopo=area&id_entidade=${ENTITY_ID}`,
  ]) {
    const response = await anonymous.get(path)
    expect(response.status(), path).toBe(401)
  }

  await anonymous.dispose()
})

test('BFF de programação recusa entidade divergente', async ({ request }) => {
  const response = await request.get(
    '/api/programacao_atividades/conteudos?id_entidade=00000000-0000-0000-0000-000000000000',
  )
  expect(response.status()).toBe(403)
})
