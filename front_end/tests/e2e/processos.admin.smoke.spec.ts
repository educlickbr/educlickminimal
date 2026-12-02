import { test, expect } from '@playwright/test'

const INSCRICAO_ID = '11111111-1111-4111-8111-111111111111'
const PERGUNTA_ID = '22222222-2222-4222-8222-222222222222'

test('admin percorre o fluxo principal de Processos', async ({ page }) => {
  await page.route('**/api/processos**', async (route) => {
    const url = new URL(route.request().url())

    if (url.pathname.endsWith('/inscricoes')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          itens: [
            {
              id: INSCRICAO_ID,
              criado_em: '2026-12-01T12:00:00.000Z',
              nome_completo: 'Candidato de Teste',
              email: 'candidato@example.com',
              nome_display: 'Programa de Teste',
              nome_area: 'Área de Teste',
              ano_semestre: '2026.2',
              status_dados: 'pendente',
              status_documentacao: 'aprovado',
              status_candidatura: 'pendente',
              id_programa: '33333333-3333-4333-8333-333333333333',
            },
          ],
          total: 1,
          pagina: 1,
          limite: 20,
        }),
      })
      return
    }

    if (url.pathname.endsWith('/detalhes')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          inscricao: {
            id: INSCRICAO_ID,
            usuario: { nome_completo: 'Candidato de Teste', email: 'candidato@example.com' },
          },
          processo: { nome_processo: 'Processo de Teste', programa_nome: 'Programa de Teste' },
          blocos: [
            {
              bloco: 'Dados',
              ordem: 1,
              perguntas: [
                { pergunta_id: PERGUNTA_ID, label: 'Nome', tipo_pergunta: 'text' },
              ],
            },
          ],
          perguntas: [
            { pergunta_id: PERGUNTA_ID, label: 'Nome', tipo_pergunta: 'text' },
          ],
          respostas: { [PERGUNTA_ID]: 'Candidato de Teste' },
        }),
      })
      return
    }

    if (url.pathname.endsWith('/avaliar')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({ success: true }),
      })
      return
    }

    await route.fulfill({
      contentType: 'application/json',
      body: JSON.stringify({
        success: true,
        itens: [{ id: '44444444-4444-4444-8444-444444444444', nome_area: 'Área de Teste' }],
      }),
    })
  })

  await page.goto('/processos')

  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Candidato de Teste').first()).toBeVisible()

  await page.getByTitle('Detalhes').click()
  await expect(page.getByText('Detalhes da Inscrição')).toBeVisible()
  await expect(page.getByText('Candidato de Teste').last()).toBeVisible()

  await page.getByRole('button', { name: '×' }).click()
  await page.getByTitle('Avaliar').click()
  await expect(page.getByText('Avaliar Inscrição')).toBeVisible()

  await page
    .locator('button')
    .filter({ hasText: 'Pendente' })
    .first()
    .click()
})
