import { test, expect, request as playwrightRequest, type Page } from '@playwright/test'

const ENTITY_ID = '11111111-1111-4111-8111-111111111111'
const USER_ID = '22222222-2222-4222-8222-222222222222'
const ZERO_ID = '00000000-0000-0000-0000-000000000000'

async function mockAdminSession(page: Page) {
  await page.route('**/api/me', async (route) => {
    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({
        user: { id: USER_ID },
        entidades: [{ id: ENTITY_ID, tipo: 'empresa', produtos: [{ slug: 'academico' }] }],
        entidade_ativa: { id: ENTITY_ID, nome: 'EduClick' },
        user_expandido_id: '33333333-3333-4333-8333-333333333333',
        papeis: [{ id: 'admin', nome: 'admin' }],
        permissoes: [],
        is_admin: true,
        sem_acesso: false,
      }),
    })
  })
}

test('admin percorre a hierarquia de Produtos sem erro de hidratação', async ({ page }) => {
  const hydrationErrors: string[] = []
  page.on('console', (message) => {
    if (/hydration|mismatch|server rendered/i.test(message.text())) hydrationErrors.push(message.text())
  })

  await mockAdminSession(page)
  await page.route('**/api/programas**', async (route) => {
    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({ itens: [{ id: 'programa-1', descricao: 'Programa Comercial', nome_curso: 'Curso Teste', gratuito: false }] }),
    })
  })
  await page.route('**/api/comercial/produtos**', async (route) => {
    const url = new URL(route.request().url())
    const body = url.searchParams.has('id_programa')
      ? { itens: [{ id: 'produto-1', nome_produto: 'Produto Teste', descricao: 'Produto de teste', is_ativo: true }] }
      : { itens: [] }
    await route.fulfill({ contentType: 'application/json', body: JSON.stringify(body) })
  })
  await page.route('**/api/comercial/produtos-dashboard**', async (route) => {
    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({
        success: true,
        resumo: {
          total_programas: 1,
          programas_pagos: 1,
          programas_gratuitos: 0,
          total_produtos: 1,
          produtos_ativos: 1,
          produtos_inativos: 0,
          total_ofertas: 1,
          ofertas_ativas: 1,
          ofertas_publicas: 1,
          ofertas_ocultas: 0,
          ofertas_gratuitas: 0,
          ofertas_recorrentes: 0,
          ofertas_unicas: 1,
          pedidos_concluidos: 0,
          receita_centavos: 0,
        },
        por_programa: [
          {
            id_programa: 'programa-1',
            programa_descricao: 'Programa Comercial',
            total_produtos: 1,
            produtos_ativos: 1,
            total_ofertas: 1,
            ofertas_ativas: 1,
          },
        ],
        catalogo: [],
      }),
    })
  })
  await page.route('**/api/comercial/ofertas**', async (route) => {
    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({ itens: [{ id: 'oferta-1', slug: 'oferta-teste', nome_curto: 'Oferta Teste', valor_centavos: 9900, tipo_pagamento: 'unico', parcelamento_maximo: 1, visibilidade: 'publica', is_ativa: true }] }),
    })
  })

  await page.goto('/produtos', { waitUntil: 'networkidle' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Programa Comercial')).toBeVisible()
  await page.getByText('Programa Comercial').click()
  await expect(page.getByText('Produto Teste')).toBeVisible()
  await page.getByText('Produto Teste').click()
  await expect(page.getByText('/oferta-teste')).toBeVisible()
  expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})

test('admin abre o Gateway sem chamada direta de dados', async ({ page }) => {
  const hydrationErrors: string[] = []
  page.on('console', (message) => {
    if (/hydration|mismatch|server rendered/i.test(message.text())) hydrationErrors.push(message.text())
  })

  await mockAdminSession(page)
  await page.route('**/api/comercial/config-gateway**', async (route) => {
    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({ success: true, data: null }),
    })
  })

  await page.goto('/configuracoes/pagamento', { waitUntil: 'networkidle' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Stripe').first()).toBeVisible()
  await expect(page.getByText('Não conectado')).toBeVisible()
  await expect(page.getByRole('button', { name: 'Conectar Stripe' })).toBeVisible()
  expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})

test('BFFs comerciais recusam sessão ausente', async () => {
  const baseURL = process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000'
  const anonymous = await playwrightRequest.newContext({
    baseURL,
    storageState: { cookies: [], origins: [] },
  })

  for (const path of [
    '/api/comercial/produtos?page=1&limit=50',
    '/api/comercial/config-gateway',
  ]) {
    const response = await anonymous.get(path)
    expect(response.status(), path).toBe(401)
  }

  await anonymous.dispose()
})

test('BFF de Produtos recusa entidade divergente', async ({ request }) => {
  const response = await request.get(`/api/comercial/produtos?id_entidade=${ZERO_ID}`)
  expect(response.status()).toBe(403)
})

test('admin abre Produtos e Gateway com BFFs reais', async ({ page }) => {
  const serverErrors: string[] = []
  page.on('response', (response) => {
    if (response.url().includes('/api/comercial/') && response.status() >= 500) {
      serverErrors.push(`${response.status()} ${response.url()}`)
    }
  })

  await page.goto('/produtos', { waitUntil: 'networkidle' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText(/programa\(s\) comercial\(ais\)|Nenhum programa cadastrado/).first()).toBeVisible()

  await page.goto('/configuracoes/pagamento', { waitUntil: 'networkidle' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Stripe').first()).toBeVisible()
  expect(serverErrors, serverErrors.join('\n')).toEqual([])
})
