# Plano — Corrigir `getSession().user` nos BFFs

**Status:** 🔴 A fazer

## Objetivo

Eliminar o uso de `client.auth.getSession().session.user` como fonte
autoritativa de identidade no servidor. O padrão do EduClick deve ser
`serverSupabaseUser(event)`; quando a API do cliente for indispensável, usar
`auth.getUser()`.

`getSession()` pode ser usado apenas para verificar a existência de uma sessão,
nunca para confiar no usuário decodificado do token.

## Inventário inicial

Os quatro BFFs encontrados usam `getSession()` e extraem `session.user`:

- `front_end/server/api/comercial/checkout/criar.post.ts`
- `front_end/server/api/comercial/pedidos.get.ts`
- `front_end/server/api/form/matricula.get.ts`
- `front_end/server/api/form/matricula.post.ts`

## Execução

- [ ] Revisar cada rota e confirmar se ela é autenticada, pública ou de
  onboarding.
- [ ] Trocar a leitura autoritativa por `serverSupabaseUser(event)`.
- [ ] Preservar os contratos HTTP atuais, inclusive status e mensagens de erro,
  salvo quando a rota estiver devolvendo dados sem autenticação válida.
- [ ] Confirmar que os IDs usados nas RPCs continuam vinculados ao usuário
  autenticado e à entidade correta.
- [ ] Fazer busca global por `auth.getSession()` seguido de `.user` ou
  `sessionData?.session?.user`.
- [ ] Adicionar/atualizar testes dos fluxos autenticado, sem sessão e com token
  inválido/expirado.
- [ ] Executar `npm --prefix front_end run typecheck`.

## Critério de conclusão

- Nenhum BFF usa `getSession().user` como identidade autoritativa.
- As quatro rotas continuam funcionando com cookie/token válido.
- Requisições sem usuário válido não retornam dados protegidos.
- A regra permanece registrada em
  `documentacao/arquitetura/banco_de_dados.md` e
  `documentacao/arquitetura/servidor_ssr_bff.md`.

