# Registro — Lote LMS: privilégios `authenticated`

**Data:** 2026-11-24
**Status:** pendente de revisão; 34 incluídas e 2 suspensas; não aplicado
**Migration:** `supabase/migrations/20261124110000_lote_lms_grants_authenticated.sql`

**Decisão:** as 34 assinaturas são apenas draft em revisão. Nenhuma está aprovada para aplicação até fechar a correspondência RLS/helpers e executar os testes allow/deny.

## Objetivo

Restringir o `EXECUTE` das assinaturas LMS que têm uso identificado por BFF autenticado, mais os helpers LMS necessários às RPCs e às policies do domínio, para que somente `authenticated` possa executá-los.

Esta etapa é deliberadamente limitada a privilégios. Ela não recria funções, não reescreve corpos, não altera `SECURITY INVOKER`/`SECURITY DEFINER` e não altera RLS. A autorização sobre dados permanece responsabilidade de `SECURITY INVOKER` e das policies existentes; lacunas de RLS/helpers serão tratadas em lote próprio.

## Fontes cruzadas

- `07-inventario-rpcs-lms.md`: inventário local por assinatura e helpers do domínio.
- `10-inventario-acl-remoto-20261122.md`: ACL remoto; as 34 assinaturas incluídas e as 2 suspensas constam do snapshot remoto, com os privilégios efetivos registrados nele.
- `11-correspondencia-assinaturas-callers.md`: correspondência remota/local, assinaturas efetivas e callers BFF.
- Busca local em `supabase/migrations`: confirma uso interno dos quatro helpers por RPCs/RLS.

## Assinaturas incluídas

| Grupo | Quantidade | Critério | Ação |
|---|---:|---|---|
| RPCs LMS com caller BFF | 30 | Caller `front_end/server/api/**` registrado no artefato 11 | `REVOKE EXECUTE` de `PUBLIC`, `anon`, `service_role`; `GRANT EXECUTE` somente a `authenticated` |
| Helpers LMS usados internamente | 4 | Chamados por RPCs LMS e/ou policies RLS; presentes no ACL remoto | mesma ação |
| **Total incluído na migration** | **34** | Assinaturas exatas do remoto, sem overload histórico local e com caller BFF ou uso interno comprovado | — |
| **Pendente, fora da migration** | **2** | Sem caller runtime confirmado; ACL isolado não é evidência suficiente para autorizar a mudança | não alterar até reconciliar caller/RLS/helpers/exceções |

### RPCs LMS com caller BFF

| Assinatura remota exata | Caller BFF registrado |
|---|---|
| `public.lms_associar_conteudo_bloco(uuid, uuid)` | `programacao_atividades/conteudo_bloco.post.ts` |
| `public.lms_delete_bloco(uuid, uuid)` | `programacao_atividades/blocos.delete.ts` |
| `public.lms_delete_conteudo(uuid, uuid)` | `programacao_atividades/conteudos.delete.ts` |
| `public.lms_delete_distribuicao(uuid, uuid)` | `programacao_atividades/distribuicao/index.delete.ts` |
| `public.lms_delete_operacional(uuid, uuid)` | `programacao_atividades/curriculo/index.delete.ts` |
| `public.lms_desassociar_conteudo_bloco(uuid, uuid)` | `programacao_atividades/conteudo_bloco.delete.ts` |
| `public.lms_finalizar_submissao_avaliacao(uuid, uuid, jsonb)` | `minhas_atividades/avaliacao/finalizar.post.ts` |
| `public.lms_get_avaliacao_completa(uuid, uuid)` | `programacao_atividades/avaliacao.get.ts` |
| `public.lms_get_avaliacao_para_aluno(uuid, uuid, uuid)` | `minhas_atividades/avaliacao.get.ts` |
| `public.lms_get_conteudos_do_aluno(uuid, uuid, uuid, text, uuid)` | `minhas_atividades/conteudos.get.ts` |
| `public.lms_get_curriculo_conteudos(uuid, uuid, text, uuid, boolean)` | `programacao_atividades/curriculo/conteudos.get.ts` |
| `public.lms_get_curriculo_estrutura(uuid, uuid)` | `minhas_atividades/estrutura.get.ts`; `programacao_atividades/curriculo/index.get.ts` |
| `public.lms_get_entrega_detalhe(uuid, text, uuid, uuid)` | `docente/entrega.get.ts` |
| `public.lms_get_programas_do_aluno(uuid, uuid)` | `minhas_atividades/programas.get.ts` |
| `public.lms_iniciar_submissao_avaliacao(uuid, uuid, uuid)` | `minhas_atividades/avaliacao/iniciar.post.ts` |
| `public.lms_list_blocos(uuid, integer, integer, text)` | `programacao_atividades/blocos.get.ts` |
| `public.lms_list_conteudos(uuid, integer, integer, text, text, uuid)` | `programacao_atividades/conteudos.get.ts` |
| `public.lms_list_conteudos_do_bloco(uuid)` | `programacao_atividades/bloco_itens.get.ts` |
| `public.lms_list_conteudos_entregas_docente(uuid, uuid)` | `docente/conteudos.get.ts` |
| `public.lms_list_distribuicoes(text, uuid)` | `programacao_atividades/distribuicao/index.get.ts` |
| `public.lms_list_entregas_conteudo(uuid, uuid, uuid)` | `docente/entregas.get.ts` |
| `public.lms_list_escopos_disponiveis(text, uuid)` | `programacao_atividades/distribuicao/escopos.get.ts` |
| `public.lms_list_programas_para_curriculo(uuid)` | `programacao_atividades/curriculo/programas.get.ts` |
| `public.lms_salvar_correcao(text, uuid, numeric, text, uuid, uuid)` | `docente/correcao.post.ts` |
| `public.lms_upsert_avaliacao_completa(uuid, uuid, text, text, jsonb, uuid, text, boolean, boolean)` | `programacao_atividades/avaliacao.post.ts` |
| `public.lms_upsert_bloco(uuid, uuid, text, text, text, uuid)` | `programacao_atividades/blocos.post.ts` |
| `public.lms_upsert_conteudo(uuid, uuid, text, text, text, uuid, text, uuid)` | `programacao_atividades/conteudos.post.ts` |
| `public.lms_upsert_distribuicao(uuid, uuid, uuid, uuid, uuid, uuid, uuid)` | `programacao_atividades/distribuicao/index.post.ts` |
| `public.lms_upsert_operacional(uuid, uuid, uuid, uuid, uuid, uuid, uuid, uuid, boolean, boolean, timestamptz, timestamptz, integer, integer, numeric, uuid)` | `programacao_atividades/curriculo/index.post.ts`; definição local não identificada, mas assinatura remota está no ACL/caller inventory |
| `public.lms_upsert_submissao_atividade(uuid, uuid, uuid, text, uuid, text)` | `minhas_atividades/atividade.post.ts` |

### Helpers incluídos

| Assinatura | Evidência de uso |
|---|---|
| `public.lms_user_expandido_id()` | Chamado por RPCs de aluno/docente/avaliação e correção para amarrar identidade a `auth.uid()` |
| `public.lms_usuario_eh_estudante()` | Chamado por policies/RLS e lógica de acesso do aluno |
| `public.lms_usuario_eh_gestor()` | Chamado por policies/RLS do LMS |
| `public.lms_usuario_pertence_entidade(uuid)` | Chamado por policies/RLS do LMS |

## Evidência por tabela: RLS, helpers e testes/limitações

| Tabelas/superfície | Evidência RLS documentada | Helper/identidade | Testes necessários e limitação atual |
|---|---|---|---|
| `user_expandido`, `aca_matricula` | A matriz 12 documenta leitura própria/admin e escopo de matrícula; a cobertura de cada operação LMS não foi provada por um único policy set | `lms_user_expandido_id()`; `auth.uid()` deve resolver o usuário real | aluno próprio versus matrícula de terceiro, entidade não vinculada, `anon`, `service_role`; ainda não executado remotamente |
| `lms_bloco`, `lms_conteudo`, `lms_conteudo_bloco`, `lms_conteudo_operacional`, `lms_distribuicao` | Migrations locais documentam policies `lms_*` para gestor; a matriz 12 exige confirmar escopo de membro/docente e entidade por tabela | `lms_usuario_pertence_entidade(uuid)`, `lms_usuario_eh_gestor()` | gestor da entidade correta versus outra entidade, docente sem vínculo, conteúdo não distribuído; existência de policy não prova cobertura completa |
| `lms_submissao_atividade`, `lms_submissao_avaliacao`, `lms_resposta_aluno`, `lms_progresso_aluno` | RLS é indicada na matriz 12, mas `USING`/`WITH CHECK` para aluno próprio e escrita de progresso precisam ser confirmados individualmente | `lms_user_expandido_id()`, `lms_usuario_eh_estudante()` | aluno de terceiro, tentativa de submeter/alterar progresso alheio, conteúdo fora da entidade; nenhum teste remoto executado |
| `lms_avaliacao`, `lms_pergunta`, `lms_resposta_possivel` | RLS e acesso de gestor/docente são indicados no inventário; o contrato de leitura/escrita por papel ainda não foi demonstrado por teste allow/deny | `lms_usuario_eh_gestor()`, `lms_usuario_pertence_entidade(uuid)` | docente sem escopo, alteração de nota/correção, avaliação de outra entidade; migration de grants não substitui essa validação |

Esta matriz é evidência de pré-condição, não autorização de RLS. O lote só pode ser aplicado depois que os testes allow/deny e os callers estiverem reconciliados.

## Assinaturas pendentes, fora da migration

As seguintes assinaturas permanecem fora da migration principal, apesar de aparecerem no ACL remoto:

| Assinatura | Motivo da suspensão | Próxima evidência exigida |
|---|---|---|
| `public.lms_list_itens_do_bloco(uuid)` | O artefato 11 não confirmou caller BFF/runtime; o inventário 07 e o ACL não substituem caller | localizar caller em BFF/runtime, job, webhook ou outro consumidor autorizado e cruzar RLS/helpers |
| `public.lms_programas_do_docente(uuid)` | O artefato 11 não confirmou caller BFF/runtime; o inventário 07 e o ACL não substituem caller | localizar caller em BFF/runtime, job, webhook ou outro consumidor autorizado e cruzar RLS/helpers |

## Exclusões e ambiguidades

### Correção de correspondência de callers

Conforme a inspeção registrada no [Adendo 21](./21-adendo-matriz-lms-dependencia-e-guards.md) e agora corrigida também no artefato 11, `lms_list_conteudos` possui somente o caller runtime `programacao_atividades/conteudos.get.ts`.

Os endpoints anteriormente associados de forma incorreta foram mantidos nas RPCs reais:

- `docente/conteudos.get.ts` → `lms_list_conteudos_entregas_docente`;
- `programacao_atividades/bloco_itens.get.ts` → `lms_list_conteudos_do_bloco`.

Essa correção não altera a contagem de 30 RPCs únicas do draft; apenas corrige a correspondência RPC → caller. O Adendo 21 permanece como evidência histórica da descoberta.

- `lms_list_itens_do_bloco` e `lms_programas_do_docente` não tinham caller BFF/runtime confirmado no artefato 11 e foram deliberadamente excluídas da migration. A existência no ACL remoto/artefato 10 e a indicação de alvo `authenticated` no inventário 07 não bastam para autorizar a mudança.
- Os quatro helpers (`lms_user_expandido_id`, `lms_usuario_eh_estudante`, `lms_usuario_eh_gestor` e `lms_usuario_pertence_entidade`) também não tinham caller BFF runtime, mas foram incluídos por serem usados internamente por RPCs/RLS.
- `lms_list_curriculo` permanece fora porque não existe como assinatura remota no artefato 10/11.
- Overloads históricos locais de `lms_associar_conteudo_bloco`, `lms_get_curriculo_conteudos`, `lms_list_conteudos`, `lms_upsert_avaliacao_completa`, `lms_upsert_conteudo` e `lms_upsert_operacional` não foram incluídos porque não aparecem como assinaturas remotas atuais no artefato 10/11. Não se deve inventar ACL para elas.
- `lms_upsert_operacional(...)` foi incluída apesar de não haver definição local correspondente, porque a assinatura remota e o caller BFF estão registrados nos artefatos 10/11. A migration só referencia a assinatura; não cria a função.
- As 34 assinaturas incluídas têm caller BFF ou uso interno documentado; não há caller delas em `supabase/functions`, Stripe webhook ou Auth Hook no inventário 11. Eventuais RPCs de hooks/webhooks permanecem fora deste lote; as duas suspensas exigem reconciliação própria.
- Não houve alteração de RLS, helpers, corpos de RPC, código BFF, `SECURITY INVOKER`/`SECURITY DEFINER`, banco remoto, commit ou push.

## Critérios de aceitação

- A migration contém somente 34 pares de `REVOKE EXECUTE` de `PUBLIC`, `anon` e `service_role`, seguidos de `GRANT EXECUTE` somente para `authenticated`.
- Cada linha usa a identidade completa da função remota, incluindo todos os argumentos; defaults não fazem parte da identidade PostgreSQL.
- Nenhuma instrução `CREATE OR REPLACE FUNCTION`, `ALTER FUNCTION ... SECURITY`, `SET ROLE`, `db push` ou acesso remoto está presente.
- O lote não inclui as duas funções sem caller runtime confirmado nem overloads históricos ausentes do remoto.
- O registro mantém as duas funções pendentes até haver caller, RLS/helpers e exceções reconciliados.
- O domínio permanece separado de identidade/onboarding, acadêmico, financeiro e comercial.

## Validações executadas

- [x] Cruzamento manual dos artefatos 07, 10 e 11.
- [x] Busca local dos helpers em migrations LMS/RLS.
- [x] Conferência de que não há caller inventariado em `supabase/functions`, Stripe ou Auth Hook.
- [x] Matriz por superfície/tabela com evidência RLS/helper e testes/limitações registrada.
- [x] As 34 assinaturas permanecem explicitamente como draft; nenhuma foi aprovada para aplicação.
- [ ] Caller/runtime das duas assinaturas pendentes — necessário antes de qualquer autorização.
- [ ] Testes remotos allow/deny por identidade, entidade, papel, `anon` e `service_role`.
- [ ] Aplicar no banco remoto — reservado para autorização posterior.
- [ ] Commit/push — reservado para autorização posterior.
