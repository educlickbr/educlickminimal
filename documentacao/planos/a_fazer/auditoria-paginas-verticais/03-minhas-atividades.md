# Auditoria vertical — /minhas_atividades

Data da auditoria: 2026-12-02
Escopo: auditoria vertical, implementação local e revisão de segurança do fluxo do aluno.

> **Estado atual:** as migrations `20261202170000`, `20261202171000`,
> `20261202172000`, `20261202173000` e `20261202173100` estão aplicadas no
> remoto e foram conferidas pelo MCP. Os BFFs de anexos e progresso já usam as
> RPCs autenticadas correspondentes.

## Resultado executivo — histórico da auditoria

A página já possui uma separação inicial adequada: a página monta o contexto, o composable concentra o fluxo LMS e os BFFs chamam RPCs. O contrato fica condicionado apenas à validação manual/autenticada e ao teste de navegador, não à aplicação das migrations de anexos/progresso.

Foram confirmados bloqueios de contrato nos arquivos de anexos, na validação de escopo das RPCs de aluno e na resposta de feedback da RPC de conteúdos. A componentização também precisa de uma segunda etapa: os componentes recebem o contexto inteiro e alguns componentes visuais conhecem o ciclo de upload e a identidade expandida.

Não há P0 confirmado nesta auditoria. Há P1 que deve ser resolvido ou explicitamente aceito antes da implementação de refatorações.

## 1. Evidência confirmada — página, rota e sessão

### Rota e composição

Arquivo: front_end/app/pages/minhas_atividades/index.vue

- A rota é /minhas_atividades.
- A página cria useProgAtividadesCore() e useMinhasAtividades(...).
- getEntidadeAtivaId e garantirEntidade vêm de useProgAtividadesCore.
- O layout base recebe MinhasAtividadesSidebar no slot sidebar.
- O conteúdo principal é MinhasAtividadesPage.
- A página não faz chamadas de dados diretamente e não possui definePageMeta.

Arquivo: front_end/app/utils/catalogoPermissoes.ts:31-35

- /minhas_atividades está catalogada como portal_aluno:minhas_atividades.

Arquivo: front_end/app/middleware/permissao.global.ts:15-36

- O middleware roda no cliente.
- Inicializa o store com store.initSession(), que chama /api/me.
- Se não houver store.user, ele não executa um redirect próprio; o contrato depende do mecanismo de redirect do módulo Supabase.
- Se houver sessão, verifica a permissão catalogada e redireciona para store.rota_inicial quando a permissão não existe.

Arquivo: front_end/nuxt.config.ts:28-43

- O módulo Supabase está configurado com login em /auth/login.
- /auth/** está excluída do redirect automático do módulo.

### Identidade da sessão

Arquivo: front_end/stores/app.ts:78-127

- /api/me preenche store.user e store.user_expandido_id.
- O store também resolve entidade ativa, papéis e permissões.

Arquivo: front_end/app/composables/programacao_atividades/useMinhasAtividades.ts:357-364

- A primeira leitura da página envia store.user_expandido_id como id_usuario para /api/minhas_atividades/programas.
- Esse identificador não é o auth.users.id.

Arquivo: front_end/app/composables/programacao_atividades/useProgAtividadesCore.ts:13-39

- A entidade ativa é priorizada.
- Se ela não existir, ainda há fallback para uma entidade com produto academico, a primeira entidade ou company.id.
- O fallback é legado e não foi removido nesta auditoria.

## 2. Evidência confirmada — componentes e composables

### Cadeia observada

    index.vue
      ├─ useProgAtividadesCore
      ├─ useMinhasAtividades
      ├─ MinhasAtividadesSidebar
      └─ MinhasAtividadesPage
           ├─ ConteudoArvore → ConteudoLinha
           ├─ ConteudoLista → ConteudoLinha
           ├─ VisaoToggle
           ├─ ConteudoMaterial
           ├─ ConteudoAtividade → UploadMini
           └─ ConteudoAvaliacao → UploadMini

### Responsabilidades atuais

| Arquivo | Responsabilidade observada |
|---|---|
| app/pages/minhas_atividades/index.vue | Composição da rota, contexto, layout e sidebar. |
| app/composables/programacao_atividades/useMinhasAtividades.ts | Programas, estrutura, conteúdos, filtros, seleção, progresso, atividade, avaliação e timer. |
| app/components/minhas_atividades/MinhasAtividadesPage.vue | Orquestra estados visuais, seleção e eventos dos subcomponentes. Também inicia fetchProgramas em onMounted. |
| MinhasAtividadesSidebar.vue | Filtros e resumo; recebe o contexto inteiro. |
| ConteudoArvore.vue | Árvore de programa/componente/módulo/aula; recebe o contexto inteiro. |
| ConteudoLista.vue, ConteudoLinha.vue | Lista e apresentação de itens; usam props/emits estreitos. |
| ConteudoMaterial.vue | Renderiza material e emite aberto. |
| ConteudoAtividade.vue | Renderiza atividade, edita resposta e monta UploadMini. |
| ConteudoAvaliacao.vue | Renderiza avaliação, respostas, anexos, fullscreen e evento de saída. |
| UploadMini.vue | Consulta nome/URL, faz upload, exclusão e emite o ID do arquivo. |

## 3. Evidência confirmada — quando cada leitura ou escrita ocorre

### Entrada na página

1. O middleware global tenta inicializar a sessão e permissões.
2. MinhasAtividadesPage.onMounted chama ctx.fetchProgramas().
3. fetchProgramas garante a entidade e chama /api/minhas_atividades/programas.

### Seleção de um programa

1. selecionarPrograma limpa o estado anterior.
2. Chama /api/minhas_atividades/estrutura.
3. Ao receber a estrutura, dispara carregarTodosConteudos() sem aguardar a conclusão para liberar a árvore.
4. O pré-carregamento consulta os escopos programa, cada componente, cada módulo e cada aula/calendário.

### Carregamento de conteúdo

carregarConteudosSeNecessario chama /api/minhas_atividades/conteudos com:

- id_programa;
- id_entidade;
- id_matricula;
- escopo_tipo;
- escopo_id.

O retorno é guardado em conteudosMap. A deduplicação, filtros, contadores e ordenação são feitos no composable.

### Material

- Abrir o arquivo chama /api/r2/sign?id=....
- Depois do evento aberto, marcarMaterialVisto chama /api/minhas_atividades/progresso.
- O progresso é marcado localmente como concluído depois que o BFF retorna sucesso.
- Falha de progresso é silenciosa e não impede a abertura do material.

### Atividade

- UploadMini consulta /api/r2/sign ao receber um ID.
- Upload opcional chama /api/r2/upload com saveToDb=true.
- Entrega ou rascunho chama /api/minhas_atividades/atividade.
- O BFF chama lms_upsert_submissao_atividade.
- Entrega cria ou atualiza progresso dentro da RPC.

### Avaliação

1. iniciarAvaliacao chama /api/minhas_atividades/avaliacao/iniciar.
2. O BFF chama lms_iniciar_submissao_avaliacao.
3. Com a submissão criada, o composable chama /api/minhas_atividades/avaliacao para buscar perguntas e alternativas.
4. O timer é local; o prazo efetivo é conferido pelo banco.
5. Anexos dissertativos passam por UploadMini.
6. finalizarAvaliacao chama /api/minhas_atividades/avaliacao/finalizar.
7. O BFF chama lms_finalizar_submissao_avaliacao, que grava respostas, entrega e progresso.

## 4. Evidência confirmada — BFFs, callers, payloads e respostas

| Endpoint | Caller | Payload | Backend | Escrita |
|---|---|---|---|---|
| GET /api/minhas_atividades/programas | fetchProgramas | entidade + user_expandido | lms_get_programas_do_aluno | não |
| GET /api/minhas_atividades/estrutura | selecionarPrograma | programa + entidade | lms_get_curriculo_estrutura | não |
| GET /api/minhas_atividades/conteudos | carregamento por escopo | programa + entidade + matrícula + escopo | lms_get_conteudos_do_aluno | não |
| POST /api/minhas_atividades/progresso | marcarMaterialVisto | conteúdo + entidade + matrícula | lms_progresso_aluno.upsert | sim |
| POST /api/minhas_atividades/atividade | salvarAtividade | conteúdo + entidade + matrícula + texto + arquivo + status | lms_upsert_submissao_atividade | sim |
| GET /api/minhas_atividades/avaliacao | após iniciar avaliação | conteúdo + entidade + matrícula | lms_get_avaliacao_para_aluno | não |
| POST /api/minhas_atividades/avaliacao/iniciar | botão iniciar | conteúdo + entidade + matrícula | lms_iniciar_submissao_avaliacao | sim |
| POST /api/minhas_atividades/avaliacao/finalizar | botão finalizar/timer | submissão + entidade + respostas | lms_finalizar_submissao_avaliacao | sim |
| GET /api/r2/sign | material, pergunta e UploadMini | ID ou chave | global_arquivos + assinatura Worker | não |
| POST /api/r2/upload | UploadMini | multipart + identidade enviada pelo cliente | global_arquivos + R2 | sim |
| POST /api/r2/delete | UploadMini | arquivo + identidade enviada pelo cliente | global_arquivos + R2 | sim |

Os BFFs LMS, exceto progresso.post.ts, chamam serverSupabaseUser(event) e retornam 401 antes de chamar o Supabase quando não há sessão. O BFF de progresso usa apenas serverSupabaseClient(event) e confia na RLS do upsert.

## 5. Evidência confirmada — RPCs remotas e assinaturas

Consultas usadas no MCP: pg_proc, pg_get_function_identity_arguments, pg_get_function_result, prosecdef, proconfig e pg_get_functiondef.

As funções abaixo estão no remoto com SECURITY INVOKER, retorno jsonb e proconfig vazio, isto é, sem SET search_path explícito no objeto:

| RPC | Assinatura vigente | Tabelas/relações lidas ou gravadas |
|---|---|---|
| lms_get_programas_do_aluno | (uuid, uuid) | aca_matricula, aca_programa, aca_curso, aca_ciclo_programa, user_expandido via helper |
| lms_get_curriculo_estrutura | (uuid, uuid) | aca_programa, aca_curso, aca_area, aca_componente, aca_modulo_componente, aca_curso_modulo, aca_modulo, aca_ciclo, aca_ciclo_programa, aca_calendario |
| lms_get_conteudos_do_aluno | (uuid, uuid, uuid, text, uuid) | aca_matricula, lms_conteudo_operacional, lms_conteudo, lms_distribuicao, lms_submissao_atividade, lms_submissao_avaliacao, lms_progresso_aluno, helper |
| lms_get_avaliacao_para_aluno | (uuid, uuid, uuid) | aca_matricula, lms_avaliacao, lms_conteudo_operacional, aca_ciclo_programa, aca_calendario, lms_conteudo, lms_pergunta, lms_resposta_possivel, helper |
| lms_iniciar_submissao_avaliacao | (uuid, uuid, uuid) | aca_matricula, lms_conteudo_operacional, lms_conteudo, lms_submissao_avaliacao, helper |
| lms_upsert_submissao_atividade | (uuid, uuid, uuid, text, uuid, text) | aca_matricula, lms_conteudo_operacional, lms_conteudo, lms_submissao_atividade, lms_progresso_aluno, helper |
| lms_finalizar_submissao_avaliacao | (uuid, uuid, jsonb) | lms_submissao_avaliacao, aca_matricula, lms_conteudo_operacional, lms_avaliacao, lms_resposta_aluno, lms_pergunta, lms_resposta_possivel, lms_progresso_aluno, helper |

### Helpers de identidade e escopo

O remoto confirma:

- lms_user_expandido_id() retorna user_expandido.id onde user_expandido.id_user = auth.uid().
- lms_usuario_eh_estudante() verifica auth.jwt() ->> papel = aca_estudante.
- lms_usuario_pertence_entidade(id_entidade) verifica o array auth.jwt() -> entidades.

Portanto, o vínculo canônico da matrícula é:

    auth.uid()
      → user_expandido.id_user
      → user_expandido.id
      → aca_matricula.id_usuario

O auth.users.id não é usado pelo domínio da matrícula como identidade de negócio.

### Grants remotos

Para as RPCs e helpers auditados, a consulta de ACL confirmou EXECUTE para authenticated e para o proprietário postgres. Não foram observados grants para anon, service_role ou PUBLIC nas assinaturas atuais.

O corpo das RPCs usa public. na maioria das tabelas. Não há search_path privado definido no objeto; lms_status_submissao aparece sem qualificação no corpo de lms_upsert_submissao_atividade, embora a assinatura remota esteja resolvida corretamente. Isso deve permanecer na matriz de contrato antes de qualquer mudança de search path.

## 6. Evidência confirmada — identidade, auditoria e tabelas

### Matrícula e programa

- aca_matricula.id_usuario é o vínculo de matrícula com user_expandido.id.
- aca_matricula também possui criado_por, criado_em, modificado_por, modificado_em e status.
- lms_get_programas_do_aluno retorna id_matricula, id_programa, descricao, nome_curso e quantidade de ciclos.
- A RPC não filtra explicitamente aca_matricula.status; a existência de uma matrícula inativa sendo exibida pela página não foi confirmada.

### Conteúdo e operação

- lms_conteudo possui entidade, tipo, título, descrição, arquivo, URL, criado_por, criado_em, modificado_por e modificado_em.
- lms_conteudo_operacional relaciona conteúdo a programa/ciclo/calendário, controla ativo, disponibilidade, prazo, duração, tentativas, pontuação e possui campos de auditoria por user_expandido.
- lms_distribuicao relaciona conteúdo a área/curso/módulo/componente e possui auditoria por user_expandido.

### Submissões e progresso

- lms_submissao_atividade e lms_submissao_avaliacao usam id_matricula, id_conteudo e id_entidade.
- As submissões possuem criado_em, modificado_em, corrigido_por e corrigido_em quando aplicável.
- lms_progresso_aluno usa id_matricula e id_conteudo; não possui criado_por/modificado_por, pois o ownership é derivado da matrícula.
- lms_resposta_aluno pertence à submissão de avaliação e pode apontar para arquivo enviado.

### Arquivos

- global_arquivos possui criado_por, id_entidade, escopo, caminho e metadados do arquivo.
- UploadMini envia user_expandido_id e id_entidade recebidos do cliente.
- O BFF de upload grava criado_por a partir do valor enviado, com fallback para user?.id; esse fallback não é equivalente ao user_expandido.id.

## 7. RLS e cenários allow/deny

Consulta usada no MCP: pg_class.relrowsecurity e pg_policies.

As tabelas LMS e acadêmicas relevantes estão com RLS habilitada. As policies remotas confirmadas incluem:

- aca_matricula — leitura/atualização própria via user_expandido.id_user = auth.uid(); policies administrativas por entidade.
- lms_conteudo, lms_conteudo_operacional e lms_distribuicao — leitura de estudante quando lms_usuario_eh_estudante() e a entidade pertence ao JWT.
- lms_submissao_atividade, lms_submissao_avaliacao, lms_progresso_aluno — leitura/escrita própria quando a matrícula pertence ao user_expandido correspondente ao auth.uid().
- lms_resposta_aluno — leitura/escrita própria por meio da submissão e da matrícula.
- lms_avaliacao, lms_pergunta e lms_resposta_possivel — leitura para estudante quando o conteúdo pertence à entidade do JWT.
- global_arquivos — SELECT para authenticated sem filtro de ownership; DELETE condicionado ao criado_por corresponder ao user_expandido da sessão; INSERT autenticado com check amplo.

### Allow confirmado

- Um aluno autenticado e com papel aca_estudante pode consultar suas matrículas por meio das RPCs, desde que o id_usuario recebido seja o user_expandido derivado da própria sessão.
- Conteúdos, avaliações, submissões e progresso têm policies de estudante e as RPCs de aluno usam o vínculo matrícula → user_expandido.
- Os grants RPC atuais não incluem anon nem service_role.

### Deny confirmado por contrato

- lms_get_programas_do_aluno retorna ACESSO_NEGADO quando o p_id_usuario recebido não coincide com lms_user_expandido_id().
- As RPCs de conteúdos, avaliação, início, submissão e finalização retornam erro de negócio quando a matrícula não pertence ao user_expandido da sessão.
- O RLS de progresso, submissões e respostas também restringe a matrícula própria.

### Lacunas confirmadas ou ainda não confirmadas

1. lms_get_curriculo_estrutura não verifica matrícula; o BFF recebe apenas programa e entidade. As tabelas acadêmicas usam policies de pertencimento à entidade, não uma policy de matrícula. É confirmado que a RPC não tem a checagem de matrícula; não está confirmado se o produto pretende permitir que qualquer membro da entidade veja a estrutura de qualquer programa.
2. lms_iniciar_submissao_avaliacao e lms_upsert_submissao_atividade verificam a matrícula própria, mas não comparam explicitamente o programa da matrícula com o programa/escopo da operação selecionada. A intenção contratual desse escopo precisa ser confirmada.
3. lms_get_conteudos_do_aluno valida programa e matrícula, mas não compara explicitamente p_id_entidade com a entidade da matrícula. O comportamento prático sob JWT de aluno não foi executado remotamente nesta auditoria.
4. /api/r2/sign não chama serverSupabaseUser(event) e aceita id ou key. A consulta por ID usa global_arquivos, cuja policy de SELECT autenticado é ampla. A autorização de um usuário para obter um arquivo específico não está confirmada.
5. /api/r2/upload e /api/r2/delete recebem user_expandido_id do cliente. A RLS de insert é ampla e a validação de delete no BFF depende do valor recebido. A identidade efetivamente registrada ou removida sob sessão de aluno não foi exercitada.
6. /api/minhas_atividades/progresso não faz guarda explícita de sessão. A RLS pode negar o upsert anônimo, mas esse caminho não foi executado com sessão anônima.

## 8. Divergência de contrato encontrada

### Feedback da correção não chega à página

O tipo ConteudoAluno e ConteudoAtividade.vue esperam:

- atividade_comentario;
- atividade_corrigido_em;
- atividade_corrigido_por_nome;
- avaliacao_comentario;
- avaliacao_corrigido_em;
- avaliacao_corrigido_por_nome.

Porém, a definição remota vigente de lms_get_conteudos_do_aluno retorna para atividade apenas status, nota, tentativa, texto e arquivo; para avaliação, retorna status, nota e tentativa. A definição remota não monta os campos de comentário e de identidade do corretor.

Evidência local relacionada:

- front_end/app/composables/programacao_atividades/useMinhasAtividades.ts:21-47;
- front_end/app/components/minhas_atividades/ConteudoAtividade.vue:73-80;
- front_end/app/components/minhas_atividades/ConteudoLinha.vue:54-63.

Evidência remota: pg_get_functiondef da RPC vigente.

Consequência: o bloco de feedback pode existir visualmente, mas não será preenchido por esta leitura até que o contrato remoto ou o contrato de leitura seja revisado. Nenhuma alteração foi feita nesta auditoria.

## 9. Componentização e lógica no lugar errado

### Confirmado como adequado

- A página de rota é pequena e não chama Supabase diretamente.
- O carregamento e as mutações LMS estão predominantemente em useMinhasAtividades e nos BFFs.
- ConteudoLista, ConteudoLinha e ConteudoMaterial têm uma fronteira visual relativamente clara por props/emits.

### Confirmado como acoplamento a tratar

- MinhasAtividadesPage, MinhasAtividadesSidebar e ConteudoArvore recebem ReturnType<typeof useMinhasAtividades> completo.
- A página altera refs do composable diretamente em eventos, por exemplo ctx.textoAtividade.value = ... e ctx.arquivoAtividade.value = ....
- ConteudoAtividade.vue e ConteudoAvaliacao.vue importam useAppStore() para obter identidade expandida dentro do componente visual.
- UploadMini.vue conhece /api/r2/sign, /api/r2/upload e /api/r2/delete; não é apenas um componente de apresentação.
- useMinhasAtividades concentra lista, árvore, filtros, material, atividade, avaliação e timer em 784 linhas. A separação futura deve ser incremental e preservar os contratos existentes.
- O timer é criado no composable, mas não há onUnmounted no composable para chamar pararTimer; navegar para fora durante uma avaliação deve ser validado.

## 10. Classificação de riscos

### P0

Nenhum P0 confirmado nesta etapa.

### P1

1. Autorização de anexos: /api/r2/sign sem guarda de sessão/ownership e global_arquivos com SELECT amplo para autenticados.
2. Integridade de identidade de arquivo: upload e delete recebem user_expandido_id do cliente.
3. /api/minhas_atividades/progresso sem guarda explícita de sessão.
4. lms_get_curriculo_estrutura é reutilizada pelo aluno sem checagem de matrícula, embora a leitura de estrutura possa estar intencionalmente definida por entidade.
5. Início e submissão de atividade/avaliação validam matrícula própria, mas a confirmação de pertencimento do conteúdo ao programa matriculado não está explícita nas RPCs vigentes.
6. Feedback esperado pela UI não faz parte da resposta remota vigente.

### P2

1. Contexto inteiro do composable exposto a vários componentes.
2. Upload e identidade de arquivo tratados por componente visual.
3. Timer sem limpeza de ciclo de vida no composable.
4. Fallback legado de entidade em useProgAtividadesCore, que pode selecionar uma entidade diferente se a entidade ativa não tiver sido resolvida.

P1 aqui significa bloqueio de contrato ou autorização a revisar; não significa que um bypass foi demonstrado em produção.

## 11. Testes

### Evidência disponível

- front_end/tests/e2e/aluno.smoke.spec.ts existe e cobre apenas o acesso à rota e a presença do texto Minhas Atividades.
- npm run typecheck passou em 2026-11-30.
- A tentativa de executar NUXT_IGNORE_LOCK=1 npm run test:e2e -- --project=aluno não chegou ao teste: o webServer do Playwright não iniciou o Nuxt e retornou Unable to find a random port on host 127.0.0.1.
- Portanto, o comportamento de navegador desta página não foi confirmado nesta auditoria. O smoke existente não deve ser marcado como execução nova.

### Playwright obrigatório para fechar a página

1. Aluno autenticado abre /minhas_atividades e recebe a lista de cursos.
2. Aluno seleciona curso e aguarda estrutura e conteúdos.
3. Aluno abre material e confirma que o progresso muda para concluído.
4. Aluno abre atividade, salva rascunho, recarrega e confirma persistência.
5. Aluno anexa arquivo, entrega atividade e confirma bloqueio de nova entrega.
6. Aluno inicia avaliação, recebe perguntas sem correta, responde e finaliza.
7. Avaliação com prazo expirado não pode iniciar/finalizar.
8. Aluno não consegue carregar matrícula, conteúdo, submissão ou arquivo de outro aluno.
9. Usuário sem permissão de portal_aluno:minhas_atividades é redirecionado para rota_inicial.

### Roteiro manual para o usuário

1. Entrar com a conta de aluno roteiro.
2. Abrir Minhas Atividades e confirmar os cursos exibidos.
3. Abrir um curso, verificar árvore, resumo, filtros e contadores.
4. Abrir um material, abrir o arquivo de referência e retornar à lista.
5. Confirmar que o item aparece como concluído.
6. Abrir uma atividade, salvar rascunho, sair e voltar; confirmar o texto e o arquivo.
7. Entregar a atividade e confirmar o estado Entregue.
8. Abrir uma avaliação, responder, sair da aba e confirmar o aviso de saída; depois finalizar.
9. Confirmar nota e feedback após uma correção feita pelo docente.
10. Repetir a leitura com outro aluno e confirmar que os cursos, conteúdos, progresso e arquivos não se misturam.

## 12. Hipóteses e bloqueios para a próxima etapa

### Bloqueios que exigem decisão/revisão

- Definir se a estrutura curricular de um programa deve ser visível para todo membro da entidade ou somente para aluno com matrícula naquele programa.
- Confirmar que toda operação de atividade/avaliação deve exigir que o conteúdo operacional pertença ao programa da matrícula.
- Definir a fonte canônica dos campos de feedback e do nome do corretor.
- Definir que o servidor, e não o componente/cliente, resolve o user_expandido_id para arquivos.
- Testar os BFFs de arquivo e progresso com sessão anônima, aluno próprio e aluno diferente.
- Corrigir a inicialização do servidor local para executar a bateria Playwright.

### Consulta/arquivo necessário para confirmar o que ficou pendente

- Para escopo real de matrícula: executar as RPCs/BFFs com a sessão do aluno e uma segunda conta de aluno, comparando status HTTP e payloads.
- Para anexos: executar /api/r2/sign, /api/r2/upload e /api/r2/delete com arquivo próprio e arquivo de outra conta, sem alterar dados além do upload de teste controlado.
- Para o feedback: comparar a resposta real de /api/minhas_atividades/conteudos com a definição remota já lida por pg_get_functiondef.
- Para o Playwright: liberar uma porta local utilizável e repetir o projeto aluno; o arquivo de teste atual ainda precisa de cenários negativos e de fluxo LMS completo.

## 13. Recomendação do revisor

Não autorizar ainda uma refatoração ampla da página. O inventário deve ser considerado completo, mas a implementação deve começar somente depois de uma matriz curta de contrato para:

1. matrícula e user_expandido;
2. entidade e escopo do programa;
3. arquivos e ownership;
4. feedback de correção;
5. progresso, submissão de atividade e avaliação.

Depois dessa matriz, a implementação pode ser dividida em dois lotes seguros:

- Lote A — contrato e autorização: BFFs/RPCs/RLS, somente com migrations locais quando necessário e sem apagar legado.
- Lote B — componentização: view models e composables menores, sem mudar endpoints, payloads ou respostas já aprovados.

Arquivos alterados nesta entrega: somente este relatório.

## 14. Follow-up complementar — contrato vertical confirmado

Data: 2026-11-30
Método: leitura local, `pg_get_functiondef`/catálogos/RLS via MCP somente leitura e `git diff --check`. Nenhuma migration foi aplicada e nenhum dado ou objeto remoto foi alterado.

### 14.1 Mapa completo do fluxo

O caminho efetivamente usado pela página é:

    /minhas_atividades/index.vue
      → useMinhasAtividades + useProgAtividadesCore
      → MinhasAtividadesPage / Sidebar / Arvore / Lista / Linha
      → ConteudoMaterial / ConteudoAtividade / ConteudoAvaliacao
      → UploadMini, quando há arquivo
      → BFF Nuxt
      → RPC LMS ou tabela direta de progresso
      → tabelas LMS/acadêmicas + RLS

Callers locais confirmados:

| Etapa | Caller local | Operação | Backend efetivo |
|---|---|---|---|
| Entrada | `useMinhasAtividades.fetchProgramas` | lista de matrículas/programas | `GET /api/minhas_atividades/programas` → `lms_get_programas_do_aluno(uuid, uuid)` |
| Curso | `selecionarPrograma` | estrutura curricular | `GET /api/minhas_atividades/estrutura` → `lms_get_curriculo_estrutura(uuid, uuid)` |
| Conteúdo | `carregarConteudosSeNecessario`/pré-carga | conteúdos por programa/componente/módulo/calendário | `GET /api/minhas_atividades/conteudos` → `lms_get_conteudos_do_aluno(uuid, uuid, uuid, text, uuid)` |
| Material | `abrirArquivo` | assinatura do arquivo | `GET /api/r2/sign?id=...` → leitura de `global_arquivos` + assinatura Worker |
| Material | `marcarMaterialVisto` | progresso concluído | `POST /api/minhas_atividades/progresso` → `upsert` direto em `lms_progresso_aluno` |
| Atividade | `salvarAtividade` | rascunho/entrega | `POST /api/minhas_atividades/atividade` → `lms_upsert_submissao_atividade(uuid, uuid, uuid, text, uuid, text)` |
| Atividade | `UploadMini` | upload do anexo | `POST /api/r2/upload` → R2 + `global_arquivos` |
| Avaliação | `iniciarAvaliacao` | criar tentativa | `POST /api/minhas_atividades/avaliacao/iniciar` → `lms_iniciar_submissao_avaliacao(uuid, uuid, uuid)` |
| Avaliação | `carregarPerguntasAvaliacao` | perguntas e alternativas | `GET /api/minhas_atividades/avaliacao` → `lms_get_avaliacao_para_aluno(uuid, uuid, uuid)` |
| Avaliação | `finalizarAvaliacao` | respostas/entrega/progresso | `POST /api/minhas_atividades/avaliacao/finalizar` → `lms_finalizar_submissao_avaliacao(uuid, uuid, jsonb)` |
| Avaliação | `UploadMini` | anexo de resposta dissertativa | `POST /api/r2/upload` → R2 + `global_arquivos`; o ID segue em `lms_resposta_aluno.id_arquivo_envio` |

`GET /api/r2/arquivos` também lê `global_arquivos`, mas não possui caller identificado dentro da cadeia de `/minhas_atividades`; é uma superfície relacionada que deve ser tratada em uma auditoria própria de arquivos.

### 14.2 Identidade de negócio e parâmetros fornecidos pelo cliente

#### Fatos confirmados

- A fonte canônica é `user_expandido.id`. O helper remoto `lms_user_expandido_id()` resolve `user_expandido.id` por `user_expandido.id_user = auth.uid()`.
- `fetchProgramas` envia `store.user_expandido_id` como `p_id_usuario`; não envia `auth.users.id` nesse caller.
- O BFF de programas valida a existência da sessão, mas aceita `id_usuario` da query. A RPC compara o valor recebido com `lms_user_expandido_id()` e devolve `ACESSO_NEGADO` quando diverge. A proteção existe na RPC, não no BFF.
- Os demais BFFs recebem `id_matricula`, `id_conteudo`, `id_entidade` e, na finalização, `id_submissao` do cliente. Eles validam sessão, quando indicado no relatório anterior, mas não derivam esses identificadores da sessão no próprio BFF.
- As RPCs de conteúdo, avaliação, início e atividade verificam que `p_id_matricula` pertence ao `user_expandido.id` da sessão. As policies de submissão, progresso e respostas repetem a mesma relação por `user_expandido.id_user = auth.uid()`.
- O BFF de progresso é a exceção: não chama `serverSupabaseUser`. Ele depende da RLS de `lms_progresso_aluno`, que exige papel de estudante e matrícula própria para `INSERT`/`UPDATE`.
- `lms_get_curriculo_estrutura` não recebe matrícula e não faz checagem de matrícula. Pelas policies remotas, a leitura da estrutura acadêmica é baseada no pertencimento da entidade no JWT; portanto, hoje ela não está limitada ao programa em que o aluno possui matrícula.

#### Lacunas de escopo confirmadas

- `lms_get_conteudos_do_aluno` confirma matrícula própria e programa (`id_matricula`, `id_programa`, `id_usuario`), mas não compara explicitamente `p_id_entidade` com `aca_matricula.id_entidade`.
- `lms_get_avaliacao_para_aluno` confirma matrícula própria, mas não compara explicitamente `p_id_entidade` com a entidade da matrícula. A relação do conteúdo com o programa é verificada por `lms_conteudo_operacional` e `aca_ciclo_programa`.
- `lms_iniciar_submissao_avaliacao` e `lms_upsert_submissao_atividade` confirmam matrícula própria e filtram o operacional pela entidade recebida, mas não fazem uma comparação explícita entre a entidade da matrícula e a entidade do conteúdo; também não há uma checagem explícita do programa da matrícula contra o programa do operacional.
- `lms_finalizar_submissao_avaliacao` autoriza pelo `id_submissao` e pela matrícula própria. O parâmetro `p_id_entidade` está na assinatura, mas não participa da autorização; a entidade gravada no progresso vem da própria submissão.
- Nenhuma dessas observações prova um acesso cruzado em produção. Elas confirmam que a autorização depende de combinações de RLS/claims e não de uma validação única e explícita no contrato da RPC.

### 14.3 Leituras, escritas e auditoria por domínio

#### Matrícula, programa e estrutura

- `lms_get_programas_do_aluno` lê `aca_matricula`, `aca_programa`, `aca_curso` e a contagem em `aca_ciclo_programa`; retorna `id_matricula` e `id_programa`.
- `lms_get_curriculo_estrutura` lê `aca_programa`, `aca_curso`, `aca_area`, `aca_componente`, `aca_modulo_componente`, `aca_curso_modulo`, `aca_modulo`, `aca_ciclo`, `aca_ciclo_programa` e `aca_calendario`.
- O status da matrícula não é filtrado na lista de programas. A coluna `aca_matricula.status` tem default `ativa`, mas a RPC remota vigente não exige `status = 'ativa'`.

#### Conteúdo, submissões, progresso e feedback

- `lms_get_conteudos_do_aluno` lê `lms_conteudo_operacional`, `lms_conteudo`, `lms_distribuicao`, a última `lms_submissao_atividade`, a última `lms_submissao_avaliacao` e `lms_progresso_aluno`.
- A migration local `20260820100003_lms_aluno_ve_comentario.sql` prevê retorno de comentário, data e nome do corretor. A definição remota consultada por MCP não retorna esses campos: ela retorna status, nota, tentativa, texto/arquivo de atividade e status/nota/tentativa de avaliação, além de `concluido`. Portanto, o bloco de feedback da UI não tem contrato remoto confirmado e há divergência local/remota real.
- `lms_upsert_submissao_atividade` grava ou atualiza `lms_submissao_atividade`; em entrega, grava/atualiza `lms_progresso_aluno`.
- `lms_iniciar_submissao_avaliacao` grava `lms_submissao_avaliacao` com a tentativa e o prazo retornados.
- `lms_finalizar_submissao_avaliacao` apaga e recria as respostas em `lms_resposta_aluno`, atualiza `lms_submissao_avaliacao` e grava/atualiza `lms_progresso_aluno`. A policy de `lms_resposta_aluno` restringe a submissão à matrícula própria.
- O progresso direto usa a chave única remota `(id_conteudo, id_matricula)` para o `upsert`. A RLS restringe a matrícula, mas o BFF ainda aceita `id_entidade` e `id_conteudo` do cliente sem uma validação de coerência própria.

#### Segurança remota das RPCs

Para as sete RPCs chamadas por este fluxo e os três helpers LMS consultados:

- todas estão confirmadas como `SECURITY INVOKER`;
- todas têm `proconfig` nulo, isto é, não há `SET search_path` fixado no objeto;
- o ACL de `EXECUTE` remoto contém `authenticated` e o proprietário `postgres`, sem `anon`, `PUBLIC` ou `service_role`;
- os corpos usam `public.` na maioria das relações, mas `lms_upsert_submissao_atividade` mantém a referência não qualificada ao tipo `lms_status_submissao`;
- as tabelas envolvidas têm RLS habilitada. O ACL de tabela ainda é amplo para `anon`, `authenticated` e `service_role`, de modo que a segurança efetiva desse acesso depende das policies; isso não equivale a dizer que essas RPCs concedem `service_role`.

### 14.4 R2, assinatura e ownership de arquivos

#### Fatos confirmados

- `global_arquivos` tem `id`, `path`, `criado_por`, `id_entidade` e `escopo`; o modelo permite registrar o criador como `user_expandido.id`.
- A policy remota de `SELECT` em `global_arquivos` para `authenticated` usa `USING (true)`. A policy de `INSERT` usa `WITH CHECK (true)`. A policy de `DELETE` verifica `criado_por` contra `user_expandido.id` ligado a `auth.uid()`.
- `/api/r2/sign` não chama `serverSupabaseUser`. Com `id`, lê `path` e `nome_original` por `global_arquivos`; com `key`, pula a leitura da tabela e assina diretamente a chave recebida. O BFF não compara o arquivo com usuário, matrícula, conteúdo ou entidade.
- `UploadMini` envia `user_expandido_id` e `id_entidade` pelo `FormData`. O BFF de upload grava o `user_expandido_id` recebido pelo cliente; se ausente, usa `user?.id`, que é `auth.users.id` e não a identidade empresarial canônica.
- `/api/r2/upload` só chama `serverSupabaseUser` dentro do ramo `saveToDb`; o upload físico no R2 acontece antes da validação de identidade e pode deixar arquivo órfão quando a gravação falha.
- `/api/r2/delete` importa `serverSupabaseUser`, mas não o usa. A comparação de ownership usa `user_expandido_id` recebido pelo cliente e só rejeita quando os dois valores estão presentes e divergem. A exclusão física do R2 ocorre antes da tentativa de exclusão protegida pela RLS no banco.
- `/api/r2/arquivos` lista os 20 arquivos mais recentes e não valida sessão no BFF; para usuário autenticado, a policy `SELECT USING (true)` não restringe a lista por entidade ou criador.

#### Conclusão de ownership

Não está confirmado um caminho seguro para garantir que um anexo de material, pergunta, submissão ou resposta pertença à matrícula que está sendo exibida. O risco não está apenas no `id_matricula`: a assinatura por `id` e, sobretudo, a assinatura direta por `key` não possuem vínculo de ownership no BFF.

### 14.5 Fatos versus hipóteses

#### Fatos confirmados

1. A página e o composable usam `user_expandido.id` para a consulta inicial.
2. A sessão é checada na maioria dos BFFs LMS; o progresso direto não tem essa guarda explícita.
3. As RPCs LMS auditadas são `SECURITY INVOKER`, têm `EXECUTE` remoto para `authenticated` e não têm `search_path` fixado.
4. As RPCs de submissão e progresso usam a relação matrícula → `user_expandido.id`/`auth.uid()`.
5. `global_arquivos` permite `SELECT` e `INSERT` amplos para `authenticated`; o upload/delete confiam em identificadores fornecidos pelo cliente em parte do fluxo.
6. A definição remota vigente não entrega os campos de feedback esperados pela UI, apesar da migration local que os prevê.

#### Hipóteses que ainda exigem teste controlado

1. Se um aluno membro de mais de uma entidade consegue combinar uma matrícula própria com conteúdo operacional de outra entidade.
2. Se o Worker aceita uma chave conhecida sem qualquer contexto adicional além do HMAC, tornando o ramo `key` de `/api/r2/sign` suficiente para expor arquivo.
3. Se o contrato de produto deseja estrutura curricular por entidade ou somente por matrícula/programa.
4. Se arquivos antigos têm `criado_por = auth.users.id`, `NULL` ou `user_expandido.id`, o que muda o impacto da correção sem migração de dados.

### 14.6 Menor próxima correção local — sem implementação nesta etapa

A menor correção segura deve ser um lote isolado de BFFs de arquivo, antes de mexer nas RPCs LMS:

1. exigir sessão autenticada em `sign`, `upload` e `delete`;
2. derivar `user_expandido.id` no servidor e ignorar `user_expandido_id` vindo do cliente;
3. no fluxo da página, aceitar somente assinatura por `id` consultado no banco e retirar o caminho arbitrário por `key`, até existir uma policy de ownership documentada;
4. impedir a exclusão física no R2 antes de a autorização de banco estar confirmada;
5. criar testes locais allow/deny para arquivo próprio, arquivo de outra matrícula, anônimo e entidade diferente.

Esse lote pode ser feito sem migration se o objetivo inicial for apenas fechar o BFF; uma alteração de RLS em `global_arquivos` só deve ser desenhada depois de inventariar os callers do CRM e do financeiro compartilhados. Em paralelo, a divergência do feedback deve ser tratada como uma revisão separada do contrato da RPC, sem aplicar automaticamente a migration local.

### 14.7 Validação desta revisão

- Consultas MCP executadas somente para leitura: metadados/definições de RPC, ACLs, tabelas, RLS/policies e índices.
- Nenhum `INSERT`, `UPDATE`, `DELETE`, `ALTER`, `CREATE`, `DROP`, `apply_migration` ou `db push` foi executado.
- Nenhum arquivo fora deste relatório foi alterado nesta revisão.
- `git diff --check`: será a verificação final após o registro desta seção.


---

## Atualização — Segundo lote (2026-12-02)

Esta página foi incluída no segundo lote junto com `/meus-cursos` e `/meus-processos`.

### Alterações implementadas

- `pages/minhas_atividades/index.vue` agora inicia `fetchProgramas`; `MinhasAtividadesPage.vue` permanece visual/orquestrador e não dispara carregamento em `onMounted`.
- `ConteudoAtividade.vue` e `ConteudoAvaliacao.vue` não acessam mais `useAppStore()`; upload continua usando o componente compartilhado sem receber identidade do cliente.
- Os BFFs de programas, estrutura, conteúdos, progresso e avaliação exigem entidade autenticada; `id_entidade` é somente asserção compatível.
- `programas.get.ts` deriva `user_expandido.id` por `requireAuthenticatedUserExpandidoId`; `id_usuario` do query não é usado.
- Os payloads das RPCs preservam `id_matricula`, `id_programa`, `id_conteudo`, `id_submissao`, escopo, respostas e status.
- Migration local criada: `supabase/migrations/20261202172000_minhas_atividades_rpc_search_path.sql`.

### Validação local

- `git diff --check`: passou.
- `npm --prefix front_end run typecheck`: passou; permaneceu apenas o warning conhecido de `addCustomTab` depreciado.
- Verificação estática: páginas/componentes não possuem `$fetch`, `.rpc()`, `.from()` ou `useAppStore()`; os acessos ficam no composable/BFF.
- Playwright: ainda não executado neste lote; eventual sandbox/EPERM será bloqueio ambiental.

### Pendências

- A validação fina de matrícula/programa/escopo continua sendo responsabilidade da cadeia RPC + RLS; este lote não recria RPCs compartilhadas.
- As migrations `20261202170000`, `20261202171000`, `20261202172000`, `20261202173000` e `20261202173100` foram aplicadas e conferidas no remoto via MCP.

### Revisão complementar — P1 de anexos (2026-12-02)

O P1 apontado na revisão foi confirmado e fechado localmente. O fluxo do aluno não usa mais `/api/r2/*` nem a API genérica de arquivos da Programação de Atividades.

#### Inventário de formas e escopos

| Uso na página | Origem/forma | Escopo e ownership exigidos |
|---|---|---|
| Material | `lms_conteudo.id_arquivo` | conteúdo retornado por `lms_get_conteudos_do_aluno` no `id_programa`/`id_matricula` ativos |
| Arquivo de referência da atividade | `lms_atividade.id_arquivo_referencia` | `id_conteudo` da atividade precisa estar entre os conteúdos acessíveis da matrícula |
| Arquivo de referência da avaliação | `lms_avaliacao.id_arquivo_referencia` | `id_conteudo` da avaliação precisa estar entre os conteúdos acessíveis da matrícula |
| Anexo da pergunta | `lms_pergunta.id_arquivo` | pergunta pertence a uma avaliação cujo `id_conteudo` está acessível na matrícula |
| Anexo da alternativa | `lms_resposta_possivel.id_arquivo` | alternativa → pergunta → avaliação → `id_conteudo` acessível na matrícula |
| Resposta dissertativa da atividade | upload próprio em `global_arquivos` | `escopo = minhas_atividades`, `id_entidade` e `criado_por = user_expandido.id` da sessão |
| Resposta dissertativa da avaliação | upload próprio ligado a `lms_resposta_aluno.id_arquivo_envio` | mesma ownership do upload; após finalização, remoção é negada |

#### Solução implementada

- `UploadMini` recebeu somente uma seleção de base de API, mantendo o default antigo para os callers da Programação/Admin.
- Os usos de `UploadMini` em `ConteudoAtividade` e `ConteudoAvaliacao` usam `/api/minhas_atividades/arquivos`.
- `useMinhasAtividades.abrirArquivo` envia o contexto de recurso e escopo atual; o servidor não aceita assinatura sem contexto para arquivos de referência.
- Foi criada a camada `server/utils/minhasAtividadesFiles.ts` e os BFFs autenticados `sign`, `upload` e `delete` sob `/api/minhas_atividades/arquivos`.
- `sign` resolve sessão e entidade no BFF; a RPC nova `lms_aluno_autorizar_arquivo` deriva `user_expandido`, valida a matrícula e usa `lms_get_conteudos_do_aluno` para confirmar o escopo antes de assinar referência.
- Upload e delete usam exclusivamente a identidade resolvida pela RPC; o cliente não envia nem autoriza `user_expandido_id`/`id_entidade`.
- O BFF de progresso agora exige sessão e chama `lms_aluno_marcar_progresso`; a validação da matrícula e o `upsert` ficam na RPC invoker.
- A Programação/Admin preserva seus endpoints e o comportamento de `UploadMini` por default; não houve mudança ampla nos callers compartilhados.

#### Allow/deny cobertos pelo contrato

- Allow: aluno autenticado abre material/pergunta/alternativa pertencente ao conteúdo devolvido para sua matrícula.
- Allow: aluno autenticado faz upload e reabre o próprio arquivo ainda não finalizado.
- Allow: aluno autenticado salva progresso somente em matrícula própria da entidade resolvida.
- Deny: anônimo em sign/upload/delete/progresso (`401`).
- Deny: entidade enviada pelo cliente divergente da entidade resolvida (`403`).
- Deny: matrícula de outro `user_expandido`, programa incompatível ou escopo não retornado pela RPC (`403`).
- Deny: arquivo de outra entidade, arquivo de outro aluno ou referência fora da cadeia conteúdo → avaliação/pergunta/alternativa (`403`).
- Deny: remoção de arquivo ligado a entrega/resposta finalizada (`403`).
- Deny: caller administrativo tentando usar a API do aluno sem a relação de matrícula; os endpoints administrativos continuam no BFF antigo.

#### Validação

- `git diff --check`: passou.
- `npm --prefix front_end run typecheck`: passou; permanece somente o warning conhecido de `addCustomTab` depreciado.
- Verificação estática: `/minhas_atividades` não contém chamadas genéricas `/api/r2/sign` ou `/api/programacao_atividades/arquivos`; os callers administrativos continuam usando o default compartilhado.
- Playwright não foi executado neste ajuste; a validação HTTP real depende de sessão de aluno, R2/Worker e banco disponíveis. Isso fica como validação manual/ambiental, não como falha funcional do código.
- As migrations `20261202173000_minhas_atividades_arquivos_rpc.sql` e `20261202173100_minhas_atividades_progresso_rpc.sql` foram aplicadas pelo fluxo do usuário e conferidas no remoto via MCP.

#### Arquivos alterados nesta correção

- `front_end/app/composables/programacao_atividades/useProgramacaoArquivos.ts`
- `front_end/app/components/programacao_atividades/UploadMini.vue`
- `front_end/app/components/minhas_atividades/ConteudoAtividade.vue`
- `front_end/app/components/minhas_atividades/ConteudoAvaliacao.vue`
- `front_end/app/components/minhas_atividades/ConteudoMaterial.vue`
- `front_end/app/composables/programacao_atividades/useMinhasAtividades.ts`
- `front_end/server/utils/minhasAtividadesFiles.ts`
- `front_end/server/api/minhas_atividades/arquivos/{sign,upload,delete}`
- `front_end/server/api/minhas_atividades/progresso.post.ts`
- `supabase/migrations/20261202173000_minhas_atividades_arquivos_rpc.sql`
- `supabase/migrations/20261202173100_minhas_atividades_progresso_rpc.sql`

## Revisão complementar — 2026-12-03

Esta revisão atualiza os registros históricos acima. A implementação vigente
da página usa os BFFs específicos de `server/api/minhas_atividades/*`; não há
leitura direta de tabela no componente, na página ou no composable. A identidade
de negócio é resolvida no servidor e as RPCs de programas, estrutura, conteúdo,
submissões, avaliação, progresso e arquivos foram conferidas no remoto como
`SECURITY INVOKER`, `search_path = public, pg_temp` e EXECUTE para
`authenticated`.

Foram corrigidos dois problemas de ciclo de vida: o listener de
`visibilitychange` de `ConteudoAvaliacao` agora é instalado em `onMounted`, e o
intervalo do timer é limpo no unmount de `useMinhasAtividades`. A página também
declara o layout explícito com `definePageMeta({ layout: false })`.

Os testes de navegador desta revisão estão registrados em
`tests/e2e/minhas-atividades.aluno.smoke.spec.ts` e no smoke real existente.
Ambos passaram: o mock cobre entrada, ausência de erro de hidratação, 401 sem
sessão e 403 para entidade divergente; o smoke real autenticado abriu a rota.
Também passaram `npm --prefix front_end run typecheck` e `git diff --check`.
