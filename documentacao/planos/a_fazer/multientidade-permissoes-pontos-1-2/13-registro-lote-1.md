# Registro do Lote 1 — branding/domínio e sessão

**Status:** Lote 1 corrigido localmente para revisão do agente principal. Não aplicado no Supabase. Não houve commit/push.

## Escopo

Este lote trata somente os resolvers públicos, os novos resolvers autenticados `app_resolver_entidade_por_dominio_auth(text)`/`app_resolver_entidade_por_id_auth(uuid)`, `app_get_minha_sessao(uuid)`, `nxt_get_user_session_v1(uuid)`, `/api/me` e `dominio.get.ts`. Não altera gate, roteamento, frontend, onboarding, Auth Hook, Stripe, outras RPCs, default privileges ou migrations existentes.

## Migrations criadas

- `supabase/migrations/20261124100000_lote1_branding_resolvers_grants.sql`
- `supabase/migrations/20261124100100_lote1_sessao_authenticated.sql`
- `supabase/migrations/20261124100200_lote1_split_public_auth_resolvers.sql`

## Grants e segurança

| Função | Antes, conforme artefato 10 | Depois desta migration |
|---|---|---|
| `app_resolver_entidade_por_dominio(text)` | `DEFINER`; `PUBLIC` e `service_role` efetivos; `anon`/`authenticated` efetivos | Continua `DEFINER` somente para pré-login; `search_path = public, pg_temp`; revoga `PUBLIC`, `authenticated` e `service_role`; concede somente `anon`; retorna apenas entidade, URL, tema e branding. |
| `app_resolver_entidade_por_id(uuid)` | `DEFINER`; `PUBLIC`, `anon`, `authenticated` e `service_role` efetivos | Continua `DEFINER` somente para pré-login/fallback público; `search_path = public, pg_temp`; revoga `PUBLIC`, `authenticated` e `service_role`; concede somente `anon`; retorna apenas entidade, URL, tema e branding. |
| `app_resolver_entidade_por_dominio_auth(text)` | Não existia | Nova `INVOKER`; RLS no contexto do chamador; revoga `PUBLIC`, `anon` e `service_role`; concede somente `authenticated`; retorno compatível com `produtos[]`. |
| `app_resolver_entidade_por_id_auth(uuid)` | Não existia | Nova `INVOKER`; RLS no contexto do chamador; revoga `PUBLIC`, `anon` e `service_role`; concede somente `authenticated`; fallback não membro pode retornar branding sem produtos. |
| `app_get_minha_sessao(uuid)` | `INVOKER`; `PUBLIC`, `anon`, `authenticated` e `service_role` efetivos | Mantém `INVOKER`; revoga `PUBLIC`, `anon` e `service_role`; concede somente `authenticated`. |
| `nxt_get_user_session_v1(uuid)` | `INVOKER`; `PUBLIC`, `anon`, `authenticated` e `service_role` efetivos | Mantém `INVOKER`; exige `p_auth_id = auth.uid()`; revoga `PUBLIC`, `anon` e `service_role`; concede somente `authenticated`. |

## Contrato e regressões consideradas

- `dominio.get.ts` escolhe os resolvers públicos somente sem sessão; com cookie confirmado por `serverSupabaseUser(event)`, usa os resolvers `*_auth`.
- `/api/me` usa os novos resolvers `*_auth` somente depois de `serverSupabaseUser(event)` confirmar a sessão.
- Os resolvers públicos agora retornam somente `id`, `nome`, `nome_entidade`, `url`, `tema` e `branding`; não retornam `dominios`, `rota_inicial` ou `produtos[]`. Somente `anon` pode executá-los; requests autenticadas não podem usá-los.
- Os resolvers autenticados são `INVOKER`, preservam `produtos[]` e deixam `entidade_produto`/`produto` sob RLS.
- A remoção de `produtos[]` dos resolvers públicos não quebra o chamador público identificado: `dominio.get.ts` serializa apenas `id`, `nome`, `url`, `tema` e `branding`. O gate continua no fluxo autenticado de `/api/me`, que usa somente os resolvers `*_auth`.
- O runtime autenticado de `/api/me` e de `dominio.get.ts` usa `serverSupabaseClient(event)` com RPCs `*_auth`; sem sessão, `dominio.get.ts` usa o contrato anon.
- No fallback de desenvolvimento, usuário não membro pode obter branding de `user_entidades` conforme a policy pública, mas a RLS pode devolver `produtos[]` vazio; o bypass local continua sendo documentado como limite de teste.
- `nxt_get_user_session_v1` conserva assinatura, retorno e fluxo do BFF; somente impede consultar outro `auth.uid()`.
- Nenhuma RPC de aplicação recebe `EXECUTE` de `service_role` neste lote.

## Validações locais pendentes

1. `git diff --check` e revisão SQL das três migrations.
2. Validação local de `pg_proc`/`has_function_privilege`.
3. Teste de `dominio.get.ts` sem sessão usando os resolvers públicos, inclusive `educlick.com.br` e `ava.educlick.com.br`.
4. Teste de `dominio.get.ts` com sessão usando somente os resolvers `*_auth`.
5. Teste público por ID/fallback de localhost sem sessão, confirmando somente branding mínimo e ausência de `produtos[]`.
6. Teste autenticado por ID/fallback, confirmando o limite de usuário não membro sob RLS.
7. `/api/me` com usuário correto, entidade vinculada e entidade não vinculada, confirmando `produtos[]` somente nos resolvers `*_auth`.
8. `/api/me` com `p_auth_id` de outro usuário e sessão ausente.
9. Confirmação de deny para `anon`/`service_role` nas duas RPCs de sessão.
10. Confirmação de que requests autenticadas não executam os resolvers públicos e que requests sem sessão usam somente os resolvers públicos.
11. Confirmação de que os resolvers públicos não retornam `dominios`, `rota_inicial`, `produtos`, usuários, papéis ou dados de aluno.

Não foi feito `db push`, execução SQL remota, commit ou push. O lote está parado para revisão do agente principal.

## Revisão adicional de ordem e contrato

- `20261124100000` agora revoga `PUBLIC`, `authenticated` e `service_role` dos dois resolvers públicos antes de conceder somente `anon`.
- `20261124100200` repete essas revogações de forma idempotente e mantém os resolvers `*_auth` separados como `SECURITY INVOKER` + `authenticated`.
- `20261124100100` declara explicitamente `ALTER FUNCTION public.app_get_minha_sessao(uuid) SECURITY INVOKER` antes dos grants.
- A definição vigente local de `nxt_get_user_session_v1` foi comparada com a reescrita: o contrato JSON, joins de entidades, subconsulta de `produtos[]` e filtros foram preservados. As únicas diferenças intencionais são a guarda `auth.uid()`/`p_auth_id` e a consulta do usuário por `auth.uid()`.

Validações locais executadas nesta revisão: `git diff --check` e inspeção estática da ordem `REVOKE`/`GRANT`, da declaração explícita de `SECURITY INVOKER` e da correspondência do corpo da sessão. Não houve execução SQL, `db push`, commit ou push.
