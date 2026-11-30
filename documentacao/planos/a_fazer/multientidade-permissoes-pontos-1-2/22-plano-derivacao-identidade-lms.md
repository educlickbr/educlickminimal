# Plano de derivação de identidade — LMS

**Data:** 2026-11-25  
**Status:** somente análise/documentação; não autoriza implementação, SQL, migration, commit ou push.  
**Fontes:** [matriz 20](./20-matriz-fechamento-lms.md), [Adendo 21](./21-adendo-matriz-lms-dependencia-e-guards.md), `11-correspondencia-assinaturas-callers.md`, `15-registro-lote-lms.md`, BFFs após os guards de sessão.

## 1. Objetivo e regra de identidade

Os guards dos 31 endpoints agora confirmam somente que existe sessão. Eles não corrigem os identificadores enviados pelo cliente. Este plano separa três identidades que não podem ser confundidas:

| Tipo semântico | Exemplo | Fonte confiável | Não deve ser confundido com |
|---|---|---|---|
| Usuário autenticado | `auth.users.id` | `serverSupabaseUser(event).id` ou `auth.uid()` dentro do banco | `user_expandido.id` |
| Usuário de aplicação | `user_expandido.id` | `lms_user_expandido_id()` a partir de `auth.uid()` | `auth.users.id` recebido no body |
| Entidade/tenant | `entidade.id` | seleção explícita validada por vínculo, papel e recurso | host/domínio/branding |
| Matrícula | `aca_matricula.id` | registro ligado ao `auth.uid()` e ao programa/entidade | UUID arbitrário enviado pelo cliente |
| Autoria | `user_expandido.id` | usuário expandido derivado da sessão | `usuario_id`, `p_usuario_id`, `id_usuario` enviados pelo cliente |

Regra principal: o domínio pode selecionar contexto de apresentação/branding, mas não é autoridade de autorização do LMS. Um `id_entidade` vindo do domínio, query ou body só pode continuar sendo seleção explícita depois de validado contra o usuário autenticado e o recurso solicitado.

## 2. Critérios de decisão

- **BFF-only:** a mudança pode normalizar ou rejeitar a entrada no endpoint sem alterar assinatura, helper, policy ou migration, desde que o banco já valide a autorização. Isso vale principalmente para filtros não autoritativos.
- **Helper/policy:** a segurança depende de comparar `auth.uid()`, vínculo, papel, matrícula ou entidade dentro do banco. BFF sozinho não é suficiente.
- **Nova assinatura/migration:** a RPC recebe uma identidade que não deveria ser fornecida pelo cliente ou mistura contratos de aluno/gestor. Deve haver assinatura nova, remoção de parâmetro ou corpo que derive a identidade internamente, com migration local.
- **Confirmado:** observado no caller, migration ou artefato remoto.
- **Inferido:** deduzido do contrato local ou do nome/tipo do parâmetro; precisa ser confirmado no corpo remoto/teste.
- **Bloqueado:** não pode entrar em migration autorizada até fechar a evidência indicada.

## 3. Mapa por endpoint/RPC

### 3.1 Docente

| Endpoint → RPC | Entrada atual e origem — arquivo/linha | Tipo semântico | Valor que deve ser derivado/validado | BFF-only ou mudança de banco | Bloqueio específico |
|---|---|---|---|---|---|
| `docente/conteudos.get.ts` → `lms_list_conteudos_entregas_docente(uuid, uuid)` | `front_end/server/api/docente/conteudos.get.ts:10,16-18`; `id_entidade` e `id_usuario` vêm de query. | `id_entidade` = `entidade.id`; `p_id_usuario` = `user_expandido.id`. | `p_id_usuario` deve ser `lms_user_expandido_id()` derivado de `auth.uid()`. `p_id_entidade` pode continuar seleção explícita somente após pertencimento + papel docente/gestor e vínculo do programa. | Não é BFF-only para `p_id_usuario`: a RPC compara o parâmetro com o helper e a assinatura ainda aceita valor arbitrário; requer helper/contrato de RPC e policy. Entidade requer helper/policy; migration se a assinatura for simplificada. | `lms_programas_do_docente` é a 5ª dependência obrigatória; falta fechar identidade, entidade, ACL e teste transitivo. |
| `docente/correcao.post.ts` → `lms_salvar_correcao(text, uuid, numeric, text, uuid, uuid)` | `front_end/server/api/docente/correcao.post.ts:10,12,17-18`; `id_entidade` e `id_usuario` vêm do body. | `p_id_entidade` = `entidade.id`; `p_id_usuario` = `user_expandido.id`; autoria da correção. | Derivar `p_id_usuario` do usuário expandido da sessão; validar entidade contra conteúdo/submissão e papel de correção. | Requer helper/policy e provavelmente nova assinatura ou corpo que remova a autoridade de `p_id_usuario`; BFF não deve apenas trocar por `serverSupabaseUser().id`, pois isso seria `auth.users.id`. | A definição local restringe ao criador do conteúdo, não necessariamente a todo docente atribuído; contrato ainda precisa ser decidido. |
| `docente/entrega.get.ts` → `lms_get_entrega_detalhe(uuid, text, uuid, uuid)` | `front_end/server/api/docente/entrega.get.ts:10,16,19-20`; `id_entidade` e `id_usuario` vêm de query; `id_submissao` é recurso. | `id_entidade` = `entidade.id`; `p_id_usuario` = `user_expandido.id`; `id_submissao` = submissão. | Derivar usuário expandido da sessão; validar entidade/submissão pelo conteúdo e programa atribuído. `tipo` deve ser enum/allowlist, não identidade. | Requer helper/policy e contrato de RPC para eliminar confiança em `p_id_usuario`; entidade permanece explícita somente após validação de recurso. | Retorno contém resposta, nota e gabarito; qualquer falha de vínculo é vazamento sensível. |
| `docente/entregas.get.ts` → `lms_list_entregas_conteudo(uuid, uuid, uuid)` | `front_end/server/api/docente/entregas.get.ts:10,16,18-19`; `id_entidade` e `id_usuario` vêm de query; `id_conteudo` é recurso. | `id_entidade` = `entidade.id`; `p_id_usuario` = `user_expandido.id`. | Derivar usuário expandido; validar entidade e conteúdo por autoria/atribuição docente. | Requer helper/policy; nova assinatura ou body derivado é preferível. Não é seguro corrigir apenas substituindo com `serverSupabaseUser().id`. | A dependência `lms_programas_do_docente` lê atribuições acadêmicas; precisa de contrato próprio antes do lote. |

### 3.2 Fluxos do aluno

| Endpoint → RPC | Entrada atual e origem — arquivo/linha | Tipo semântico | Valor que deve ser derivado/validado | BFF-only ou mudança de banco | Bloqueio específico |
|---|---|---|---|---|---|
| `minhas_atividades/atividade.post.ts` → `lms_upsert_submissao_atividade(uuid, uuid, uuid, text, uuid, text)` | `front_end/server/api/minhas_atividades/atividade.post.ts:10,12,14-15`; `id_entidade` e `id_matricula` vêm do body. | `id_entidade` = `entidade.id`; `id_matricula` = `aca_matricula.id`. | Validar matrícula ligada a `auth.uid()`, ao conteúdo/programa e à entidade; não derivar matrícula do domínio. | Requer helper/policy/RLS; pode manter matrícula explícita como alvo depois da validação, mas não é BFF-only. | `p_status` e IDs de arquivo também são entrada de negócio; esta etapa não os altera. |
| `minhas_atividades/avaliacao.get.ts` → `lms_get_avaliacao_para_aluno(uuid, uuid, uuid)` | `front_end/server/api/minhas_atividades/avaliacao.get.ts:10,16,18-19`; `id_entidade` e `id_matricula` vêm de query. | Entidade + matrícula. | Validar que a matrícula pertence ao usuário autenticado, ao programa/conteúdo e à entidade. | Requer helper/policy/RPC; BFF pode rejeitar divergência, mas não deve ser a única barreira. | A RPC local valida matrícula própria, mas a entidade precisa permanecer coerente com o recurso. |
| `minhas_atividades/avaliacao/finalizar.post.ts` → `lms_finalizar_submissao_avaliacao(uuid, uuid, jsonb)` | `front_end/server/api/minhas_atividades/avaliacao/finalizar.post.ts:10,12,14`; `id_entidade` vem do body; `id_submissao` é body. | Entidade + submissão de avaliação. | Derivar/validar a entidade pela submissão e matrícula do `auth.uid()`; o cliente não deve escolher entidade independente. | Requer policy/helper e revisão da assinatura/corpo: a definição local recebe `p_id_entidade`, mas não o usa na seleção principal. | Risco confirmado na matriz 20: o parâmetro de entidade pode ser divergente e as respostas podem apontar para pergunta de outra avaliação. |
| `minhas_atividades/avaliacao/iniciar.post.ts` → `lms_iniciar_submissao_avaliacao(uuid, uuid, uuid)` | `front_end/server/api/minhas_atividades/avaliacao/iniciar.post.ts:10,12,14-15`; `id_entidade` e `id_matricula` vêm do body. | Entidade + matrícula. | Matrícula deve ser do `auth.uid()`, do programa/conteúdo e da entidade; entidade explícita só depois dessa validação. | Requer helper/policy/RLS; a assinatura pode permanecer se o corpo validar a relação, mas isso depende de teste remoto. | Limite de tentativas, prazo e entidade precisam ser testados em conjunto. |
| `minhas_atividades/conteudos.get.ts` → `lms_get_conteudos_do_aluno(uuid, uuid, uuid, text, uuid)` | `front_end/server/api/minhas_atividades/conteudos.get.ts:10,16,18-19`; `id_entidade`, `id_matricula` e escopo vêm de query. | Entidade + matrícula; `escopo_id` é recurso acadêmico. | Validar matrícula própria e relação com programa, entidade e escopo; não derivar entidade do domínio. | Requer helper/policy/RLS; `id_entidade` pode continuar seleção explícita apenas depois da validação de matrícula/recurso. | Policies de conteúdo/distribuição são por entidade em alguns caminhos, não necessariamente por matrícula; exige testes por todos os escopos. |
| `minhas_atividades/estrutura.get.ts` → `lms_get_curriculo_estrutura(uuid, uuid)` | `front_end/server/api/minhas_atividades/estrutura.get.ts:10,17,19`; `id_entidade` vem de query; programa é query. | Entidade + programa. | Para aluno, validar programa ligado à matrícula do `auth.uid()`; para entidade, validar pertencimento ao programa. | Requer policy/helper ou contrato separado para aluno; BFF-only não basta. | A mesma RPC é compartilhada por aluno e área administrativa, sem contrato de matrícula no corpo local. |
| `minhas_atividades/programas.get.ts` → `lms_get_programas_do_aluno(uuid, uuid)` | `front_end/server/api/minhas_atividades/programas.get.ts:10,16-18`; `id_entidade` e `id_usuario` vêm de query. | Entidade + `p_id_usuario` = `user_expandido.id`. | `p_id_usuario` deve ser `lms_user_expandido_id()`; entidade deve ser derivada/validada pelas matrículas próprias. | Requer helper/assinatura ou corpo derivado; não passar `serverSupabaseUser().id` diretamente. | A definição local compara `p_id_usuario` com `lms_user_expandido_id()`, mas ainda aceita o parâmetro do cliente. |

### 3.3 Avaliação e programação

| Endpoint → RPC | Entrada atual e origem — arquivo/linha | Tipo semântico | Valor que deve ser derivado/validado | BFF-only ou mudança de banco | Bloqueio específico |
|---|---|---|---|---|---|
| `programacao_atividades/avaliacao.get.ts` → `lms_get_avaliacao_completa(uuid, uuid)` | `front_end/server/api/programacao_atividades/avaliacao.get.ts:10,16,18`; `id_entidade` vem de query; conteúdo é query. | Entidade + conteúdo. | Entidade deve ser validada para o papel gestor/docente e para o conteúdo; não é autorização de aluno. | Requer policy/contrato de papel; BFF pode selecionar entidade, mas não substituir a proteção de gabarito. | A RPC completa retorna `correta`; precisa ser separada da leitura do aluno antes de qualquer lote. |
| `programacao_atividades/avaliacao.post.ts` → `lms_upsert_avaliacao_completa(uuid, uuid, text, text, jsonb, uuid, text, boolean, boolean)` | `front_end/server/api/programacao_atividades/avaliacao.post.ts:10,12,14,21`; `id_entidade` e `usuario_id` vêm do body. | Entidade + autoria = `user_expandido.id`. | `p_usuario_id` deve ser derivado da sessão; entidade validada para gestor/docente e conteúdo. | Requer helper/policy e nova assinatura ou corpo derivado; BFF sozinho não deve autorizar replace de avaliação. | Operação substitui perguntas/alternativas e aceita gabarito no JSON. |
| `programacao_atividades/blocos.delete.ts` → `lms_delete_bloco(uuid, uuid)` | `front_end/server/api/programacao_atividades/blocos.delete.ts:10-11,17,19`; `id_entidade` vem do body; `id` é bloco. | Entidade + recurso bloco. | Validar que o bloco pertence à entidade do usuário gestor; seleção explícita é aceitável após essa validação. | Não exige nova assinatura por identidade, mas exige helper/policy/RLS; BFF pode fazer validação de formato, não ser a única autorização. | Integridade dos filhos/FKs e cross-tenant precisam de teste. |
| `programacao_atividades/blocos.get.ts` → `lms_list_blocos(uuid, integer, integer, text)` | `front_end/server/api/programacao_atividades/blocos.get.ts:10,16-17`; `id_entidade` vem de query. | Entidade selecionada. | Validar membro/gestor da entidade; não derivar do host. | Helper/policy; assinatura pode permanecer. | Contagem de itens e lista devem respeitar o mesmo escopo RLS. |
| `programacao_atividades/blocos.post.ts` → `lms_upsert_bloco(uuid, uuid, text, text, text, uuid)` | `front_end/server/api/programacao_atividades/blocos.post.ts:10,12,14,18`; `id_entidade` e `usuario_id` vêm do body. | Entidade + autoria = `user_expandido.id`. | Derivar `p_usuario_id` de `lms_user_expandido_id()`; validar entidade e papel gestor. | `p_usuario_id` exige helper/assinatura/corpo/migration; entidade exige helper/policy. | Auditoria de criador/modificador pode ser falsificada se permanecer body-authoritative. |
| `programacao_atividades/conteudos.delete.ts` → `lms_delete_conteudo(uuid, uuid)` | `front_end/server/api/programacao_atividades/conteudos.delete.ts:10-11,17,19`; `id_entidade` vem do body; `id` é conteúdo. | Entidade + recurso conteúdo. | Validar conteúdo pertencente à entidade e papel gestor; entidade explícita pode permanecer como contexto validado. | Helper/policy/RLS; assinatura não precisa mudar só por identidade. | Dependências e delete cross-tenant precisam de teste. |
| `programacao_atividades/conteudos.get.ts` → `lms_list_conteudos(uuid, integer, integer, text, text, uuid)` | `front_end/server/api/programacao_atividades/conteudos.get.ts:10,16-17`; `id_entidade` e `criado_por` vêm de query. | Entidade; `criado_por` = filtro por `user_expandido.id`, não identidade de sessão por si só. | Validar entidade para o papel permitido. `criado_por` pode permanecer filtro explícito se não ampliar acesso e se a RPC limitar linhas à entidade. | Filtro `criado_por`: BFF-only para formato/seleção. Entidade: helper/policy; nova assinatura não é obrigatória. | A correspondência oficial foi corrigida: este é o único caller real de `lms_list_conteudos`. |
| `programacao_atividades/conteudos.post.ts` → `lms_upsert_conteudo(uuid, uuid, text, text, text, uuid, text, uuid)` | `front_end/server/api/programacao_atividades/conteudos.post.ts:10,12,14,20`; `id_entidade` e `usuario_id` vêm do body. | Entidade + autoria = `user_expandido.id`. | Derivar `p_usuario_id`; validar entidade/papel gestor e recurso em update. | Requer helper/assinatura/corpo/migration para autoria; policy para entidade. | `p_usuario_id` grava criador/modificador e não pode ser aceito do cliente. |
| `programacao_atividades/curriculo/conteudos.get.ts` → `lms_get_curriculo_conteudos(uuid, uuid, text, uuid, boolean)` | `front_end/server/api/programacao_atividades/curriculo/conteudos.get.ts:10,16,18`; `id_entidade` vem de query; escopo/programa também. | Entidade + programa/escopo. | Validar entidade e programa/escopo para gestor; `incluir_catalogo=true` requer papel de gestão. | Helper/policy; contrato de retorno/role pode exigir separação de RPC, não apenas BFF. | Catálogo inclui criador e blocos; aluno não deve obter contrato administrativo por seleção de query. |
| `programacao_atividades/curriculo/index.delete.ts` → `lms_delete_operacional(uuid, uuid)` | `front_end/server/api/programacao_atividades/curriculo/index.delete.ts:10-11,17,19`; `id_entidade` vem do body; `id` é operacional. | Entidade + recurso operacional. | Validar entidade do registro e papel gestor; não confiar no body isoladamente. | Helper/policy; corpo remoto efetivo ainda precisa ser confirmado, mas a assinatura pode permanecer. | Definição remota da assinatura não foi localizada localmente; bloqueia migration até reconciliação. |
| `programacao_atividades/curriculo/index.get.ts` → `lms_get_curriculo_estrutura(uuid, uuid)` | `front_end/server/api/programacao_atividades/curriculo/index.get.ts:10,16,18`; `id_entidade` vem de query. | Entidade + programa. | Validar papel e pertencimento à entidade; entidade pode ser seleção explícita depois da policy. | Helper/policy; mesma RPC compartilhada com aluno pode exigir separação de contrato. | Não presumir que o domínio/host determina a entidade autorizada. |
| `programacao_atividades/curriculo/index.post.ts` → `lms_upsert_operacional(...)` | `front_end/server/api/programacao_atividades/curriculo/index.post.ts:10,12-13,28`; `id_entidade` e `usuario_id` vêm do body; programa/área/componente/módulo/ciclo/calendário também vêm do body. | Entidade + autoria = `user_expandido.id`; demais IDs são recursos acadêmicos. | Derivar autoria; validar entidade e coerência de todos os escopos com o programa. | Autoria exige helper/assinatura/corpo/migration; entidade/escopos exigem policies acadêmicas e LMS. | Assinatura remota existe sem definição local exata; forte bloqueio para qualquer migration. |
| `programacao_atividades/curriculo/programas.get.ts` → `lms_list_programas_para_curriculo(uuid)` | `front_end/server/api/programacao_atividades/curriculo/programas.get.ts:10,16-17`; `id_entidade` vem de query. | Entidade selecionada. | Validar papel de currículo/gestor e pertencimento à entidade; não derivar do domínio. | Helper/policy acadêmica; assinatura pode permanecer. | O artefato 13 não fecha as policies das tabelas acadêmicas usadas. |

### 3.4 Distribuição

| Endpoint → RPC | Entrada atual e origem — arquivo/linha | Tipo semântico | Valor que deve ser derivado/validado | BFF-only ou mudança de banco | Bloqueio específico |
|---|---|---|---|---|---|
| `programacao_atividades/distribuicao/escopos.get.ts` → `lms_list_escopos_disponiveis(text, uuid)` | `front_end/server/api/programacao_atividades/distribuicao/escopos.get.ts:10,16,18`; `id_entidade` vem de query; tipo de escopo também. | Entidade + recurso acadêmico de escopo. | Validar entidade e papel de currículo; consultar somente áreas/cursos/módulos/componentes da entidade permitida. | Helper/policy acadêmica; BFF não é suficiente. | RLS das tabelas `aca_*` não está fechada na evidência remota disponível. |
| `programacao_atividades/distribuicao/index.delete.ts` → `lms_delete_distribuicao(uuid, uuid)` | `front_end/server/api/programacao_atividades/distribuicao/index.delete.ts:10-11,17,19`; `id_entidade` vem do body; `id` é distribuição. | Entidade + recurso distribuição. | Validar que a distribuição pertence à entidade e que o usuário é gestor autorizado. | Helper/policy/RLS; assinatura pode permanecer. | Testar ID de distribuição com entidade divergente. |
| `programacao_atividades/distribuicao/index.post.ts` → `lms_upsert_distribuicao(...)` | `front_end/server/api/programacao_atividades/distribuicao/index.post.ts:10,12-13,19`; `id_entidade` e `usuario_id` vêm do body; conteúdo/escopos também. | Entidade + autoria = `user_expandido.id`; conteúdo/área/curso/módulo/componente são recursos. | Derivar autoria; validar conteúdo e exatamente um escopo dentro da entidade; não aceitar associação cross-tenant. | Autoria requer helper/assinatura/corpo/migration; entidade/recursos requerem policy. | A função local não prova que conteúdo e escopo pertencem à mesma entidade. |

## 4. Endpoints que não recebem identidade listada

Estes quatro endpoints não recebem `p_usuario_id`, `p_id_usuario`, `id_matricula`, `p_id_entidade`, `id_entidade` nem ID de autoria no caller atual:

| Endpoint → RPC | IDs recebidos | Regra de segurança |
|---|---|---|
| `programacao_atividades/bloco_itens.get.ts` → `lms_list_conteudos_do_bloco` | `id_bloco` | Validar o bloco e a entidade por RLS; não derivar identidade a partir do ID do bloco. |
| `programacao_atividades/conteudo_bloco.delete.ts` → `lms_desassociar_conteudo_bloco` | `id_conteudo`, `id_bloco` | Validar ambos os recursos e a mesma entidade; a associação não deve depender de caller anon. |
| `programacao_atividades/conteudo_bloco.post.ts` → `lms_associar_conteudo_bloco` | `id_conteudo`, `id_bloco` | Validar conteúdo e bloco na mesma entidade e papel gestor. |
| `programacao_atividades/distribuicao/index.get.ts` → `lms_list_distribuicoes` | `escopo`, `escopo_id` | Validar o escopo como recurso autorizado; `escopo_id` não é identidade nem autoridade de entidade. |

Não há campos de rota nos 31 endpoints atuais; as origens encontradas são body ou query.

## 5. Onde `id_entidade` pode permanecer seleção explícita

`id_entidade` não precisa ser removido automaticamente de todas as assinaturas. Ele pode permanecer como seleção de contexto nos seguintes casos, desde que a autorização seja no banco e os testes comprovem o vínculo:

| Contexto | Condição mínima |
|---|---|
| Gestão de conteúdo, blocos, avaliação, distribuição e currículo | `auth.uid()` → papel gestor/docente autorizado → pertencimento à entidade → recurso pertence à mesma entidade. |
| Leitura docente | usuário expandido derivado → criador ou atribuição docente → programa/conteúdo/submissão na entidade selecionada. |
| Leitura do aluno | `auth.uid()` → matrícula própria → programa/conteúdo/escopo e entidade coerentes. |
| Filtros administrativos | o filtro pode ser explícito, mas nunca pode ampliar as linhas que RLS/helper já autorizam. |

O domínio pode sugerir a entidade ativa para a interface, mas não substitui nenhuma dessas verificações. O resolver público de branding permanece separado do contrato de autorização LMS.

## 6. Classificação consolidada de mudanças

| Classe | Endpoints/RPCs | Ação futura |
|---|---|---|
| Autoria que não deve vir do cliente | `lms_salvar_correcao`, `lms_upsert_avaliacao_completa`, `lms_upsert_bloco`, `lms_upsert_conteudo`, `lms_upsert_distribuicao`, `lms_upsert_operacional` | Derivar `user_expandido.id` com helper/RPC; remover ou neutralizar parâmetros autoritativos em assinatura/corpo. |
| Usuário docente/aluno passado como parâmetro | `lms_list_conteudos_entregas_docente`, `lms_list_entregas_conteudo`, `lms_get_entrega_detalhe`, `lms_get_programas_do_aluno` | Preferir assinatura sem `p_id_usuario` ou validação interna obrigatória contra `lms_user_expandido_id()`. |
| Matrícula recebida pelo cliente | `lms_upsert_submissao_atividade`, `lms_get_avaliacao_para_aluno`, `lms_iniciar_submissao_avaliacao`, `lms_get_conteudos_do_aluno` | Manter como alvo explícito somente com helper/policy de matrícula própria; não aceitar UUID arbitrário como autoridade. |
| Entidade como seleção de contexto | Demais RPCs com `p_id_entidade`/`id_entidade` | Pode permanecer explícita após pertencimento, papel e recurso; não derivar do domínio. |
| Filtro de autoria não autoritativo | `lms_list_conteudos` com `criado_por` | Pode permanecer filtro explícito, desde que RLS limite a entidade e o papel; BFF pode normalizar formato. |
| Dependência docente | `lms_programas_do_docente(uuid)` | Tratar como 5ª dependência obrigatória: contrato, ACL `authenticated`, identidade derivada, policies acadêmicas e testes. |

## 7. Ordem segura de implementação

### Etapa 1 — mudanças BFF

1. Manter os guards de sessão já aplicados.
2. Parar de tratar `serverSupabaseUser(event).id` como se fosse `user_expandido.id`.
3. Para cada endpoint, separar no contrato os campos de contexto (`id_entidade`, `id_matricula`) dos campos que são identidade/autoria e devem deixar de ser confiados.
4. Enquanto a compatibilidade de banco não estiver pronta, rejeitar divergências detectáveis, mas não remover parâmetros de RPC prematuramente.
5. Registrar respostas `401` sem sessão e preservar erros/contratos autenticados existentes.

### Etapa 2 — helpers

1. Formalizar `lms_user_expandido_id()` como origem única de `user_expandido.id`.
2. Fechar `lms_programas_do_docente(uuid)` como quinto helper/dependência, preferencialmente com identidade derivada ou validação obrigatória.
3. Criar/validar helpers para matrícula própria, entidade pertencente ao usuário, recurso pertencente à entidade e docente autorizado ao programa.
4. Definir se `lms_usuario_pertence_entidade` continuará baseado em claims ou passará a consultar vínculo persistido; não tratar a versão atual como decisão final.

### Etapa 3 — policies

1. Garantir `authenticated` como papel de execução dos caminhos de aplicação.
2. Aplicar escopo de entidade por `auth.uid()`/vínculo, não por `id_entidade` isolado.
3. Aplicar matrícula própria para submissões, progresso e avaliações do aluno.
4. Aplicar papel e atribuição docente para leitura/correção de entregas.
5. Separar leitura de aluno da leitura administrativa que contém gabarito.
6. Fechar as policies acadêmicas usadas por `lms_get_curriculo_estrutura`, `lms_list_programas_para_curriculo` e `lms_list_escopos_disponiveis`.

### Etapa 4 — migrations locais

1. Somente depois dos contratos acima, criar migrations locais pequenas e separadas por responsabilidade.
2. Primeiro migrations aditivas de helpers/policies, com `SECURITY INVOKER` por padrão.
3. Depois migrations de RPCs que removam parâmetros de identidade ou derivem os valores internamente; preservar overload/compatibilidade apenas enquanto o BFF antigo existir.
4. Ajustar grants para `authenticated` e retirar `anon`/`service_role` dos caminhos de aplicação, sem tocar na exceção pública de branding.
5. Incluir `lms_programas_do_docente` no mesmo lote ou em lote próprio explicitamente dependente; nunca deixar a função somente como nota.
6. Nenhuma migration deve ser aplicada remotamente nesta fase de desenho.

### Etapa 5 — testes

Para cada grupo, testar antes de autorizar qualquer push:

- usuário autenticado correto: allow;
- usuário autenticado de outra entidade: deny;
- aluno com matrícula própria: allow somente no conteúdo/programa próprio;
- aluno com matrícula de terceiro: deny;
- docente atribuído: allow somente nos programas autorizados;
- docente não atribuído: deny;
- autoria enviada no body diferente da sessão: deny ou autoria derivada;
- entidade selecionada explicitamente, mas não pertencente ao usuário: deny;
- domínio apontando para entidade sem vínculo: deny;
- anon sem sessão: 401 no BFF e sem execução da RPC;
- `service_role`: não ser dependência de nenhum caller de aplicação;
- gabarito/correta, nomes, notas e respostas de terceiros: nunca retornar fora do papel permitido.

## 8. Bloqueios atuais

Este documento não autoriza a próxima migration. Permanecem bloqueados:

1. a derivação de `user_expandido.id` para os parâmetros de usuário/autoria;
2. o contrato de `lms_programas_do_docente(uuid)` como quinta dependência;
3. a validação de matrícula própria em todos os fluxos do aluno;
4. a decisão sobre `id_entidade` explícito versus contexto ativo validado;
5. a separação da RPC de avaliação completa com gabarito;
6. as policies acadêmicas das RPCs de currículo/escopos;
7. os testes allow/deny e a repetição do catálogo remoto antes de qualquer ACL.

Nenhum código, SQL, README, banco, commit ou push foi alterado nesta etapa.
