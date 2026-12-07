import { test, expect } from '@playwright/test'

test('admin abre as abas do calendário de salas com BFFs reais', async ({ page }) => {
	const serverErrors: string[] = []
	const hydrationErrors: string[] = []

	page.on('response', (response) => {
		if (response.url().includes('/api/calendario-salas/') && response.status() >= 400) {
			serverErrors.push(`${response.status()} ${response.url()}`)
		}
	})
	page.on('console', (message) => {
		if (/hydration|mismatch|server rendered/i.test(message.text())) {
			hydrationErrors.push(message.text())
		}
	})

	await page.goto('/calendario-salas', { waitUntil: 'domcontentloaded' })
	await expect(page).not.toHaveURL(/\/auth\/login/)
	await expect(page.getByRole('tab', { name: 'Salas', exact: true })).toBeVisible()
	await expect(page.getByText('Espaços Físicos')).toBeVisible()

	await page.getByRole('tab', { name: 'Horários', exact: true }).click()
	await expect(page.getByRole('tab', { name: 'Horários', exact: true })).toHaveAttribute('aria-selected', 'true')

	await page.getByRole('tab', { name: 'Calendário', exact: true }).click()
	await expect(page.getByRole('tab', { name: 'Calendário', exact: true })).toHaveAttribute('aria-selected', 'true')

	const meResponse = await page.request.get('/api/me')
	expect(meResponse.status()).toBe(200)
	const me = await meResponse.json()
	const entityId = String(me?.entidade_ativa?.id || '')
	expect(entityId).not.toBe('')

	const aulasResponse = await page.request.get(
		`/api/calendario-salas/aulas?id_entidade=${entityId}&start=2026-12-01&end=2026-12-01`,
	)
	expect(aulasResponse.status()).toBe(200)

	expect(serverErrors, serverErrors.join('\n')).toEqual([])
	expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
})
