# Inventário verificável — pontos 1 e 2

**Data do inventário:** 2026-11-22  
**Projeto:** `educlickminimal` / Supabase `uipgyvlmcvvvadguyjsa`  
**Escopo:** somente segurança de RPCs, sessão, resolução pública de domínio/branding, grants, RLS e chamadas.

## 1. Fontes consultadas

Documentação e instruções:

- `.agents/skills/padrao-rpc-supabase/SKILL.md`
- `documentacao/planos/a_fazer/plano-multientidade-permissoes.md`
- `documentacao/arquitetura/permissoes.md`
- `documentacao/arquitetura/banco_de_dados.md`
- `documentacao/arquitetura/servidor_ssr_bff.md`
- `documentacao/arquitetura/front_end.md`
- `documentacao/arquitetura/briefing_do_sistema.md`
- `documentacao/arquitetura/plano-tema-claro-escuro.md`

Código e migrations diretamente relacionados:

- `front_end/server/api/me.ts`
- `front_end/server/api/entidade/dominio.get.ts`
- `front_end/server/api/auth/*.ts`
- `supabase/migrations/20260821110000_multientidade_rpc_sessao.sql`
- `supabase/migrations/20260821120000_multientidade_gate_produto.sql`
- `supabase/migrations/20260823100000_rpc_entidade_definer.sql`
- `supabase/migrations/20260823080000_entidades_leitura_publica.sql`
- migrations de autenticação/onboarding e correções de segurança entre `20260318` e `20261006`.

O snapshot remoto somente leitura já coletado em 2026-11-22 veio de `pg_proc`, `pg_default_acl`, `pg_policies` e catálogo de tabelas/colunas. Nesta revisão não foi feita nova consulta MCP: o servidor `mcp__supabase` não está disponível no contexto atual. Por isso, qualquer `proacl` por função que não esteja explicitamente preservado no snapshot anterior permanece marcado como bloqueio, nunca como inferência.

## 2. Estado estrutural remoto

Consulta remota ao catálogo em 2026-11-22:

| Indicador | Quantidade | Interpretação |
|---|---:|---|
| Funções públicas | 228 | Todas devem ter escopo explícito antes de uma limpeza ampla de grants. |
| `SECURITY INVOKER` | 183 | É o padrão predominante, mas não significa que o grant esteja restrito. |
| `SECURITY DEFINER` | 45 | Há mais funções `DEFINER` do que as exceções atualmente justificadas pelo padrão do projeto. |
| Com `EXECUTE` efetivo para `service_role` | 228 | O papel privilegiado consegue executar todas as funções atuais. |
| Com `EXECUTE` efetivo para `authenticated` | 227 | O catálogo atual também é muito permissivo. |
| Com `EXECUTE` efetivo para `anon` | 227 | Há exposição ampla; parte vem de `PUBLIC`/privilégios padrão. |

Os privilégios padrão de funções no schema `public`, para os owners `postgres` e `supabase_admin`, incluem `EXECUTE` para `anon`, `authenticated` e `service_role`. Portanto, uma correção apenas nas funções novas não resolve o problema histórico.

## 3. RPCs de sessão e domínio

### 3.1 `app_get_minha_sessao(uuid)`

- Migration de origem: `20260821110000_multientidade_rpc_sessao.sql`, linhas 75–238.
- Segurança: `SECURITY INVOKER`.
- Fonte de identidade: `auth.uid()`.
- Valida vínculo em `user_entidade_user` + `user_expandido`.
- Resolve papel em `user_papeis_auth` por entidade/global.
- Resolve permissões em `app_permissoes` com RLS e precedência.
- Retorna entidade ativa, lista de entidades, papéis e permissões.
- A migration declara grant para `authenticated` e `service_role`, mas o catálogo remoto mostra ACL com `=X` (`PUBLIC`) e execução efetiva também por `anon`.

**Conclusão:** a função está no modelo `INVOKER` correto, porém o escopo de execução não está. Deve ser exclusivamente `authenticated` depois de confirmadas as chamadas.

### 3.2 `nxt_get_user_session_v1(uuid)`

- Migration de origem/última recriação: `20260821120000_multientidade_gate_produto.sql`, linhas 80–150.
- Segurança: `SECURITY INVOKER`.
- O parâmetro `p_auth_id` é recebido pelo BFF; a função lê `user_expandido` e entidades vinculadas.
- O desenho atual depende do RLS para impedir que um usuário leia outro usuário.
- A função não impõe, no próprio corpo, `p_auth_id = auth.uid()`.
- O catálogo remoto mostra `PUBLIC`, `anon`, `authenticated` e `service_role` com execução efetiva.

**Conclusão:** além de restringir a execução a `authenticated`, é recomendável adicionar uma validação explícita de identidade ou substituir a fonte do parâmetro por `auth.uid()` em uma evolução compatível. A proteção não deve depender somente da RLS quando o papel `service_role` ainda consegue chamar a função.

### 3.3 `app_resolver_entidade_por_dominio(text)`

- Foi criada inicialmente como `INVOKER` em `20260821110000`/`20260821120000`.
- Foi recriada como `SECURITY DEFINER` em `20260823100000_rpc_entidade_definer.sql`, com `SET search_path = public`.
- A justificativa documentada é resolver domínio/branding em páginas públicas sem expor a chamada direta do client.
- A migration revoga `anon` e `authenticated`, mas não revoga `PUBLIC`.
- O ACL remoto atual contém `=X`, `postgres=X` e `service_role=X`; por herança de `PUBLIC`, `anon` e `authenticated` continuam conseguindo executar.
- A versão atual retorna também `produtos[]` quando chamada diretamente, embora o BFF público filtre o retorno antes de responder.

**Conclusão:** esta é a única candidata clara à exceção `DEFINER` por ser pré-login/domínio/branding, mas a exposição atual não é controlada. O retorno deve ser mínimo e os grants devem ser explícitos. O `service_role` não é necessário para o BFF atual.

### 3.4 `app_resolver_entidade_por_id(uuid)`

- Criada em `20260823100000_rpc_entidade_definer.sql` como `SECURITY DEFINER`.
- É usada pelo endpoint público para query string e fallback local.
- A migration só concede `service_role`; não revoga `PUBLIC`.
- O ACL remoto contém `=X` e, na prática, `anon`/`authenticated` conseguem executar.
- Aceita qualquer UUID informado pelo chamador e retorna branding e produtos ativos.

**Conclusão:** deve seguir o mesmo tratamento de mínimo retorno e grant público controlado, ou deixar de ser pública e ser substituída por uma resolução segura no BFF. O bypass de desenvolvimento não deve justificar uma RPC pública sem validação.

## 4. Divergência entre documentação e runtime

`documentacao/arquitetura/plano-tema-claro-escuro.md` e comentários de `front_end/server/api/entidade/dominio.get.ts` dizem que o BFF chama as RPCs com `service_role`. O código real importa `serverSupabaseClient(event)`.

No `@nuxtjs/supabase`, esse helper mantém o contexto do usuário e usa a chave pública configurada; não há uso de `serverSupabaseServiceRole` nesse fluxo. Assim:

- se o resolver ficar `service_role`-only, o endpoint público atual tende a falhar;
- manter um `DEFINER` controlado com grant `anon`/`authenticated` é compatível com o runtime atual; ou
- trocar o resolver para `INVOKER` exige revisar RLS e o catálogo de retorno.

Esta divergência precisa ser corrigida na proposta/migration de segurança; não é uma mudança de roteamento.

## 5. RPCs `DEFINER` que lidam com identidade ou dados de usuários

O catálogo remoto lista, entre outras, as seguintes funções `DEFINER` fora da exceção pública de domínio:

- `nxt_upsert_user_expandido(...)`: cria/atualiza `user_expandido`, `user_papeis_auth` e `user_entidade_user`; aceita `p_user_id`, papel e entidade vindos do payload.
- `aca_find_or_create_user_expandido(...)`: lê/cria `user_expandido` por email.
- `aca_vincular_auth_user(...)`: altera `user_expandido.id_user` usando dois IDs recebidos.
- `aca_atribuir_papel_auth(...)`: insere qualquer papel para qualquer usuário recebido.
- `aca_completar_cadastro_docente(...)`: cria/atualiza dados de usuário, respostas, docente e vínculo de papel.
- `aca_criar_docente_completo(...)`: grava dados de docente, respostas e papel.
- `aca_gerar_codigo_verificacao(...)` e `aca_verificar_codigo(...)`: leem/alteram hash, expiração e tentativas de verificação em `user_expandido`.
- `auth_verificar_email(...)`: consulta `user_expandido` e `auth.users` antes do login.
- `frm_get_form_config(...)` na assinatura de seis parâmetros: lê configuração de formulário para onboarding.

Essas funções não devem ser preservadas como `DEFINER` por conveniência. Antes da troca para `INVOKER`, precisam de redesign de identidade, policies ou helpers de RLS. A conversão direta quebraria operações porque as policies atuais bloqueiam inserções/atualizações de usuários comuns em várias tabelas.

## 6. Chamadas relevantes encontradas

| Origem | RPC/uso | Papel esperado | Observação |
|---|---|---|---|
| `front_end/server/api/me.ts` | `nxt_get_user_session_v1`, `app_resolver_entidade_por_dominio`, `app_get_minha_sessao` | sessão autenticada; resolver pode ser anônimo em host público | Usa `serverSupabaseClient`, não service role. |
| `front_end/server/api/entidade/dominio.get.ts` | `app_resolver_entidade_por_id` ou `app_resolver_entidade_por_dominio` | `anon`/`authenticated` pelo BFF atual | Expõe somente parte da resposta, mas a RPC pode ser chamada diretamente. |
| `front_end/server/api/auth/verificar-email.get.ts` | `auth_verificar_email` | pré-login | Consulta existência de conta; avaliar enumeração e retorno mínimo. |
| `front_end/server/api/auth/enviar-codigo.post.ts` | `aca_gerar_codigo_verificacao` | fluxo de onboarding | Hoje aceita ID de usuário no corpo e a função é `DEFINER`. |
| `front_end/server/api/auth/criar-conta.post.ts` | `aca_verificar_codigo` | pré-login | Atualiza contador/hash; exige desenho invoker/helper. |
| `front_end/server/api/auth/vincular-conta.post.ts` | `aca_find_or_create_user_expandido`, `aca_vincular_auth_user`, `aca_atribuir_papel_auth` | após signup/onboarding | Os três pontos de escrita precisam de vinculação ao `auth.uid()`. |
| `front_end/server/api/auth/cadastro.post.ts` | `nxt_upsert_user_expandido` | onboarding | Hoje pode executar como `anon` e recebe IDs/papel/entidade do payload. |
| `supabase/functions/stripe-webhook/index.ts` | `.from('com_pedido').update()` e `aca_criar_matricula` | máquina/webhook | Usa segredo do Supabase; é uma dependência machine-to-machine que não pode ser revogada sem redesign próprio. |

## 7. RLS relevante

Todas as tabelas abaixo estão com RLS habilitada e não forçada:

- `user_entidades`
- `user_expandido`
- `user_entidade_user`
- `user_papeis`
- `user_papeis_auth`
- `app_permissoes`
- `entidade_produto`
- `produto`

Policies observadas:

- `user_entidades`: SELECT público com `USING (true)`; escrita para papel global `admin`.
- `user_expandido`: SELECT somente o próprio usuário; escrita para `admin`.
- `user_entidade_user`: SELECT somente vínculos do próprio usuário; escrita para `admin`.
- `user_papeis_auth`: SELECT somente o próprio papel; escrita para `admin`.
- `user_papeis`: SELECT para autenticados.
- `app_permissoes`: SELECT com `auth.role() = 'authenticated'`; não há policies de escrita.
- `entidade_produto`: SELECT para membros da entidade.
- `produto`: SELECT para autenticados.

**Implicação:** `app_get_minha_sessao` pode funcionar como `INVOKER` autenticado porque as leituras necessárias têm policies para o usuário autenticado. Já os fluxos de onboarding não podem apenas trocar `DEFINER` por `INVOKER`: as policies atuais não permitem as escritas que eles fazem.

## 8. Riscos prioritários

| ID | Risco | Evidência | Prioridade |
|---|---|---|---|
| R1 | RPCs de sessão executáveis por `PUBLIC`/`anon`/`service_role` | ACL remoto de `app_get_minha_sessao` e `nxt_get_user_session_v1` | P0 |
| R2 | Resolver público supostamente restrito continua público por `PUBLIC` | `=X` no ACL de `app_resolver_entidade_por_dominio` e `_por_id` | P0 |
| R3 | Resolver `DEFINER` retorna mais que o necessário em chamada direta | `produtos[]` na função | P1 |
| R4 | Todos os novos RPCs herdam grants amplos | `pg_default_acl` para `postgres`/`supabase_admin` | P0 |
| R5 | RPCs de identidade alteram dados arbitrários com parâmetros do cliente | corpos de `nxt_upsert_user_expandido`, `aca_vincular_auth_user`, `aca_atribuir_papel_auth` | P0 |
| R6 | Conversão ingênua para invoker quebra onboarding | policies de `user_expandido`, `user_papeis_auth`, `user_entidade_user` | P0 |
| R7 | Revogar service role sem mapear o webhook quebra matrícula pós-pagamento | `stripe-webhook/index.ts` chama `aca_criar_matricula` | P1 |

## 9. O que ainda precisa de revisão

Este inventário continua em revisão pendente. Ainda não foram criadas migrations. A revisão deve confirmar:

1. se o resolver público deve permanecer `DEFINER` com retorno mínimo ou migrar para `INVOKER`/view;
2. se o BFF continuará usando `serverSupabaseClient` ou será alterado para um fluxo explicitamente autenticado;
3. quais RPCs machine-to-machine, especialmente o webhook Stripe, terão exceção temporária ou novo mecanismo;
4. a matriz de políticas/helpers necessária para converter onboarding e verificação para `INVOKER`.
5. a consulta catalogal read-only de todas as funções públicas, com `oid`, assinatura de identidade, resultado, `prosecdef`, `proacl` e efetividade para `service_role`, `anon`, `authenticated` e `public`; sem essa coleta não há aprovação de grants.

Os inventários função a função estão divididos nos anexos `05` a `09`. Eles usam a última definição local e os callers encontrados nos formatos de RPC disponíveis no código. A ausência de caller significa “não encontrado na varredura”, não autorização para revogar privilégio.

## 10. Catálogo remoto completo de `SECURITY DEFINER`

Para evitar que a revisão dependa de uma busca parcial, o catálogo remoto retornou estas 45 funções `DEFINER` em `public`:

```text
aca_atribuir_papel_auth
aca_completar_cadastro_docente
aca_criar_docente_completo (2 assinaturas)
aca_criar_inscricao
aca_find_or_create_user_expandido
aca_gerar_codigo_verificacao
aca_get_areas_publicas
aca_get_calendario_ciclo_publico
aca_get_calendario_docente_publico
aca_get_calendario_programa
aca_get_docentes
aca_get_docentes_por_entidade
aca_get_editais_publicos
aca_get_form_config_completo (2 assinaturas)
aca_get_modulos_componentes_por_programa
aca_get_programas_publicos
aca_inscrever_edital_publico (3 assinaturas)
aca_inserir_proposta_publica
aca_update_user_sys_fields
aca_validar_form_obrigatorio
aca_verificar_codigo
aca_verificar_inscricao
aca_verificar_inscricoes_lote
aca_vincular_auth_user
app_resolver_entidade_por_dominio
app_resolver_entidade_por_id
auth_verificar_email
com_get_oferta_por_slug
com_get_ofertas_publicas
com_verificar_elegibilidade
frm_get_form_config (assinatura de 6 parâmetros)
get_leads_entidade
get_mensagens_leads_entidade
get_noticia_completa
get_noticias_entidade
get_noticias_entidade_home
jwt_custom_claims
nxt_upsert_user_expandido
salvar_lead_mensagem
upsert_noticia
upsert_status_noticia
```

As assinaturas completas e os grants efetivos devem ser consultados novamente imediatamente antes de cada lote de migration, porque migrations posteriores podem recriar uma função ou adicionar overloads.

