import { test, expect } from '@playwright/test'

test('admin percorre as abas principais de Docentes', async ({ page }) => {
  await page.route('**/api/docentes/**', async (route) => {
    const url = new URL(route.request().url())

    if (url.pathname.endsWith('/dashboard')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          resumo: {
            total_docentes: 0,
            ativos: 0,
            inativos: 0,
            com_conta: 0,
            aguardando_conta: 0,
            media_hora_aula_centavos: 0,
            editais_ativos: 0,
            inscricoes_aguardando: 0,
            propostas_nao_vistas: 0,
          },
          por_componente: [],
          lista_docentes: [],
        }),
      })
      return
    }

    if (url.pathname.endsWith('/editais')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          itens: [{
            id: '11111111-1111-4111-8111-111111111111',
            nome: 'Seleção Docente 2026.2',
            status: 'ativo',
            data_ini: '2026-12-01',
            data_fim: '2026-12-31',
            qtd_inscricoes: 0,
          }],
        }),
      })
      return
    }

    if (url.pathname.endsWith('/editais-dropdown')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({
          success: true,
          itens: [{ id: '11111111-1111-4111-8111-111111111111', nome: 'Seleção Docente 2026.2' }],
        }),
      })
      return
    }

    if (url.pathname.endsWith('/inscricoes')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({ success: true, itens: [], total: 0, pagina: 1, limite: 20 }),
      })
      return
    }

    if (url.pathname.endsWith('/docentes')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({ success: true, itens: [], total: 0, pagina: 1, limite: 20 }),
      })
      return
    }

    if (url.pathname.endsWith('/componentes')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({ success: true, itens: [] }),
      })
      return
    }

    if (url.pathname.endsWith('/curriculos')) {
      await route.fulfill({
        contentType: 'application/json',
        body: JSON.stringify({ success: true, itens: [], total: 0, pagina: 1, limite: 20 }),
      })
      return
    }

    await route.fulfill({ contentType: 'application/json', body: JSON.stringify({ success: true, itens: [] }) })
  })

  await page.goto('/docentes?tab=editais')
  await expect(page).not.toHaveURL(/\/auth\/login/)
  await expect(page.getByText('Nenhum edital criado')).toBeVisible()

  await page.goto('/docentes?tab=selecao')
  await expect(page.getByText('Nenhuma inscrição')).toBeVisible()

  await page.goto('/docentes?tab=docentes')
  await expect(page.getByText('Nenhum docente cadastrado')).toBeVisible()

  await page.goto('/docentes?tab=curriculos')
  await expect(page.getByText('Nenhum currículo recebido')).toBeVisible()
})
