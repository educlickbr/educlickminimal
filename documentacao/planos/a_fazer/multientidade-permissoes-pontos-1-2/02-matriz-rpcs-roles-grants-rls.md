# Matriz de RPCs, papéis, grants e RLS

Esta matriz registra o estado remoto observado em 2026-11-22 e a direção proposta. “Não decidido” significa que a troca exige validação adicional antes de qualquer migration.

## 1. Matriz principal

| RPC / grupo | Segurança atual | Execução atual observada | Dados/operação | Papel de chamada observado | Direção proposta |
|---|---|---|---|---|---|
| `app_get_minha_sessao(uuid)` | `INVOKER` | `PUBLIC`, `anon`, `authenticated`, `service_role` | sessão, entidade, papéis, permissões | autenticado em `/api/me` | `INVOKER`; revogar `PUBLIC`, `anon`, `service_role`; conceder somente `authenticated`; manter `auth.uid()` e RLS. |
| `nxt_get_user_session_v1(uuid)` | `INVOKER` | `PUBLIC`, `anon`, `authenticated`, `service_role` | perfil do usuário e entidades/produtos | autenticado em `/api/me` | `INVOKER`; somente `authenticated`; validar `p_auth_id = auth.uid()` ou derivar o ID da sessão. |
| `app_resolver_entidade_por_dominio(text)` | `DEFINER` | ACL `PUBLIC` + `service_role` na prática | domínio, branding e produtos | público e autenticado via BFF | Única exceção possível: `DEFINER` com retorno mínimo, `search_path` fixo e grant explícito a `anon`/`authenticated`; sem `PUBLIC` e sem `service_role`. Alternativa: `INVOKER` + catálogo público seguro. |
| `app_resolver_entidade_por_id(uuid)` | `DEFINER` | ACL `PUBLIC` na prática | branding e produtos por UUID | endpoint público e fallback local | Não manter BFF-only falso. Escolher resolver público mínimo com validação ou remover a chamada pública; sem `PUBLIC`/`service_role` por padrão. |
| `nxt_upsert_user_expandido(...)` | `DEFINER` | `anon`, `authenticated`, `service_role` e ACL ampla | cria/atualiza usuário, papel e entidade | onboarding | Migrar para `INVOKER` autenticado quando o fluxo for pós-signup; retirar papel/entidade arbitrários do payload ou validar contra `auth.uid()`/domínio; revisar policies/helpers. |
| `aca_find_or_create_user_expandido(...)` | `DEFINER` | `anon`, `authenticated`, `service_role` e ACL ampla | busca/cria `user_expandido` | onboarding | `INVOKER` autenticado, com identidade derivada de `auth.uid()`; não permitir busca arbitrária por email. Se ainda houver etapa anônima, criar fluxo público mínimo separado e temporário, com retorno sem dados sensíveis. |
| `aca_vincular_auth_user(...)` | `DEFINER` | `anon`, `authenticated`, `service_role` e ACL ampla | atualiza vínculo `id_user` | pós-signup | `INVOKER`; ignorar `p_id_user` em favor de `auth.uid()`; permitir somente registro cujo email/convite corresponda à sessão; helper/policy de UPDATE restrita. |
| `aca_atribuir_papel_auth(...)` | `DEFINER` | `anon`, `authenticated`, `service_role` e ACL ampla | insere papel para usuário | pós-signup | Não expor atribuição arbitrária. Separar autoatribuição limitada (`aca_candidato`, se aprovada) de administração; `INVOKER` e policies por entidade. |
| `aca_completar_cadastro_docente(...)` | `DEFINER` | `authenticated`, `service_role` e ACL ampla | usuário, respostas e docente | convite de docente | `INVOKER` somente após autenticação e token; validar `auth.uid()`/email do convite e policies de cada tabela. |
| `aca_criar_docente_completo(...)` | `DEFINER` | `authenticated`, `service_role` e ACL ampla | docente, respostas e papel | administração | `INVOKER`; permitir apenas admin da entidade via helper/RLS; não aceitar `p_criado_por` arbitrário como autoridade. |
| `aca_gerar_codigo_verificacao(...)` | `DEFINER` | `anon`, `authenticated`, `service_role` e ACL ampla | hash/código em `user_expandido` | onboarding | Não converter mecanicamente. Redesenhar para identidade derivada da sessão ou endpoint/Auth flow dedicado; nunca expor código a um chamador não autorizado. |
| `aca_verificar_codigo(...)` | `DEFINER` | `anon`, `authenticated`, `service_role` e ACL ampla | hash/tentativas em `user_expandido` | pré-login | Redesenhar com retorno mínimo e vínculo ao email/token do fluxo; evitar acesso por UUID arbitrário. `DEFINER` não fica aprovado automaticamente. |
| `auth_verificar_email(text)` | `DEFINER` | `anon`, `authenticated`, `service_role` e ACL ampla | existência em `user_expandido`/`auth.users` | pré-login | Auditar enumeração de contas. Preferir fluxo Auth/BFF sem RPC privilegiada; se permanecer, limitar retorno e grant público explícito. |
| `frm_get_form_config(...)` (6 args) | `DEFINER` | ACL ampla; `authenticated` efetivo | configuração de formulário | candidato/onboarding | `INVOKER` se a policy de leitura for ajustada ao escopo público; caso contrário, isolar catálogo público mínimo. Não conceder `service_role` por default. |
| `aca_get_*_publicos`, `com_get_*_publicas`, calendários públicos | vários `DEFINER` | geralmente `anon`/`authenticated`/`service_role` por ACLs | catálogo e dados explicitamente públicos | páginas públicas | Cada RPC deve ser auditada individualmente; manter `DEFINER` somente se RLS realmente impedir o acesso público e o retorno for mínimo; grants apenas `anon`/`authenticated` necessários. |
| RPCs acadêmicas/LMS/comerciais de usuário | em geral `INVOKER` | `service_role` e papéis públicos por privilégios padrão | dados de alunos, usuários e entidades | BFF autenticado | `INVOKER`; `authenticated` somente, salvo catálogo público documentado; revogar `service_role` em lotes após mapear chamadas. |
| `aca_criar_matricula(...)` chamado pelo Stripe | `INVOKER` no código atual | `service_role` efetivo | escrita de matrícula pós-pagamento | Edge Function machine-to-machine | Dependência pendente: não revogar até definir autenticação específica do webhook ou uma rotina machine-only revisada. Não é exceção para liberar RPC a usuários. |
| `jwt_custom_claims(jsonb)` | `DEFINER` | `service_role`/`supabase_auth_admin` | hook de emissão de JWT | Auth Hook | Manter; é integração interna do Auth, não RPC de usuário. |

## 2. Matriz de tabelas/RLS

| Tabela | RLS | SELECT atual | Escrita atual | Dependência para `INVOKER` |
|---|---|---|---|---|
| `user_entidades` | sim | `anon`/`authenticated`, `USING (true)` | `admin` global | Resolver invoker público teria acesso a todas as colunas; precisa de view/retorno mínimo ou exceção `DEFINER`. |
| `user_expandido` | sim | próprio `auth.uid()` | `admin` global | Onboarding invoker precisa de policy/helper de inserção/atualização do próprio usuário. |
| `user_entidade_user` | sim | próprios vínculos | `admin` global | Provisionamento invoker precisa de policy restrita para o vínculo que corresponde à sessão/convite. |
| `user_papeis` | sim | `authenticated` | sem escrita de usuário | Leitura dos nomes funciona para sessão autenticada. |
| `user_papeis_auth` | sim | próprio papel | `admin` global | Autoatribuição não pode ser um INSERT genérico; requer helper/policy por operação. |
| `app_permissoes` | sim | policy aplicada a `public`, condição `auth.role()='authenticated'` | nenhuma policy | Deve ser expressa como `TO authenticated` para clareza; sessão invoker autenticada consegue ler. |
| `entidade_produto` | sim | membros da entidade | não inventariado neste pacote | Resolver autenticado pode ler produtos da entidade; anônimo não. |
| `produto` | sim | todos autenticados | não inventariado neste pacote | Sessão autenticada consegue resolver catálogo. |

## 3. Papéis e privilégios

| Papel | Uso legítimo no escopo | Não deve receber |
|---|---|---|
| `anon` | resolução pública mínima de domínio/branding e RPCs de catálogo/inscrição explicitamente públicas | sessão do usuário, perfil, papéis, alunos, entidades completas ou escrita administrativa |
| `authenticated` | sessão própria, dados permitidos pela RLS, onboarding pós-signup e operações de usuário | leitura/escrita de outros usuários sem policy; atribuição arbitrária de papel |
| `service_role` | operação interna explicitamente necessária, após revisão; atualmente também Auth Hook e Stripe | acesso herdado a todas as RPCs por default; uso como substituto de RLS |
| `supabase_auth_admin` | Auth Hook `jwt_custom_claims` | RPCs de aplicação |

## 4. Observação sobre ACL

O ACL `=X` representa execução para `PUBLIC`. Por isso, `REVOKE ... FROM anon` e `REVOKE ... FROM authenticated` não basta: é necessário revogar também de `PUBLIC` e, para o objetivo deste trabalho, de `service_role`, depois concedendo somente os papéis necessários.

