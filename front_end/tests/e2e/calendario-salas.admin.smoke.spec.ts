import { test, expect, request as playwrightRequest } from '@playwright/test'

const ENTITY_ID = '11111111-1111-4111-8111-111111111111'

test('admin percorre as três abas do calendário de salas', async ({ page }) => {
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
				permissoes: [{ escopo: 'rota', rota: '/calendario-salas' }],
				is_admin: true,
				sem_acesso: false,
			}),
		})
	})

	await page.route('**/api/calendario-salas/**', async (route) => {
		const { pathname } = new URL(route.request().url())
		let body: unknown = []

		if (pathname.endsWith('/dashboard')) {
			body = {
				success: true,
				resumo: {
					data_inicio: '2026-12-01',
					data_fim: '2026-12-07',
					total_salas: 1,
					salas_ativas: 1,
					horarios_ativos: 1,
					intervalos: 0,
					capacidade_slots: 7,
					total_reservas: 0,
					reservas_aula: 0,
					reservas_evento: 0,
					taxa_ocupacao: 0,
				},
				por_sala: [],
				por_turno: [],
				lista_salas: [],
				lista_reservas: [],
			}
		} else if (pathname.endsWith('/salas')) {
			body = [{ id: 'sala-1', nome: 'Sala 101', cor: '#8b5cf6', ativo: true }]
		} else if (pathname.endsWith('/horarios-lista')) {
			body = [{ id: 'horario-1', indice: 1, nome_turno: 'Matutino', hora_ini: '07:30:00', hora_fim: '08:20:00', is_intervalo: false }]
		} else if (pathname.endsWith('/horarios')) {
			body = [{
				slot_key: 'sala-1_horario-1', sala_id: 'sala-1', sala_nome: 'Sala 101',
				horario_id: 'horario-1', horario_total: '07:30 — 08:20', turno_nome: 'Matutino',
				hora_ini: '07:30:00', hora_fim: '08:20:00', is_intervalo: false,
			}]
		}

		await route.fulfill({ contentType: 'application/json', body: JSON.stringify(body) })
	})

	await page.goto('/calendario-salas')
	await expect(page.getByRole('tab', { name: 'Salas', exact: true })).toBeVisible()
	await expect(page.getByText('Sala 101')).toBeVisible()

	await page.getByRole('tab', { name: 'Horários', exact: true }).click()
	await expect(page.getByText(/Horários globais valem/)).toBeVisible()
	await expect(page.getByText('Matutino')).toBeVisible()

	await page.getByRole('tab', { name: 'Calendário', exact: true }).click()
	await expect(page.getByText('Sala 101')).toBeVisible()
	await expect(page.getByText('Todas as Salas')).toBeVisible()

	expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})

test('BFFs do calendário de salas recusam chamadas sem sessão', async () => {
	const anonymous = await playwrightRequest.newContext({
		baseURL: process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000',
		storageState: { cookies: [], origins: [] },
	})

	for (const path of [
		'/api/calendario-salas/salas?id_entidade=' + ENTITY_ID,
		'/api/calendario-salas/horarios?id_entidade=' + ENTITY_ID,
		'/api/calendario-salas/reservas?id_entidade=' + ENTITY_ID + '&start=2026-12-01&end=2026-12-07',
	]) {
		const response = await anonymous.get(path)
		expect(response.status(), path).toBe(401)
	}

	await anonymous.dispose()
})

test('BFFs do calendário de salas recusam entidade divergente', async ({ request }) => {
	const response = await request.get(
	'/api/calendario-salas/salas?id_entidade=00000000-0000-0000-0000-000000000000',
	)
	expect(response.status()).toBe(403)
})
