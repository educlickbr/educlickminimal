import { test, expect, type Page, type Route } from '@playwright/test'

test.use({ storageState: 'playwright/.auth/aluno.json' })

async function json(route: Route, body: unknown) {
  await route.fulfill({
    status: 200,
    contentType: 'application/json',
    body: JSON.stringify(body),
  })
}

test('vitrine carrega inscrições próprias quando a sessão está hidratada', async ({ page }) => {
  const processId = '11111111-1111-4111-8111-111111111111'
  const programId = '22222222-2222-4222-8222-222222222222'
  const entityId = '00ca60ea-6667-482d-8a96-09b877707b08'
  const program = {
    id: programId,
    id_processo_seletivo: processId,
    id_area: '33333333-3333-4333-8333-333333333333',
    nome_area: 'Tecnologia',
    nome_display: 'Formação em Tecnologia',
    nome_processo: 'Turma 2026',
    descricao: 'Programa autenticado.',
    exige_processo_seletivo: true,
    gratuito: true,
    processo_seletivo_fim: '2027-12-31T00:00:00Z',
    data_inicio_aula: null,
    matricula_inicio: null,
    carga_horaria_total_horas: 120,
  }
  const inscriptionRequest = page.waitForRequest((request) => request.url().includes('/api/form/inscricoes-lote'))

  await page.route('**/api/entidade/dominio**', (route) =>
    json(route, { success: true, id: entityId, nome: 'EduClick', tema: 'dark', branding: {} }),
  )
  await page.route('**/api/me', (route) =>
    json(route, {
      success: true,
      usuario: { id: '66666666-6666-4666-8666-666666666666', email: 'aluno@educlick.com.br' },
      user_expandido_id: '66666666-6666-4666-8666-666666666666',
      nome: 'Aluno',
      sobrenome: 'Educlick',
      sem_acesso: false,
    }),
  )
  await page.route('**/api/public/programas**', (route) =>
    json(route, { success: true, itens: [program] }),
  )
  await page.route('**/api/public/areas**', (route) =>
    json(route, { success: true, itens: [{ id: program.id_area, nome_area: 'Tecnologia' }] }),
  )
  await page.route('**/api/public/ofertas**', (route) =>
    json(route, { success: true, itens: [] }),
  )
  await page.route('**/api/form/inscricoes-lote', (route) =>
    json(route, { success: true, inscritos: { [processId]: true } }),
  )

  await page.goto('/oferta')
  await inscriptionRequest

  await expect(page.getByText('Já Inscrito')).toBeVisible()
  await expect(page.locator('a[href^="/auth/login?redirectTo="]')).toHaveCount(0)
})
