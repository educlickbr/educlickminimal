import { test, expect } from '@playwright/test'

test.describe('autenticação pública', () => {
  test('renderiza cadastro sem expor o contrato interno de onboarding', async ({ page }) => {
    const response = await page.goto('/auth/cadastro')

    expect(response?.status()).toBeLessThan(500)
    await expect(page.getByRole('heading', { name: 'CADASTRO' })).toBeVisible()
    await expect(page.getByLabel('Nome', { exact: true })).toBeVisible()
    await expect(page.getByLabel('Sobrenome', { exact: true })).toBeVisible()
    await expect(page.getByLabel('E-mail', { exact: true })).toBeVisible()
    await expect(page.getByRole('button', { name: 'Inscrever-se' })).toBeVisible()
  })

  test('renderiza recuperação de senha', async ({ page }) => {
    const response = await page.goto('/auth/recuperar_senha')

    expect(response?.status()).toBeLessThan(500)
    await expect(page.getByRole('heading', { name: 'Recuperar Senha' })).toBeVisible()
    await expect(page.getByLabel('E-mail', { exact: true })).toBeVisible()
    await expect(page.getByRole('button', { name: 'Enviar Link' })).toBeVisible()
  })

  test('não trata troca de senha sem código como sessão válida', async ({ page }) => {
    const response = await page.goto('/auth/trocar_senha')

    expect(response?.status()).toBeLessThan(500)
    await expect(page.getByRole('heading', { name: 'Nova Senha' })).toBeVisible()
    await expect(page.getByText('Não foi possível validar este link.')).toBeVisible()
    await expect(page.getByRole('button', { name: 'Atualizar Senha' })).toHaveCount(0)
  })
})

test('BFF de cadastro exige sessão e não aceita IDs de negócio do cliente', async ({ request }) => {
  const response = await request.post('/api/auth/cadastro', {
    data: {
      id_user: '00000000-0000-0000-0000-000000000000',
      id_entidade: '00000000-0000-0000-0000-000000000000',
      papel: 'admin',
      email: 'nao-deve-ser-usado@example.com',
      nome: 'Não deve ser provisionado',
    },
  })

  expect(response.status()).toBe(401)
})
