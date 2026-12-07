# Instructions

- Following Playwright test failed.
- Explain why, be concise, respect Playwright best practices.
- Provide a snippet of code with the fix, if possible.

# Test info

- Name: front_end/tests/e2e/academico-calendario.admin.smoke.spec.ts >> BFFs do calendário recusam chamadas sem sessão
- Location: front_end/tests/e2e/academico-calendario.admin.smoke.spec.ts:56:1

# Error details

```
Error: apiRequestContext.get: connect EPERM 127.0.0.1:3000 - Local (undefined:undefined)
Call log:
  - → GET http://127.0.0.1:3000/api/calendario/feriados
    - user-agent: Playwright/1.65.1 (x64; omarchy 4.5.0) node/26.14
    - accept: */*
    - accept-encoding: gzip,deflate,br

```

# Test source

```ts
  1  | import { test, expect, request as playwrightRequest } from '@playwright/test'
  2  | 
  3  | test('admin percorre as abas do calendário acadêmico', async ({ page }) => {
  4  |   const hydrationErrors: string[] = []
  5  |   page.on('console', (message) => {
  6  |     if (/hydration|mismatch|server rendered/i.test(message.text())) {
  7  |       hydrationErrors.push(message.text())
  8  |     }
  9  |   })
  10 | 
  11 |   await page.route('**/api/calendario/**', async (route) => {
  12 |     const url = new URL(route.request().url())
  13 | 
  14 |     if (url.pathname.endsWith('/feriados')) {
  15 |       await route.fulfill({
  16 |         contentType: 'application/json',
  17 |         body: JSON.stringify({ success: true, itens: [] }),
  18 |       })
  19 |       return
  20 |     }
  21 | 
  22 |     if (url.pathname.endsWith('/eventos')) {
  23 |       await route.fulfill({
  24 |         contentType: 'application/json',
  25 |         body: JSON.stringify({ success: true, itens: [] }),
  26 |       })
  27 |       return
  28 |     }
  29 | 
  30 |     await route.fulfill({
  31 |       contentType: 'application/json',
  32 |       body: JSON.stringify({ success: true, itens: [] }),
  33 |     })
  34 |   })
  35 | 
  36 |   await page.route('**/api/programas**', async (route) => {
  37 |     await route.fulfill({
  38 |       contentType: 'application/json',
  39 |       body: JSON.stringify({ success: true, itens: [] }),
  40 |     })
  41 |   })
  42 | 
  43 |   await page.goto('/academico_calendario?tab=feriados')
  44 |   await expect(page).not.toHaveURL(/\/auth\/login/)
  45 |   await expect(page.getByText('Nenhum feriado cadastrado')).toBeVisible()
  46 | 
  47 |   await page.goto('/academico_calendario?tab=eventos')
  48 |   await expect(page.getByText(/Nenhum evento neste mês/)).toHaveCount(12)
  49 | 
  50 |   await page.goto('/academico_calendario?tab=calendario')
  51 |   await expect(page.getByText('Nenhum programa encontrado')).toBeVisible()
  52 | 
  53 |   expect(hydrationErrors, hydrationErrors.join('\n')).toEqual([])
  54 | })
  55 | 
  56 | test('BFFs do calendário recusam chamadas sem sessão', async () => {
  57 |   const anonymous = await playwrightRequest.newContext({
  58 |     baseURL: process.env.EDUCLICK_E2E_BASE_URL || 'http://127.0.0.1:3000',
  59 |     storageState: { cookies: [], origins: [] },
  60 |   })
  61 | 
  62 |   for (const path of [
  63 |     '/api/calendario/feriados',
  64 |     '/api/calendario/eventos',
  65 |     '/api/programas/calendario?id_programa=00000000-0000-0000-0000-000000000000',
  66 |     '/api/programas/opcoes_aula',
  67 |   ]) {
> 68 |     const response = await anonymous.get(path)
     |                                      ^ Error: apiRequestContext.get: connect EPERM 127.0.0.1:3000 - Local (undefined:undefined)
  69 |     expect(response.status(), path).toBe(401)
  70 |   }
  71 | 
  72 |   await anonymous.dispose()
  73 | })
  74 | 
  75 | test('BFFs do calendário recusam entidade informada que diverge da sessão', async ({ request }) => {
  76 |   const response = await request.get(
  77 |     '/api/calendario/feriados?id_entidade=00000000-0000-0000-0000-000000000000',
  78 |   )
  79 |   expect(response.status()).toBe(403)
  80 | })
  81 | 
```