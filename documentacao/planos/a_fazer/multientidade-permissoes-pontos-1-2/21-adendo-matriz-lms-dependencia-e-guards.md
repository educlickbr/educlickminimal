# Adendo 21 — dependência docente e guards dos BFFs LMS

**Data:** 2026-11-25  
**Status:** bloqueio estrutural registrado; não autoriza o draft de 34, SQL remoto, alteração de código, alteração de README, commit ou push.  
**Documento-base:** `20-matriz-fechamento-lms.md`.

## 1. Correção estrutural: quinto helper obrigatório

A matriz 20 registrou `lms_programas_do_docente(uuid)` apenas como dependência transitiva fora dos 34. Isso é insuficiente para autorização: ele é uma dependência real de autorização de pelo menos três RPCs docentes e deve ser tratado como parte obrigatória do fechamento do lote.

### 1.1 Identidade da dependência

| Campo | Evidência | Classificação |
|---|---|---|
| Assinatura remota | `public.lms_programas_do_docente(p_id_usuario uuid)` | **Confirmado** no artefato 10, OID remoto `204959`. |
| Security remoto | `SECURITY INVOKER` | **Confirmado** no artefato 10. |
| ACL remoto atual | Execução efetiva por `PUBLIC`, `anon`, `authenticated` e `service_role` no snapshot do artefato 10 | **Confirmado** como ACL; não é evidência de caller service role. |
| Leitura | `aca_docente`, `aca_docente_modulo_componente_ciclo`, `aca_ciclo_programa`; filtra `id_user_expandido`, `ativo` e retorna `id_programa` | **Confirmado** na definição local `supabase/migrations/20260820100000_create_lms_rpc_docente.sql:23-41`. |
| Escrita | Nenhuma | **Confirmado** na definição local. |
| Callers internos | `lms_list_conteudos_entregas_docente`: `20260820100000_create_lms_rpc_docente.sql:94`; `lms_list_entregas_conteudo`: `:132` e `20260820100002_lms_docente_auditoria_correcao.sql:242`; `lms_get_entrega_detalhe`: `20260820100000_create_lms_rpc_docente.sql:225` e `20260820100002_lms_docente_auditoria_correcao.sql:125` | **Confirmado** como dependência SQL local de três RPCs docentes. |
| Caller BFF direto | Nenhum; o uso é transitivo dentro das RPCs docentes | **Confirmado** pela varredura local. Ausência de BFF direto não significa ausência de uso. |
| Identidade recebida | `p_id_usuario` é parâmetro livre da função | **Confirmado** na assinatura local. |
| Identidade desejada | Resolver a partir de `auth.uid()`/`lms_user_expandido_id()` ou exigir que o caller interno prove essa igualdade antes da chamada | **Proposta obrigatória**, ainda não implementada. |

### 1.2 Decisão de escopo

O draft de 34 **não pode ser autorizado** enquanto essa dependência não tiver, no mínimo:

1. contrato funcional explícito: somente programas do docente autenticado, com entidade e vínculo ativo coerentes;
2. assinatura remota conferida contra o corpo efetivo;
3. ACL definida para o papel correto, sem dependência de `service_role`; a candidata é `authenticated` somente após os testes;
4. identidade derivada de `auth.uid()` ou prova equivalente não falsificável pelo body;
5. RLS/policies das tabelas acadêmicas (`aca_docente`, `aca_docente_modulo_componente_ciclo`, `aca_ciclo_programa`) confirmadas;
6. teste direto e teste transitivo através das três RPCs docentes.

Há duas formas aceitáveis de organizar o trabalho, ainda sem escolher uma para implementação:

- **Lote único:** elevar o escopo de 34 para 35 assinaturas, sendo 30 RPCs + 5 helpers/dependências;
- **Lote próprio:** criar um lote posterior para `lms_programas_do_docente`, mas marcar o lote de 34 como dependente e não autorizável até esse lote ser aprovado.

O que não é aceitável é manter o quinto helper apenas em uma nota e aprovar os 34 como se o caminho docente estivesse fechado.

### 1.3 Matriz de fechamento da dependência

| Caminho | Caller | Identidade atual | Lacuna | Allow necessário | Deny necessário | Bloqueia? |
|---|---|---|---|---|---|---|
| `lms_list_conteudos_entregas_docente` → `lms_programas_do_docente` | BFF `docente/conteudos.get.ts`, RPC interna em `20260820100000:94` | A RPC docente compara `p_id_usuario` com `lms_user_expandido_id()` na definição local; a dependência recebe esse valor depois | Corpo remoto efetivo não foi revalidado; entidade e vínculo ativo precisam de teste | Docente autenticado, próprio, ativo e atribuído a programa da entidade | Docente de outra entidade, usuário de terceiro, aluno, anon, sem sessão e `service_role` como caller de aplicação | **Sim** |
| `lms_list_entregas_conteudo` → `lms_programas_do_docente` | BFF `docente/entregas.get.ts`, RPC interna em `20260820100000:132` / `20260820100002:242` | Igual: igualdade com `lms_user_expandido_id()` no corpo local | Retorna nomes, notas e entregas; autorização transitiva precisa ser provada por submissão/entidade | Docente próprio, criador ou atribuído ao programa correto | Usuário sem atribuição, programa/entidade alheios, aluno, anon e sem sessão | **Sim** |
| `lms_get_entrega_detalhe` → `lms_programas_do_docente` | BFF `docente/entrega.get.ts`, RPC interna em `20260820100000:225` / `20260820100002:125` | Igual: `p_id_usuario` é comparado ao usuário expandido local | Retorna resposta, nota e gabarito; qualquer falha é de alta severidade | Docente autorizado ao conteúdo e submissão daquela entidade | Docente não atribuído, submissão de terceiro, aluno, tipo inválido, anon e sem sessão | **Sim** |

## 2. Ação verificável: guards dos BFFs antes de retirar `anon`

Foi feita uma verificação estática dos callers BFF que executam as 30 RPCs do draft. O resultado encontrado foi:

- **30 RPCs únicas**;
- **31 arquivos de endpoint** porque `lms_get_curriculo_estrutura` possui dois endpoints;
- todos os 31 usam `serverSupabaseClient(event)`;
- nenhum dos 31 contém `serverSupabaseUser(event)`;
- nenhum dos 31 contém, no próprio arquivo, um guard explícito detectado que retorne `401` antes do `.rpc(...)`;
- nenhum contém uso textual de service role.

Assim, todos os endpoints abaixo devem ser tratados como **“guard ausente — precisa retornar 401 sem sessão antes da retirada de `anon`”**. Esta é uma ação futura de código; este adendo não altera código.

### 2.1 Endpoints docentes

| Endpoint | RPC | Evidência do caller | Ação obrigatória antes de revogar `anon` |
|---|---|---|---|
| `front_end/server/api/docente/conteudos.get.ts` | `lms_list_conteudos_entregas_docente` | `serverSupabaseClient(event)` na linha 4; `.rpc(...)` na linha 11 | Guard de sessão e resposta 401 sem sessão; depois testar identidade docente. |
| `front_end/server/api/docente/correcao.post.ts` | `lms_salvar_correcao` | cliente na linha 4; RPC na linha 7 | Guard 401 antes de ler body/executar RPC; testar criador/autoria. |
| `front_end/server/api/docente/entrega.get.ts` | `lms_get_entrega_detalhe` | cliente na linha 4; RPC na linha 11 | Guard 401; testar submissão, entidade e gabarito. |
| `front_end/server/api/docente/entregas.get.ts` | `lms_list_entregas_conteudo` | cliente na linha 4; RPC na linha 11 | Guard 401; testar vazamento de nomes/notas. |

### 2.2 Endpoints do aluno

| Endpoint | RPC | Evidência do caller | Ação obrigatória antes de revogar `anon` |
|---|---|---|---|
| `front_end/server/api/minhas_atividades/atividade.post.ts` | `lms_upsert_submissao_atividade` | cliente na linha 4; RPC na linha 7 | Guard 401; testar matrícula própria, prazo e progresso. |
| `front_end/server/api/minhas_atividades/avaliacao.get.ts` | `lms_get_avaliacao_para_aluno` | cliente na linha 4; RPC na linha 11 | Guard 401; testar matrícula/entidade. |
| `front_end/server/api/minhas_atividades/avaliacao/finalizar.post.ts` | `lms_finalizar_submissao_avaliacao` | cliente na linha 4; RPC na linha 7 | Guard 401; testar submissão própria e respostas de outra avaliação. |
| `front_end/server/api/minhas_atividades/avaliacao/iniciar.post.ts` | `lms_iniciar_submissao_avaliacao` | cliente na linha 4; RPC na linha 7 | Guard 401; testar tentativas, prazo e entidade. |
| `front_end/server/api/minhas_atividades/conteudos.get.ts` | `lms_get_conteudos_do_aluno` | cliente na linha 4; RPC na linha 11 | Guard 401; testar cada tipo de escopo e cross-tenant. |
| `front_end/server/api/minhas_atividades/estrutura.get.ts` | `lms_get_curriculo_estrutura` | cliente na linha 4; RPC na linha 12 | Guard 401; testar matrícula no programa. |
| `front_end/server/api/minhas_atividades/programas.get.ts` | `lms_get_programas_do_aluno` | cliente na linha 4; RPC na linha 11 | Guard 401; testar `p_id_usuario` de terceiro. |

### 2.3 Endpoints de programação, conteúdo e avaliação

| Endpoint | RPC | Evidência do caller | Ação obrigatória antes de revogar `anon` |
|---|---|---|---|
| `front_end/server/api/programacao_atividades/avaliacao.get.ts` | `lms_get_avaliacao_completa` | cliente na linha 4; RPC na linha 11 | Guard 401 e guard de papel gestor; impedir gabarito para aluno. |
| `front_end/server/api/programacao_atividades/avaliacao.post.ts` | `lms_upsert_avaliacao_completa` | cliente na linha 4; RPC na linha 7 | Guard 401 e autorização de gestor; testar replace completo. |
| `front_end/server/api/programacao_atividades/bloco_itens.get.ts` | `lms_list_conteudos_do_bloco` | cliente na linha 4; RPC na linha 11 | Guard 401; confirmar papel permitido. |
| `front_end/server/api/programacao_atividades/blocos.delete.ts` | `lms_delete_bloco` | cliente na linha 4; RPC na linha 12 | Guard 401; testar entidade e dependências. |
| `front_end/server/api/programacao_atividades/blocos.get.ts` | `lms_list_blocos` | cliente na linha 4; RPC na linha 11 | Guard 401; testar lista/contagem sob RLS. |
| `front_end/server/api/programacao_atividades/blocos.post.ts` | `lms_upsert_bloco` | cliente na linha 4; RPC na linha 7 | Guard 401; derivar usuário em vez de aceitar autoria do body. |
| `front_end/server/api/programacao_atividades/conteudo_bloco.delete.ts` | `lms_desassociar_conteudo_bloco` | cliente na linha 4; RPC na linha 12 | Guard 401; testar mistura de entidades. |
| `front_end/server/api/programacao_atividades/conteudo_bloco.post.ts` | `lms_associar_conteudo_bloco` | cliente na linha 4; RPC na linha 7 | Guard 401; testar conteúdo e bloco da mesma entidade. |
| `front_end/server/api/programacao_atividades/conteudos.delete.ts` | `lms_delete_conteudo` | cliente na linha 4; RPC na linha 12 | Guard 401; testar delete e dependências. |
| `front_end/server/api/programacao_atividades/conteudos.get.ts` | `lms_list_conteudos` | cliente na linha 4; RPC na linha 11 | Guard 401; testar papel, entidade e filtro de criador. |
| `front_end/server/api/programacao_atividades/conteudos.post.ts` | `lms_upsert_conteudo` | cliente na linha 4; RPC na linha 7 | Guard 401; derivar `p_usuario_id` e testar update. |
| `front_end/server/api/programacao_atividades/curriculo/conteudos.get.ts` | `lms_get_curriculo_conteudos` | cliente na linha 4; RPC na linha 11 | Guard 401; restringir catálogo completo a papel autorizado. |
| `front_end/server/api/programacao_atividades/curriculo/index.delete.ts` | `lms_delete_operacional` | cliente na linha 4; RPC na linha 12 | Guard 401; confirmar corpo remoto e entidade. |
| `front_end/server/api/programacao_atividades/curriculo/index.get.ts` | `lms_get_curriculo_estrutura` | cliente na linha 4; RPC na linha 11 | Guard 401; confirmar papel e entidade. |
| `front_end/server/api/programacao_atividades/curriculo/index.post.ts` | `lms_upsert_operacional` | cliente na linha 4; RPC na linha 7 | Guard 401; validar todos os IDs de escopo. |
| `front_end/server/api/programacao_atividades/curriculo/programas.get.ts` | `lms_list_programas_para_curriculo` | cliente na linha 4; RPC na linha 11 | Guard 401; confirmar RLS acadêmica/papel. |

### 2.4 Endpoints de distribuição

| Endpoint | RPC | Evidência do caller | Ação obrigatória antes de revogar `anon` |
|---|---|---|---|
| `front_end/server/api/programacao_atividades/distribuicao/escopos.get.ts` | `lms_list_escopos_disponiveis` | cliente na linha 4; RPC na linha 11 | Guard 401; confirmar RLS de `aca_area`, `aca_curso`, `aca_modulo` e `aca_componente`. |
| `front_end/server/api/programacao_atividades/distribuicao/index.delete.ts` | `lms_delete_distribuicao` | cliente na linha 4; RPC na linha 12 | Guard 401; testar entidade do registro. |
| `front_end/server/api/programacao_atividades/distribuicao/index.get.ts` | `lms_list_distribuicoes` | cliente na linha 4; RPC na linha 11 | Guard 401; testar escopo de outra entidade. |
| `front_end/server/api/programacao_atividades/distribuicao/index.post.ts` | `lms_upsert_distribuicao` | cliente na linha 4; RPC na linha 7 | Guard 401; validar conteúdo, escopo e autoria. |

## 3. Correção de correspondência encontrada durante a verificação

O artefato 11 havia associado `lms_list_conteudos` a três BFFs. Na fonte de código atual, a chamada efetiva encontrada é somente:

`front_end/server/api/programacao_atividades/conteudos.get.ts:11-18`.

Os endpoints `docente/conteudos.get.ts` e `programacao_atividades/bloco_itens.get.ts` chamam, respectivamente, `lms_list_conteudos_entregas_docente` e `lms_list_conteudos`. **Correção:** o primeiro chama outra RPC, e o segundo chama `lms_list_conteudos_do_bloco`; a associação anterior do artefato 11 é divergente do código runtime atual.

Essa correção não reduz o bloqueio: continuam existindo 30 RPCs únicas, 31 endpoints e nenhum guard explícito verificado nos endpoints.

## 4. Critério de autorização atualizado

O draft de 34 só poderá voltar à revisão de autorização quando:

- `lms_programas_do_docente(uuid)` estiver formalmente incluído como quinta dependência do lote ou aprovado em lote próprio com dependência explícita;
- assinatura, ACL, identidade derivada, RLS acadêmica e testes dessa dependência estiverem fechados;
- os 31 endpoints listados tiverem guard de sessão e retornarem `401` sem sessão;
- o teste sem sessão for executado antes e depois da retirada de `anon`;
- a discrepância do caller de `lms_list_conteudos` for refletida na matriz de callers;
- permanecerem separados os estados confirmado, inferido e bloqueado.

**Conclusão:** a matriz 20 fica corrigida por este adendo; nenhum dos 34 itens está autorizado para SQL.

Nenhum SQL remoto, código, README, commit ou push foi executado.
