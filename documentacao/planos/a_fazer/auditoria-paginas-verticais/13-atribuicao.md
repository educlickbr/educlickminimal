# Auditoria vertical — Atribuição (`/atribuicao`)

## Escopo

Primeira página do lote acadêmico final. Esta rodada ficou restrita a
`/atribuicao` e aos seus componentes, composable, BFFs e RPCs diretamente
consumidos. Programação de Atividades, Avaliações e Diário de Classe ficaram
fora do escopo.

**Estado atual:** implementação local concluída; migration aplicada no remoto;
metadados pós-migration conferidos pelo MCP; roteiro manual ainda pendente.

## Cadeia auditada

```text
pages/atribuicao/index.vue
  → components/atribuicao/AtribuicaoPage.vue
    → AtribuicaoCicloCard.vue / ModalAtribuirDocente.vue
      → composables/atribuicao/useAtribuicao.ts
        → /api/atribuicao e /api/atribuicao/programa
          → aca_get_programas_com_ciclos
          → aca_get_docentes_por_entidade
          → aca_get_modulos_componentes_por_programa
          → aca_get_vinculos_atribuicao (novo contrato local)
          → aca_atribuir_docente_ciclo / aca_remover_atribuicao_docente
            → tabelas acadêmicas + user_expandido + RLS
```

## Achados e correções locais

- A página tinha UUID fixo de entidade e aceitava `id_entidade` da URL como
  fonte de verdade. Foi criado `useAtribuicaoCore.ts`, que resolve a entidade
  pela sessão/store, exige que ela seja a entidade ativa compatível com o
  produto `academico` e deixa o parâmetro da URL apenas como asserção. Não há
  fallback para a primeira entidade, `company` ou UUID fixo.
- A página continua orquestradora; componentes não fazem `$fetch`, `.rpc()` ou
  `.from()`.
- Ambos os BFFs passam por `requireAuthenticatedEntity`. Entidade e sessão são
  resolvidas no servidor; mutações não recebem `user_id` ou
  `user_expandido_id` do cliente.
- `success:false` retornado por qualquer RPC da cadeia não é convertido em
  sucesso HTTP: o BFF responde `500` com a mensagem da RPC. Payload POST
  incompleto responde `400`.
- A leitura direta de `aca_docente_vinculo` em `programa.get.ts` foi removida e
  substituída pela RPC de domínio `aca_get_vinculos_atribuicao(uuid)`.
- Erros de autenticação, entidade incompatível, método inválido e falhas RPC
  agora mantêm status HTTP coerente, em vez de retornar `200` com erro.

## Migration local

`supabase/migrations/20261202150000_atribuicao_vertical_security.sql`

Preserva as assinaturas usadas pelos callers e:

- converte `aca_get_docentes_por_entidade` e
  `aca_get_modulos_componentes_por_programa` para `SECURITY INVOKER`;
- fixa `search_path = public, pg_temp` nas funções da cadeia;
- cria `aca_get_vinculos_atribuicao(uuid)` somente para esta cadeia;
- mantém `user_expandido` derivado de `auth.uid()` na atribuição;
- valida que ciclo, módulo/componente e docente pertencem à mesma entidade;
- revoga `PUBLIC`, `anon` e `service_role` das RPCs da cadeia e concede
  `authenticated`.

As funções e tabelas existentes não foram removidas. A RPC legada
`aca_listar_atribuicoes` não possui caller runtime encontrado nesta página e
foi deliberadamente deixada fora da migration: não recebe `ALTER`, `REVOKE` ou
`GRANT` neste fechamento. Ela fica pendente de inventário compartilhado dos
sistemas CRM/financeiro.

## Inventário remoto somente leitura

Confirmado pelo MCP antes da alteração local:

| RPC | Estado remoto antes desta rodada |
|---|---|
| `aca_get_programas_com_ciclos(uuid,varchar)` | INVOKER, authenticated, sem `search_path` explícito |
| `aca_get_docentes_por_entidade(uuid,text)` | DEFINER, `search_path` fixo, grants PUBLIC/anon/authenticated/service_role |
| `aca_get_modulos_componentes_por_programa(uuid,uuid)` | DEFINER, `search_path` fixo, grants PUBLIC/anon/authenticated/service_role |
| `aca_atribuir_docente_ciclo(uuid,uuid,uuid,text)` | INVOKER, authenticated, sem `search_path`; já deriva identidade por `auth.uid()` |
| `aca_remover_atribuicao_docente(uuid)` | INVOKER, authenticated, sem `search_path` |
| `aca_listar_atribuicoes(uuid,uuid,uuid,integer,integer)` | INVOKER, grants PUBLIC/anon/authenticated/service_role; sem caller runtime local |

As tabelas acadêmicas auditadas estão com RLS habilitada. As policies remotas,
porém, ainda têm alvos históricos `public` e as ACLs das tabelas ainda incluem
`anon`. Isso não foi removido nesta migration sem inventário dos sistemas CRM e
financeiro compartilhando o banco. É pendência de hardening, não remoção
silenciosa.

### Estado remoto após a migration

Em 2026-12-02, o MCP confirmou a aplicação de
`20261202150000_atribuicao_vertical_security`. As seis RPCs da cadeia auditada
estão agora como `SECURITY INVOKER`, com `search_path = public, pg_temp` e
`EXECUTE` concedido a `authenticated` e `postgres`, sem `anon` ou
`service_role`.

| RPC | Estado remoto após a migration |
|---|---|
| `aca_get_programas_com_ciclos(uuid,varchar)` | INVOKER, authenticated, search_path fixo |
| `aca_get_docentes_por_entidade(uuid,text)` | INVOKER, authenticated, search_path fixo |
| `aca_get_modulos_componentes_por_programa(uuid,uuid)` | INVOKER, authenticated, search_path fixo |
| `aca_get_vinculos_atribuicao(uuid)` | INVOKER, authenticated, search_path fixo |
| `aca_atribuir_docente_ciclo(uuid,uuid,uuid,text)` | INVOKER, authenticated, search_path fixo |
| `aca_remover_atribuicao_docente(uuid)` | INVOKER, authenticated, search_path fixo |

## Arquivos alterados

- `front_end/app/pages/atribuicao/index.vue`
- `front_end/app/components/atribuicao/AtribuicaoPage.vue`
- `front_end/app/composables/atribuicao/useAtribuicaoCore.ts`
- `front_end/server/api/atribuicao/index.ts`
- `front_end/server/api/atribuicao/programa.get.ts`
- `front_end/tests/e2e/atribuicao.admin.smoke.spec.ts`
- `front_end/tests/e2e/atribuicao.admin.real.smoke.spec.ts`
- `documentacao/paginas/atribuicao.md`
- este relatório e os dois planos relacionados

## Gates

| Gate | Resultado atual |
|---|---|
| Escopo e inventário | aprovado localmente; inventário remoto somente leitura registrado |
| Página orquestradora | aprovado |
| Componentes sem acesso a dados | aprovado |
| Lógica em composable | aprovado; core de entidade extraído |
| BFF autenticado e identidade server-side | aprovado no código local |
| RPC invoker/search_path/grants | aprovado; confirmado no remoto após migration |
| RLS/policies | RLS habilitada; hardening de alvos `public`/ACL `anon` pendente por compartilhamento |
| Validação | `git diff --check`, typecheck e Playwright mockado/real aprovados; CRUD manual pendente |

## Validação

```bash
git diff --check
npm --prefix front_end run typecheck
EDUCLICK_E2E_BASE_URL=http://localhost:3002 npx playwright test tests/e2e/atribuicao.admin.smoke.spec.ts --project=admin --no-deps
EDUCLICK_E2E_BASE_URL=http://localhost:3002 npx playwright test tests/e2e/atribuicao.admin.real.smoke.spec.ts --project=admin --no-deps
```

Resultados reais desta rodada:

- `git diff --check`: **passou**.
- `npm run typecheck`: **passou**; permaneceu apenas o warning conhecido de
  `addCustomTab` depreciado.
- Revisão estática da entidade: **passou**; `useAtribuicaoCore.ts` não contém
  `store.entidades[0]`, `store.company`, `fallbackId` ou UUID arbitrário.
- Revisão estática do BFF: **passou**; `/api/atribuicao` valida
  `progResult.success` e `parsed.success`, `/api/atribuicao/programa` valida
  `result.success` e `vinculosResult.success`, e o POST incompleto lança
  `createError({ statusCode: 400 })`.
- Revisão estática da migration: **passou**; não há `c.nome`, apenas
  `c.nome_componente`.
- Playwright mockado: **3/3 passaram**, cobrindo a renderização da página,
  sessão ausente (`401`) e entidade divergente (`403`).
- Playwright real: **1/1 passou** com sessão admin e sem respostas `5xx` nos
  BFFs de atribuição.
- MCP remoto pós-migration: **passou**; a migration está registrada e as seis
  RPCs da cadeia foram conferidas como `INVOKER`, com `search_path` fixo e ACL
  sem `anon`/`service_role`.
- Escopo da migration: **revisado**; `aca_listar_atribuicoes` não aparece mais
  em `20261202150000`.

## Roteiro manual pendente

Após aplicar a migration, testar como admin:

1. abrir `/atribuicao` diretamente e pelo menu;
2. confirmar que a entidade vem da sessão, sem UUID fixo;
3. trocar ano/semestre e programa;
4. abrir o modal e filtrar docente por nome/e-mail;
5. criar uma atribuição titular;
6. alterar para substituto/auxiliar;
7. remover a atribuição;
8. confirmar auditoria no `user_expandido` correto;
9. informar entidade divergente na URL e confirmar `403`;
10. confirmar que sessão anônima recebe `401`.

## Pendências para o revisor

- executar o CRUD manual após a migration;
- decidir, com inventário dos sistemas CRM/financeiro, o tratamento das ACLs
  `anon` e policies históricas com alvo `public` nas tabelas acadêmicas;
- manter `aca_listar_atribuicoes` fora deste fechamento até concluir o inventário
  compartilhado.

## Última passada — 2026-12-03

A página foi revalidada após a conclusão do hardening remoto. A cadeia continua
em conformidade com o contrato:

```text
página orquestradora → AtribuicaoPage/componentes → composables
→ BFF autenticado → RPC INVOKER → tabelas/RLS
```

Não foram encontrados acessos Supabase diretos na página ou nos componentes.
O teste negativo de entidade divergente foi acrescentado ao smoke mockado para
garantir que a asserção enviada pelo cliente não substitua a entidade resolvida
pela sessão.

### Pendência única desta rodada

Falta apenas a validação manual dos fluxos de negócio: criar, alterar e remover
atribuição, incluindo titular/substituto/auxiliar e confirmação da auditoria em
`user_expandido`. Não há migration nova nesta passada.
