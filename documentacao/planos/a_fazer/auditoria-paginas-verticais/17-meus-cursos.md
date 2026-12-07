# Auditoria vertical — Meus Cursos

**Rota:** `/meus-cursos`  
**Escopo deste lote:** inventário e fechamento local da página existente.  
**Regra:** não aplicar SQL remoto, não remover RPC/tabela/policy compartilhada sem inventário de callers.

## Inventário local

| Camada | Arquivo | Situação encontrada |
|---|---|---|
| Página | `front_end/app/pages/meus-cursos/index.vue` | Renderiza cards, faz `initSession`, escolhe entidade no cliente e chama `$fetch` diretamente. |
| Composable | inexistente | Bootstrap de sessão, seleção de entidade, consulta e navegação estavam na página. |
| BFF | `front_end/server/api/comercial/pedidos.get.ts` | Recebia `id_entidade` do cliente e lia `user_expandido` diretamente para derivar o usuário. |
| RPC | `public.com_get_pedidos(uuid,uuid,text,integer,integer)` | Caller da página; retorna pedidos filtrados por `p_id_usuario`. |
| RPC legado/alternativo | `public.com_get_pedidos(uuid,text,integer,integer)` | Assinatura comercial compartilhável, não usada pela página. |
| Tabelas | `com_pedido`, `com_oferta`, `com_produto`, `aca_programa`, `user_expandido` | Lidas pela RPC, não pelo frontend. |

## Inventário de callers

Busca local encontrou apenas a página usando `/api/comercial/pedidos`. A própria documentação da camada comercial lista o endpoint como parte da superfície comercial; portanto, o uso externo ao workspace não pode ser descartado. O lote não remove a RPC alternativa nem revoga grants de forma ampla sem essa confirmação.

## Inventário remoto somente leitura

- A migration `20261202150000`, `20261202160000` e `20261202161000` do lote anterior está aplicada.
- `com_get_pedidos(uuid,uuid,text,integer,integer)` é `SECURITY INVOKER`, mas ainda tem execução para `PUBLIC`, `anon`, `authenticated` e `service_role`; `search_path` não está fixado.
- `com_get_pedidos(uuid,text,integer,integer)` tem o mesmo ACL e também não está com `search_path` fixo.
- `com_pedido`, `com_oferta`, `com_produto` e `user_expandido` estão com RLS habilitado.
- A policy de `com_pedido` para o próprio usuário usa o `user_expandido.id` derivado de `auth.uid()`; a policy administrativa usa claims/entidade.

## Plano aprovado para implementação local

1. Criar `useMeusCursos` para concentrar sessão, carregamento, erro e navegação.
2. Remover `id_entidade` da chamada do cliente.
3. Endurecer o BFF para resolver entidade pelo host/sessão e `user_expandido.id` no servidor.
4. Preservar a resposta da RPC, o endpoint e o contrato visual.
5. Criar migration local somente para fixar `search_path` da assinatura usada pela página; não revogar grants da camada comercial neste lote sem inventário de callers fora do workspace.
6. Validar `git diff --check` e typecheck.

## Implementação realizada

- Criado `front_end/app/composables/meus-cursos/useMeusCursos.ts`.
- A página agora apenas orquestra o carregamento e renderiza o estado recebido.
- O BFF `comercial/pedidos.get.ts` resolve a entidade pelo servidor e deriva `user_expandido.id` pela sessão; `id_entidade` enviado pelo cliente, se presente, é apenas uma asserção validada.
- Nenhuma página/componente faz `.from()` ou `.rpc()` diretamente.
- Migration local criada: `supabase/migrations/20261202170000_meus_cursos_rpc_search_path.sql`.

## Validação local

- `git diff --check`: passou.
- `npm --prefix front_end run typecheck`: passou; permaneceu apenas o warning conhecido de `addCustomTab` depreciado.
- Playwright: ainda não executado neste lote; deve ser classificado como bloqueio ambiental caso o Chromium repita o bloqueio de sandbox/EPERM.

## Pendências

- Confirmar callers externos de `com_get_pedidos` antes de retirar `anon`/`service_role` das assinaturas comerciais.
- A migration `20261202170000_meus_cursos_rpc_search_path.sql` foi aplicada e conferida no remoto via MCP.

## Revisão complementar — 2026-12-03

O gate de componentização foi fechado nesta rodada. A rota
`app/pages/meus-cursos/index.vue` agora apenas instancia `useMeusCursos`,
dispara `carregar` e renderiza `MeusCursosPage`. A apresentação dos cards foi
extraída para `app/components/meus_cursos/MeusCursosPage.vue`; a formatação da
data ficou no composable.

O catálogo remoto confirmou a RPC usada pela página como `SECURITY INVOKER`,
com `search_path = public, pg_temp` e EXECUTE para `authenticated`, mas ela
ainda conserva ACL legada para `PUBLIC`, `anon` e `service_role` por ser uma
superfície comercial compartilhada. O overload sem `p_id_usuario` também foi
preservado e requer inventário externo antes de qualquer revogação.

Typecheck, `git diff --check`, smokes mockados/negativos e abertura real da rota
passaram. Não foi criada migration nova nesta revisão.
