# Registro — Lote Financeiro: privilégios `authenticated`

**Data:** 2026-11-24
**Status:** pendente de revisão; 17 catalogadas, 0 aprovadas; não aplicado
**Migration:** `supabase/migrations/20261124111000_lote_financeiro_grants_authenticated.sql`

**Decisão:** a migration é somente draft. Nenhum dos 17 pares `REVOKE`/`GRANT` está aprovado para aplicação até reconciliar callers runtime, RLS/helpers e testes allow/deny.

## Objetivo

Preparar, sem autorização de aplicação, uma proposta para restringir o `EXECUTE` das assinaturas financeiras remotas atuais ao papel `authenticated` depois que os callers e as pré-condições de segurança forem reconciliados.

Esta etapa é deliberadamente limitada a privilégios. Ela não recria funções, não reescreve corpos, não altera `SECURITY INVOKER`/`SECURITY DEFINER` e não altera RLS. A autorização sobre dados continua dependendo da execução como invoker e das policies existentes.

## Fontes de autoridade

- `09-inventario-rpcs-financeiro.md`: inventário financeiro, domínio, referência a `database.types.ts` e identificação de overloads históricos; não é evidência de caller runtime.
- `10-inventario-acl-remoto-20261122.md`: autoridade para as assinaturas e ACL remotos atuais.
- A instrução desta rodada fixa as assinaturas exatas quando o inventário local ainda registra uma definição histórica divergente.

## Escopo exato

**Total catalogado: 17 assinaturas remotas; total aprovado para aplicação: 0.**

| Assinatura remota exata | Observação de segurança | Ação |
|---|---|---|
| `public.delete_categoria_segura(uuid, boolean)` | Remoto atual: `INVOKER`; migration local antiga registrava `DEFINER` | proposta de `REVOKE` de `PUBLIC`, `anon`, `service_role`; proposta de `GRANT` somente a `authenticated`; **não aprovada** |
| `public.delete_conta_segura(uuid, boolean)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.fin_delete_lancamento(uuid, uuid)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.fin_get_dashboard_calendario(uuid, date)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.fin_get_dashboard_categorias(uuid, date, uuid)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.fin_get_lancamentos(uuid, uuid, uuid, uuid, date, date, boolean, boolean)` | Remoto atual: `INVOKER`; overloads locais anteriores excluídos | mesma proposta; **não aprovada** |
| `public.fin_get_top_categorias(uuid, integer)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.fin_get_top_categorias_periodo(uuid, text, text, integer)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.fin_get_top_contas(uuid, integer)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.fin_get_top_contas_periodo(uuid, text, text, integer)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.fin_get_top_locais(uuid, integer)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.fin_get_top_locais_periodo(uuid, text, text, integer)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.fin_upsert_lancamento(uuid, uuid, uuid, uuid, uuid, text, numeric, text, date, boolean, integer, boolean, uuid, uuid, uuid)` | Remoto atual: `INVOKER`; overload local sem `p_id_local` excluído | mesma proposta; **não aprovada** |
| `public.get_categorias_hierarquicas(uuid, integer, integer, integer)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.get_contas_hierarquicas(uuid, integer, integer, integer)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |
| `public.upsert_categoria_nome(uuid, text, text, uuid, integer, uuid)` | Remoto atual: `INVOKER`; migrations locais antigas registravam `DEFINER` | mesma proposta; **não aprovada** |
| `public.upsert_conta_nome(uuid, text, public.fin_tipo_conta, uuid, integer, uuid)` | Remoto atual: `INVOKER` | mesma proposta; **não aprovada** |

## Callers e ambiguidades

- O artefato 09 cita somente `front_end/app/types/database.types.ts`; esse arquivo é referência de tipos e não é caller runtime, não demonstra uso pelo BFF e não autoriza grants.
- O artefato 11 marca explicitamente as 17 assinaturas financeiras como sem caller runtime confirmado. Portanto, não há evidência de BFF, job, webhook ou outro consumidor autorizado que permita considerar qualquer um dos 17 grants aprovável.
- A migration permanece draft para eventual uso após a reconciliação; neste momento, nenhum dos 17 pares está autorizado para aplicação.
- Não há ambiguidade de overload no lote: cada linha usa a identidade completa da função remota, com todos os tipos de argumento na ordem atual.
- Overloads históricos locais ausentes do artefato 10 não foram incluídos, especialmente as versões antigas de `fin_get_lancamentos`, `fin_upsert_lancamento`, `upsert_categoria_nome` e `upsert_conta_nome`.
- `numeric` representa a identidade PostgreSQL da assinatura; precisão declarada na definição não cria outra identidade de função.
- A divergência entre migrations locais antigas e o ACL remoto atual foi tratada pelo artefato 10, que é a autoridade desta alteração de grants. A migration não tenta corrigir `SECURITY`.

## Evidência por tabela: RLS, helpers e testes/limitações

| Tabelas/superfície | Evidência RLS documentada | Helper/identidade | Testes necessários e limitação atual |
|---|---|---|---|
| `fin_categorias` | Policies locais/remotas documentadas para `admin` e `user_fin` da entidade, baseadas em claims `papel`/`entidades` | Não há helper financeiro por `auth.uid()` comprovado; o vínculo é resolvido pelo claim legado | `user_fin` na própria entidade versus outra, admin, usuário sem papel, `anon`, `service_role`; sem caller runtime não há cenário de aplicação fechado |
| `fin_contas` | Policies de SELECT/INSERT/UPDATE/DELETE para `admin` e `user_fin` em entidades próprias | Nenhum helper financeiro comprovado nesta rodada | CRUD próprio versus outra entidade, filtros por `p_id_entidade`, usuário autenticado sem `user_fin`; testes allow/deny ainda não executados |
| `fin_lancamentos` | Policies de entidade documentadas, mas as RPCs aceitam vários IDs e filtros que precisam ser reconciliados com `auth.uid()`/claims | Nenhum helper financeiro comprovado; `p_id_entidade` não pode ser autoridade isolada | leitura, criação, atualização e exclusão entre entidades; auditoria de `p_criado_por`; ausência de caller impede validar o fluxo real |
| `fin_locais` | A matriz 12 registra RLS/policies históricas do Financeiro; cobertura por operação e função precisa ser confirmada individualmente | Helper de membro/admin financeiro ainda é proposta, não evidência existente; helper por `auth.uid()` não foi comprovado | acesso próprio/terceiro, entidade sem vínculo, operações de escrita e `anon`; nenhum teste remoto executado |
| `get_categorias_hierarquicas`, `get_contas_hierarquicas` | As funções leem as superfícies de categorias/contas, mas o ACL e a assinatura não demonstram, sozinhos, o filtro de entidade efetivo | Não há helper por `auth.uid()` comprovado; dependência atual de claims globais `papel`/`entidades` precisa ser validada no caminho invoker | usuário sem papel, entidade fora dos claims, outra entidade, `anon` e `service_role`; testes allow/deny pendentes |

**Lacuna transversal:** as policies financeiras existentes usam claims globais (`papel` e `entidades`). Um helper que derive membro/admin diretamente de `auth.uid()` e do vínculo por entidade ainda não foi comprovado; portanto, `INVOKER + authenticated` permanece hipótese de desenho, não conclusão de segurança.

Esta matriz registra pré-condições, não autorização. O ACL remoto mostra privilégios existentes, mas não comprova que a remoção de `service_role`/`anon` preservará callers ou que `INVOKER + RLS` funcionará para cada operação.

## Racional para remover `service_role`

As 17 assinaturas são RPCs/helpers do domínio Financeiro e não foram identificadas como exceções de branding público, Auth Hook ou webhook Stripe. O `service_role` não deve ser usado como caminho de execução da aplicação para buscar ou alterar dados financeiros. A remoção do `EXECUTE` é a intenção da proposta, mas permanece sem aprovação enquanto não houver caller runtime, RLS/helpers e testes reconciliados.

Isso não concede acesso a dados por si só: o usuário autenticado ainda precisa satisfazer as policies das tabelas chamadas por cada função. Lacunas de RLS/helpers permanecem pré-condição para lotes posteriores de redesign; não são mascaradas por `service_role` nesta migration.

## Validações

- [x] Contagem do draft: 17 `REVOKE` e 17 `GRANT`; aprovados para aplicação: 0.
- [x] Cada `GRANT` do draft aponta para `authenticated` e nenhuma outra role.
- [x] Cada `REVOKE` do draft usa `PUBLIC`, `anon` e `service_role`.
- [x] Assinaturas conferidas contra o artefato 10; nenhum overload histórico local foi incluído.
- [x] Lacuna de caller registrada: artefato 09 só tem `database.types.ts` e artefato 11 não confirma caller runtime para nenhuma das 17.
- [x] Nenhuma instrução `CREATE OR REPLACE FUNCTION`.
- [x] Nenhuma alteração de corpo, RLS ou `SECURITY`.
- [x] Matriz por superfície/tabela com evidência RLS/helper e testes/limitações registrada.
- [x] Nenhuma alteração de callers, código de aplicação ou tipos.
- [x] Nenhum SQL remoto, commit ou push executado.
- [ ] Reconciliação de caller/runtime para as 17 assinaturas.
- [ ] Testes allow/deny por entidade, papel, identidade, `anon` e `service_role`.
- [ ] Aplicar no banco remoto — reservado para autorização posterior.
- [ ] Commit/push — reservado para autorização posterior.
