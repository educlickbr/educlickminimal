# Auditoria vertical — Meus Processos

**Rota:** `/meus-processos`  
**Escopo deste lote:** inventário e fechamento local da página existente.  
**Regra:** não aplicar SQL remoto, não remover RPC/tabela/policy compartilhada sem inventário de callers.

## Inventário local

| Camada | Arquivo | Situação encontrada |
|---|---|---|
| Página | `front_end/app/pages/meus-processos/index.vue` | Orquestra cards, paginação, navegação e modal; não faz chamada de dados direta. |
| Composable | `front_end/app/composables/meus-processos/useMeusProcessos.ts` | Carrega inscrições, paginação e formatadores via `/api/meus-processos`. |
| Modal compartilhado | `front_end/app/components/processos/ProcessosModalDetalhes.vue` | Apenas renderização; recebe contexto por prop, sem `$fetch`/RPC/`.from`. |
| Composable compartilhado | `front_end/app/composables/processos/useProcessosDetalhes.ts` | Busca detalhes e signed URLs, usado por `/processos` e `/meus-processos`. |
| BFF de lista | `front_end/server/api/meus-processos/index.get.ts` | Chamava RPC sem validação explícita de sessão no BFF. |
| BFF de detalhes | `front_end/server/api/processos/detalhes.get.ts` | Já resolve entidade autenticada e chama `aca_get_inscricao_detalhes_admin`. |
| RPC de lista | `public.aca_get_minhas_inscricoes(integer,integer)` | Resolve `auth.uid()` para `user_expandido.id` no banco. |

## Callers compartilhados e risco

`ProcessosModalDetalhes` e `useProcessosDetalhes` também servem `/processos`. A alteração fica limitada ao BFF de lista e ao isolamento da página; não será feita mudança ampla no modal nem no BFF de detalhes. A RPC de detalhes e as RPCs de respostas/arquivos permanecem fora do escopo funcional deste lote.

## Inventário remoto somente leitura

- `aca_get_minhas_inscricoes(integer,integer)` é `SECURITY INVOKER`.
- Está executável por `authenticated` e não por `anon` ou `service_role`.
- Está sem `search_path` fixo.
- `aca_processo_seletivo_inscricoes`, `aca_processo_seletivo`, `aca_programa`, `aca_ciclo`, `aca_ciclo_programa`, `aca_area`, `com_oferta`, `com_produto`, `user_expandido` e `user_entidade_user` estão com RLS habilitado.
- A função usa `public.` nas tabelas, resolve a identidade por `auth.uid()` e devolve somente as inscrições do `user_expandido` da sessão.

## Plano aprovado para implementação local

1. Adicionar `requireAuthenticatedEntity` ao BFF da lista.
2. Fixar `search_path` da RPC de lista em migration local, sem alterar assinatura/retorno.
3. Manter a página como orquestradora e o modal compartilhado como componente visual.
4. Validar `git diff --check` e typecheck.

## Implementação realizada

- O BFF `meus-processos/index.get.ts` agora exige sessão e entidade autenticada antes de chamar a RPC.
- A página continua orquestradora; `useMeusProcessos` mantém fetch/paginação/formatação.
- `ProcessosModalDetalhes` continua visual e compartilhado; não houve mudança ampla nele.
- Migration local criada: `supabase/migrations/20261202171000_meus_processos_rpc_search_path.sql`.

## Validação local

- `git diff --check`: passou.
- `npm --prefix front_end run typecheck`: passou; permaneceu apenas o warning conhecido de `addCustomTab` depreciado.
- Playwright: ainda não executado neste lote; deve ser classificado como bloqueio ambiental caso o Chromium repita o bloqueio de sandbox/EPERM.

## Pendências

- Roteiro manual precisa cobrir lista, paginação, detalhes, arquivos e matrícula.
- A migration `20261202171000_meus_processos_rpc_search_path.sql` foi aplicada e conferida no remoto via MCP.

## Revisão complementar — 2026-12-03

O gate de componentização foi fechado nesta rodada. A rota
`app/pages/meus-processos/index.vue` agora instancia os composables, dispara a
carga inicial e renderiza `MeusProcessosPage`. O template de 529 linhas foi
extraído para `app/components/meus_processos/MeusProcessosPage.vue`; a ação de
navegar para matrícula ficou em `useMeusProcessos`.

O catálogo remoto confirmou `aca_get_minhas_inscricoes` como
`SECURITY INVOKER`, `search_path = public, pg_temp` e EXECUTE somente para
`authenticated`. O modal de detalhes continua compartilhado com `/processos`
e segue usando BFF autenticado, sem alteração destrutiva.

Typecheck, `git diff --check`, smokes mockados/negativos e abertura real da rota
passaram. Não foi criada migration nova nesta revisão.
