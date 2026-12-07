import { test, expect, request as playwrightRequest } from '@playwright/test'

const ENTITY_ID = '11111111-1111-4111-8111-111111111111'
const USER_ID = '22222222-2222-4222-8222-222222222222'
const ZERO_ID = '00000000-0000-0000-0000-000000000000'

test('docente abre as entregas sem erro de hidratação', async ({ page }) => {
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
        papeis: [{ id: 'docente', nome: 'docente' }],
        permissoes: [{ ilha: 'portal_docente', botao: 'atividades_entregas', escopo: 'botao', rota: null }],
        is_admin: false,
        sem_acesso: false,
      }),
    })
  })

  await page.route('**/api/docente/**', async (route) => {
    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({ success: true, itens: [] }),
    })
  })

  await page.goto('/portal-docente/entregas', { waitUntil: 'networkidle' })
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Atividades e Entregas').first()).toBeVisible()
  await expect(page.getByText('Nenhum conteúdo com entregas')).toBeVisible()
  expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})

test('BFFs do Portal Docente recusam sessão ausente, entidade divergente e tipo inválido', async ({ request }) => {
  const baseURL = process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000'
  const anonymous = await playwrightRequest.newContext({
    baseURL,
    storageState: { cookies: [], origins: [] },
  })

  const anonymousResponse = await anonymous.get(`/api/docente/conteudos?id_entidade=${ENTITY_ID}`)
  expect(anonymousResponse.status()).toBe(401)
  await anonymous.dispose()

  const mismatch = await request.get(`/api/docente/conteudos?id_entidade=${ZERO_ID}`)
  expect(mismatch.status()).toBe(403)

  const invalidType = await request.get(
    `/api/docente/entrega?id_submissao=${ZERO_ID}&tipo=desconhecido&id_entidade=${ENTITY_ID}`,
  )
  expect(invalidType.status()).toBe(400)
})
