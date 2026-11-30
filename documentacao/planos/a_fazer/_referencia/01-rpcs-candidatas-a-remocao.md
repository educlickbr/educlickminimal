# RPCs candidatas a remoção

**Data:** 2026-11-30  
**Status:** tarefa a fazer — inventário candidato; nenhuma remoção autorizada.

## Objetivo

Registrar RPCs que não possuem caller runtime local evidenciado e que podem ser candidatas a depreciação e remoção futura.

O banco é compartilhado pelo EduClick, CRM e financeiro familiar. Portanto, ausência de caller neste repositório **não prova ausência de uso**. Nenhuma função deve ser removida apenas com base nesta lista.

## Resumo

| Domínio | Candidatas | Observação |
|---|---:|---|
| Financeiro | 17 | Nenhum caller local encontrado; consumidor externo ainda não descartado. |
| LMS | 1 | `lms_list_itens_do_bloco` não tem caller local evidenciado. |
| Acadêmico/ACD | 6 | Sem caller local evidenciado; alguns contratos são compartilhados. |
| **Total** | **24** | Lista de investigação, não de execução. |

## Financeiro

Todas as assinaturas abaixo foram classificadas como legado sem uso evidenciado na triagem local. O sistema financeiro pode estar fora deste workspace.

- `public.delete_categoria_segura(uuid, boolean)`
- `public.delete_conta_segura(uuid, boolean)`
- `public.fin_delete_lancamento(uuid, uuid)`
- `public.fin_get_dashboard_calendario(uuid, date)`
- `public.fin_get_dashboard_categorias(uuid, date, uuid)`
- `public.fin_get_lancamentos(uuid, uuid, uuid, uuid, date, date, boolean, boolean)`
- `public.fin_get_top_categorias(uuid, integer)`
- `public.fin_get_top_categorias_periodo(uuid, text, text, integer)`
- `public.fin_get_top_contas(uuid, integer)`
- `public.fin_get_top_contas_periodo(uuid, text, text, integer)`
- `public.fin_get_top_locais(uuid, integer)`
- `public.fin_get_top_locais_periodo(uuid, text, text, integer)`
- `public.fin_upsert_lancamento(uuid, uuid, uuid, uuid, uuid, text, numeric, text, date, boolean, integer, boolean, uuid, uuid, uuid)`
- `public.get_categorias_hierarquicas(uuid, integer, integer, integer)`
- `public.get_contas_hierarquicas(uuid, integer, integer, integer)`
- `public.upsert_categoria_nome(uuid, text, text, uuid, integer, uuid)`
- `public.upsert_conta_nome(uuid, text, public.fin_tipo_conta, uuid, integer, uuid)`

## LMS

- `public.lms_list_itens_do_bloco(uuid)` — não há caller runtime local evidenciado; confirmar telemetria e consumidores externos antes de qualquer depreciação.

`public.lms_programas_do_docente(uuid)` não entra como candidata: é helper interno chamado por RPCs docentes e deve ser preservado até a revisão de ACL/RLS do encadeamento.

## Acadêmico/ACD

- `public.aca_get_contexto_por_url(text)` — contrato compartilhado de contexto por URL; confirmar substituição e consumidores externos antes de deprecar.
- `public.aca_get_minhas_matriculas()`
- `public.aca_listar_atribuicoes(uuid, uuid, uuid, integer, integer)`
- `public.aca_marcar_convite_enviado(uuid)`
- `public.aca_upsert_curso_v1(uuid, uuid, text, text, text, integer, uuid)`
- `public.aca_vincular_modulo_ao_curso(uuid, uuid, uuid, uuid, integer, boolean)`

As funções `aca_sync_processo_seletivo_inscricao_context()` e `aca_sync_processos_programa(...)` não entram como candidatas: possuem dependências internas de trigger ou de outras funções SQL.

## Fora desta lista

Não são candidatas desta tarefa:

- `app_resolver_entidade_por_dominio(text)` e `app_resolver_entidade_por_id(uuid)`: resolvers legados compartilhados, com contrato público expandido.
- `nxt_get_user_session_v1(uuid)` e `app_get_minha_sessao(uuid)`: contratos legados de sessão.
- `app_resolver_entidade_por_dominio_auth(text)`, `app_resolver_entidade_por_id_auth(uuid)` e `nxt_get_user_session_v2(uuid)`: contratos aditivos do lote aplicado.
- Helpers internos de RPCs, triggers e funções chamadas por outras funções SQL.
- `user_produto`: é tabela, não RPC, e deve ser tratada em tarefa própria.

`SECURITY DEFINER`, `anon` ou `service_role` isoladamente não são critério suficiente para remover uma RPC. Primeiro é necessário fechar caller, contrato, RLS/helpers e janela de observação.

## Procedimento obrigatório antes de qualquer remoção

1. Consultar logs/telemetria por nome e assinatura.
2. Confirmar consumidores externos: CRM, financeiro, jobs, Edge Functions e integrações fora deste repositório.
3. Conferir dependências SQL, triggers, views, policies e overloads.
4. Marcar a função como depreciada e impedir novos callers.
5. Aplicar primeiro uma migration de restrição de execução, mantendo a função durante uma janela de observação.
6. Somente após evidência de ausência de uso, preparar migration separada de `DROP FUNCTION` com assinatura completa.
7. Validar os três sistemas consumidores antes e depois de cada lote.

## Fonte da triagem

- [Triagem das RPCs sem caller](../multientidade-permissoes-pontos-1-2/19-triagem-rpcs-sem-caller.md)
- [Inventário de higiene e compatibilidade](../multientidade-permissoes-pontos-1-2/23-inventario-higiene-rpcs-compatibilidade.md)

## Relação com o item 1

O tratamento operacional do item 1 — `SECURITY`, grants e `search_path` das migrations aplicadas — está concluído e validado remotamente. Esta lista mantém a etapa posterior de depreciação/remoção organizada, sem misturar limpeza futura com a correção de segurança já aplicada.

## Próxima etapa

Encerrar esta tarefa somente depois de produzir uma matriz de callers externos e decidir, RPC por RPC, entre:

- manter;
- restringir ACL;
- marcar como depreciada;
- remover em migration própria.

