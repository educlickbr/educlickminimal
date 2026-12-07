# Instructions

- Following Playwright test failed.
- Explain why, be concise, respect Playwright best practices.
- Provide a snippet of code with the fix, if possible.

# Test info

- Name: front_end/tests/e2e/atribuicao.admin.smoke.spec.ts >> BFFs de atribuição recusam chamada sem sessão
- Location: front_end/tests/e2e/atribuicao.admin.smoke.spec.ts:71:1

# Error details

```
Error: apiRequestContext.get: connect EPERM 127.0.0.1:3000 - Local (undefined:undefined)
Call log:
  - → GET http://127.0.0.1:3000/api/atribuicao
    - user-agent: Playwright/1.65.1 (x64; omarchy 4.5.0) node/26.14
    - accept: */*
    - accept-encoding: gzip,deflate,br

```

# Test source

```ts
  1  | import { test, expect, request as playwrightRequest } from '@playwright/test'
  2  | 
  3  | const cicloId = '11111111-1111-4111-8111-111111111111'
  4  | const moduloComponenteId = '22222222-2222-4222-8222-222222222222'
  5  | 
  6  | test('admin percorre a atribuição com BFFs mockados', async ({ page }) => {
  7  |   const hydrationErrors: string[] = []
  8  |   page.on('console', (message) => {
  9  |     if (/hydration|mismatch|server rendered/i.test(message.text())) {
  10 |       hydrationErrors.push(message.text())
  11 |     }
  12 |   })
  13 | 
  14 |   await page.route('**/api/atribuicao**', async (route) => {
  15 |     const url = new URL(route.request().url())
  16 | 
  17 |     if (url.pathname.endsWith('/programa')) {
  18 |       await route.fulfill({
  19 |         contentType: 'application/json',
  20 |         body: JSON.stringify({
  21 |           success: true,
  22 |           itens: [{
  23 |             id_ciclo: cicloId,
  24 |             ciclo_descricao: 'Ciclo demonstrativo',
  25 |             modulo_nome: 'Módulo demonstrativo',
  26 |             data_ini: '2026-01-01',
  27 |             data_fim: '2026-06-30',
  28 |             componentes: [{
  29 |               id_modulo_componente: moduloComponenteId,
  30 |               id_componente: '33333333-3333-4333-8333-333333333333',
  31 |               componente_nome: 'Componente demonstrativo',
  32 |               carga_horaria: 60,
  33 |               obrigatorio: true,
  34 |               docentes: [],
  35 |             }],
  36 |           }],
  37 |           vinculos: [],
  38 |         }),
  39 |       })
  40 |       return
  41 |     }
  42 | 
  43 |     if (route.request().method() === 'GET') {
  44 |       await route.fulfill({
  45 |         contentType: 'application/json',
  46 |         body: JSON.stringify({
  47 |           success: true,
  48 |           programas: [{ id: '44444444-4444-4444-8444-444444444444', descricao: 'Programa demonstrativo' }],
  49 |           ano_semestres: [],
  50 |           docentes: [{ id: '55555555-5555-4555-8555-555555555555', nome: 'Docente demonstrativo', email: 'docente@example.com' }],
  51 |         }),
  52 |       })
  53 |       return
  54 |     }
  55 | 
  56 |     await route.fulfill({
  57 |       contentType: 'application/json',
  58 |       body: JSON.stringify({ success: true, id: '66666666-6666-4666-8666-666666666666' }),
  59 |     })
  60 |   })
  61 | 
  62 |   await page.goto('/atribuicao')
  63 |   await expect(page).not.toHaveURL(/\/auth\/login/)
  64 |   await expect(page.getByText('Programa / Oferta')).toBeVisible()
  65 |   await expect(page.getByText('Ciclo demonstrativo')).toBeVisible()
  66 |   await expect(page.getByText('Componente demonstrativo')).toBeVisible()
  67 | 
  68 |   expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
  69 | })
  70 | 
  71 | test('BFFs de atribuição recusam chamada sem sessão', async () => {
  72 |   const anonymous = await playwrightRequest.newContext({
  73 |     baseURL: process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000',
  74 |     storageState: { cookies: [], origins: [] },
  75 |   })
  76 | 
  77 |   for (const path of ['/api/atribuicao', '/api/atribuicao/programa?id_programa=00000000-0000-0000-0000-000000000000']) {
> 78 |     const response = await anonymous.get(path)
     |                                      ^ Error: apiRequestContext.get: connect EPERM 127.0.0.1:3000 - Local (undefined:undefined)
  79 |     expect(response.status(), path).toBe(401)
  80 |   }
  81 | 
  82 |   await anonymous.dispose()
  83 | })
  84 | 
```