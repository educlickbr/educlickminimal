# Registro — Lote Acadêmico/ACD: privilégios `authenticated`

**Data:** 2026-11-24  
**Status:** em revisão; não aprovado e não aplicado  
**Migration:** `supabase/migrations/20261124112000_lote_academico_grants_authenticated.sql`

## Escopo e regra de autoridade

Este lote contém somente `REVOKE EXECUTE`/`GRANT EXECUTE`. A fotografia remota do artefato 10 é a autoridade para a assinatura e a segurança atuais; o artefato 06 e o cruzamento do artefato 11 identificam o domínio, o histórico local e os callers. Nenhuma função é criada ou alterada.

## Contagens exatas

| Item | Quantidade |
|---|---:|
| Assinaturas Acadêmico/ACD no artefato 10 | 127 |
| Remotas `INVOKER` | 99 |
| Remotas `DEFINER` | 28 |
| `INVOKER` incluídas neste lote | 88 |
| `INVOKER` excluída por caller Stripe/machine-to-machine | 1 |
| `INVOKER` separadas em lote pendente por ausência de definição local/RLS conferido | 2 |
| `INVOKER` separadas em lote pendente por ausência de caller runtime | 8 |
| Interseção entre as listas “sem definição local” e “sem caller runtime” | 1 |
| `REVOKE EXECUTE` | 88 |
| `GRANT EXECUTE ... TO authenticated` | 88 |
| `CREATE/ALTER FUNCTION` | 0 |

O inventário 06 contém 125 linhas locais (91 marcadas `INVOKER`, 34 `DEFINER`); a assinatura remota atual prevalece quando o histórico local diverge. A correspondência 11 identifica **11** assinaturas remotas `INVOKER` sem definição local, decompostas em **8 incluídas preliminarmente + 2 `acd_upsert_horario` pendentes + 1 `aca_sync_processos_programa` pendente**. A lista de **8** sem caller runtime é composta por essa mesma `aca_sync_processos_programa` mais outras 7 assinaturas. Portanto, há **1 assinatura de interseção**; as listas não representam 11 + 8 assinaturas distintas.

## SQL de trabalho — assinaturas remotas `INVOKER` (não aprovado)

A migration de trabalho contém exatamente estas 88 assinaturas. A presença abaixo não autoriza aplicação: o lote permanece bloqueado pelos gates de caller, RLS e helpers.

| OID remoto | Assinatura exata |
|---:|---|
| 185733 | `public.aca_upsert_componente(uuid, uuid, text, text, uuid)` |
| 185734 | `public.aca_get_componentes_paginado(uuid, integer, integer, text, text, text)` |
| 185735 | `public.aca_delete_componente(uuid, uuid)` |
| 191696 | `public.aca_get_modulos_paginado(uuid, integer, integer, text)` |
| 191697 | `public.aca_upsert_plano_de_aula(uuid, uuid, uuid, uuid, text, text, uuid)` |
| 191698 | `public.aca_get_planos_por_modulo(uuid)` |
| 191790 | `public.aca_upsert_modulo(uuid, uuid, text, text, integer, uuid)` |
| 192108 | `public.aca_get_componentes_do_modulo(uuid)` |
| 192109 | `public.aca_add_componente_ao_modulo(uuid, uuid, uuid, integer, integer, boolean, uuid)` |
| 192110 | `public.aca_remove_componente_do_modulo(uuid, uuid)` |
| 192187 | `public.aca_get_cursos_paginado(uuid, integer, integer, text)` |
| 192188 | `public.aca_upsert_curso(uuid, uuid, text, text, text, uuid)` |
| 192189 | `public.aca_get_modulos_do_curso(uuid)` |
| 192190 | `public.aca_add_modulo_ao_curso(uuid, uuid, integer, uuid, uuid)` |
| 192191 | `public.aca_remove_modulo_do_curso(uuid, uuid)` |
| 192192 | `public.aca_get_programas_paginado(uuid, integer, integer, text)` |
| 192193 | `public.aca_upsert_programa(uuid, uuid, uuid, text, uuid)` |
| 192194 | `public.aca_get_ciclos_do_programa(uuid)` |
| 192195 | `public.aca_upsert_ciclo_v1(uuid, uuid, uuid, uuid, text, date, date, uuid)` |
| 193362 | `public.aca_gerar_calendario_ciclo(uuid, uuid, uuid)` |
| 195909 | `public.aca_upsert_curso(uuid, uuid, text, text, uuid, uuid)` |
| 198331 | `public.aca_delete_area(uuid, uuid)` |
| 198333 | `public.aca_delete_modulo(uuid, uuid)` |
| 198334 | `public.aca_delete_plano_de_aula(uuid, uuid)` |
| 198339 | `public.aca_delete_curso(uuid, uuid)` |
| 198495 | `public.aca_calcular_cronograma_aulas(uuid, uuid, date, jsonb, jsonb)` |
| 198508 | `public.aca_delete_ciclo(uuid, uuid)` |
| 198523 | `public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid)` |
| 198525 | `public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb)` |
| 198540 | `public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[])` |
| 198601 | `public.aca_mover_aula(uuid, date, uuid)` |
| 198611 | `public.aca_cancelar_aula(uuid, uuid)` |
| 198612 | `public.aca_reagendar_aula_cancelada(uuid, date, uuid)` |
| 198661 | `public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid)` |
| 198662 | `public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid)` |
| 198696 | `public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone)` |
| 198697 | `public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone)` |
| 198848 | `public.aca_upsert_resposta_form(uuid, uuid, uuid, text, uuid, uuid)` |
| 198849 | `public.aca_get_respostas_usuario(uuid, uuid[])` |
| 199857 | `public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb)` |
| 199858 | `public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb)` |
| 199972 | `public.aca_list_areas(uuid, integer, integer)` |
| 200284 | `public.aca_get_areas_para_processos(uuid)` |
| 200373 | `public.aca_get_processos_filtrados(uuid, uuid, text, text)` |
| 200459 | `public.aca_get_inscricoes_filtradas(uuid, uuid, text, text)` |
| 200549 | `public.aca_get_inscricoes_filtradas(uuid, uuid, text, text, integer, integer)` |
| 200634 | `public.aca_avaliar_inscricao(uuid, text, text)` |
| 200737 | `public.aca_upsert_ciclo_v1(uuid, uuid, uuid, uuid, text, character varying, tipo_turno, date, date, uuid)` |
| 200738 | `public.aca_get_minhas_inscricoes(integer, integer)` |
| 200913 | `public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb, boolean, boolean)` |
| 200914 | `public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb, boolean, boolean)` |
| 201839 | `public.aca_get_matriculas_filtradas(uuid, uuid, text, uuid, text, text, integer, integer)` |
| 201840 | `public.aca_inativar_matricula(uuid, text)` |
| 201841 | `public.aca_get_turmas_para_matriculas(uuid)` |
| 202035 | `public.aca_upsert_docente(uuid, uuid, uuid)` |
| 202036 | `public.aca_toggle_docente(uuid, boolean, uuid)` |
| 202037 | `public.aca_get_editais_docente(uuid)` |
| 202038 | `public.aca_upsert_edital_docente(uuid, text, text, date, date, text, uuid, uuid, uuid)` |
| 202039 | `public.aca_delete_edital_docente(uuid, uuid)` |
| 202040 | `public.aca_get_inscricoes_edital(uuid, integer, integer)` |
| 202041 | `public.aca_avaliar_inscricao_docente(uuid, text, uuid)` |
| 202042 | `public.aca_get_editais_para_dropdown(uuid)` |
| 202043 | `public.aca_get_vinculos_docente(uuid)` |
| 202044 | `public.aca_upsert_vinculos_docente(uuid, jsonb, uuid)` |
| 202045 | `public.aca_get_componentes_para_vinculo(uuid)` |
| 202046 | `public.aca_get_propostas_docente(uuid, text, integer, integer)` |
| 202047 | `public.aca_marcar_visto_proposta(uuid)` |
| 202048 | `public.aca_considerar_proposta(uuid, boolean)` |
| 202049 | `public.aca_delete_proposta_docente(uuid)` |
| 202074 | `public.aca_gerar_convite_docente(uuid, text, uuid)` |
| 202081 | `public.aca_set_valor_hora_aula(uuid, integer, uuid)` |
| 203096 | `public.aca_remover_atribuicao_docente(uuid)` |
| 203239 | `public.aca_get_programas_com_ciclos(uuid, character varying)` |
| 203243 | `public.aca_atribuir_docente_ciclo(uuid, uuid, uuid, text)` |
| 203374 | `public.acd_get_salas_horarios(uuid)` |
| 203375 | `public.acd_get_reservas_range(uuid, date, date)` |
| 203376 | `public.acd_upsert_reserva_batch(jsonb, uuid)` |
| 203377 | `public.acd_delete_reserva_sala(uuid)` |
| 203378 | `public.acd_get_aulas_sem_reserva(uuid, date, date)` |
| 203379 | `public.acd_get_salas_simples(uuid)` |
| 203422 | `public.acd_get_horarios(uuid)` |
| 203423 | `public.acd_upsert_sala(uuid, uuid, text, text, integer, boolean, uuid)` |
| 203424 | `public.acd_delete_sala(uuid)` |
| 203426 | `public.acd_delete_horario(uuid)` |
| 203579 | `public.acd_get_eventos_range(uuid, date, date)` |
| 205348 | `public.aca_atualizar_aula_detalhes(uuid, uuid, uuid, uuid, text, text)` |
| 205349 | `public.aca_swap_aulas(uuid, uuid, uuid)` |
| 205350 | `public.aca_dividir_aula(uuid, uuid, uuid, uuid)` |

### 11 remotas `INVOKER` sem definição local — correspondência 11

Todas são listadas explicitamente. Oito permanecem na migration preliminar por serem assinaturas remotas atuais com caller registrado; `aca_sync_processos_programa` e as duas assinaturas `acd_upsert_horario` ficam fora por não terem, respectivamente, caller runtime confirmado ou definição local/RLS conferido. As duas `acd_upsert_horario` ficam separadas como **lote pendente sem SQL e sem grants aprováveis**.

| OID remoto | Assinatura exata | Situação |
|---:|---|---|
| 198697 | `public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone)` | **SQL de trabalho não aprovado; gate de RLS/helpers/caller pendente** |
| 199858 | `public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb)` | **SQL de trabalho não aprovado; gate de RLS/helpers/caller pendente** |
| 200914 | `public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb, boolean, boolean)` | **SQL de trabalho não aprovado; gate de RLS/helpers/caller pendente** |
| 203239 | `public.aca_get_programas_com_ciclos(uuid, character varying)` | **SQL de trabalho não aprovado; gate de RLS/helpers/caller pendente** |
| 199855 | `public.aca_sync_processos_programa(uuid, uuid, uuid, jsonb, text, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone)` | **interseção; pendente; sem caller runtime confirmado; já listada abaixo** |
| 200737 | `public.aca_upsert_ciclo_v1(uuid, uuid, uuid, uuid, text, character varying, tipo_turno, date, date, uuid)` | **SQL de trabalho não aprovado; gate de RLS/helpers/caller pendente** |
| 198696 | `public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone)` | **SQL de trabalho não aprovado; gate de RLS/helpers/caller pendente** |
| 199857 | `public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb)` | **SQL de trabalho não aprovado; gate de RLS/helpers/caller pendente** |
| 200913 | `public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb, boolean, boolean)` | **SQL de trabalho não aprovado; gate de RLS/helpers/caller pendente** |
| 203425 | `public.acd_upsert_horario(uuid, uuid, integer, text, time without time zone, time without time zone, boolean)` | **pendente; sem definição local e sem grant aprovável** |
| 203604 | `public.acd_upsert_horario(uuid, uuid, integer, text, time without time zone, time without time zone, boolean, boolean)` | **pendente; sem definição local e sem grant aprovável** |

### 8 remotas `INVOKER` sem caller runtime encontrado — correspondência 11

Ser `INVOKER` não substitui a confirmação do caller, da policy RLS e dos helpers. Estas assinaturas não recebem `GRANT authenticated` nem `REVOKE` nesta migration; ficam pendentes até existir caller e política conferidos. A primeira linha é a interseção já declarada na tabela anterior; as outras 7 são adicionais, não uma nova contagem independente.

| OID remoto | Assinatura exata | Situação |
|---:|---|---|
| 185814 | `public.aca_get_contexto_por_url(text)` | **pendente; caller runtime não encontrado** |
| 201542 | `public.aca_get_minhas_matriculas()` | **pendente; caller runtime não encontrado** |
| 203094 | `public.aca_listar_atribuicoes(uuid, uuid, uuid, integer, integer)` | **pendente; caller runtime não encontrado** |
| 202256 | `public.aca_marcar_convite_enviado(uuid)` | **pendente; caller runtime não encontrado** |
| 199915 | `public.aca_sync_processo_seletivo_inscricao_context()` | **pendente; possível helper/trigger interno; não conceder `authenticated` sem comprovar necessidade de `EXECUTE`** |
| 199855 | `public.aca_sync_processos_programa(uuid, uuid, uuid, jsonb, text, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone)` | **interseção; pendente; sem caller runtime confirmado** |
| 195881 | `public.aca_upsert_curso_v1(uuid, uuid, text, text, text, integer, uuid)` | **pendente; caller runtime não encontrado** |
| 195882 | `public.aca_vincular_modulo_ao_curso(uuid, uuid, uuid, uuid, integer, boolean)` | **pendente; caller runtime não encontrado** |

## Exclusões

### `DEFINER` — 28 assinaturas, sem alteração

Todas as funções abaixo permanecem fora do SQL. A conversão automática é proibida: cada uma exige redesign de helper/RLS baseado em `auth.uid()`, revisão do contrato de retorno e/ou aprovação do contrato público.

| OID remoto | Assinatura | Motivo |
|---:|---|---|
| 198565 | `public.aca_get_calendario_programa(uuid, uuid)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 198847 | `public.aca_get_form_config_completo(uuid, uuid, uuid)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 198855 | `public.aca_update_user_sys_fields(uuid, text, text)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 198950 | `public.aca_get_form_config_completo(uuid, uuid, uuid, text, text)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 199157 | `public.aca_get_programas_publicos(uuid)` | Contrato público/pré-login: revisão individual antes de qualquer mudança |
| 199970 | `public.aca_verificar_inscricao(uuid, tipo_processo, tipo_candidatura)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 199971 | `public.aca_criar_inscricao(uuid, tipo_processo, tipo_candidatura)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 200255 | `public.aca_validar_form_obrigatorio(uuid, uuid, uuid, text, text, uuid)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 200283 | `public.aca_verificar_inscricoes_lote(uuid[])` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 202034 | `public.aca_get_docentes(uuid, text, integer, integer)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 202050 | `public.aca_inserir_proposta_publica(uuid, text, text, text, text, uuid, uuid)` | Contrato público/pré-login: revisão individual antes de qualquer mudança |
| 202051 | `public.aca_criar_docente_completo(uuid, text, text, jsonb, uuid)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 202075 | `public.aca_completar_cadastro_docente(uuid, text, jsonb, uuid)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 202079 | `public.aca_gerar_codigo_verificacao(uuid, integer)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 202080 | `public.aca_verificar_codigo(uuid, text)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 202249 | `public.aca_criar_docente_completo(uuid, text, text, jsonb, integer, uuid)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 202399 | `public.aca_vincular_auth_user(uuid, uuid)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 202400 | `public.aca_atribuir_papel_auth(uuid, uuid)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 202514 | `public.aca_inscrever_edital_publico(uuid, uuid, jsonb)` | Contrato público/pré-login: revisão individual antes de qualquer mudança |
| 202517 | `public.aca_inscrever_edital_publico(uuid, uuid, text, text, jsonb)` | Contrato público/pré-login: revisão individual antes de qualquer mudança |
| 202532 | `public.aca_get_editais_publicos(uuid)` | Contrato público/pré-login: revisão individual antes de qualquer mudança |
| 202558 | `public.aca_find_or_create_user_expandido(text, text)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 202605 | `public.aca_inscrever_edital_publico(uuid, uuid, text, text, jsonb, uuid)` | Contrato público/pré-login: revisão individual antes de qualquer mudança |
| 203097 | `public.aca_get_modulos_componentes_por_programa(uuid, uuid)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 203241 | `public.aca_get_docentes_por_entidade(uuid, text)` | DEFINER: revisão individual de identidade, helpers/RLS e retorno; não converter mecanicamente |
| 205327 | `public.aca_get_areas_publicas(uuid)` | Contrato público/pré-login: revisão individual antes de qualquer mudança |
| 205351 | `public.aca_get_calendario_ciclo_publico(uuid)` | Contrato público/pré-login: revisão individual antes de qualquer mudança |
| 205352 | `public.aca_get_calendario_docente_publico(uuid)` | Contrato público/pré-login: revisão individual antes de qualquer mudança |

### Caller de máquina — 1 assinatura, sem alteração

| OID remoto | Assinatura | Motivo |
|---:|---|---|
| 201541 | `public.aca_criar_matricula(uuid, uuid, uuid, uuid, uuid)` | Chamado por `supabase/functions/stripe-webhook/index.ts`; fora do lote `authenticated` até definir o mecanismo machine-to-machine aprovado. |

### Overloads locais/históricos ausentes do remoto

O artefato 11 registra quatro assinaturas locais `INVOKER` que não existem no catálogo remoto atual; nenhuma recebeu ACL inventada:

- `public.aca_atribuir_docente_ciclo(uuid, uuid, uuid, text, uuid)`
- `public.aca_get_docentes_por_entidade(uuid, text, uuid)`
- `public.aca_upsert_ciclo_v1(uuid, uuid, uuid, uuid, text, character varying, date, date, uuid)`
- `public.aca_upsert_ciclo_v1(uuid, uuid, uuid, uuid, text, tipo_turno, date, date, uuid)`

Também foram incluídas cinco assinaturas cujo histórico local aparece como `DEFINER`, mas cujo estado remoto atual no artefato 10 é `INVOKER`: `aca_upsert_componente`, `aca_get_componentes_paginado`, `aca_upsert_plano_de_aula`, `aca_upsert_resposta_form` e `aca_get_respostas_usuario`. Isso não altera a segurança: apenas reconcilia a ACL com o estado remoto atual.

## Callers e gate obrigatório de RLS/helpers

- O artefato 11 registra callers BFF para as assinaturas correspondentes; **11 assinaturas `INVOKER` remotas não possuem definição local identificada** e estão listadas acima. Oito delas aparecem na migration preliminar; as duas `acd_upsert_horario` foram retiradas por falta de definição local/RLS conferido, e `aca_sync_processos_programa` foi retirada por falta de caller runtime.
- As oito assinaturas sem caller runtime confirmado também estão listadas acima e não recebem qualquer alteração de ACL neste lote. Em particular, `aca_sync_processo_seletivo_inscricao_context()` é tratada como possível helper/trigger interno: não há `GRANT authenticated` sem prova de que um caller de usuário precise de `EXECUTE`.
- A assinatura `aca_criar_matricula` possui callers BFF e Stripe; foi deliberadamente excluída por causa do caller machine-to-machine. Auth Hook (`jwt_custom_claims`) não pertence ao domínio e não foi incluído.
- O artefato 13 confirma RLS em `aca_docente`/`aca_docente_convite` por `papel` e `entidades` do JWT; em `aca_matricula`, as policies usam pertencimento à entidade e identidade própria via `auth.uid()`.
- `user_entidade_user`, `user_expandido` e `user_papeis_auth` têm policies baseadas em claims/identidade. `aca_resposta_form` possui policy de escrita ampla (`USING true`/`WITH CHECK true`), registrada como lacuna para o redesign posterior; este lote não a mascara nem a corrige.
- Não há evidência de policies `acd_*` no recorte crítico do artefato 13. Isso **não é validação concluída**: é um bloqueio explícito antes de qualquer aprovação ou aplicação. A conferência obrigatória é por função/tabela: `acd_horario` para `acd_get_horarios`, `acd_delete_horario` e ambas as `acd_upsert_horario`; `acd_sala` para `acd_get_salas_simples`, `acd_get_salas_horarios`, `acd_delete_sala` e `acd_upsert_sala`; `acd_reserva_sala` para `acd_get_reservas_range`, `acd_upsert_reserva_batch` e `acd_delete_reserva_sala`; e `acd_reserva_sala` mais as tabelas acadêmicas relacionadas para `acd_get_aulas_sem_reserva` e `acd_get_eventos_range`. Para cada função, ainda faltam evidência de policy compatível, helper/identidade por `auth.uid()` quando necessário e caller conferido. As duas `acd_upsert_horario` permanecem sem grants aprováveis até essa conferência.

A remoção de `service_role` deste arquivo não afirma que todas as lacunas de RLS estejam resolvidas; apenas impede o caminho privilegiado de execução dessas RPCs.

## Validações

- [x] 88 assinaturas de SQL de trabalho conferidas no artefato 10 como `INVOKER`; isso não é aprovação do lote.
- [x] As 11 assinaturas `INVOKER` remotas sem definição local foram listadas explicitamente: 8 preliminares, 2 `acd_upsert_horario` pendentes e 1 `aca_sync_processos_programa` pendente.
- [x] As duas `acd_upsert_horario` sem definição local foram removidas da migration e separadas como lote pendente sem grants aprováveis.
- [x] As 8 assinaturas sem caller runtime foram removidas da migration e separadas como pendentes sem alteração de ACL; 1 delas é a mesma `aca_sync_processos_programa` já contada na lista das 11.
- [x] 28 assinaturas `DEFINER` listadas e excluídas.
- [x] `aca_criar_matricula` excluída por Stripe/machine-to-machine.
- [x] Overloads locais ausentes do remoto excluídos.
- [x] O SQL de trabalho contém 88 pares `REVOKE`/`GRANT`, todos restritos a `PUBLIC`, `anon`, `service_role` e `authenticated` conforme o desenho; isso não autoriza sua aplicação.
- [ ] Aprovação do lote — bloqueada até caller runtime, RLS e helpers serem conferidos para cada função/tabela aplicável.
- [ ] RLS/helpers/callers de todas as funções `acd_*` conferidos por função/tabela — pré-condição não concluída.
- [x] Nenhuma criação/alteração de função, corpo, `SECURITY` ou RLS.
- [x] Nenhum SQL remoto, commit ou push.
- [ ] Aplicação no Supabase — reservada para autorização posterior.
- [ ] Commit/push — reservado para autorização posterior.

