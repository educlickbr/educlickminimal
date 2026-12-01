import { test, expect, type Page, type Route } from '@playwright/test'

const EDUCLICK_ENTITY = '00ca60ea-6667-482d-8a96-09b877707b08'
const ENSI_ENTITY = 'a556bb28-92ef-4a36-9c62-0a6dff5217db'
const PROCESS_ID = '11111111-1111-4111-8111-111111111111'
const PROGRAM_ID = '22222222-2222-4222-8222-222222222222'

const program = {
  id: PROGRAM_ID,
  id_processo_seletivo: PROCESS_ID,
  id_area: '33333333-3333-4333-8333-333333333333',
  nome_area: 'Tecnologia',
  nome_display: 'Formação em Tecnologia',
  nome_processo: 'Turma 2026',
  descricao: 'Programa de teste da vitrine pública.',
  exige_processo_seletivo: true,
  gratuito: true,
  processo_seletivo_fim: '2027-12-31T00:00:00Z',
  data_inicio_aula: '2027-01-15T00:00:00Z',
  matricula_inicio: '2026-12-01T00:00:00Z',
  carga_horaria_total_horas: 120,
}

const area = { id: program.id_area, nome_area: program.nome_area }

const offer = {
  id: '44444444-4444-4444-8444-444444444444',
  slug: 'formacao-tecnologia',
  nome_curto: 'Formação em Tecnologia',
  valor_centavos: 0,
  tipo_pagamento: 'unico',
  parcelamento_maximo: 1,
  recorrencia_periodo: null,
  recorrencia_intervalo: null,
  disponivel_ate: null,
  produto_id: '55555555-5555-4555-8555-555555555555',
  nome_produto: 'Formação em Tecnologia',
  programa_id: PROGRAM_ID,
  programa_descricao: program.descricao,
  gratuito: true,
  exige_processo_seletivo: true,
  nome_curso: 'Tecnologia',
  area_id: area.id,
  nome_area: area.nome_area,
  processo_seletivo: null,
}

async function json(route: Route, body: unknown, status = 200) {
  await route.fulfill({
    status,
    contentType: 'application/json',
    body: JSON.stringify(body),
  })
}

async function mockCatalog(
  page: Page,
  options: {
    entityId: string
    programs?: unknown[]
    areas?: unknown[]
    offers?: unknown[]
    areaStatus?: number
  },
) {
  const requestedEntityIds = new Set<string>()

  await page.route('**/api/entidade/dominio**', (route) =>
    json(route, {
      success: true,
      id: options.entityId,
      nome: options.entityId === ENSI_ENTITY ? 'ENSI' : 'EduClick',
      tema: 'dark',
      branding: {},
    }),
  )

  await page.route('**/api/public/programas**', async (route) => {
    requestedEntityIds.add(new URL(route.request().url()).searchParams.get('id_entidade') || '')
    await json(route, { success: true, itens: options.programs ?? [program] })
  })
  await page.route('**/api/public/areas**', async (route) => {
    requestedEntityIds.add(new URL(route.request().url()).searchParams.get('id_entidade') || '')
    await json(route, { success: true, itens: options.areas ?? [area] }, options.areaStatus ?? 200)
  })
  await page.route('**/api/public/ofertas**', async (route) => {
    requestedEntityIds.add(new URL(route.request().url()).searchParams.get('id_entidade') || '')
    await json(route, { success: true, itens: options.offers ?? [offer] })
  })
  await page.route('**/api/form/inscricoes-lote', (route) =>
    json(route, { success: true, inscritos: {} }),
  )

  return requestedEntityIds
}

test('vitrine pública resolve o tenant e usa a rota de login atual', async ({ page }) => {
  const requestedEntityIds = await mockCatalog(page, { entityId: EDUCLICK_ENTITY })

  await page.goto('/oferta')

  await expect(page.getByRole('heading', { name: /Cursos e Formações/i })).toBeVisible()
  await expect(page.getByRole('heading', { name: /Formação em Tecnologia/i })).toBeVisible()
  await expect(page.getByTestId('catalog-error')).toHaveCount(0)
  await expect(page.locator('a[href^="/login?redirectTo="]')).toHaveCount(0)
  await expect(page.locator('a[href^="/auth/login?redirectTo="]')).toHaveCount(1)
  expect([...requestedEntityIds]).toEqual([EDUCLICK_ENTITY])
})

test('vitrine ENSI sem catálogo mostra vazio do próprio tenant', async ({ page }) => {
  const requestedEntityIds = await mockCatalog(page, {
    entityId: ENSI_ENTITY,
    programs: [],
    areas: [],
    offers: [],
  })

  await page.goto('/oferta')

  await expect(page.getByTestId('catalog-empty')).toBeVisible()
  await expect(page.getByRole('heading', { name: /Formação em Tecnologia/i })).toHaveCount(0)
  expect([...requestedEntityIds]).toEqual([ENSI_ENTITY])
})

test('vitrine exibe falha parcial sem esconder o catálogo disponível', async ({ page }) => {
  await mockCatalog(page, { entityId: EDUCLICK_ENTITY, areaStatus: 500 })

  await page.goto('/oferta')

  await expect(page.getByTestId('catalog-partial-error')).toBeVisible()
  await expect(page.getByRole('heading', { name: /Formação em Tecnologia/i })).toBeVisible()
  await expect(page.getByTestId('catalog-error')).toHaveCount(0)
})
