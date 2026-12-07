import { test, expect, request as playwrightRequest, type Page } from '@playwright/test'

const ENTITY_ID = '11111111-1111-4111-8111-111111111111'
const USER_ID = '22222222-2222-4222-8222-222222222222'
const ZERO_ID = '00000000-0000-0000-0000-000000000000'

async function mockStudentSession(page: Page) {
  await page.route('**/api/me', async (route) => {
    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({
        user: { id: USER_ID },
        entidades: [{ id: ENTITY_ID, tipo: 'empresa', produtos: [{ slug: 'academico' }] }],
        entidade_ativa: { id: ENTITY_ID, nome: 'EduClick' },
        user_expandido_id: '33333333-3333-4333-8333-333333333333',
        papeis: [{ id: 'aluno', nome: 'aluno' }],
        permissoes: [
          { ilha: 'portal_aluno', botao: 'meus_cursos', escopo: 'botao', rota: null },
          { ilha: 'portal_aluno', botao: 'meus_processos', escopo: 'botao', rota: null },
          { ilha: 'portal_aluno', botao: 'minhas_atividades', escopo: 'botao', rota: null },
        ],
        is_admin: false,
        sem_acesso: false,
      }),
    })
  })
}

test('aluno abre Meus Cursos e navega para Minhas Atividades', async ({ page }) => {
  const hydrationErrors: string[] = []
  page.on('console', (message) => {
    if (/hydration|mismatch|server rendered/i.test(message.text())) hydrationErrors.push(message.text())
  })

  await mockStudentSession(page)
  await page.route('**/api/comercial/pedidos**', async (route) => {
    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({
        success: true,
        itens: [{
          id: 'pedido-1',
          status: 'concluido',
          programa_descricao: 'Programa Teste',
          nome_curso: 'Curso Teste',
          nome_curto: 'Teste',
          valor_pago_centavos: 0,
          criado_em: '2026-01-10T00:00:00.000Z',
        }],
        qtd_total: 1,
      }),
    })
  })
  await page.route('**/api/minhas_atividades/**', async (route) => {
    await route.fulfill({ contentType: 'application/json', body: JSON.stringify({ success: true, itens: [] }) })
  })

  await page.goto('/meus-cursos', { waitUntil: 'networkidle' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Programa Teste')).toBeVisible()
  await expect(page.getByText(/Adquirido em .*\/01\/2026/)).toBeVisible()

  await page.getByRole('button', { name: /Programa Teste/ }).click()
  await expect(page).toHaveURL(/\/minhas_atividades$/)
  expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})

test('aluno abre Meus Processos com paginação e detalhes orquestrados', async ({ page }) => {
  const hydrationErrors: string[] = []
  page.on('console', (message) => {
    if (/hydration|mismatch|server rendered/i.test(message.text())) hydrationErrors.push(message.text())
  })

  await mockStudentSession(page)
  await page.route('**/api/meus-processos**', async (route) => {
    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({
        success: true,
        itens: [{
          id_inscricao: 'inscricao-1',
          nome_curso: 'Processo Teste',
          nome_processo: 'Processo Seletivo',
          nome_area: 'Área Teste',
          ano_semestre: '26Is',
          turno: 'Noturno',
          data_inscricao: '2026-01-10T00:00:00.000Z',
          status_dados: 'aprovado',
          status_documentacao: 'pendente',
          status_candidatura: 'pendente',
          ja_matriculado: false,
          id_programa: 'programa-1',
        }],
        total: 1,
        pagina: 1,
        limite: 20,
      }),
    })
  })

  await page.goto('/meus-processos', { waitUntil: 'networkidle' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.locator('h2').filter({ hasText: 'Minhas Inscrições' })).toBeVisible()
  await expect(page.getByText('Processo Teste')).toBeVisible()
  await expect(page.getByText('2026 · 1º Semestre')).toBeVisible()
  expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})

test('BFFs do Portal do Aluno recusam sessão ausente', async () => {
  const baseURL = process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000'
  const anonymous = await playwrightRequest.newContext({
    baseURL,
    storageState: { cookies: [], origins: [] },
  })

  for (const path of [
    '/api/comercial/pedidos?status=concluido&page=1&limit=50',
    '/api/meus-processos?pagina=1&limite=20',
  ]) {
    const response = await anonymous.get(path)
    expect(response.status(), path).toBe(401)
  }

  await anonymous.dispose()
})

test('BFF de Meus Cursos recusa entidade divergente', async ({ request }) => {
  const response = await request.get(`/api/comercial/pedidos?id_entidade=${ZERO_ID}&status=concluido`)
  expect(response.status()).toBe(403)
})

test('aluno abre as duas rotas com BFFs reais', async ({ page }) => {
  const serverErrors: string[] = []
  page.on('response', (response) => {
    if (response.url().includes('/api/comercial/pedidos') || response.url().includes('/api/meus-processos')) {
      if (response.status() >= 500) serverErrors.push(`${response.status()} ${response.url()}`)
    }
  })

  await page.goto('/meus-cursos', { waitUntil: 'networkidle' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText(/curso\(s\) adquirido\(s\)|Nenhum curso adquirido/).first()).toBeVisible()

  await page.goto('/meus-processos', { waitUntil: 'networkidle' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.locator('h2').filter({ hasText: 'Minhas Inscrições' })).toBeVisible()
  expect(serverErrors, serverErrors.join('\n')).toEqual([])
})
