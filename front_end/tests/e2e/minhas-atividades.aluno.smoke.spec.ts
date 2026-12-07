import { test, expect, request as playwrightRequest } from '@playwright/test'

const ENTITY_ID = '11111111-1111-4111-8111-111111111111'
const USER_ID = '22222222-2222-4222-8222-222222222222'
const ZERO_ID = '00000000-0000-0000-0000-000000000000'

test('aluno percorre a entrada de Minhas Atividades sem erro de hidratação', async ({ page }) => {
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
        user: { id: USER_ID },
        entidades: [{ id: ENTITY_ID, tipo: 'empresa', produtos: [{ slug: 'academico' }] }],
        entidade_ativa: { id: ENTITY_ID, nome: 'EduClick' },
        user_expandido_id: '33333333-3333-4333-8333-333333333333',
        papeis: [{ id: 'aluno', nome: 'aluno' }],
        permissoes: [{ ilha: 'portal_aluno', botao: 'minhas_atividades', escopo: 'botao', rota: null }],
        is_admin: false,
        sem_acesso: false,
      }),
    })
  })

  await page.route('**/api/minhas_atividades/**', async (route) => {
    const { pathname } = new URL(route.request().url())
    let body: unknown = { success: true, itens: [] }

    if (pathname.endsWith('/programas')) {
      body = {
        success: true,
        itens: [{
          id_matricula: '44444444-4444-4444-8444-444444444444',
          id_programa: '55555555-5555-4555-8555-555555555555',
          descricao: 'Programa Teste',
          nome_curso: 'Curso Teste',
          qtd_ciclos: 1,
        }],
      }
    } else if (pathname.endsWith('/estrutura')) {
      body = { componentes: [], modulos: [], ciclos: [], aulas: [] }
    } else if (pathname.endsWith('/conteudos')) {
      body = { success: true, conteudos: [] }
    }

    await route.fulfill({ contentType: 'application/json', body: JSON.stringify(body) })
  })

  await page.goto('/minhas_atividades', { waitUntil: 'networkidle' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Minhas Atividades').first()).toBeVisible()
  await expect(page.getByRole('button', { name: /Programa Teste/ })).toBeVisible()

  await page.getByRole('button', { name: /Programa Teste/ }).click()
  await expect(page.getByText('Programa Teste').first()).toBeVisible()
  expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})

test('BFFs de Minhas Atividades recusam sessão ausente e entidade divergente', async ({ request }) => {
  const baseURL = process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000'
  const anonymous = await playwrightRequest.newContext({
    baseURL,
    storageState: { cookies: [], origins: [] },
  })

  const anonymousResponse = await anonymous.get(`/api/minhas_atividades/programas?id_entidade=${ENTITY_ID}`)
  expect(anonymousResponse.status()).toBe(401)
  await anonymous.dispose()

  const mismatch = await request.get(`/api/minhas_atividades/programas?id_entidade=${ZERO_ID}`)
  expect(mismatch.status()).toBe(403)
})
