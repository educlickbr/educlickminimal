import { test, expect } from '@playwright/test'

const MATRICULA_ID = '11111111-1111-4111-8111-111111111111'
const PERGUNTA_ID = '22222222-2222-4222-8222-222222222222'

test('admin percorre o fluxo principal de Matrículas', async ({ page }) => {
  await page.route('**/api/matriculas**', async (route) => {
    const url = new URL(route.request().url())

    if (url.pathname.endsWith('/lista')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          itens: [{
            id: MATRICULA_ID,
            criado_em: '2026-12-01T12:00:00.000Z',
            nome_completo: 'Aluno de Teste',
            email: 'aluno@example.com',
            programa_descricao: 'Programa de Teste',
            nome_area: 'Área de Teste',
            status: 'ativa',
            turma: { id_turma: '33333333-3333-4333-8333-333333333333', nome_turma: 'Turma 2026.2' },
          }],
          total: 1,
          pagina: 1,
          limite: 20,
        }),
      })
      return
    }

    if (url.pathname.endsWith('/dashboard')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          semestre_referencia: '2026.2',
          resumo: {
            total_matriculas: 1,
            total_ativas: 1,
            total_inativas: 0,
            total_canceladas: 0,
            percentual_ativas: 100,
            ultimos_30_dias: 1,
            total_turmas: 1,
          },
          por_area: [
            {
              id_area: '44444444-4444-4444-8444-444444444444',
              nome_area: 'Área de Teste',
              total_matriculas: 1,
              total_ativas: 1,
              total_turmas: 1,
            },
          ],
        }),
      })
      return
    }

    if (url.pathname.endsWith('/turmas')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          itens: [{ id: '33333333-3333-4333-8333-333333333333', nome_turma: 'Turma 2026.2', ano_semestre: '2026.2' }],
        }),
      })
      return
    }

    if (url.pathname.endsWith('/detalhes')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          matricula: {
            id: MATRICULA_ID,
            status: 'ativa',
            usuario: { nome_completo: 'Aluno de Teste', email: 'aluno@example.com' },
          },
          programa: { descricao: 'Programa de Teste', area: { nome_area: 'Área de Teste' } },
          blocos: [{ bloco: 'Dados', ordem: 1, perguntas: [{ pergunta_id: PERGUNTA_ID, label: 'Nome', tipo_pergunta: 'text' }] }],
          perguntas: [{ pergunta_id: PERGUNTA_ID, label: 'Nome', tipo_pergunta: 'text' }],
          respostas: { [PERGUNTA_ID]: 'Aluno de Teste' },
        }),
      })
      return
    }

    if (url.pathname.endsWith('/inativar')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({ success: true, id: MATRICULA_ID, status: 'inativa' }),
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

  await page.goto('/matriculas')

  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Aluno de Teste').first()).toBeVisible()

  await page.getByTitle('Detalhes').click()
  await expect(page.getByText('Detalhes da Matrícula')).toBeVisible()
  await expect(page.getByText('Aluno de Teste').last()).toBeVisible()

  await page.locator('.ds-modal-close-btn').click()
  await page.getByTitle('Inativar').click()
  await expect(page.getByText('Inativar Matrícula')).toBeVisible()
  await page.getByRole('button', { name: 'Confirmar Inativação' }).click()
  await expect(page.getByText('Inativar Matrícula')).not.toBeVisible()
})
