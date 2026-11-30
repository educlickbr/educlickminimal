# Plano — Corrigir `getSession().user` nos BFFs

**Status:** 🟡 Implementado localmente; testes funcionais de sessão pendentes

> **Atualização 2026-11-30:** os quatro BFFs foram migrados para
> `serverSupabaseUser(event)`. O POST de matrícula mantém o parâmetro HTTP
> legado, mas valida que ele corresponde ao `user_expandido` derivado da sessão.
> A busca global não encontrou mais `getSession().user` em `front_end/server`.
> `npm --prefix front_end run typecheck` passou. Ainda faltam testes runtime
> com sessão válida, ausente e token inválido/expirado.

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

- [x] Revisar cada rota e confirmar se ela é autenticada, pública ou de
  onboarding.
- [x] Trocar a leitura autoritativa por `serverSupabaseUser(event)`.
- [x] Preservar os contratos HTTP atuais, inclusive status e mensagens de erro,
  salvo quando a rota estiver devolvendo dados sem autenticação válida.
- [x] Confirmar que os IDs usados nas RPCs continuam vinculados ao usuário
  autenticado e à entidade correta.
- [x] Fazer busca global por `auth.getSession()` seguido de `.user` ou
  `sessionData?.session?.user`.
- [ ] Adicionar/atualizar testes dos fluxos autenticado, sem sessão e com token
  inválido/expirado.
- [x] Executar `npm --prefix front_end run typecheck`.

## Critério de conclusão

- Nenhum BFF usa `getSession().user` como identidade autoritativa.
- As quatro rotas continuam funcionando com cookie/token válido.
- Requisições sem usuário válido não retornam dados protegidos.
- A regra permanece registrada em
  `documentacao/arquitetura/banco_de_dados.md` e
  `documentacao/arquitetura/servidor_ssr_bff.md`.

