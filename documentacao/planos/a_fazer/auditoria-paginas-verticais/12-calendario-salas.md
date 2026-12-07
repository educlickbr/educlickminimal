# Auditoria vertical — Calendário de salas

**Rota:** `/calendario-salas`  
**Fluxo:** acadêmico administrativo — salas, horários e reservas  
**Estado:** hardening remoto validado; correção local da RPC de aulas pronta; aplicação da correção, smoke real da rota de aulas e CRUD/manual pendentes

## Contrato auditado

```text
página → componentes → composable → BFF → RPC → tabelas → RLS → Playwright
```

### Página e componentes

- `app/pages/calendario-salas/index.vue` permanece como orquestrador de abas,
  semana, filtro e modal.
- A entidade não usa mais UUID fixo nem `route.query.id_entidade` como fonte de
  autoridade; a página usa `useCalendarioCore().garantirEntidade()`.
- `CalendarioGrid.vue` permanece visual e emite `cell-click`.
- `CalendarioSalasTabSalas.vue`, `CalendarioSalasTabHorarios.vue` e
  `ModalReservaSala.vue` usam `useCalendarioSalas.ts` para acesso aos BFFs.
- `ModalReservaSala.vue` ficou responsável por apresentação, bindings e eventos
  de UI; estado, compatibilidade de aula, conflitos, escopos e mutações estão em
  `useCalendarioSalaReserva.ts`.

### BFF e identidade

Todos os endpoints em `server/api/calendario-salas/` passam a exigir sessão e
entidade ativa com `requireAuthenticatedEntity`:

| BFF | RPC/tabela | Identidade |
|---|---|---|
| horários, salas, reservas, aulas e eventos GET | respectivas RPCs `acd_get_*` | entidade resolvida no servidor |
| salas POST | `acd_upsert_sala` | `user_expandido` derivado de `auth.uid()` no BFF |
| reservas POST | `acd_upsert_reserva_batch` | `user_expandido` derivado de `auth.uid()` no BFF; entidade normalizada |
| eventos POST | `aca_upsert_evento_calendario` | `user_expandido` derivado dentro da RPC |
| deletes | respectivas RPCs `acd_delete_*` | sessão + RLS da linha |

Não há mais `.from()` direto no escopo dos BFFs da página. O campo `user_id` do
cliente deixou de participar do contrato.

### RPC, grants e RLS

Inventário remoto confirmado em 2026-12-02:

- as RPCs `acd_*` relevantes são `SECURITY INVOKER`;
- `acd_upsert_sala` e `acd_upsert_reserva_batch` já tinham execução somente para
  `authenticated`, mas não tinham `search_path` fixado;
- as duas sobrecargas remotas de `acd_upsert_horario` tinham execução para
  `PUBLIC`, `anon`, `authenticated` e `service_role`, além de `search_path` não
  fixado;
- nenhuma assinatura foi removida, pois o banco é compartilhado por outros
  sistemas.

Migration local criada:

- `supabase/migrations/20261202140000_calendario_salas_rpc_security.sql`

Ela só altera atributos/grants das funções existentes: `INVOKER`,
`search_path = public, pg_temp`, revogação de `PUBLIC/anon/service_role` e
concessão para `authenticated`.

## Pendências de validação

- [x] revisar este diff e a migration local;
- [x] aplicar a migration no remoto;
- [x] confirmar remotamente assinaturas, `proconfig` e grants;
- [x] `npm run typecheck`;
- [x] smoke Playwright autenticado da rota e das três abas;
- [ ] testar CRUD de sala e horário;
- [ ] testar reserva de evento existente, criação rápida, aula, escopo e exclusão;
- [ ] testar negativo: sessão ausente e entidade incompatível;
- [x] atualizar o estado desta auditoria;
- [ ] liberar após o roteiro manual de CRUD.

## Última passada — 2026-12-03

### Auditoria técnica revalidada

- `calendario-salas/index.vue` permanece como página orquestradora de abas,
  semana, filtro e modal; não chama Supabase, `.from()` ou `.rpc()` diretamente.
- `useCalendarioSalas`, `useCalendarioSalaReserva` e `useSalasDashboard`
  concentram chamadas HTTP, estado, compatibilidade, conflitos e exportação.
- Os componentes da página recebem props/callbacks e não fazem `$fetch`
  diretamente para o domínio.
- Os BFFs atuais usam `requireAuthenticatedEntity`, normalizam a entidade pela
  sessão/domínio e delegam as operações às RPCs; `user_expandido` é resolvido
  server-side para auditoria.

### Evidências

- `git diff --check` passou.
- `npm --prefix front_end run typecheck` passou; ficaram apenas os avisos
  conhecidos de depreciação do Nuxt DevTools/CSS sourcemap.
- Smoke mockado: 3/3 testes passaram, incluindo `401` sem sessão e `403` para
  entidade divergente.
- Smoke real autenticado: 1/1 passou, sem respostas `4xx/5xx` nos BFFs e sem
  erro de hydration/mismatch.
- A primeira falha do smoke real era do próprio teste: ele procurava `button` e
  uma classe visual antiga. O teste foi alinhado ao `EdTabs`, que usa
  `role="tab"`, `aria-selected` e `ed-tab-btn--active`; nenhuma correção de
  regra da página foi necessária.
- No remoto, as migrations `20261202140000` e `20261203162000` estão aplicadas.
  As RPCs relevantes, incluindo `acd_get_salas_dashboard`, foram conferidas
  como `SECURITY INVOKER`, `search_path = public, pg_temp`, execução apenas
  para `authenticated` e sem execução para `anon`/`service_role`.

### Estado de produção

Sem sessão, a rota publicada redireciona corretamente para `/auth/login`. Os
endpoints publicados consultados sem `id_entidade` ainda retornam `400`, e com
uma entidade fictícia retornam `500` por `permission denied` nas RPCs. Isso não
reproduz o código local, que passa `401/403` nos testes; é evidência de que a
versão atualmente publicada dos BFFs ainda não acompanha o hardening local.
Por isso, o CRUD de produção só deve ser validado depois do commit/deploy do
lote atual.

### Pendências reais

- teste manual de CRUD de sala e horário;
- reserva de evento existente, criação rápida, aula, escopo e exclusão;
- validação negativa no navegador após o deploy da versão atual.

## Correção encontrada — aulas sem reserva — 2026-12-03

A chamada `GET /api/calendario-salas/aulas` apresentou duas falhas consecutivas
na RPC `acd_get_aulas_sem_reserva(uuid, date, date)`:

1. referenciava colunas que não existem no contrato atual;
2. ordenava por `ac.dt_hora_ini` fora de um agregado.

As colunas incorretas eram:

- `aca_ciclo.nome` → coluna correta: `aca_ciclo.descricao`;
- `aca_componente.nome` → coluna correta: `aca_componente.nome_componente`.

O BFF, a assinatura da RPC, o formato do JSON e o vínculo com
`user_expandido` não foram alterados. A migration
`20261203164000_fix_acd_get_aulas_sem_reserva_columns.sql` já foi aplicada no
remoto. A segunda correção está na migration local
`20261203165000_fix_acd_get_aulas_sem_reserva_order.sql`, que move o `ORDER BY`
para dentro do `jsonb_agg` e mantém `SECURITY INVOKER`,
`search_path = public, pg_temp` e execução somente para `authenticated`.

Após aplicar a migration, repetir:

1. abrir `/calendario-salas`;
2. entrar na aba `Calendário`;
3. abrir uma célula de horário sem reserva;
4. selecionar `Aula` no modal;
5. confirmar que as aulas do dia carregam sem `500` e exibem ciclo/componente;
6. salvar a reserva e conferir a atualização da grade.
