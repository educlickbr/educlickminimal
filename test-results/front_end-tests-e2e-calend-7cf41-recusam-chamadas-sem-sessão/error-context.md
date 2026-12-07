# Instructions

- Following Playwright test failed.
- Explain why, be concise, respect Playwright best practices.
- Provide a snippet of code with the fix, if possible.

# Test info

- Name: front_end/tests/e2e/calendario-salas.admin.smoke.spec.ts >> BFFs do calendário de salas recusam chamadas sem sessão
- Location: front_end/tests/e2e/calendario-salas.admin.smoke.spec.ts:63:1

# Error details

```
Error: apiRequestContext.get: connect EPERM 127.0.0.1:3000 - Local (undefined:undefined)
Call log:
  - → GET http://127.0.0.1:3000/api/calendario-salas/salas?id_entidade=11111111-1111-4111-8111-111111111111
    - user-agent: Playwright/1.65.1 (x64; omarchy 4.5.0) node/26.14
    - accept: */*
    - accept-encoding: gzip,deflate,br

```

# Test source

```ts
  1  | import { test, expect, request as playwrightRequest } from '@playwright/test'
  2  | 
  3  | const ENTITY_ID = '11111111-1111-4111-8111-111111111111'
  4  | 
  5  | test('admin percorre as três abas do calendário de salas', async ({ page }) => {
  6  | 	const hydrationErrors: string[] = []
  7  | 	page.on('console', (message) => {
  8  | 		if (/hydration|mismatch|server rendered/i.test(message.text())) {
  9  | 			hydrationErrors.push(message.text())
  10 | 		}
  11 | 	})
  12 | 
  13 | 	await page.route('**/api/me', async (route) => {
  14 | 		await route.fulfill({
  15 | 			contentType: 'application/json',
  16 | 			body: JSON.stringify({
  17 | 				user: { id: '22222222-2222-4222-8222-222222222222' },
  18 | 				entidades: [{ id: ENTITY_ID, tipo: 'empresa', produtos: [{ slug: 'academico' }] }],
  19 | 				entidade_ativa: { id: ENTITY_ID, nome: 'EduClick' },
  20 | 				user_expandido_id: '33333333-3333-4333-8333-333333333333',
  21 | 				papeis: [{ id: 'admin', nome: 'admin' }],
  22 | 				permissoes: [{ escopo: 'rota', rota: '/calendario-salas' }],
  23 | 				is_admin: true,
  24 | 				sem_acesso: false,
  25 | 			}),
  26 | 		})
  27 | 	})
  28 | 
  29 | 	await page.route('**/api/calendario-salas/**', async (route) => {
  30 | 		const { pathname } = new URL(route.request().url())
  31 | 		let body: unknown = []
  32 | 
  33 | 		if (pathname.endsWith('/salas')) {
  34 | 			body = [{ id: 'sala-1', nome: 'Sala 101', cor: '#8b5cf6', ativo: true }]
  35 | 		} else if (pathname.endsWith('/horarios-lista')) {
  36 | 			body = [{ id: 'horario-1', indice: 1, nome_turno: 'Matutino', hora_ini: '07:30:00', hora_fim: '08:20:00', is_intervalo: false }]
  37 | 		} else if (pathname.endsWith('/horarios')) {
  38 | 			body = [{
  39 | 				slot_key: 'sala-1_horario-1', sala_id: 'sala-1', sala_nome: 'Sala 101',
  40 | 				horario_id: 'horario-1', horario_total: '07:30 — 08:20', turno_nome: 'Matutino',
  41 | 				hora_ini: '07:30:00', hora_fim: '08:20:00', is_intervalo: false,
  42 | 			}]
  43 | 		}
  44 | 
  45 | 		await route.fulfill({ contentType: 'application/json', body: JSON.stringify(body) })
  46 | 	})
  47 | 
  48 | 	await page.goto('/calendario-salas')
  49 | 	await expect(page.getByRole('button', { name: 'Salas', exact: true })).toBeVisible()
  50 | 	await expect(page.getByText('Sala 101')).toBeVisible()
  51 | 
  52 | 	await page.getByRole('button', { name: 'Horários', exact: true }).click()
  53 | 	await expect(page.getByText(/Horários globais valem/)).toBeVisible()
  54 | 	await expect(page.getByText('Matutino')).toBeVisible()
  55 | 
  56 | 	await page.getByRole('button', { name: 'Calendário', exact: true }).click()
  57 | 	await expect(page.getByText('Sala 101')).toBeVisible()
  58 | 	await expect(page.getByText('Todas as Salas')).toBeVisible()
  59 | 
  60 | 	expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
  61 | })
  62 | 
  63 | test('BFFs do calendário de salas recusam chamadas sem sessão', async () => {
  64 | 	const anonymous = await playwrightRequest.newContext({
  65 | 		baseURL: process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000',
  66 | 		storageState: { cookies: [], origins: [] },
  67 | 	})
  68 | 
  69 | 	for (const path of [
  70 | 		'/api/calendario-salas/salas?id_entidade=' + ENTITY_ID,
  71 | 		'/api/calendario-salas/horarios?id_entidade=' + ENTITY_ID,
  72 | 		'/api/calendario-salas/reservas?id_entidade=' + ENTITY_ID + '&start=2026-12-01&end=2026-12-07',
  73 | 	]) {
> 74 | 		const response = await anonymous.get(path)
     |                                    ^ Error: apiRequestContext.get: connect EPERM 127.0.0.1:3000 - Local (undefined:undefined)
  75 | 		expect(response.status(), path).toBe(401)
  76 | 	}
  77 | 
  78 | 	await anonymous.dispose()
  79 | })
  80 | 
  81 | test('BFFs do calendário de salas recusam entidade divergente', async ({ request }) => {
  82 | 	const response = await request.get(
  83 | 	'/api/calendario-salas/salas?id_entidade=00000000-0000-0000-0000-000000000000',
  84 | 	)
  85 | 	expect(response.status()).toBe(403)
  86 | })
  87 | 
```