# Revisão do Lote 1 local — hardening de `search_path`

**Data:** 2026-11-25  
**Status:** draft local entregue para revisão. Não aplicado no Supabase.  
**Migration:** [`20261125100000_lote1_hardening_search_path_compat.sql`](../../../../supabase/migrations/20261125100000_lote1_hardening_search_path_compat.sql)

## 1. Escopo executado

Foi criado somente um lote de hardening compatível para funções `SECURITY DEFINER` já existentes. A migration contém exclusivamente:

```sql
ALTER FUNCTION ... SET search_path = public, pg_temp;
```

Não houve:

- `CREATE OR REPLACE FUNCTION`;
- `DROP FUNCTION` ou `DROP TABLE`;
- alteração de `SECURITY INVOKER`/`SECURITY DEFINER`;
- `GRANT` ou `REVOKE`;
- alteração de nome, assinatura, overload, retorno ou corpo;
- alteração nas migrations `20261124100000`, `20261124100100` ou `20261124100200`;
- acesso ou escrita remota;
- commit ou push.

O objetivo é adicionar `pg_temp` depois de `public` em funções cujo corpo local já usa referências de objetos qualificadas e cujo contrato foi cruzado com os artefatos 10/11. Como `public` permanece antes de `pg_temp`, o hardening não muda a resolução dos objetos públicos existentes.

## 2. Evidências e limites

Fontes utilizadas:

- `10-inventario-acl-remoto-20261122.md`: 45 assinaturas remotas `DEFINER`, OIDs, security e ACL;
- `11-correspondencia-assinaturas-callers.md`: correspondência remota/local e callers;
- `12-matriz-rls-helpers-excecoes.md`;
- `13-evidencias-rls-remotas-20261123.md`;
- definições locais nas migrations indicadas em cada linha.

O artefato 10 não contém `pg_proc.proconfig`. Portanto, este lote não afirma que o `search_path` remoto atual seja igual ao local. A aplicação remota continua condicionada a uma consulta read-only de `proconfig` e à confirmação de consumidores externos.

## 3. Assinaturas incluídas — 19

Todas as linhas abaixo preservam o `SECURITY DEFINER`, grants e retorno atuais. A mudança proposta é somente o `search_path`.

| Assinatura exata | Evidência local do corpo | Caller/contrato conhecido | Motivo da inclusão | Risco residual |
|---|---|---|---|---|
| `public.auth_verificar_email(text)` | `20260713100035_fix_auth_flows.sql`; usa `public.user_expandido` e `auth.users` qualificados; retorno `jsonb` | `auth/verificar-email.get.ts`; `public/verificar-inscricoes.get.ts` | Exceção pré-login existente; `public, pg_temp` preserva as referências qualificadas | Enumeração de email e retorno precisam de lote próprio; nenhum ACL foi alterado |
| `public.aca_gerar_codigo_verificacao(uuid, integer)` | `20260713100017_fix_rpc_codigo_definer.sql`; atualiza `public.user_expandido`; retorno `jsonb` | `auth/enviar-codigo.post.ts`; `docentes/gerar-codigo.post.ts` | Corpo e assinatura locais confirmados; apenas path | Desafio, rate limit e identidade ainda precisam de revisão |
| `public.aca_verificar_codigo(uuid, text)` | `20260713100019_fix_remove_email_verificado.sql`; lê/atualiza `public.user_expandido`; retorno `jsonb` | `auth/criar-conta.post.ts`; `docentes/verificar-codigo.post.ts` | Corpo final local confirmado e referências qualificadas | Vínculo do desafio e anti-replay permanecem pendentes |
| `public.aca_get_areas_publicas(uuid)` | `20260827130000_fix_aca_get_areas_publicas_orderby.sql`; lê `public.aca_area`; retorno `jsonb` | `public/areas.get.ts` | Leitura pública com contrato local disponível | Escopo público e campos retornados precisam de teste |
| `public.aca_get_docentes(uuid, text, integer, integer)` | `20260713100023_add_tem_conta_to_docentes.sql`; tabelas `public.*`; retorno `jsonb` | `atribuicao/index.ts`; `docentes/docentes.get.ts` | Assinatura remota e corpo local correspondem | A função ainda atravessa RLS por `DEFINER`; não foi convertida |
| `public.aca_get_docentes_por_entidade(uuid, text)` | `20260724000010_fix_rpc_docentes_double_drop.sql`; tabelas `public.*`; retorno `jsonb` | `atribuicao/index.ts` | Overload remoto exato confirmado; path atual `public` | Overload local histórico com terceiro argumento não foi alterado |
| `public.aca_get_editais_publicos(uuid)` | `20260713100038_fix_public_editais_add_id_form_config.sql`; lê `public.aca_edital_docente`; retorno `jsonb` | `public/editais-docentes.get.ts`; `public/inscrever-edital.post.ts` | Contrato público local confirmado; somente path | Contrato público e exposição de configuração exigem regressão |
| `public.aca_get_form_config_completo(uuid, uuid, uuid)` | `20260507152000_aca_form_engine_infrastructure.sql`; tabelas `public.*`; retorno `jsonb` | `form/config.get.ts`; `matriculas/detalhes.get.ts`; `processos/detalhes.get.ts` | Overload curto local confirmado | Não houve conversão para `INVOKER`; RLS/formulários continuam pendentes |
| `public.aca_get_form_config_completo(uuid, uuid, uuid, text, text)` | `20260507160000_aca_get_form_config_completo_filters.sql`; tabelas `public.*`; retorno `jsonb` | mesmos endpoints do overload curto | Overload longo local confirmado | Tipos/contrato compartilhado preservados |
| `public.aca_get_modulos_componentes_por_programa(uuid, uuid)` | `20260724000014_fix_rpc_modulos_componentes_definer_v2.sql`; tabelas `public.*`; retorno `jsonb` | `atribuicao/programa.get.ts` | Corpo local qualificado e assinatura exata | Necessidade de bypass de RLS ainda precisa de decisão |
| `public.aca_get_programas_publicos(uuid)` | `20260709000000_fix_programas_publicos_add_fields.sql`; tabelas `public.*`; retorno `jsonb` | `public/programas.get.ts` | Leitura pública com corpo final local disponível | Campos públicos e escopo por entidade precisam de teste |
| `public.aca_inscrever_edital_publico(uuid, uuid, jsonb)` | `20260713100030_rpc_inscrever_edital_publico.sql`; inserts em tabelas `public.*`; retorno `jsonb` | `public/inscrever-edital.post.ts` / histórico local | Overload remoto preservado separadamente | É escrita pública; validações de edital, entidade e abuso permanecem pendentes |
| `public.aca_inscrever_edital_publico(uuid, uuid, text, text, jsonb)` | `20260713100041_add_cpf_duplicate_check.sql`; tabelas `public.*`; retorno `jsonb` | `public/inscrever-edital.post.ts` | Overload remoto e corpo final local confirmados | CPF, identidade e rate limit não foram alterados |
| `public.aca_inscrever_edital_publico(uuid, uuid, text, text, jsonb, uuid)` | `20260713100042_add_criado_por_inscricao.sql`; tabelas `public.*`; retorno `jsonb` | `public/inscrever-edital.post.ts` | Overload com `p_criado_por` preservado | `p_criado_por` continua sendo contrato legado; não foi validado nesta migration |
| `public.aca_inserir_proposta_publica(uuid, text, text, text, text, uuid, uuid)` | `20260713100012_public_rpc_security_definer.sql`; insert em `public.aca_docente_proposta`; retorno `jsonb` | `docentes/curriculos.post.ts`; `public/enviar-curriculo.post.ts` | Exceção pública existente com corpo local | Validação edital/entidade e abuso permanecem fora deste lote |
| `public.aca_verificar_inscricoes_lote(uuid[])` | `20260622130000_rpc_verificar_inscricoes_lote.sql`; lê `public.user_expandido` e `public.aca_processo_seletivo_inscricoes`; retorno `jsonb` | `form/inscricoes-lote.post.ts` | Corpo local e assinatura remota confirmados | Identidade é derivada no corpo, mas a função continua `DEFINER` |
| `public.com_get_oferta_por_slug(text, uuid)` | `20260704030000_com_get_oferta_por_slug_v2.sql`; tabelas `public.*`; retorno `jsonb` | `public/ofertas/[slug].get.ts` | Contrato remoto final e corpo local disponíveis | Campos públicos e entidade precisam de regressão |
| `public.com_get_ofertas_publicas(uuid, uuid)` | `20260704010000_fix_ofertas_publicas_again.sql`; tabelas `public.*`; retorno `jsonb` | `public/ofertas.get.ts` | Contrato remoto final e corpo local disponíveis | Oferta pública permanece `DEFINER` até revisão própria |
| `public.frm_get_form_config(uuid, uuid, uuid, public.tipo_processo, public.tipo_candidatura, text)` | `20260713100040_fix_frm_get_form_config_definer.sql`; tabelas `public.*`; retorno `jsonb` | `formularios/form_config.get.ts` | Overload longo exato confirmado; tipos foram qualificados na assinatura da instrução | O overload curto `INVOKER` não foi alterado |

## 4. Assinaturas excluídas — 26

As exclusões são intencionais. Nenhuma foi convertida, removida ou teve ACL alterada.

### 4.1 Já possuem `public, pg_temp` localmente — sem alteração necessária

| Assinatura exata | Evidência | Motivo da exclusão |
|---|---|---|
| `public.aca_get_calendario_ciclo_publico(uuid)` | `20260827165500_fix_user_expandido_nome_completo.sql` | O corpo local já declara `SET search_path = public, pg_temp`; repetir não agrega hardening |
| `public.aca_get_calendario_docente_publico(uuid)` | mesma migration | Já está no path alvo |
| `public.aca_get_calendario_programa(uuid, uuid)` | `20260827173000_update_rpc_calendario_auto_componente.sql` | Já está no path alvo |

### 4.2 `search_path` atual não é equivalente a `public`

| Assinatura exata | Evidência | Motivo da exclusão |
|---|---|---|
| `public.aca_criar_inscricao(uuid, public.tipo_processo, public.tipo_candidatura)` | `20260616120000_rpc_inscricao_seletivo.sql`, `SET search_path = ''` | Trocar path vazio por `public, pg_temp` muda deliberadamente o ambiente de resolução; exige revisão própria, não hardening automático |
| `public.aca_verificar_inscricao(uuid, public.tipo_processo, public.tipo_candidatura)` | mesma migration, `SET search_path = ''` | Mesmo bloqueio; a função foi preservada |
| `public.nxt_upsert_user_expandido(uuid, text, text, text, uuid, uuid, text)` | `20261006120000_auth_cadastro_rpc.sql`, `SET search_path = public, auth` | O fluxo de onboarding usa `auth`; retirar esse schema do path sem revisão específica não é autorizado |

### 4.3 Corpo/contrato de identidade ou autorização exige revisão própria

| Assinatura exata | Evidência local | Motivo da exclusão |
|---|---|---|
| `public.aca_atribuir_papel_auth(uuid, uuid)` | `20260713100018_rpc_vincular_conta.sql` | Alteração sensível de papel; contrato de autoatribuição/admin ainda não fechado |
| `public.aca_completar_cadastro_docente(uuid, text, jsonb, uuid)` | `20260713100020_fix_user_entidade_user.sql` | Fluxo de convite e `user_expandido.id` recebido exigem validação própria |
| `public.aca_criar_docente_completo(uuid, text, text, jsonb, uuid)` | `20260713100006_rpc_aca_criar_docente_completo.sql` | Escrita de identidade/docente e auditoria do criador ainda pendentes |
| `public.aca_criar_docente_completo(uuid, text, text, jsonb, integer, uuid)` | `20260713100024_fix_entidade_cadastro_manual.sql` | Overload de escrita; preservado para não misturar revisão de contrato |
| `public.aca_find_or_create_user_expandido(text, text)` | `20260713100036_rpc_find_or_create_user_expandido.sql` | Busca/criação por email pode enumerar ou reassociar identidade |
| `public.aca_update_user_sys_fields(uuid, text, text)` | `20260507155600_aca_update_user_sys_fields.sql` | Campo e usuário vêm do body; precisa provar autoria por `auth.uid()` |
| `public.aca_validar_form_obrigatorio(uuid, uuid, uuid, text, text, uuid)` | `20260622120000_rpc_validar_form_obrigatorio.sql` | Usa `user_expandido.id` recebido e toca `aca_resposta_form`, cuja policy ampla exige revisão |
| `public.aca_vincular_auth_user(uuid, uuid)` | `20260713100018_rpc_vincular_conta.sql` | Troca de `auth_id` é operação de alto impacto; não aplicar hardening junto com o redesign |

### 4.4 Resolver compartilhado, CRM, Auth Hook ou consumidor externo não confirmado

| Assinatura exata | Evidência/caller | Motivo da exclusão |
|---|---|---|
| `public.app_resolver_entidade_por_dominio(text)` | migrations `20260823100000` e lote 1; BFF local, CRM/financeiro não confirmados | Contrato JSON tem versões conflitantes e as migrations 100000/100200 estão fora do escopo de alteração |
| `public.app_resolver_entidade_por_id(uuid)` | migrations `20260823100000` e lote 1; BFF local, consumidores externos não confirmados | Mesmo motivo; não misturar path com revisão do contrato público |
| `public.com_verificar_elegibilidade(text, text)` | migration local histórica; nenhum caller local | Consumidor externo e contrato não confirmados; risco de enumeração |
| `public.get_leads_entidade(uuid)` | somente definição remota/histórica no inventário | Sem corpo local atual; pode ser CRM |
| `public.get_mensagens_leads_entidade(uuid)` | somente definição remota/histórica no inventário | Sem corpo local atual; dado potencialmente sensível do CRM |
| `public.get_noticia_completa(uuid)` | somente definição remota/histórica no inventário | Sem corpo local atual; consumidor externo desconhecido |
| `public.get_noticias_entidade(uuid)` | somente definição remota/histórica no inventário | Sem corpo local atual; consumidor externo desconhecido |
| `public.get_noticias_entidade_home(uuid)` | somente definição remota/histórica no inventário | Sem corpo local atual; consumidor externo desconhecido |
| `public.jwt_custom_claims(jsonb)` | Auth Hook; não há corpo local atual no escopo | Exceção de plataforma; exige migration e validação próprias |
| `public.salvar_lead_mensagem(text, text, text, text, uuid)` | somente definição remota/histórica; nenhum caller local | Formulário público possivelmente usado pelo CRM; sem corpo local atual |
| `public.upsert_noticia(uuid, text, text, boolean, uuid)` | somente definição remota/histórica; nenhum caller local | Escrita administrativa potencialmente usada pelo CRM |
| `public.upsert_status_noticia(uuid, boolean, uuid)` | somente definição remota/histórica; nenhum caller local | Escrita administrativa potencialmente usada pelo CRM |

## 5. Revisão de compatibilidade

O lote não altera o que os consumidores conseguem chamar. Em particular:

- não revoga `anon`, `authenticated`, `service_role` ou `PUBLIC`;
- não modifica o retorno mínimo/expandido dos resolvers;
- não modifica a guarda de sessão de `nxt_get_user_session_v1`;
- não cria variante nem troca caller;
- não remove overload histórico;
- não muda `SECURITY DEFINER` para `INVOKER`;
- não altera RLS, helper, policy ou identidade.

O risco residual é exclusivamente o de a definição remota ter dependência não capturada pelo corpo local ou de `proconfig` remoto diferente. Por isso a aplicação remota exige, antes, consulta read-only de `pg_proc.proconfig`, confirmação de assinatura e smoke test por consumidor.

## 6. Validações executadas

- `git diff --check`: aprovado;
- 45 linhas `DEFINER` do artefato 10 conferidas;
- 19 assinaturas incluídas conferidas por nome e tipos contra o artefato 10;
- corpos locais e migrations indicadas conferidos;
- overloads de `aca_get_form_config_completo` e `aca_inscrever_edital_publico` mantidos separadamente;
- funções já com `public, pg_temp` excluídas do SQL;
- funções com `search_path = ''` ou `public, auth` excluídas do SQL;
- nenhuma operação remota executada;
- nenhum código nem migration anterior alterado;
- nenhum commit ou push executado.

## 7. Próximo passo após revisão

1. Revisar a migration somente localmente.
2. Fazer uma consulta remota read-only de `proconfig` e existência das 19 assinaturas.
3. Confirmar que CRM e financeiro familiar não dependem de comportamento diferente nessas funções.
4. Executar validação SQL em ambiente local/branch, sem `db push` no projeto compartilhado.
5. Só depois decidir se o lote pode ser aplicado remotamente.
