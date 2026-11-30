# Triagem das RPCs sem caller runtime

**Data:** 2026-11-25
**Status:** triagem concluída com lacunas registradas; aguardando revisão
**Escopo:** 27 assinaturas únicas — 17 Financeiro, 2 LMS e 8 Acadêmico/ACD
**Ação nesta etapa:** somente documentação local. Nenhum SQL foi criado, alterado ou aplicado.

## Objetivo e regra de contagem

Este documento reconcilia as assinaturas marcadas como **sem caller runtime** nos artefatos 11, 15, 16 e 17. A lista acadêmica contém oito assinaturas únicas; `aca_sync_processos_programa` é a interseção entre a lista de funções sem definição local e a lista de funções sem caller runtime, mas foi contado uma única vez.

“Sem caller runtime” significa que não foi encontrada uma chamada executável no código local analisado. Não significa que a função não possa ser chamada diretamente por um consumidor externo, nem que a função esteja comprovadamente sem uso.

As classificações usadas são:

- **caller local confirmado:** chamada runtime explícita encontrada;
- **interno de banco:** chamado por outra função SQL ou por trigger, sem ser um endpoint de usuário;
- **possível externo:** há evidência documental ou de integração de consumidor fora do código local, mas o caller não foi localizado;
- **legado sem uso evidenciado:** somente definição, ACL, tipos ou documentação histórica foram encontrados; ausência de uso é uma hipótese, não uma prova;
- **falso negativo:** a triagem anterior marcou ausência, mas a busca atual encontrou caller runtime real.

## Método e limites

Foram feitas buscas somente de leitura em:

- chamadas literais `.rpc(...)` e `supabase.rpc(...)` em `front_end/**`, `supabase/functions/**` e `workers/**`;
- padrões de chamada RPC dinâmica e referências aos nomes exatos das 27 funções;
- definições, `PERFORM`, `SELECT` de funções e `EXECUTE FUNCTION` em SQL local;
- documentação operacional e de integração fora dos artefatos de inventário;
- `database.types.ts` e migrations foram **excluídos como caller**. Migrations foram consultadas apenas para distinguir definição histórica, dependência interna e trigger.

Resultado da varredura runtime: nenhum dos nomes exatos das 27 assinaturas apareceu em BFF, Edge Function ou worker fora de `database.types.ts`. Também não foi encontrada chamada dinâmica que resolvesse para algum desses nomes. O único RPC encontrado em `supabase/functions/stripe-webhook/index.ts` é `aca_criar_matricula`, que está fora deste escopo.

Esta triagem não consultou logs de produção, consumidores externos, catálogo remoto ao vivo, jobs hospedados fora do repositório ou chamadas feitas diretamente ao endpoint REST de RPC. Essas são lacunas explícitas.

## Resumo

| Domínio | Assinaturas | Caller local confirmado | Interno de banco | Possível externo | Legado sem uso evidenciado | Falso negativo |
|---|---:|---:|---:|---:|---:|---:|
| Financeiro | 17 | 0 | 0 | 0 | 17 | 0 |
| LMS | 2 | 0 | 1 | 0 | 1 | 0 |
| Acadêmico/ACD | 8 | 0 | 2 | 0 | 6 | 0 |
| **Total** | **27** | **0** | **3** | **0** | **24** | **0** |

O resultado “legado sem uso evidenciado” não autoriza revogação imediata: um consumidor externo ainda não foi descartado. A ação segura, quando indicada como **manter pendente**, é primeiro obter evidência de uso/ausência e só então decidir entre deprecar ou restringir ACL.

## Financeiro — 17 assinaturas

O artefato 11 registra as 17 como “nenhum caller runtime encontrado” nas linhas 167–179, 189, 191 e 243–244. A busca em `front_end/**`, `supabase/functions/**` e `workers/**` não encontrou nenhum dos nomes exatos fora de `front_end/app/types/database.types.ts`. O SQL local contém definições, grants históricos, `ALTER FUNCTION` e revogações, mas não chamadas de uma função financeira por outra função ou trigger.

| Assinatura remota | Evidência da triagem | Classificação | Ação futura segura |
|---|---|---|---|
| `public.delete_categoria_segura(uuid, boolean)` | Artefato 11:167. Definição histórica em `supabase/migrations/20260318130300_create_rpc_delete_categoria_segura.sql:4`; nenhuma chamada runtime ou dependência SQL chamadora encontrada. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente; após confirmar ausência, deprecar e só então revogar execução de papéis de aplicação |
| `public.delete_conta_segura(uuid, boolean)` | Artefato 11:168. Definição histórica em `supabase/migrations/20260318130700_create_rpc_delete_conta_segura.sql:4`; nenhum caller runtime ou SQL chamador encontrado. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente; após confirmar ausência, deprecar |
| `public.fin_delete_lancamento(uuid, uuid)` | Artefato 11:169. Definição em `supabase/migrations/20260323091800_create_fin_delete_lancamento.sql:5`; apenas definição/ACL local, sem caller. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente; não conceder `authenticated` apenas por existir no ACL |
| `public.fin_get_dashboard_calendario(uuid, date)` | Artefato 11:170. Última definição local identificada em `supabase/migrations/20260402092600_fix_dashboard_calendario_anchors.sql:1`; nenhuma chamada runtime ou SQL interna encontrada. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente; depois de confirmar ausência, deprecar |
| `public.fin_get_dashboard_categorias(uuid, date, uuid)` | Artefato 11:171. Última definição em `supabase/migrations/20260402112400_fix_dashboard_categorias_definitivo.sql:3`; sem caller local. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |
| `public.fin_get_lancamentos(uuid, uuid, uuid, uuid, date, date, boolean, boolean)` | Artefato 11:172. Definição remota correspondente à migration `supabase/migrations/20260323091000_fin_get_lancamentos_hierarchy_toggle.sql:7`; os overloads antigos não são callers. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente; não inferir uso a partir de overload ou tipo |
| `public.fin_get_top_categorias(uuid, integer)` | Artefato 11:173. Definição em `supabase/migrations/20260323090300_create_fin_top_rpcs.sql:6`; nenhum uso runtime ou SQL chamador. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |
| `public.fin_get_top_categorias_periodo(uuid, text, text, integer)` | Artefato 11:174. Definição em `supabase/migrations/20260323091500_create_fin_get_top_categorias_periodo.sql:5`; nenhuma chamada encontrada. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |
| `public.fin_get_top_contas(uuid, integer)` | Artefato 11:175. Definição em `supabase/migrations/20260323090300_create_fin_top_rpcs.sql:51`; sem caller runtime ou SQL interna. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |
| `public.fin_get_top_contas_periodo(uuid, text, text, integer)` | Artefato 11:176. Definição em `supabase/migrations/20260323091700_create_fin_get_top_contas_periodo.sql:5`; sem chamada encontrada. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |
| `public.fin_get_top_locais(uuid, integer)` | Artefato 11:177. Definição em `supabase/migrations/20260323090300_create_fin_top_rpcs.sql:96`; sem caller runtime ou SQL interna. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |
| `public.fin_get_top_locais_periodo(uuid, text, text, integer)` | Artefato 11:178. Definição em `supabase/migrations/20260323091600_create_fin_get_top_locais_periodo.sql:5`; sem chamada encontrada. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |
| `public.fin_upsert_lancamento(uuid, uuid, uuid, uuid, uuid, text, numeric, text, date, boolean, integer, boolean, uuid, uuid, uuid)` | Artefato 11:179. Última assinatura histórica em `supabase/migrations/20260323090200_fix_fin_upsert_lancamento_local.sql:7`; nenhum caller runtime, trigger ou função SQL chamadora. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente; não conceder `authenticated` sem contrato de identidade e RLS confirmado |
| `public.get_categorias_hierarquicas(uuid, integer, integer, integer)` | Artefato 11:189. Definição correspondente em `supabase/migrations/20260316120000_fix_ambiguous_columns_get_categorias_hierarquicas.sql:5`; sem caller encontrado. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |
| `public.get_contas_hierarquicas(uuid, integer, integer, integer)` | Artefato 11:191. Última definição em `supabase/migrations/20260318130900_fix_get_contas_hierarquicas_nivel_null.sql:23`; sem caller encontrado. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |
| `public.upsert_categoria_nome(uuid, text, text, uuid, integer, uuid)` | Artefato 11:243. Definição histórica em `supabase/migrations/20260318130200_expand_rpc_upsert_categoria_insert_update.sql:6`; nenhuma chamada runtime ou SQL interna encontrada. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente; overload histórico não é evidência de uso |
| `public.upsert_conta_nome(uuid, text, public.fin_tipo_conta, uuid, integer, uuid)` | Artefato 11:244. Definição em `supabase/migrations/20260318130600_create_rpc_upsert_conta_nome.sql:4`; sem caller runtime ou SQL chamador. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |

### Lacunas financeiras

- Não há evidência local de telas BFF, jobs, workers, Edge Functions ou integrações externas usando essas assinaturas.
- A documentação financeira descreve RLS e claims, mas não comprova caller: `documentacao/planos/a_fazer/multientidade-permissoes-pontos-1-2/12-matriz-rls-helpers-excecoes.md:19`.
- O próximo passo seguro é procurar logs/telemetria de chamadas RPC e consumidores externos conhecidos. Sem isso, não é seguro converter a hipótese em `deprecar` nem conceder `authenticated`.

## LMS — 2 assinaturas suspensas

| Assinatura remota | Evidência da triagem | Classificação | Ação futura segura |
|---|---|---|---|
| `public.lms_list_itens_do_bloco(uuid)` | Artefato 11:221 e registro 15:92. Definição em `supabase/migrations/20260727100001_create_lms_rpc_blocos.sql:127`; busca runtime não encontrou `.rpc`/`supabase.rpc`, worker ou Edge caller; SQL local não referencia a função como dependência. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente; após telemetria/confirmar ausência, deprecar e revogar execução de papéis de aplicação |
| `public.lms_programas_do_docente(uuid)` | Artefato 11:223 e registro 15:93. Definição em `supabase/migrations/20260820100000_create_lms_rpc_docente.sql:26`; é chamada internamente pelas RPCs docentes nas linhas 94, 132 e 225 do mesmo arquivo e em `supabase/migrations/20260820100001_fix_lms_get_entrega_detalhe_ordem.sql:48`. A documentação confirma o papel de helper em `documentacao/paginas/portal-docente.md:59`. | interno de banco | conceder apenas o privilégio necessário ao caminho `authenticated` das RPCs invoker que o chamam, revogando acesso direto de `PUBLIC`, `anon` e `service_role` somente depois de testar o encadeamento e as RLS; não deprecar |

### Lacunas LMS

- O helper `lms_programas_do_docente` não é caller runtime de usuário; os callers são as RPCs docentes que o invocam dentro do banco.
- A busca não encontrou uso local direto de `lms_list_itens_do_bloco`; não há evidência suficiente para concluir que a função seja externa ou descartável.
- O registro 15 já aponta que a existência no ACL remoto ou em `database.types.ts` não autoriza grant.

## Acadêmico/ACD — 8 assinaturas

| Assinatura remota | Evidência da triagem | Classificação | Ação futura segura |
|---|---|---|---|
| `public.aca_get_contexto_por_url(text)` | Artefato 11:62. Definição em `supabase/migrations/20260319141500_create_product_architecture.sql:63`; a documentação arquitetural só registra intenção histórica de resolução por URL em `documentacao/arquitetura/banco_de_dados.md:251`. O runtime atual não chama este nome. | legado sem uso evidenciado; a documentação não prova consumidor externo | manter pendente; confirmar substituição pelo resolver atual e, depois, deprecar |
| `public.aca_get_minhas_matriculas()` | Artefato 11:76. Definição em `supabase/migrations/20260708230003_aca_matricula_rpcs.sql:49`; nenhum caller runtime, job, worker ou dependência SQL encontrada. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |
| `public.aca_listar_atribuicoes(uuid, uuid, uuid, integer, integer)` | Artefato 11:95. Definição em `supabase/migrations/20260724000001_rpc_aca_atribuicao.sql:15`; `documentacao/paginas/atribuicao.md:323` apenas lista a migration/RPC, sem chamada runtime. O BFF atual chama outras RPCs de atribuição, não esta assinatura. | legado sem uso evidenciado; documentação histórica não é caller | manter pendente; após confirmação de ausência, deprecar |
| `public.aca_marcar_convite_enviado(uuid)` | Artefato 11:96. Definição em `supabase/migrations/20260713100013_add_convite_enviado.sql:8`; nenhum caller runtime ou dependência SQL chamadora encontrada. | legado sem uso evidenciado; ausência de consumidor externo permanece hipótese | manter pendente |
| `public.aca_sync_processo_seletivo_inscricao_context()` | Artefato 11:105. Definição de trigger em `supabase/migrations/20260610173000_create_aca_processo_seletivo_inscricoes.sql:132`; trigger `trg_aca_processo_seletivo_inscricao_context` executa a função nas linhas 172–176. Não é endpoint de usuário. | interno de banco | revogar execução direta de papéis de aplicação quando a dependência do trigger estiver validada; preservar o caminho do trigger e não conceder `authenticated` como RPC pública |
| `public.aca_sync_processos_programa(uuid, uuid, uuid, jsonb, text, timestamptz, timestamptz, timestamptz, timestamptz)` | Artefato 11:106 e lista de interseção do artefato 17:134/153. A definição histórica local começa em `supabase/migrations/20260610154000_programa_processos_multiplos.sql:28`; há chamadas internas `PERFORM` nas linhas 408, 502 e 575, além de chamadas em `supabase/migrations/20260703100000_add_comercial_fields_to_programa.sql:209`, `:319` e `:396`. | interno de banco | manter a dependência autenticada mínima: depois de corrigir `auth.uid()`/RLS dos chamadores, conceder somente a `authenticated` e revogar `PUBLIC`, `anon` e `service_role`; não deprecar |
| `public.aca_upsert_curso_v1(uuid, uuid, text, text, text, integer, uuid)` | Artefato 11:114. Definição em `supabase/migrations/20260402191500_aca_curso_projeto_pedagogico.sql:20`; não há chamada para o sufixo `_v1`. O runtime usa outra assinatura/nome, `aca_upsert_curso`, em `front_end/server/api/academico_oferta/cursos.post.ts:21` e `front_end/server/api/cursos.post.ts:24`. | legado sem uso evidenciado; a existência de uma RPC sucessora não descarta consumidor externo | manter pendente; confirmar ausência externa e então deprecar |
| `public.aca_vincular_modulo_ao_curso(uuid, uuid, uuid, uuid, integer, boolean)` | Artefato 11:132. Definição em `supabase/migrations/20260402191500_aca_curso_projeto_pedagogico.sql:86`; não há caller para esta assinatura. O runtime atual usa `aca_add_modulo_ao_curso` em `front_end/server/api/academico_oferta/curso_modulo.post.ts:20` e remoção separada em `curso_modulo.delete.ts:14`. | legado sem uso evidenciado; funções sucessoras locais não descartam consumidor externo | manter pendente; confirmar ausência externa e então deprecar |

### Lacunas acadêmicas

- `aca_sync_processo_seletivo_inscricao_context` e `aca_sync_processos_programa` não devem ser tratados como RPCs públicas comuns: o SQL comprova dependência interna.
- Para as seis candidatas legadas, não há evidência local de caller, mas não há consulta a logs ou consumidores externos.
- O fato de uma assinatura sucessora ser usada pelo BFF não comprova que a assinatura antiga não seja chamada diretamente por integração externa.

## Decisão desta triagem

Nenhuma das 27 assinaturas recebe autorização para migration nesta etapa.

1. **Financeiro (17):** manter pendente. Não conceder `authenticated`, não revogar ACL com base apenas na ausência local e não deprecar antes de verificar consumidores externos/telemetria.
2. **LMS `lms_list_itens_do_bloco`:** manter pendente; depreciação só depois de confirmar ausência de uso.
3. **LMS `lms_programas_do_docente`:** tratar como helper interno; qualquer ACL futura deve proteger o encadeamento autenticado e remover acesso direto privilegiado sem quebrar as RPCs docentes.
4. **Acadêmico:** manter pendentes as seis candidatas legadas; tratar os dois sincronizadores como dependências internas, com `auth.uid()`/RLS dos chamadores fechados antes de qualquer ACL.

## Próxima etapa proposta

Fazer uma rodada read-only específica de confirmação de uso externo e dependências remotas:

1. consultar logs/telemetria de chamadas RPC por nome e assinatura;
2. conferir consumidores externos documentados, automações e jobs fora do repositório;
3. para os três internos, validar o encadeamento de privilégios e RLS dos chamadores;
4. somente depois separar: lote de depreciação, lote de `authenticated` e lote de helpers internos.

Até essa rodada, a decisão segura é **manter pendente**. Nenhuma migration, alteração de código, banco remoto, commit ou push foi feita nesta etapa.

## Validação

- [x] 17 assinaturas financeiras reconciliadas.
- [x] 2 assinaturas LMS suspensas reconciliadas.
- [x] 8 assinaturas acadêmicas reconciliadas, contando a interseção uma única vez.
- [x] `database.types.ts` e migrations não foram tratados como caller.
- [x] Chamadas runtime, padrões dinâmicos, workers, Edge Functions, triggers/dependências SQL e documentação foram triados dentro do escopo disponível.
- [x] Lacunas de logs, consumidores externos e catálogo remoto ao vivo registradas explicitamente.
- [x] Nenhum SQL criado ou alterado.
- [ ] Revisão do documento pelo revisor.
