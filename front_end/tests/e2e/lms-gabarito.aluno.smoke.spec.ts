/// <reference types="node" />

import { test, expect, request } from '@playwright/test'
import { readFileSync } from 'node:fs'
import { parseEnv } from 'node:util'

// A requisição usa credenciais reais de teste; não registrar headers ou sessão em artefatos.
test.use({ trace: 'off', video: 'off', screenshot: 'off' })

test('aluno autenticado não consulta o gabarito diretamente', async () => {
  const email = process.env.EDUCLICK_E2E_ALUNO_EMAIL
  const password = process.env.EDUCLICK_E2E_ALUNO_PASSWORD
  test.skip(!email || !password, 'Credenciais do aluno de teste não configuradas')

  const env = parseEnv(readFileSync('.env', 'utf8'))
  expect(env.SUPABASE_URL, 'SUPABASE_URL ausente').toBeTruthy()
  expect(env.SUPABASE_KEY, 'SUPABASE_KEY ausente').toBeTruthy()

  // Contexto isolado: não sobrescreve a sessão salva dos outros testes.
  const api = await request.newContext()
  try {
    const login = await api.post(`${env.SUPABASE_URL}/auth/v1/token?grant_type=password`, {
      headers: { apikey: env.SUPABASE_KEY! }, data: { email, password },
    })
    expect(login.status(), 'O login isolado do aluno precisa funcionar').toBe(200)
    const session = await login.json()
    expect(session.access_token, 'Sessão sem token de acesso').toBeTruthy()
    const claims = JSON.parse(Buffer.from(session.access_token.split('.')[1], 'base64url').toString('utf8'))
    expect(claims.role, 'O token precisa ter papel authenticated').toBe('authenticated')
    expect(claims.exp * 1000, 'O token de teste expirou').toBeGreaterThan(Date.now())

    const headers = { apikey: env.SUPABASE_KEY!, Authorization: `Bearer ${session.access_token}` }
    const identity = await api.post(`${env.SUPABASE_URL}/rest/v1/rpc/lms_user_expandido_id`, { headers, data: {} })
    const identityBody = await identity.json()
    expect(identity.status(), `A identidade do aluno precisa ser resolvida (código ${identityBody?.code || 'desconhecido'})`).toBe(200)
    expect(identityBody, 'A sessão precisa ter identidade acadêmica').toBeTruthy()
    const control = await api.get(`${env.SUPABASE_URL}/rest/v1/lms_resposta_possivel?select=id&limit=1`, { headers })
    expect(control.status(), 'A leitura de alternativas deve estar disponível').toBe(200)
    const visibleAlternatives = await control.json()
    expect(Array.isArray(visibleAlternatives) ? visibleAlternatives.length : 0, 'A conta de teste precisa ter uma alternativa visível').toBeGreaterThan(0)
    const response = await api.get(`${env.SUPABASE_URL}/rest/v1/lms_resposta_possivel?select=correta&limit=1`, { headers })
    // RLS pode retornar lista vazia; não imprimir o gabarito nem o token.
    if (response.ok()) {
      const rows = await response.json()
      expect(Array.isArray(rows) ? rows.length : -1, 'Aluno não deve obter linhas contendo gabarito').toBe(0)
    } else {
      expect(response.status()).toBe(403)
    }
  } finally {
    await api.dispose()
  }
})
