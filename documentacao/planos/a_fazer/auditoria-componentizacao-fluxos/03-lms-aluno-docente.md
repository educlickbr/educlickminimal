# Auditoria de componentização e desacoplamento — Lote 3

**Fluxo:** LMS de aluno e docente, incluindo a administração diretamente ligada à programação e às matrículas  
**Status:** inventário e análise concluídos; nenhuma alteração de código autorizada nesta rodada  
**Data:** 2026-11-30

## Contrato usado

Esta auditoria usa o contrato arquitetural do projeto:

> Páginas orquestram; componentes renderizam; composables concentram estado, dados, validações e regras; BFFs mediam; RPCs persistem.

O relatório não propõe remoção destrutiva. Toda extração futura deve preservar rotas, endpoints, payloads, RPCs, RLS, permissões, identidade por `user_expandido` e comportamento observável.

## 1. Páginas e rotas do lote

| Rota | Papel no fluxo | Situação observada |
|---|---|---|
| `/meus-cursos` | Entrada comercial do aluno; lista pedidos concluídos | Página ainda busca dados diretamente via `$fetch` e navega para `/minhas_atividades`. |
| `/minhas_atividades` | Consumo LMS do aluno | Página fina; estado e dados ficam em `useMinhasAtividades`, mas o componente principal inicia o carregamento. |
| `/portal-docente/entregas` | Conteúdos com entregas → alunos → correção | Página fina; estado e BFFs ficam em `useDocenteEntregas`, mas o componente de página ainda assina arquivos. |
| `/programacao_atividades` | Gestão do repositório, distribuição e currículo operacional | A rota controla a tab e o currículo; as tabs de repositório e distribuição criam seus próprios composables e fazem seu próprio bootstrap. |
| `/matriculas` | Áreas → matrículas → detalhes/inativação | Usa composables para consulta, mas a página mantém a mutação de inativação e o modal de detalhes faz consulta própria. |

### Agrupamento funcional

#### Fluxo A — aquisição e entrada do aluno

`/meus-cursos` consulta pedidos comerciais concluídos em `/api/comercial/pedidos`. Ao selecionar um pedido concluído, navega para `/minhas_atividades`. A segunda tela consulta os programas acadêmicos efetivamente disponíveis ao usuário em `/api/minhas_atividades/programas`.

Há duas fontes de verdade de entrada no LMS: pedido comercial e matrícula/programa acadêmico. Isso pode ser correto, mas a fronteira deve ser explícita: `/meus-cursos` decide o acesso comercial; `/minhas_atividades` decide o conteúdo acadêmico disponível.

#### Fluxo B — consumo e entrega do aluno

Em `/minhas_atividades`, o aluno:

1. seleciona um programa/matrícula;
2. carrega a estrutura do currículo;
3. carrega conteúdos por escopo de forma lazy;
4. abre material e marca progresso;
5. salva ou entrega atividade textual/com arquivo;
6. inicia avaliação, responde, usa o timer e finaliza a tentativa.

Os endpoints usados são `/api/minhas_atividades/programas`, `/estrutura`, `/conteudos`, `/progresso`, `/atividade`, `/avaliacao`, `/avaliacao/iniciar` e `/avaliacao/finalizar`, além de `/api/r2/sign` e dos componentes de upload.

#### Fluxo C — correção do docente

Em `/portal-docente/entregas`, o docente:

1. consulta conteúdos com entregas;
2. seleciona um conteúdo;
3. consulta as entregas dos alunos;
4. abre o detalhe de uma submissão;
5. salva nota e comentário quando `eh_meu` permite correção.

Os endpoints são `/api/docente/conteudos`, `/entregas`, `/entrega` e `/correcao`. A diferenciação entre conteúdo corrigível e conteúdo somente leitura vem do contrato retornado pelo BFF/RPC, mas também é refletida no componente por `corrigivel`.

#### Fluxo D — autoria e distribuição LMS

`/programacao_atividades` tem três subfluxos:

- **Repositório:** criar, editar e excluir conteúdos/blocos, configurar perguntas de avaliação e associar conteúdos a blocos.
- **Distribuição:** navegar por área/curso/módulo/componente e associar conteúdos ao blueprint.
- **Currículo:** selecionar programa, carregar estrutura, associar conteúdo operacional, definir visibilidade, destaque e timing.

Os composables correspondentes são `useProgAtividadesRepositorio`, `useProgAtividadesDistribuicao` e `useProgAtividadesCurriculo`.

#### Fluxo E — administração de matrículas

`/matriculas` carrega áreas, lista matrículas paginadas com filtros, abre detalhes do formulário preenchido e permite inativação. O componente de detalhes também assina URLs de respostas de arquivo/foto.

## 2. Componentes e composables principais

### Aluno

| Camada | Arquivos | Responsabilidade atual |
|---|---|---|
| Página | `app/pages/minhas_atividades/index.vue` | Cria `useProgAtividadesCore`, injeta entidade/toast em `useMinhasAtividades` e compõe layout/sidebar/página. |
| Orquestrador visual | `app/components/minhas_atividades/MinhasAtividadesPage.vue` | Alterna lista de cursos, árvore, resumo, detalhe de conteúdo e drawers mobile; chama `fetchProgramas` em `onMounted`. |
| Navegação | `ConteudoArvore.vue`, `ConteudoLista.vue`, `ConteudoLinha.vue`, `VisaoToggle.vue`, `MinhasAtividadesSidebar.vue` | Renderizam árvore, filtros, resumo e seleção, mas recebem o objeto completo do composable e chamam diretamente seus métodos/refs. |
| Conteúdo | `ConteudoMaterial.vue`, `ConteudoAtividade.vue`, `ConteudoAvaliacao.vue` | Renderizam material, entrega e avaliação; `ConteudoAvaliacao` também controla fullscreen/visibilidade do ambiente seguro. |
| Domínio | `app/composables/programacao_atividades/useMinhasAtividades.ts` | Concentra estado, filtros, lazy loading, progressão, atividade, avaliação, timer, validações e mutações. É o principal dono do fluxo. |
| Identidade/entidade | `useProgAtividadesCore.ts` e `useAppStore` | Resolvem entidade ativa e `user_expandido_id`. |

### Docente

| Camada | Arquivos | Responsabilidade atual |
|---|---|---|
| Página | `app/pages/portal-docente/entregas.vue` | Cria `useDocenteEntregas`, injeta entidade/toast e compõe layout/sidebar/página. |
| Orquestrador visual | `DocenteEntregasPage.vue` | Controla a composição de três níveis: conteúdos, entregas e correção; inicia `fetchConteudos` em `onMounted`. |
| Listas | `DocenteConteudosLista.vue`, `DocenteEntregasLista.vue` | Renderizam filtros/listas, mas editam diretamente refs do contexto e chamam métodos do composable. |
| Correção | `DocenteCorrecao.vue` | Renderiza resposta, gabarito e formulário de nota/comentário; recebe estado por props e emite alterações. |
| Sidebar | `DocenteEntregasSidebar.vue` | Renderiza resumo e calcula percentual de correção a partir do contexto. |
| Domínio | `useDocenteEntregas.ts` | Concentra consultas, seleção, filtros, detalhe, correção, atualização dos contadores e navegação interna. |

### Programação de atividades

| Área | Arquivos | Responsabilidade atual |
|---|---|---|
| Rota | `app/pages/programacao_atividades/index.vue` | Controla `tab` na URL, cria contexto de currículo e decide qual tab renderizar. |
| Repositório | `ProgAtividadesTabRepositorio.vue`, `useProgAtividadesRepositorio.ts`, `ModalProgAtividadesConteudo.vue`, `ModalProgAtividadesBloco.vue` | A própria tab cria o composable, faz bootstrap, abre modais e administra criação/edição/exclusão. |
| Distribuição | `ProgAtividadesTabDistribuicao.vue`, `useProgAtividadesDistribuicao.ts` | A própria tab cria o composable, carrega escopos e administra associações. |
| Currículo | `ProgAtividadesTabCurriculo.vue`, `useProgAtividadesCurriculo.ts`, `ProgAtividadesCurriculoSidebar.vue`, `ConteudoRow.vue` | A rota cria o contexto; a tab apenas o recebe, mas ainda assina arquivos diretamente. |
| Arquivos | `UploadArquivo.vue`, `UploadMini.vue` | Fazem assinatura, upload e exclusão via BFF diretamente no componente. |
| Núcleo | `useProgAtividadesCore.ts` | Resolve entidade ativa; é recriado na rota e nas tabs, embora use a mesma store. |

### Matrículas

| Camada | Arquivos | Responsabilidade atual |
|---|---|---|
| Página | `app/pages/matriculas/index.vue` | Inicializa sessão/áreas, controla modais e executa diretamente a inativação via `$fetch`. |
| Núcleo | `useMatriculasCore.ts` | Resolve entidade por query/fallback, carrega áreas e sincroniza a tab com a URL. |
| Dados | `useMatriculas.ts` | Lista, pagina, filtra, carrega fotos assinadas e atualiza status local. |
| Lista | `MatriculasList.vue` | Renderiza tabs/filtros/cards, mas também instala `watch` que dispara consultas do composable. |
| Detalhes | `MatriculasModalDetalhes.vue` | Busca detalhes e URLs assinadas ao abrir; mantém transformação e estado da resposta dentro do componente. |

## 3. Chamadas diretas a dados e acesso aos BFFs

### Resumo

Não foi encontrada chamada direta a `useSupabaseClient()` ou `.rpc()` nos arquivos do Lote 3. O front-end chama os BFFs por `$fetch`; os RPCs são acionados no servidor. Isso está alinhado com a fronteira BFF, desde que os BFFs validem sessão, identidade expandida, entidade e escopo.

As exceções são chamadas `$fetch` em páginas/componentes, que devem ser tratadas como candidatos à extração, não como motivo para alterar endpoints.

### Chamadas diretas em páginas

| Arquivo | Chamada | Observação |
|---|---|---|
| `app/pages/meus-cursos/index.vue:78-80` | `/api/comercial/pedidos` | A página possui carregamento, seleção de entidade e tratamento de erro. Candidata a `useCursosAdquiridos`. |
| `app/pages/matriculas/index.vue:40-46` | `/api/matriculas/inativar` | Mutação de negócio e payload estão na página; deve ficar no composable de matrículas ou em um action composable. |

### Chamadas diretas em componentes

| Arquivo | Chamada | Classificação arquitetural |
|---|---|---|
| `MatriculasModalDetalhes.vue:38-40` | `/api/matriculas/detalhes` | Mistura abertura visual do modal com consulta e interpretação de dados. |
| `MatriculasModalDetalhes.vue:71-73` | `/api/r2/sign` | Mistura consulta de detalhes com ciclo de arquivos. |
| `ConteudoRow.vue:43-44` | `/api/r2/sign` | Componente visual de linha conhece o BFF de arquivos. |
| `DocenteEntregasPage.vue:117-118` | `/api/r2/sign` | O orquestrador visual do docente assina arquivo em vez de delegar ao domínio. |
| `ProgAtividadesTabCurriculo.vue:404-405` | `/api/r2/sign` | A tab curricular conhece o BFF de arquivos. |
| `ModalProgAtividadesConteudo.vue:328-330` | `/api/programacao_atividades/avaliacao` | Modal de formulário busca perguntas e mantém regra de edição dentro da UI. |
| `UploadArquivo.vue:80-145` | `/api/r2/sign`, `/upload`, `/delete` | O componente controla ciclo de arquivo, identidade enviada, upload, exclusão e tratamento de erro. |
| `UploadMini.vue:58-123` | `/api/r2/sign`, `/upload`, `/delete` | Duplicação quase funcional do componente anterior. |

### Chamadas nos composables

#### `useMinhasAtividades.ts`

- `:290-298`: `/api/minhas_atividades/conteudos`, com programa, entidade, matrícula e escopo.
- `:361-363`: `/api/minhas_atividades/programas`, com `id_usuario: store.user_expandido_id`.
- `:394-396`: `/api/minhas_atividades/estrutura`.
- `:443-444`: `/api/r2/sign` para material.
- `:456-463`: `/api/minhas_atividades/progresso`.
- `:481-491`: `/api/minhas_atividades/atividade`.
- `:521-528`: `/api/minhas_atividades/avaliacao/iniciar`.
- `:555-561`: `/api/minhas_atividades/avaliacao`.
- `:612-619`: `/api/minhas_atividades/avaliacao/finalizar`.

O composable é o dono correto do estado de entrega e avaliação. O principal ponto de revisão futura é garantir que a UI não precise conhecer os detalhes de `id_matricula`, escopos e payloads.

#### `useDocenteEntregas.ts`

- `:107-109`: `/api/docente/conteudos`.
- `:133-135`: `/api/docente/entregas`.
- `:151-158`: `/api/docente/entrega`.
- `:180-190`: `/api/docente/correcao`.

O fluxo de dados está centralizado. O composable passa `id_usuario: store.user_expandido_id`, então esse campo é parte do contrato atual e não deve ser trocado por `auth.users.id` durante uma extração.

#### `useProgAtividadesRepositorio.ts`

O composable concentra leitura e escrita do repositório:

- conteúdos: `:103`, `:202-204`, `:291-292`;
- blocos: `:122-124`, `:266`, `:291-292`;
- detalhes de bloco: `:146`;
- configuração de avaliação: `:211-221`;
- associações conteúdo/bloco: `:229`, `:235-236`.

Há uma sequência de chamadas após salvar conteúdo: conteúdo, perguntas e associações. O contrato dessa sequência deve ser preservado e não deve ser reduzido a uma única chamada sem revisão do BFF/RPC.

#### `useProgAtividadesDistribuicao.ts`

- escopos: `:78-80`;
- associações do escopo: `:107-109`;
- catálogo de conteúdos: `:124`;
- remoção e criação de associação: `:170-197`.

O composable mescla duas fontes no cliente — associações e catálogo — para produzir `conteudosAssoc`. Essa combinação é regra de domínio da distribuição e deve permanecer fora do componente.

#### `useProgAtividadesCurriculo.ts`

- currículo por escopo/catálogo: `:127-135`;
- timing: `:326-328`;
- programas e estrutura: `:356-358`, `:385-387`;
- ativação/destaque: `:403-450`;
- associação e remoção com distribuição herdada: `:478-497`;
- visibilidade no painel: `:520-526`.

Este é o composable mais complexo do lote. Ele já concentra o domínio, mas mistura árvore, catálogo, estado de seleção, timing e comandos de associação. A extração deve ser incremental por subfluxo, sem alterar o significado de `op_id`, `dist_id`, `herdado`, `ativo` e `selectedScopeKey`.

#### Matrículas

- `useMatriculasCore.ts:21-23`: `/api/matriculas` para áreas;
- `useMatriculas.ts:89-96`: `/api/matriculas/lista`;
- `useMatriculas.ts:120-122`: `/api/r2/sign` para fotos;
- `app/pages/matriculas/index.vue:40-46`: inativação ainda fora do composable.

## 4. Lógica de negócio ou estado acoplado à UI

### P0 — bloqueios de contrato/permissão antes de refatorar

Estes itens não são correções implementadas nesta rodada. São verificações obrigatórias porque uma extração pode mascarar ou perpetuar um problema de segurança.

#### 4.1 BFFs de matrículas sem validação explícita de sessão

`server/api/matriculas/index.get.ts`, `lista.get.ts`, `detalhes.get.ts` e `inativar.post.ts` usam `serverSupabaseClient(event)`, mas não chamam `serverSupabaseUser(event)` antes de consultar dados ou executar a mutação.

O caso mais sensível é `detalhes.get.ts:24-38`, que retorna nome/e-mail do aluno, matrícula, programa, respostas e metadados de arquivos. `inativar.post.ts:23-26` chama `aca_inativar_matricula` sem uma checagem de sessão no BFF. A RLS/RPC pode restringir esse acesso, mas a autorização precisa ser verificada no contrato remoto antes de extrair a lógica da página.

#### 4.2 BFFs de arquivos com identidade fornecida pelo cliente

`r2/upload.post.ts:18-22` recebe `user_expandido_id` e `id_entidade` no multipart; `r2/delete.post.ts:34-43` compara `criado_por` com o `user_expandido_id` recebido pelo cliente. O endpoint de assinatura `r2/sign.get.ts:19-29` não exige sessão explicitamente.

Isso não autoriza uma correção destrutiva agora, mas bloqueia uma extração cega de `UploadMini`, `UploadArquivo` e dos handlers de abrir arquivo. Antes, deve ser definido se a identidade canônica será obtida no servidor a partir da sessão e como serão preservados arquivos legados dos outros sistemas.

#### 4.3 Progresso do aluno com upsert direto

`server/api/minhas_atividades/progresso.post.ts:1-25` não chama `serverSupabaseUser(event)`; aceita `id_matricula`, `id_conteudo` e `id_entidade` do cliente e confia na RLS comentada no próprio arquivo. A RLS pode ser suficiente, mas isso precisa ser confirmado antes de qualquer movimentação de payload ou composable.

#### 4.4 Identidade enviada por query/body

Os BFFs de programas do aluno e de entregas do docente validam que existe usuário autenticado, mas recebem `id_usuario` em query/body (`server/api/minhas_atividades/programas.get.ts:10-19`, `server/api/docente/*.ts:10-20`). Hoje os composables enviam `store.user_expandido_id`. A revisão deve confirmar se as RPCs fazem a amarração entre sessão e `user_expandido`; não se deve substituir esse identificador pela auth ID.

### P1 — acoplamento de domínio e dados à UI

#### 4.5 Tabs de Programação de Atividades são contêineres de domínio

`ProgAtividadesTabRepositorio.vue:166-193` e `ProgAtividadesTabDistribuicao.vue:159-196` importam store, core, toast e composable, criam o contexto e executam bootstrap em `onMounted`. Elas não são apenas componentes de renderização. A rota não consegue coordenar seus estados nem compartilhar uma política única de carregamento.

`ProgAtividadesTabCurriculo.vue` recebe contexto da rota (`:374-376`), portanto há dois padrões de composição no mesmo fluxo.

#### 4.6 Contextos excessivamente largos

`MinhasAtividadesPage.vue`, `ConteudoArvore.vue`, `MinhasAtividadesSidebar.vue`, `DocenteEntregasPage.vue`, `DocenteConteudosLista.vue`, `DocenteEntregasLista.vue` e `ProgAtividadesTabCurriculo.vue` recebem o retorno inteiro de um composable via `ctx`. A UI pode ler e escrever diretamente refs como `ctx.filtroTipo.value`, `ctx.formTiming.*` e `ctx.saving...`.

Isso reduz a clareza das fronteiras: qualquer componente pode alterar estado ou chamar uma ação de persistência sem um contrato de props/emits estreito. Não é necessário eliminar o contexto imediatamente; primeiro deve-se definir view models e comandos públicos por subfluxo.

#### 4.7 Modal de conteúdo conhece consulta e regra de avaliação

`ModalProgAtividadesConteudo.vue:326-353` busca perguntas diretamente. Entre `:321-418`, mantém perguntas, alternativas, gabarito, modo de avaliação e associações a blocos. Em `:457-478`, monta payload, acessa `useAppStore()` e chama `onSave`.

A UI pode manter estado efêmero de campos, mas carregar perguntas, normalizar o contrato e montar comandos de persistência pertencem a um composable de edição ou ao composable do repositório.

#### 4.8 Upload e assinatura duplicados em componentes

`UploadMini.vue` e `UploadArquivo.vue` têm o mesmo ciclo de nome, assinatura, upload, exclusão e emissão de ID. Além disso, `ConteudoRow.vue`, `DocenteEntregasPage.vue`, `ProgAtividadesTabCurriculo.vue`, `ConteudoMaterial.vue` e `MatriculasModalDetalhes.vue` conhecem direta ou indiretamente `/api/r2/sign`.

O risco não é apenas duplicação: os componentes passam `user_expandido_id` por callbacks e podem divergirem em tratamento de erro, identidade e invalidação.

#### 4.9 Matrículas divide orquestração entre página, lista e modal

`MatriculasList.vue:19-42` instala watchers que disparam `fetchMatriculas`; isso é coordenação de dados, não somente renderização. A página mantém a inativação (`:36-64`), enquanto `MatriculasModalDetalhes.vue:26-83` carrega detalhes e arquivos ao abrir.

O futuro contrato deve ter um único dono para lista, detalhes e mutações. A lista pode continuar emitindo `verDetalhes`/`inativar`, mas não deve iniciar consultas por conta própria.

#### 4.10 Entrada comercial do LMS dentro da página

`meus-cursos/index.vue:67-84` faz bootstrap de sessão, escolhe entidade por produto e busca pedidos. É lógica de fluxo, não apenas apresentação. O componente deve receber uma lista ou um composable dedicado, preservando o BFF que deriva o `user_expandido` da sessão em `server/api/comercial/pedidos.get.ts:16-35`.

### P2 — concentração visual e tipagem

- `MinhasAtividadesPage.vue` coordena muitos estados visuais e três modos de navegação no mesmo arquivo; pode ser dividido depois que o contrato de domínio estiver estável.
- `DocenteEntregasPage.vue` concentra o layout de três painéis, mas está relativamente bem separado do estado.
- `ProgAtividadesTabCurriculo.vue` possui árvore, navegador, filtros e modal de timing; a decomposição visual é recomendada após a estabilização do composable.
- Muitos arquivos usam `any` nos modelos retornados. A tipagem deve ser melhorada junto das fronteiras, sem alterar o payload remoto.
- `useMinhasAtividades` e `useProgAtividadesCurriculo` possuem padrões semelhantes de árvore, escopo, lazy loading e atualização local. Uma abstração genérica só deve ser criada depois de comparar os contratos aluno versus currículo, pois os papéis e permissões são diferentes.

## 5. Duplicações e dependências entre páginas

### Duplicações identificadas

1. **Assinatura de arquivos:** repetida em `useMinhasAtividades`, `useMatriculas`, `ConteudoRow`, `DocenteEntregasPage`, `ProgAtividadesTabCurriculo` e `MatriculasModalDetalhes`.
2. **Upload/exclusão:** implementada duas vezes em `UploadMini` e `UploadArquivo`, com pequenos desvios de UI.
3. **Contexto de entidade:** `useProgAtividadesCore` é instanciado na rota de currículo, na tab de repositório e na tab de distribuição; todos leem a mesma store, mas cada subárvore administra seu próprio ciclo.
4. **Seleção por refs:** componentes de aluno, docente e currículo recebem o contexto inteiro e alteram refs diretamente, repetindo o padrão de acoplamento.
5. **Mapas e atualização local:** aluno mantém `conteudosMap`; currículo mantém outro `conteudosMap`; ambos atualizam itens localmente após mutações, mas com contratos distintos.
6. **Tratamento silencioso de erro:** `/meus-cursos` ignora erro de consulta; uploads e assinatura imprimem no console; composables usam toast. A política de erro não é uniforme.

### Dependências entre páginas

- `/meus-cursos` depende conceitualmente de `/minhas_atividades`: o primeiro mostra aquisição; o segundo mostra matrícula/programa.
- `/minhas_atividades` e `/portal-docente/entregas` compartilham a mesma família de conteúdos LMS, uploads e regras de visibilidade, mas usam BFFs e permissões diferentes.
- `/programacao_atividades` é origem de conteúdos, avaliações, distribuição e timing consumidos por aluno/docente. Qualquer extração deve preservar os campos que alimentam as respostas LMS: `id_conteudo`, `tipo`, `ativo`, `destaque`, datas, tentativas, duração e pontuação.
- `/matriculas` é fonte administrativa de `id_matricula`, `id_programa` e `id_usuario` usados pelo fluxo acadêmico. O modelo de identidade deve continuar sendo `user_expandido`; não há autorização para migrar relações para `auth.users.id`.

## 6. Classificação consolidada

| Prioridade | Item | Arquivos principais | Motivo |
|---|---|---|---|
| P0 | Validar sessão/RLS dos BFFs de matrículas | `server/api/matriculas/*.ts` | Dados de aluno e mutação de matrícula não têm validação explícita de sessão em todos os handlers. |
| P0 | Validar identidade e escopo nos BFFs de arquivos | `server/api/r2/sign.get.ts`, `upload.post.ts`, `delete.post.ts` | Identidade e entidade chegam parcialmente do cliente; assinatura não valida sessão explicitamente. |
| P0 | Validar progresso do aluno | `server/api/minhas_atividades/progresso.post.ts` | Upsert direto sem `serverSupabaseUser` explícito; depende integralmente da RLS. |
| P0 | Confirmar amarração `auth_id → user_expandido` | BFFs aluno/docente e RPCs chamadas | Não trocar o identificador durante refatoração; verificar que a autorização não depende de valor arbitrário do cliente. |
| P1 | Unificar ciclo de arquivos | `UploadMini.vue`, `UploadArquivo.vue`, callers de `/r2/sign` | Duplicação e risco de divergência de permissão/erro. |
| P1 | Tirar dados do modal de matrícula | `MatriculasModalDetalhes.vue`, `useMatriculas.ts` | Modal consulta, transforma e assina dados; componente não é somente renderizador. |
| P1 | Mover inativação para domínio de matrículas | `app/pages/matriculas/index.vue`, `useMatriculas.ts` | Página monta payload de mutação e atualiza estado de domínio. |
| P1 | Centralizar contexts das tabs | `app/pages/programacao_atividades/index.vue`, tabs e composables | Repositório/distribuição criam composables internamente; fluxo fica fragmentado. |
| P1 | Extrair editor de conteúdo/avaliação | `ModalProgAtividadesConteudo.vue`, `useProgAtividadesRepositorio.ts` | Modal carrega perguntas e monta regra/payload de avaliação. |
| P1 | Extrair entrada comercial do aluno | `app/pages/meus-cursos/index.vue` | Página contém bootstrap de sessão, entidade e consulta de pedidos. |
| P1 | Reduzir contextos largos | componentes de aluno, docente e currículo | Componentes acessam refs e ações de persistência diretamente. |
| P2 | Decomposição visual | `MinhasAtividadesPage.vue`, `ProgAtividadesTabCurriculo.vue` | Arquivos grandes, mas a prioridade é estabilizar contratos primeiro. |
| P2 | Tipar modelos e payloads | composables e componentes do lote | Uso extensivo de `any` dificulta revisão de contrato. |
| P2 | Unificar política de erro | aluno, docente, uploads, matrículas | Toast, silêncio e `console.error` convivem sem política clara. |

## 7. Proposta de fronteiras de extração

As propostas abaixo são de desenho; não foram implementadas.

### 7.1 Camada comum de arquivos

Criar um composable/serviço de arquivo, por exemplo `useLmsFileAccess`, com operações explícitas:

- `getSignedUrl(id)`;
- `getFileName(id)`;
- `upload(file, context)`;
- `remove(id)`.

O serviço deve encapsular os endpoints já existentes (`/api/r2/sign`, `/api/r2/upload`, `/api/r2/delete`), manter `escopo`, `id_entidade` e `user_expandido` conforme o contrato atual e expor estados de loading/erro. Os componentes receberiam apenas `modelValue`, callbacks ou eventos.

Antes de implementá-lo, revisar a autorização dos três BFFs. Não mover a identidade para `auth.users.id`, não aceitar que um componente escolha livremente o usuário e não remover registros legados.

### 7.2 Fluxo de aluno

Manter `useMinhasAtividades` como fachada de domínio inicialmente, mas separar internamente:

- `useAlunoProgramas`: programas/matrículas e seleção;
- `useAlunoConteudos`: estrutura, escopos, lazy loading, filtros e resumo;
- `useAlunoEntrega`: rascunho, entrega, progresso e arquivos;
- `useAlunoAvaliacao`: tentativa, respostas, timer e finalização.

A fachada deve preservar o retorno usado hoje pelos componentes até a migração terminar. `MinhasAtividadesPage` deve receber uma API de view model mais estreita; árvore/sidebar devem receber apenas dados e comandos de navegação/filtro; componentes de conteúdo devem emitir eventos sem conhecer store ou BFF.

O timer, a regra de prazo, tentativas e auto-finalização devem permanecer no domínio (`useAlunoAvaliacao`), não em componentes visuais.

### 7.3 Fluxo docente

`useDocenteEntregas` já é uma fronteira razoável. A extração deve ser pequena:

- separar `useDocenteEntregasData` de `useDocenteEntregasView` somente se a complexidade exigir;
- mover assinatura/abertura de arquivo para o serviço comum;
- transformar `DocenteCorrecao` em componente de props/emits, mantendo `corrigivel` como decisão do domínio;
- manter `id_submissao`, `tipo`, `id_entidade`, `id_usuario`, nota e comentário exatamente como estão.

`DocenteEntregasPage` deve continuar controlando apenas a composição dos três painéis, não o acesso ao BFF de arquivos.

### 7.4 Programação de Atividades

Criar uma fachada de fluxo na rota, sem mudar as três APIs de domínio:

```text
useProgramacaoAtividadesFlow
├── repositorio: useProgAtividadesRepositorio
├── distribuicao: useProgAtividadesDistribuicao
└── curriculo: useProgAtividadesCurriculo
```

A rota seria dona da criação dos contextos e do ciclo de carregamento. As tabs receberiam somente o contexto estreito necessário ou props/emits. A query `?tab=` e os três valores atuais (`repositorio`, `distribuicao`, `curriculo`) devem continuar iguais.

O repositório deve manter como uma operação de domínio a sequência conteúdo → avaliação → associações. O currículo deve manter a distinção entre distribuição herdada (`herdado`/`dist_id`) e linha operacional (`op_id`). Nenhuma extração deve substituir essas relações por chamadas diretas ao banco ou remover associações.

### 7.5 Matrículas

O domínio `useMatriculas` deve ser o único dono de:

- áreas;
- lista, filtros e paginação;
- fotos;
- detalhes;
- inativação;
- atualização local após mutação.

`MatriculasList` deve renderizar e emitir eventos. `MatriculasModalDetalhes` deve receber `dados`, `loading`, `erro`, `fileLinks` e `fileNames` por props, ou receber um contexto estreito de detalhes. A página deve somente compor layout e controlar abertura/fechamento dos modais.

O fallback de entidade em `useMatriculasCore.ts:11-14` deve ser tratado como contrato legado: não removê-lo sem validar os demais sistemas que usam o banco.

### 7.6 Entrada comercial

Extrair `useCursosAdquiridos` para `/meus-cursos`, mantendo:

- `/api/comercial/pedidos`;
- `status=concluido`;
- limite atual de 50;
- seleção da entidade com produto acadêmico;
- navegação para `/minhas_atividades` somente para pedido concluído.

O BFF já deriva `user_expandido` a partir da sessão; essa relação deve continuar no servidor.

## 8. Critérios de aceite para a implementação futura

### Estrutura

- Páginas coordenam fluxo, layout e composição; não fazem `$fetch` de domínio.
- Componentes não conhecem `$fetch`, RPC, store de identidade ou detalhes de R2, exceto uma exceção documentada e revisada.
- Composables concentram estado, carregamento, validação, regras de prazo, tentativas, permissões de UI e mutações.
- BFFs continuam sendo a única fronteira do navegador com RPC/tabelas.
- Nenhum novo acesso direto a `useSupabaseClient()` ou `.rpc()` aparece neste lote.

### Contrato funcional

- Rotas permanecem iguais.
- Query `?tab=` de `/programacao_atividades` permanece funcional.
- Endpoints e métodos HTTP permanecem iguais salvo revisão explícita.
- Payloads preservam `user_expandido`, `id_entidade`, `id_matricula`, `id_programa`, `id_conteudo`, `id_submissao`, `op_id`, `dist_id` e campos de timing.
- RPCs, RLS, grants e permissões não são alterados por uma refatoração de componentização.
- O aluno continua podendo salvar rascunho, entregar, marcar material, iniciar/finalizar avaliação e anexar arquivo.
- O docente continua vendo conteúdos próprios como corrigíveis e conteúdos herdados como somente leitura.
- Matrículas continuam filtrando, paginando, abrindo detalhes e inativando sem regressão.

### Identidade e segurança

- Cada BFF possui matriz documentada de sessão exigida, papel, entidade e identidade expandida.
- `auth.users.id` não substitui `user_expandido.id` em relações acadêmicas.
- A identidade usada para autorização é derivada ou conferida no servidor; um campo enviado pelo cliente não é tratado como prova suficiente.
- Acesso a dados de aluno e arquivos é validado com RLS/RPC e com a sessão esperada.
- O comportamento atual de sistemas legados que compartilham o banco é preservado; nenhuma RPC/tabela é removida.

### Verificação

- `npm run typecheck` passa.
- Smoke E2E dos perfis admin, aluno e docente passa.
- Aluno: entrada pelo curso, seleção de programa, material, rascunho, entrega, upload, avaliação, prazo e tentativa.
- Docente: conteúdos, filtros, entregas, detalhe, somente leitura, correção e atualização de contadores.
- Programação: repositório, avaliação, blocos, distribuição, currículo, herdado, operação própria, destaque e timing.
- Matrículas: áreas, filtros, paginação, foto, detalhes, respostas de arquivo e inativação.
- Não há duplicação de chamadas causada por `onMounted` em página e componente ou por watchers sobrepostos.
- A documentação registra os arquivos alterados, contratos verificados, riscos e evidências.

## 9. Riscos a acompanhar

1. **Identidade expandida:** trocar acidentalmente `user_expandido_id` por `auth.users.id` quebraria o contrato de reatribuição de conta definido pelo projeto.
2. **Autorização delegada às RPCs:** mover uma chamada sem confirmar o papel/RLS pode transformar uma falha controlada em acesso indevido ou quebrar usuários legítimos.
3. **Arquivos órfãos:** upload no R2 e gravação em `global_arquivos` são etapas distintas; qualquer extração precisa preservar falha parcial e limpeza atual.
4. **Lazy loading:** aluno e currículo usam mapas por escopo; respostas fora de ordem não podem sobrescrever seleção atual.
5. **Auto-finalização:** o timer da avaliação dispara finalização perto do prazo; mudanças de ciclo de vida não podem criar dois timers nem duas submissões.
6. **Estado duplicado nas tabs:** criar contexts em rota e filhos pode causar fetch duplicado e divergência de seleção.
7. **Entidade/fallback legado:** hardcodes e fallback ainda existem em matrículas; removê-los sem validar os sistemas CRM/financeiro pode causar regressão compartilhada.
8. **Contrato de modalidade:** avaliação, atividade e material têm campos e permissões diferentes; uma abstração excessiva pode apagar regras específicas.
9. **Dados sensíveis no modal:** detalhes de matrícula agregam respostas e arquivos; o componente não deve ser usado como justificativa para abrir um BFF mais amplo.

## 10. Ordem recomendada para a próxima rodada

1. Fazer a revisão P0 dos BFFs/RLS de matrículas, arquivos, progresso e identidade expandida.
2. Definir e testar o contrato do serviço comum de arquivos, sem alterar endpoints.
3. Extrair o fluxo de aluno em subdomínios, mantendo `useMinhasAtividades` como fachada de compatibilidade.
4. Ajustar o Portal Docente, começando pela remoção do `$fetch` de arquivo do componente visual.
5. Centralizar os contexts de `/programacao_atividades` na rota e migrar as tabs gradualmente.
6. Reorganizar matrículas e entrada comercial do aluno.
7. Executar typecheck, smoke E2E e testes funcionais por fluxo.
8. Só depois fazer a decomposição visual P2 e atualizar a documentação de aceitação.

## Conclusão

O Lote 3 não está pronto para uma refatoração ampla sem uma etapa curta de contrato/permissão. A base mais saudável é `useMinhasAtividades` e `useDocenteEntregas`, que já concentram a maior parte do domínio. Os maiores desvios estão nas tabs de Programação de Atividades, nos uploads/assinaturas, no modal de matrículas e no carregamento direto de `/meus-cursos`.

O próximo passo seguro é revisar os quatro bloqueios P0 e aprovar a fronteira comum de arquivos. Nenhum código, migration, endpoint, RPC, RLS ou registro foi alterado como resultado desta auditoria.

## Atualização de execução — 2026-12-03

As recomendações específicas de entrada do aluno e Portal Docente foram
executadas em auditorias verticais próprias:

- `/meus-cursos`: `useMeusCursos` concentra carga/navegação/formatação; a rota
  apenas orquestra e `MeusCursosPage` renderiza.
- `/meus-processos`: a rota apenas orquestra; `MeusProcessosPage` renderiza e
  `useMeusProcessos` concentra paginação e navegação para matrícula.
- `/portal-docente/entregas`: BFFs derivam entidade e `user_expandido` no
  servidor; a abertura de arquivos está no composable.
- `/minhas_atividades`: listener SSR e limpeza do timer foram corrigidos.

As quatro rotas do Portal do Aluno/Docente existentes neste escopo foram
validadas com typecheck e Playwright mockado, negativo e real. Avaliações,
certificados e gestão de faltas continuam fora da auditoria porque ainda não
existem como páginas implementadas. O overload comercial legado de
`com_get_pedidos` permanece preservado até confirmar callers externos dos
outros sistemas que compartilham o banco.
