# Inventário de higiene de RPCs e compatibilidade com banco compartilhado

**Data:** 2026-11-25  
**Status:** proposta documental aguardando revisão. Nenhum SQL foi criado ou aplicado nesta etapa.  
**Escopo:** item 1 — higiene de RPCs, `SECURITY DEFINER`, `search_path`, grants e compatibilidade entre EduClick, CRM e financeiro familiar.

## 1. Conclusão executiva

O banco é compartilhado por três consumidores. Portanto, a estratégia anterior de revogar `anon`, `authenticated` ou `service_role` diretamente nas assinaturas existentes não pode ser aplicada sem confirmar os consumidores externos.

As migrations locais `20261124100000`, `20261124100100` e `20261124100200` não devem ser aplicadas como estão:

| Migration | Problema de compatibilidade | Decisão proposta |
|---|---|---|
| `20261124100000_lote1_branding_resolvers_grants.sql` | Reescreve o retorno dos resolvers públicos, removendo `tipo`, `dominios`, `rota_inicial` e `produtos`; restringe os grants a `anon`. Isso pode quebrar o CRM ou o financeiro se usarem a mesma assinatura, mesmo que o BFF do EduClick esteja compatível. | **B/D:** preservar a assinatura legada e criar variante versionada mínima para o EduClick, ou obter confirmação dos consumidores antes de alterar o contrato existente. O `search_path` seguro pode ser aplicado in-place somente depois da revisão do corpo. |
| `20261124100100_lote1_sessao_authenticated.sql` | `REVOKE ALL` remove acesso efetivo de `PUBLIC`, `anon` e `service_role` em `app_get_minha_sessao`; a nova guarda de `nxt_get_user_session_v1` rejeita `p_auth_id` diferente de `auth.uid()`. Um consumidor machine-to-machine pode depender do comportamento anterior. | **C/D:** preservar a RPC compartilhada até confirmar consumidores; criar variante autenticada versionada ou adaptar callers. Não revogar `service_role` nem alterar o contrato existente nesta etapa. |
| `20261124100200_lote1_split_public_auth_resolvers.sql` | As novas funções `*_auth` são aditivas, mas a migration também repete revogações nos resolvers antigos. A variante é compatível somente se os callers do EduClick migrarem para ela e se RLS for validada. | **B:** manter a criação das variantes como desenho. Separar as revogações dos legados e só executá-las após confirmação de consumidor. |

O objetivo imediato não é apagar RPCs, overloads ou grants. É tornar o catálogo auditável e preparar mudanças graduais:

1. fixar `search_path` e qualificar nomes em `SECURITY DEFINER`, sem alterar assinatura, retorno ou autorização, quando isso for comprovadamente compatível;
2. criar variantes versionadas para contratos de segurança diferentes;
3. manter legados com depreciação documentada quando não houver caller conhecido;
4. confirmar consumidores externos antes de qualquer mudança de ACL ou de comportamento.

## 2. Fontes e limites da evidência

O cruzamento usou:

- `10-inventario-acl-remoto-20261122.md`: fotografia read-only de `pg_proc`, segurança e ACL efetivo;
- `11-correspondencia-assinaturas-callers.md`: correspondência de OID, assinatura, migration local e callers runtime;
- `12-matriz-rls-helpers-excecoes.md`: RLS, helpers, identidade e exceções;
- `13-evidencias-rls-remotas-20261123.md`: RLS/policies das tabelas críticas;
- migrations locais em `supabase/migrations`;
- callers locais em `front_end/server`, `front_end/app` e `supabase/functions`.

Limites que precisam permanecer explícitos:

- o artefato 10 registra `proacl` e `has_function_privilege`, mas não registra `pg_proc.proconfig`; portanto, a ausência de `search_path` no banco remoto não pode ser afirmada apenas a partir dele;
- quando uma migration local antiga contém `DROP FUNCTION`, isso é histórico e não autoriza repetir a operação;
- `database.types.ts` foi tratado como contrato/tipo, não como caller runtime;
- “sem caller local” significa que não foi encontrado caller no código varrido. Não significa que a função esteja sem uso no CRM, no financeiro familiar, em outro deploy, em job externo ou em integração manual;
- `service_role` efetivo é fato de ACL, não prova de necessidade funcional.

## 3. Critério de classificação

| Classe | Uso nesta proposta |
|---|---|
| **A — correção in-place compatível** | Hardening que preserva assinatura, overload, retorno, efeito funcional e conjunto de consumidores. Exemplo: `SET search_path` seguro e qualificação de nomes em função que já possui contrato confirmado. |
| **B — variante nova/versionada** | O EduClick precisa de contrato ou autorização diferente do legado. A função antiga permanece intacta; cria-se uma função nova, com nome/versão explícita, e os callers migram gradualmente. |
| **C — legado temporário com depreciação** | Não há motivo suficiente para alterar a função agora, mas ela deve ser marcada como legada, ter consumidor identificado e receber plano de substituição. Não remover nem revogar por inferência. |
| **D — confirmação de consumidor externo** | Há risco material de quebra ou não há caller local confiável. Nenhuma alteração de contrato, segurança ou ACL deve ser executada antes de confirmar CRM, financeiro familiar, jobs, Auth Hook ou integrações externas. |

Uma linha pode ter mais de uma classe. **D prevalece sobre A/B/C** quando falta confirmação do consumidor.

## 4. Fotografia ACL remota

O artefato 10 encontrou **228 funções públicas**:

- 45 `SECURITY DEFINER`;
- 228 com `service_role` efetivo;
- 225 com `service_role` explicitamente no ACL;
- 217 com `PUBLIC` no ACL;
- 227 com `anon` efetivo;
- 227 com `authenticated` efetivo.

Entre as 45 `SECURITY DEFINER`:

- 32 possuem `PUBLIC`, `anon`, `authenticated` e `service_role` no ACL;
- 8 possuem `anon`, `authenticated` e `service_role`, sem entrada explícita `PUBLIC`;
- 2 possuem os mesmos três papéis em ordem diferente no ACL;
- 1 possui `PUBLIC`, `authenticated` e `service_role`, sem `anon` explícito;
- 1 é o resolver de domínio com `PUBLIC` e `service_role` explícitos, fazendo `anon`/`authenticated` serem efetivos por `PUBLIC`;
- 1 é `jwt_custom_claims(jsonb)`, com `service_role` e `supabase_auth_admin`, sem acesso de `anon`/`authenticated`.

O fato mais importante para este item é que a ACL atual não separa automaticamente os três produtos. Uma revogação na assinatura pública é uma mudança do banco compartilhado, não uma mudança apenas do EduClick.

## 5. Resolvers de domínio, branding e sessão

### 5.1 Assinaturas e callers

| Assinatura remota exata | Security remoto | ACL relevante | Callers locais conhecidos | Contrato/retorno observado | Classificação |
|---|---|---|---|---|---|
| `public.app_resolver_entidade_por_dominio(p_dominio text)` — OID `205226` | `DEFINER` | `PUBLIC` e `service_role` no ACL; `anon`/`authenticated` efetivos | `front_end/server/api/entidade/dominio.get.ts`; `front_end/server/api/me.ts` | `jsonb` de entidade, URL, branding; versões locais também retornam tipo, domínios, rota e/ou `produtos[]` | **B/D**: variante pública mínima para o EduClick; confirmação externa antes de alterar o contrato legado |
| `public.app_resolver_entidade_por_id(p_id uuid)` — OID `205300` | `DEFINER` | `PUBLIC`, `anon`, `authenticated` e `service_role` efetivos | `dominio.get.ts`; `me.ts` | `jsonb` de entidade/branding; histórico inclui `produtos[]` e campos de roteamento | **B/D**: variante mínima versionada; não revogar o legado sem confirmação |
| `public.app_get_minha_sessao(p_id_entidade uuid)` | `INVOKER` | snapshot 10: `PUBLIC`, `anon`, `authenticated` e `service_role` efetivos | `front_end/server/api/me.ts` | sessão da entidade: pertença, admin, entidades, papéis, permissões, rota e tema | **C/D**: contrato autenticado precisa de validação de RLS; preservar acesso legado até confirmar consumidores |
| `public.nxt_get_user_session_v1(p_auth_id uuid)` — OID `185815` | `INVOKER` | `PUBLIC`, `anon`, `authenticated` e `service_role` efetivos | `front_end/server/api/me.ts` | `jsonb` com `usuario`, entidades e `produtos[]` | **C/D**: a guarda `p_auth_id = auth.uid()` é correta para o BFF autenticado, mas altera callers machine-to-machine |

### 5.2 Avaliação das três migrations locais

#### `20261124100000_lote1_branding_resolvers_grants.sql`

Pontos tecnicamente bons:

- fixa `SET search_path = public, pg_temp`;
- usa nomes `public.*` nas tabelas consultadas;
- mantém `SECURITY DEFINER` somente na resolução pré-login;
- reduz o retorno público para branding e identidade da entidade;
- não cria `service_role` como caminho de runtime do EduClick.

Pontos incompatíveis com o banco compartilhado:

- `CREATE OR REPLACE` mantém a assinatura, mas muda o contrato JSON, o que pode quebrar consumidores que leem `produtos`, `dominios`, `rota_inicial` ou `tipo`;
- `REVOKE ALL ... FROM PUBLIC/authenticated/service_role` é uma alteração de autorização da assinatura compartilhada;
- o resolver por ID continua aceitando uma identidade de entidade diretamente do caller e, como `DEFINER`, pode expor branding de qualquer entidade para quem tiver `anon` — isso pode ser intencional no fallback público, mas precisa ser contrato aprovado;
- a migration não comprova que CRM ou financeiro familiar não usam essas funções.

Decisão: **não aplicar como está**. Reaproveitar a ideia em uma variante nova/versionada, ou dividir em uma migration de hardening do corpo e outra de ACL depois da confirmação externa.

#### `20261124100100_lote1_sessao_authenticated.sql`

Pontos tecnicamente bons:

- `app_get_minha_sessao` permanece `INVOKER`;
- `nxt_get_user_session_v1` passa a consultar o `user_expandido` associado a `auth.uid()`;
- preservar `user_expandido.id` como identidade de negócio está correto;
- a guarda contra `p_auth_id` de terceiro reduz confusão entre identidade Auth e identidade canônica.

Pontos incompatíveis com o banco compartilhado:

- revogar `service_role` pode quebrar um worker legítimo de outro sistema;
- revogar `anon` pode quebrar fluxos de compatibilidade ainda não catalogados;
- alterar o comportamento de `nxt_get_user_session_v1` pode quebrar chamadas legítimas que resolvem uma sessão em nome de uma máquina, mesmo que esse uso não exista no BFF local;
- não há evidência de que todos os consumidores usem sessão de usuário e RLS da mesma forma.

Decisão: **C/D** para as assinaturas existentes. O comportamento seguro deve entrar em variante autenticada ou após matriz de consumidores. A resolução canônica continua sendo `auth.uid() -> user_expandido.id`; não se deve substituir `user_expandido.id` pelo `auth.users.id` nas tabelas de negócio.

#### `20261124100200_lote1_split_public_auth_resolvers.sql`

Pontos tecnicamente bons:

- criar `app_resolver_entidade_por_dominio_auth(text)` e `app_resolver_entidade_por_id_auth(uuid)` é uma mudança aditiva;
- as variantes autenticadas são `INVOKER` e preservam `produtos[]` sob RLS;
- separar branding público de resolução autenticada reduz a mistura de contratos.

Pontos que precisam ser refeitos antes da aplicação:

- a migration repete revogações nos resolvers legados;
- a variante por ID pode retornar branding para usuário autenticado não membro conforme as policies atuais, o que precisa ser uma decisão explícita;
- as policies remotas de `user_entidades`, `entidade_produto` e `produto` precisam ser testadas por papel e entidade;
- o código do EduClick deve migrar completamente para as variantes antes de qualquer alteração da função antiga.

Decisão: **B**, com criação aditiva preservada no desenho, mas sem revogações legadas nesta fase.

## 6. `SECURITY DEFINER` relevante — inventário completo

As assinaturas abaixo são as 45 linhas `DEFINER` do artefato 10. A coluna “caller” vem do artefato 11; quando não há caller local, isso é pendência de confirmação externa, não autorização para revogar.

### 6.1 Identidade, onboarding e sessão

| Assinatura exata | Caller local conhecido | Retorno/efeito contratual | `search_path` local observado | Risco e próximo passo | Classe |
|---|---|---|---|---|---|
| `auth_verificar_email(p_email text)` | `auth/verificar-email.get.ts`; `public/verificar-inscricoes.get.ts` | verifica existência/estado de email; deve retornar apenas status genérico | `public` | pode ser exceção pré-login, mas precisa evitar enumeração e não retornar IDs; manter `DEFINER` somente com contrato mínimo e rate limit | **B/D** |
| `aca_atribuir_papel_auth(p_id_user uuid, p_id_papel uuid)` | `auth/vincular-conta.post.ts` | grava papel em `user_papeis_auth` | `public` nas migrations históricas | aceitar apenas autoatribuição limitada ou separar operação administrativa; validar `auth.uid()`/convite antes de trocar security | **B/D** |
| `aca_completar_cadastro_docente(p_token uuid, p_nome text, p_respostas jsonb, p_id_user_expandido uuid)` | `public/completar-cadastro-docente.post.ts`; `docentes/enviar-convite.post.ts` | completa perfil, respostas e vínculo docente | `public` | manter exceção somente com token/convite vinculado; não confiar no `user_expandido.id` do body | **B/D** |
| `aca_criar_docente_completo(p_id_entidade uuid, p_nome text, p_email text, p_respostas jsonb, p_criado_por uuid)` | `docentes/cadastro-completo.post.ts` | cria docente/perfil/respostas | `public` | variante autenticada/admin por entidade; `p_criado_por` deve ser derivado ou validado | **B/D** |
| `aca_criar_docente_completo(p_id_entidade uuid, p_nome text, p_email text, p_respostas jsonb, p_valor_hora_aula integer, p_criado_por uuid)` | mesmo caller | mesma operação com valor de hora | `public` | preservar overload; não fundir nem remover | **B/D** |
| `aca_find_or_create_user_expandido(p_email text, p_nome text)` | `auth/vincular-conta.post.ts` | busca/cria identidade canônica por email | `public` | risco de enumeração e reassociação; limitar ao fluxo de vinculação comprovado | **B/D** |
| `aca_gerar_codigo_verificacao(p_id_user_expandido uuid, p_validade_minutos integer)` | `auth/enviar-codigo.post.ts`; `docentes/gerar-codigo.post.ts` | cria desafio/código de verificação | `public` | não expor código; exigir desafio, expiração, limite e vínculo; não revogar sem fechar pré-login | **B/D** |
| `aca_verificar_codigo(p_id_user_expandido uuid, p_codigo text)` | `auth/criar-conta.post.ts`; `docentes/verificar-codigo.post.ts` | verifica desafio e atualiza estado | `public` | validar tentativa, expiração e identidade; retorno mínimo | **B/D** |
| `aca_update_user_sys_fields(p_id_user_expandido uuid, p_field text, p_value text)` | `form/save.post.ts` | atualiza campos sistêmicos do usuário | `public` | alto risco: aceitar ID/campo do body pode alterar terceiro; criar contrato autenticado próprio | **B/D** |
| `aca_validar_form_obrigatorio(p_id_entidade uuid, p_area_id uuid, p_programa_id uuid, p_tipo_proc text, p_tipo_cand text, p_user_expandido_id uuid)` | `form/validar.post.ts` | valida formulário para usuário | `public` | derivar o usuário canônico de `auth.uid()`; revisar retorno e escopo por entidade | **B/D** |
| `aca_vincular_auth_user(p_id_user_expandido uuid, p_id_user uuid)` | `auth/vincular-conta.post.ts` | altera vínculo `user_expandido.id_user` | `public` | operação sensível de troca de conta; novo `auth_id` deve ser validado por sessão/convite e nunca por parâmetro isolado | **B/D** |
| `nxt_upsert_user_expandido(p_user_id uuid, p_nome text, p_sobrenome text, p_email text, p_papel_id uuid, p_id_entidade uuid, p_papel text)` | `auth/cadastro.post.ts` | cria/atualiza `user_expandido`, papel e entidade | `public, auth` | `p_user_id`, papel e entidade são autoridade excessiva no body; redesign de onboarding antes de invoker | **B/D** |

### 6.2 Leitura/inscrição pública ou semipública acadêmica

| Assinatura exata | Caller local conhecido | Retorno/efeito contratual | `search_path` local observado | Risco e próximo passo | Classe |
|---|---|---|---|---|---|
| `aca_get_areas_publicas(p_id_entidade uuid)` | `public/areas.get.ts` | catálogo público de áreas | `public` | manter público somente com retorno mínimo e escopo por entidade; hardening de path pode ser A após conferir corpo | **A/D** |
| `aca_get_calendario_ciclo_publico(p_id_ciclo uuid)` | `public/calendario/ciclo.get.ts` | calendário público | `public, pg_temp` | revisar exposição de nomes e entidade; preservar retorno se consumidor externo confirmar | **A/D** |
| `aca_get_calendario_docente_publico(p_id_docente uuid)` | `public/calendario/docente.get.ts` | calendário público docente | `public, pg_temp` | mesmo tratamento do calendário de ciclo; confirmar se é realmente público | **A/D** |
| `aca_get_calendario_programa(p_id_programa uuid, p_id_entidade uuid)` | `programas/calendario.get.ts` | calendário de programa, possivelmente com nomes de docentes | `public, pg_temp` na última migration local | não converter automaticamente; revisar retorno, entidade e caller externo | **A/D** |
| `aca_get_editais_publicos(p_id_entidade uuid)` | `public/editais-docentes.get.ts`; `public/inscrever-edital.post.ts` | editais/configuração pública | `public` | preservar contrato público; corrigir path in-place somente sem alterar retorno | **A/D** |
| `aca_get_docentes(p_id_entidade uuid, p_busca text, p_pagina integer, p_limite integer)` | `atribuicao/index.ts`; `docentes/docentes.get.ts` | lista paginada de docentes, atualmente `jsonb` | `public` | a migration local registra necessidade de `DEFINER` para atravessar RLS de `user_expandido`; confirmar campos públicos e escopo de entidade antes de manter ou versionar | **B/D** |
| `aca_get_docentes_por_entidade(p_id_entidade uuid, p_busca text)` | `atribuicao/index.ts` | lista de docentes da entidade, atualmente `jsonb` | `public` | há overload histórico local com `p_id_componente`; o remoto catalogado é somente `(uuid, text)`. Não fazer `DROP` nem substituir overload sem confirmação | **B/D** |
| `aca_get_form_config_completo(p_id_entidade uuid, p_programa_id uuid, p_area_id uuid)` | `form/config.get.ts`; `matriculas/detalhes.get.ts`; `processos/detalhes.get.ts` | configuração de formulário | `public` | dados de formulário podem ser sensíveis; versão autenticada separada se RLS não cobrir | **B/D** |
| `aca_get_form_config_completo(p_id_entidade uuid, p_programa_id uuid, p_area_id uuid, p_tipo_proc text, p_tipo_cand text)` | mesmos callers | configuração filtrada | `public` | preservar overload; não alterar o overload curto ou removê-lo | **B/D** |
| `aca_get_modulos_componentes_por_programa(p_id_programa uuid, p_id_entidade uuid)` | `atribuicao/programa.get.ts` | módulos/componentes de programa | `public, pg_temp` | avaliar se o bypass RLS é realmente necessário; criar variante autenticada se não for público | **B/D** |
| `aca_get_programas_publicos(p_id_entidade uuid)` | `public/programas.get.ts` | programas públicos | `public` | retorno público mínimo; hardening de path pode ser A, ACL/retorno exige confirmação | **A/D** |
| `aca_inscrever_edital_publico(p_id_edital uuid, p_id_entidade uuid, p_nome text, p_email text, p_respostas jsonb)` | `public/inscrever-edital.post.ts` | cria inscrição pública | `public` | manter `DEFINER` somente como exceção pública controlada, com validação edital-entidade, rate limit e retorno mínimo | **A/D** |
| `aca_inscrever_edital_publico(p_id_edital uuid, p_id_entidade uuid, p_nome text, p_email text, p_respostas jsonb, p_criado_por uuid)` | mesmo caller | overload com auditoria | `public` | preservar overload; `p_criado_por` não pode ser autoridade sem validação | **B/D** |
| `aca_inscrever_edital_publico(p_id_edital uuid, p_id_entidade uuid, p_respostas jsonb)` | mesmo caller/histórico | overload resumido | `public` | manter legado; identificar consumidor antes de qualquer alteração | **C/D** |
| `aca_inserir_proposta_publica(p_id_entidade uuid, p_nome text, p_email text, p_telefone text, p_minibio text, p_id_curriculo uuid, p_id_edital uuid)` | `docentes/curriculos.post.ts`; `public/enviar-curriculo.post.ts` | cria proposta/currículo público | `public` | validar edital-entidade e currículo; manter retorno/assinatura e apenas corrigir path após revisão | **A/D** |
| `aca_criar_inscricao(p_id_processo uuid, p_tipo_processo tipo_processo, p_tipo_candidatura tipo_candidatura)` | `form/inscricao.post.ts` | cria inscrição; retorna `TABLE` de inscrição | `public` | migration local documenta fluxo autenticado, mas a função remota é `DEFINER`; validar identidade via `user_expandido` e escopo do processo antes de trocar security | **B/D** |
| `aca_verificar_inscricao(p_id_processo uuid, p_tipo_processo tipo_processo, p_tipo_candidatura tipo_candidatura)` | `form/inscricao.get.ts` | verifica inscrição do usuário; retorna `TABLE` | `public` | deve derivar usuário de `auth.uid()` e preservar contrato; não ampliar leitura por `DEFINER` sem necessidade | **B/D** |
| `aca_verificar_inscricoes_lote(p_id_processos uuid[])` | `form/inscricoes-lote.post.ts` | verifica inscrições em lote; retorna `jsonb` | `public` | preservar lista/retorno, validar que processos pertencem ao contexto permitido e testar cardinalidade; `search_path` local existe, remoto não confirmado | **B/D** |

### 6.3 Comercial/formulários e compatibilidade de contratos

| Assinatura exata | Caller local conhecido | Retorno/efeito contratual | `search_path` local observado | Risco e próximo passo | Classe |
|---|---|---|---|---|---|
| `com_get_oferta_por_slug(p_slug text, p_id_entidade uuid)` | `public/ofertas/[slug].get.ts` | oferta pública por slug | `public` | verificar se CRM/financeiro usam o mesmo retorno; hardening de path só com contrato preservado | **A/D** |
| `com_get_ofertas_publicas(p_id_entidade uuid, p_id_area uuid)` | `public/ofertas.get.ts` | catálogo de ofertas públicas | `public` | validar campos públicos e escopo por entidade | **A/D** |
| `com_verificar_elegibilidade(p_slug text, p_email text)` | nenhum caller local encontrado | verifica elegibilidade por email/slug | `public` na migration histórica | risco de enumeração e consumidor externo; não alterar ACL/retorno antes de confirmar | **C/D** |
| `frm_get_form_config(p_id_entidade uuid, p_area_id uuid, p_programa_id uuid, p_tipo_proc tipo_processo, p_tipo_cand tipo_candidatura, p_escopo text)` | `formularios/form_config.get.ts` | configuração de formulário com escopo | `public` | existe overload `INVOKER` curto e `DEFINER` longo; não misturar nem apagar overload; criar variante se necessário | **B/D** |

### 6.4 CRM/news/leads e Auth Hook

| Assinatura exata | Caller local conhecido | Retorno/efeito contratual | `search_path` local observado | Risco e próximo passo | Classe |
|---|---|---|---|---|---|
| `get_leads_entidade(p_id_entidade uuid)` | nenhum caller local | `TABLE` de leads | definição remota antiga; path não documentado | pode ser do CRM; confirmar consumidor externo antes de qualquer ACL/body | **C/D** |
| `get_mensagens_leads_entidade(p_id_entidade uuid)` | nenhum caller local | `TABLE` de mensagens de lead | definição remota antiga; path não documentado | dado potencialmente sensível do CRM; confirmação obrigatória | **C/D** |
| `get_noticia_completa(p_id uuid)` | nenhum caller local | `SETOF public.noticias` | definição remota antiga; path não documentado | pode ser site/CRM; confirmar consumidor e retorno | **C/D** |
| `get_noticias_entidade(p_id_entidade uuid)` | nenhum caller local | `SETOF public.noticias` | definição remota antiga; path não documentado | manter até identificar consumidor; preparar depreciação | **C/D** |
| `get_noticias_entidade_home(p_id_entidade uuid)` | nenhum caller local | `SETOF public.noticias` | definição remota antiga; path não documentado | manter até identificar consumidor; preparar depreciação | **C/D** |
| `salvar_lead_mensagem(p_nome text, p_email text, p_empresa text, p_mensagem text, p_id_entidade uuid)` | nenhum caller local | `jsonb`, grava lead/mensagem público | definição remota antiga; path não documentado | é exceção legítima de formulário público, mas o CRM pode depender dela; confirmar e depois aplicar hardening sem mudar contrato | **A/D** |
| `upsert_noticia(p_id uuid, p_header text, p_noticia text, p_publicada boolean, p_id_entidade uuid)` | nenhum caller local | `uuid`, grava/atualiza notícia | definição remota antiga; path não documentado | provavelmente administrativo/CRM; não conceder nem revogar papel por inferência | **C/D** |
| `upsert_status_noticia(p_id uuid, p_publicada boolean, p_id_entidade uuid)` | nenhum caller local | `boolean`, altera publicação | definição remota antiga; path não documentado | confirmar consumidor administrativo; manter legado até migração | **C/D** |
| `jwt_custom_claims(event jsonb)` | Auth Hook, não BFF | `jsonb` com claims | artefato local/remoto não comprova path seguro | exceção de plataforma; tratar separadamente, não alterar ACL da aplicação sem confirmar configuração do Auth Hook | **A/D** |

## 7. `search_path`: o que está comprovado e o que ainda falta

### 7.1 Correções candidatas a A

Há evidência local de `SET search_path = public` ou `public, pg_temp` em várias migrations `DEFINER`. Isso não prova que a definição final remota tenha o mesmo `proconfig`, porque migrations históricas podem não ter sido aplicadas na mesma ordem no banco compartilhado.

São candidatas a correção in-place, preservando contrato:

- `aca_get_areas_publicas(uuid)`;
- `aca_get_calendario_ciclo_publico(uuid)`;
- `aca_get_calendario_docente_publico(uuid)`;
- `aca_get_programas_publicos(uuid)`;
- `aca_inscrever_edital_publico(...)`, após validar que todos os nomes do corpo estão qualificados;
- `aca_inserir_proposta_publica(...)`, após validar corpo e retorno;
- `com_get_oferta_por_slug(text, uuid)` e `com_get_ofertas_publicas(uuid, uuid)`, se o contrato público for confirmado;
- `salvar_lead_mensagem(...)`, se o CRM confirmar o contrato;
- `jwt_custom_claims(jsonb)`, em migration própria do Auth Hook, sem misturar com ACL de usuário.

Para qualquer uma dessas, a mudança A precisa cumprir simultaneamente:

1. manter nome e assinatura exatos;
2. manter overloads existentes;
3. manter tipo e forma do retorno;
4. usar `SET search_path = public, pg_temp` ou lista mínima equivalente;
5. qualificar tabelas, funções e tipos não pertencentes ao `pg_catalog`;
6. não depender de tabela temporária ou objeto resolvido pelo `search_path`;
7. não alterar grants;
8. registrar teste de regressão do caller conhecido e confirmação externa quando aplicável.

### 7.2 Funções que não devem receber apenas um patch de `search_path`

Nas funções abaixo, o problema principal não é só resolução de nomes. Há risco de autoridade no body, retorno sensível, pré-login ou compatibilidade de contrato:

- `nxt_upsert_user_expandido`;
- `aca_vincular_auth_user`;
- `aca_atribuir_papel_auth`;
- `aca_find_or_create_user_expandido`;
- `aca_gerar_codigo_verificacao`;
- `aca_verificar_codigo`;
- `aca_completar_cadastro_docente`;
- `aca_criar_docente_completo`;
- `aca_update_user_sys_fields`;
- `aca_validar_form_obrigatorio`;
- `aca_get_form_config_completo`;
- `frm_get_form_config` longo;
- `aca_get_modulos_componentes_por_programa`;
- resolvers de domínio/ID quando a proposta também muda retorno/grants.

Nessas linhas, a correção deve ser B ou C/D, não um `CREATE OR REPLACE` automático só para inserir `SET search_path`.

## 8. Grants, `anon`, `authenticated` e `service_role`

### Regra de compatibilidade

Nenhuma das seguintes operações deve ocorrer antes da matriz de consumidores:

- `REVOKE ALL` ou `REVOKE EXECUTE` da assinatura compartilhada;
- transformar uma função pública em somente `authenticated`;
- retirar `service_role` de uma função que pode ser usada por worker externo;
- mudar `SECURITY DEFINER` para `SECURITY INVOKER` na função legada;
- alterar o JSON de retorno da função existente;
- remover ou substituir overload;
- reaplicar `DROP FUNCTION` histórico.

### Separação recomendada

- **Branding pré-login:** `SECURITY DEFINER` mínimo, `anon`, retorno público pequeno e `search_path` seguro. A função legada não deve perder o contrato sem confirmação.
- **Sessão e dados autenticados do EduClick:** variante `SECURITY INVOKER`, `authenticated`, RLS e resolução `auth.uid() -> user_expandido.id`.
- **Onboarding e identidade:** não converter mecanicamente; primeiro fechar convite, desafio, troca de `auth_id`, papel e auditoria.
- **Auth Hook:** tratar `jwt_custom_claims` em fluxo separado.
- **CRM/financeiro familiar:** preservar funções e overloads até que o consumidor seja identificado e migre.

## 9. Overloads e contratos compartilhados

O inventário encontrou contratos que não podem ser tratados pelo nome da função isoladamente:

- `aca_criar_docente_completo` possui overloads com e sem `p_valor_hora_aula`;
- `aca_get_form_config_completo` possui overload curto e overload com filtros textuais;
- `aca_inscrever_edital_publico` possui três assinaturas remotas;
- `frm_get_form_config` possui uma assinatura `INVOKER` curta e uma `DEFINER` longa;
- `com_get_oferta_por_slug(text)` existe no histórico local, mas a assinatura remota catalogada é `(text, uuid)`;
- migrations antigas de `upsert_categoria_nome` registram `DROP FUNCTION` e recriações; isso não deve ser repetido no banco compartilhado;
- migrations locais antigas de `upsert_categoria_nome` e `upsert_conta_nome` usam `SECURITY DEFINER`, enquanto o artefato remoto 10 registra as assinaturas atuais como `INVOKER`; a fonte de verdade de segurança atual deve ser revalidada remotamente antes de qualquer correção;
- `20260821120000_multientidade_gate_produto.sql` contém `DROP TABLE public.user_produto`; essa operação histórica está fora da proposta atual e não deve ser repetida para o banco compartilhado.

Regra: toda migration futura deve usar a assinatura completa, incluindo tipos de argumentos, e nunca alterar um overload sem declarar a compatibilidade de cada consumidor.

## 10. RLS e helpers que condicionam a higiene

O artefato 13 confirma que a decisão de `INVOKER` depende de RLS real, não apenas do atributo da função:

- `user_expandido`, `user_entidade_user` e `user_papeis_auth` têm policies de leitura própria/admin;
- `entidade_produto` restringe leitura por vínculo de entidade;
- `produto` possui leitura para autenticados;
- tabelas financeiras usam claims de papel/entidades, ainda não um helper uniforme derivado exclusivamente de `auth.uid()`;
- LMS usa helpers de estudante/gestor e vínculo de entidade;
- `aca_resposta_form` aparece com policy ampla de escrita, portanto não pode ser usado como evidência de segurança suficiente para converter RPCs que escrevem respostas.

O contrato de identidade aprovado para o EduClick é:

```text
auth.uid()
  -> user_expandido.id_user
  -> user_expandido.id
  -> user_entidade_user / user_papeis_auth
  -> tabelas de negócio
```

O `user_expandido.id` permanece estável quando a conta Auth muda. O `auth.users.id` serve para localizar o `user_expandido` corrente e não deve substituir a identidade canônica nas tabelas de negócio.

## 11. Ordem de implementação do item 1 — ainda sem SQL

1. **Congelar o inventário e os contratos:** confirmar no catálogo read-only as 45 assinaturas `DEFINER`, `proconfig/search_path`, `proacl`, retorno e dependências de cada overload.
2. **Mapear consumidores externos:** perguntar/inspecionar os deploys do CRM e do financeiro familiar; registrar para cada RPC se usam assinatura, grant, retorno, `service_role` ou `anon`.
3. **Separar as trilhas:** branding público, sessão autenticada, identidade/onboarding, acadêmico público, comercial/formulários, CRM/news/leads e Auth Hook.
4. **Escolher A/B/C/D por assinatura:** só marcar A quando o contrato e os consumidores estiverem preservados; marcar D sempre que faltar confirmação externa.
5. **Primeiro lote A, somente hardening:** preparar proposta de migration que altere apenas `search_path`/qualificação, sem `REVOKE`, sem `DROP`, sem mudança de retorno e sem mudança de security.
6. **Segundo lote B, aditivo:** criar variantes versionadas para resolvers públicos/autenticados e para identidade quando o contrato estiver fechado; migrar somente callers do EduClick.
7. **Terceiro lote C:** adicionar comentários de depreciação e documentação aos legados sem caller local, sem retirar permissões ainda.
8. **Tratar D:** somente após confirmação do CRM, financeiro familiar, workers e Auth Hook decidir se cada legado será mantido, adaptado ou substituído.
9. **Testar por consumidor:** contrato JSON, overloads, `anon`, `authenticated`, `service_role`, sessão, RLS, cross-tenant e domínio/branding.
10. **Só depois preparar SQL final:** migrations separadas por trilha, revisadas localmente, sem aplicação remota, sem commit/push até aprovação explícita.

## 12. Checklist de revisão antes de autorizar qualquer migration

- [ ] As 45 assinaturas remotas estão confirmadas por nome e tipos exatos.
- [ ] O `search_path` remoto foi consultado; não foi inferido de migration local.
- [ ] Cada overload foi inventariado separadamente.
- [ ] Cada caller local foi ligado à assinatura exata.
- [ ] CRM e financeiro familiar foram consultados para as funções D.
- [ ] O retorno legado está documentado antes de qualquer `CREATE OR REPLACE`.
- [ ] Não há `DROP FUNCTION`, `DROP TABLE`, remoção de overload ou `REVOKE` amplo.
- [ ] Branding público continua mínimo e separado da sessão autenticada.
- [ ] Sessão autenticada usa `auth.uid()` apenas para resolver `user_expandido.id`.
- [ ] `SECURITY DEFINER` tem justificativa individual, `search_path` seguro e nomes qualificados.
- [ ] `SECURITY INVOKER` só é proposto depois de RLS/helpers e testes allow/deny.
- [ ] Existe plano de rollback/compatibilidade por consumidor.

**Resultado desta etapa:** inventário e proposta documental entregues. Nenhum código, migration, README, banco remoto, commit ou push foi alterado.
