# Migrations previstas e registro do Lote 1 local

O Lote 1 foi criado localmente e está aguardando revisão do agente principal. As migrations abaixo não foram aplicadas no Supabase, e não houve commit/push. O próximo lote permanece bloqueado.

## Lote 0 — proteção de privilégios futuros

**Arquivo previsto:** `YYYYMMDDHHMMSS_restringir_default_privileges_funcoes.sql`

**Objetivo:** retirar grants automáticos para `PUBLIC`/`anon`/`authenticated`/`service_role` conforme a estratégia aprovada, nos owners `postgres` e `supabase_admin`, e exigir grants explícitos nas próximas migrations.

**Pré-condições:** confirmar que o Supabase aceita os dois owners no ambiente remoto e que nenhuma função futura legítima depende de grant implícito.

## Lote 1 — branding/domínio e sessão — criado localmente, em revisão

**Arquivos criados:**

- `supabase/migrations/20261124100000_lote1_branding_resolvers_grants.sql`
- `supabase/migrations/20261124100100_lote1_sessao_authenticated.sql`
- `supabase/migrations/20261124100200_lote1_split_public_auth_resolvers.sql`

**Objetivo:**

- manter `app_resolver_entidade_por_dominio(text)` e `app_resolver_entidade_por_id(uuid)` como `DEFINER` pré-login somente para `anon`, com retorno mínimo;
- criar `app_resolver_entidade_por_dominio_auth(text)` e `app_resolver_entidade_por_id_auth(uuid)` como `INVOKER` somente para `authenticated`, preservando `produtos[]` sob RLS;
- fixar `search_path` dos resolvers públicos;
- restringir grants dos resolvers públicos e autenticados, sem `service_role`;
- manter `app_get_minha_sessao` e `nxt_get_user_session_v1` como `INVOKER` somente para `authenticated`, com identidade baseada em `auth.uid()`.

**Não inclui:** alteração de roteamento, gate de produto, store ou páginas.

## Próximo lote — bloqueado

Os itens de sessão foram incorporados ao Lote 1 e não serão repetidos em outra migration. Nenhum novo lote será criado nesta rodada. O próximo escopo — identidade/onboarding, verificação pré-login e demais RPCs por domínio — depende de nova revisão e autorização explícita.

## Lote 3 — helpers e RLS de identidade

**Arquivo previsto:** `YYYYMMDDHHMMSS_helpers_rls_onboarding_invoker.sql`

**Objetivo:** criar helpers `STABLE`/`SECURITY INVOKER` para:

- identificar o usuário autenticado;
- validar vínculo de email/`auth.uid()`;
- validar membro/admin da entidade;
- permitir somente as escritas de onboarding necessárias.

**Dependências:** contrato de `nxt_upsert_user_expandido`, vínculo de conta e autoatribuição de papel precisam ser aprovados antes.

## Lote 4 — onboarding e identidade

**Arquivo previsto:** `YYYYMMDDHHMMSS_converter_rpcs_identidade_para_invoker.sql`

**Candidatas:**

- `nxt_upsert_user_expandido`;
- `aca_find_or_create_user_expandido`;
- `aca_vincular_auth_user`;
- `aca_atribuir_papel_auth`;
- `aca_completar_cadastro_docente`;
- `aca_criar_docente_completo`.

**Objetivo:** substituir autoridade derivada de parâmetros do cliente por `auth.uid()` + token/email/entidade validados, mudar para `INVOKER`, restringir grants e ajustar policies.

**Observação:** esse lote não será criado enquanto o fluxo de onboarding não estiver especificado e testável. Uma simples troca de `DEFINER` por `INVOKER` é rejeitada.

## Lote 5 — verificação pré-login

**Arquivo previsto:** `YYYYMMDDHHMMSS_revisar_rpcs_verificacao_pre_login.sql`

**Candidatas:**

- `auth_verificar_email`;
- `aca_gerar_codigo_verificacao`;
- `aca_verificar_codigo`.

**Objetivo:** reduzir enumeração e acesso por UUID arbitrário, revisar se cada função precisa existir como RPC pública e, quando possível, mover para fluxo autenticado/invoker. Qualquer `DEFINER` restante deverá ter justificativa específica, retorno mínimo e grant explícito.

## Lote 6 — revogação de `service_role` por domínio

**Arquivos previstos:**

- `YYYYMMDDHHMMSS_restringir_grants_rpc_academico.sql`;
- `YYYYMMDDHHMMSS_restringir_grants_rpc_lms.sql`;
- `YYYYMMDDHHMMSS_restringir_grants_rpc_comercial.sql`;
- `YYYYMMDDHHMMSS_restringir_grants_rpc_publicas.sql`.

**Objetivo:** remover `service_role` e grants públicos indevidos das funções já existentes, depois de cruzar cada RPC com chamadas no BFF, Edge Functions e políticas de tabela.

**Regra:** funções de leitura/escrita de aluno, usuário ou entidade não terão `service_role` sem exceção formal. RPCs públicas ficam limitadas ao contrato público e retorno mínimo.

## Lote 7 — machine-to-machine pendente

**Arquivo previsto:** somente após decisão sobre o Stripe.

**Alvo:** `aca_criar_matricula` e qualquer outra função usada por `supabase/functions/stripe-webhook`.

**Bloqueio atual:** o webhook usa segredo do Supabase e chama uma RPC de matrícula sem sessão de usuário. Revogar o grant antes de desenhar autenticação específica pode interromper matrículas pagas. Esse lote não pode ser incluído silenciosamente no lote autenticado.

## 8. Validação antes de qualquer push

Antes de o usuário autorizar aplicação remota, cada lote deverá passar por:

1. `supabase db lint`/validação local;
2. `git diff --check`;
3. inspeção de `pg_proc`/`has_function_privilege` em ambiente local;
4. testes de RPC nos papéis `anon`, `authenticated` e, apenas quando aprovado, machine-to-machine;
5. revisão do SQL pelo agente principal;
6. relatório final com migrations locais, sem `db push` automático.

