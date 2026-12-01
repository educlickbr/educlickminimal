# Auditoria de componentização por fluxo — Lote 2

**Status:** inventário e análise concluídos; implementação não autorizada

**Data:** 2026-11-30

**Escopo:** inscrição em edital, formulários de inscrição/matrícula, administração de formulários e acompanhamento/avaliação de processos.

**Contrato aplicado:** páginas orquestram; componentes renderizam; composables concentram estado, dados, validações e regras; BFFs medeiam; RPCs persistem/executam a lógica de domínio.

## 0. Limites desta rodada

Esta rodada foi somente leitura/análise. Não houve alteração em código-fonte, banco, migrations, endpoints, RPCs, RLS, permissões, commit ou push. As prioridades abaixo organizam o trabalho; não autorizam remoção ou mudança de contrato.

Há alterações documentais não relacionadas já presentes na working tree. Elas foram preservadas.

## 1. Resumo executivo

O lote não é homogêneo. Ele contém quatro fluxos que se cruzam, mas não devem ser fundidos automaticamente:

1. **Inscrição pública de edital:** `inscricao-edital/[id].vue` concentra autenticação, vinculação de conta, carregamento de edital/configuração, normalização de perguntas, validação, CEP, arquivos e submissão. É o maior desvio do contrato do lote.
2. **Formulário autenticado:** a rota dinâmica já tem uma boa base de composables (`form/*`) e o componente `FormPergunta` é predominantemente visual, mas a página ainda decide regras de inscrição, matrícula, obrigatoriedade, oferta e checkout.
3. **Administração de formulários:** a página é um orquestrador razoável; o builder está em composables, mas o componente de configurações tem 971 linhas e cria um segundo contexto de domínio por conta própria.
4. **Processos:** a listagem usa composables, porém a tab dispara fetch por `watch` dentro do componente e os modais de detalhes/avaliação chamam BFF diretamente. O fluxo de estudante reutiliza o modal administrativo de detalhes.

### Prioridades que bloqueiam uma refatoração segura

- **P0-A — contrato divergente da inscrição de edital:** o fluxo público não usa `FormPergunta` nem os composables `form/*`; possui seu próprio modelo de perguntas/respostas e autenticação.
- **P0-B — arquivos no edital público:** a página registra apenas `file.name` em `respostas` e não chama `/api/r2/upload`. Isso é um indício forte de que o anexo público pode chegar à submissão como nome de arquivo, sem o ciclo de upload/registro usado pelo formulário autenticado. Deve ser confirmado antes de qualquer extração.
- **P0-C — identidade `user_expandido`:** `/api/form/respostas`, `/api/form/save` e `/api/form/validar` recebem o identificador de usuário expandido do navegador; alguns handlers não o vinculam explicitamente à sessão autenticada. A RPC/RLS pode compensar isso, mas a garantia precisa ser comprovada antes de mover ou reutilizar o fluxo.
- **P0-D — detalhes/avaliação de processos:** `ProcessosModalDetalhes.vue` e `ProcessosModalAvaliar.vue` conhecem endpoints e executam leitura/escrita diretamente. O BFF de detalhes também faz consulta direta à inscrição e respostas; os handlers de processos não mostram `serverSupabaseUser`. É necessário confirmar as barreiras de RLS/permissão antes de transformar os modais em componentes puramente visuais.

P0 aqui significa **bloqueador de contrato, identidade, persistência ou autorização para a refatoração**, não uma conclusão de que já existe exploração em produção.

## 2. Rotas e fronteiras do lote

| Arquivo | Rota | Layout/auth observado | Papel no fluxo |
|---|---|---|---|
| `front_end/app/pages/inscricao-edital/[id].vue` | `/inscricao-edital/:id` | Sem layout; entrada pública, com login/criação de conta dentro da própria página | Candidatura a edital docente |
| `front_end/app/pages/form/[tipo_proc]/[tipo_cand]/[area_id]/[programa_id].vue` | `/form/:tipo_proc/:tipo_cand/:area_id/:programa_id` | Sem layout; inicia sessão e usa BFFs autenticados para dados pessoais/submissão | Formulário seletivo ou matrícula |
| `front_end/app/pages/form/sucesso.vue` | `/form/sucesso` | Sem layout; confirma sessão e exibe resultado | Pós-submissão de inscrição/matrícula |
| `front_end/app/pages/formularios/index.vue` | `/formularios` | Layout `wide`; módulo autenticado de configuração | Banco de perguntas e builder |
| `front_end/app/pages/processos/index.vue` | `/processos` | Layout `base`; módulo de gestão | Listagem, detalhes e avaliação de candidatos |
| `front_end/app/pages/meus-processos/index.vue` | `/meus-processos` | Layout `base`; visão do candidato autenticado | Acompanhamento das próprias inscrições e matrícula |

Os contratos de rota, query strings e redirecionamentos atuais devem ser tratados como públicos. Em especial:

- a rota de formulário usa `tipo_proc`, `tipo_cand`, `area_id`, `programa_id`, `tab`, `id_processo_seletivo` e `id_entidade`;
- o sucesso usa `tipo`, `id_inscricao` e, para matrícula, `id_matricula`;
- `meus-processos` encaminha para `/form/matricula/estudante/0/:programa_id`;
- `/inscricao-edital/:id` pode receber `id_entidade` e volta para `/trabalhe-conosco`.

Nenhuma dessas entradas deve ser renomeada ou removida durante a extração.

## 3. Inventário por fluxo

### 3.1 Inscrição pública de edital

**Página:** `front_end/app/pages/inscricao-edital/[id].vue` — 620 linhas.

**Componentes usados:** somente componentes globais de apresentação, como `Icon` e `NuxtLink`; o formulário de perguntas é renderizado inline. Não usa `FormPergunta`.

**Estado e regras atualmente na página:**

- máquina de etapas `auth`, `criar-conta`, `loading`, `form`, `sucesso`, `erro` e `ja-inscrito`;
- email, senha, confirmação de senha, nome, visibilidade de senha e decisão entre login/criação;
- login e criação de conta diretamente com `useSupabaseClient().auth`;
- vínculo entre `auth_id` e `user_expandido` pelo BFF `/api/auth/vincular-conta`;
- carregamento duplicado do edital: bootstrap em `onMounted` e novo carregamento em `carregarForm`;
- normalização/deduplicação de perguntas por ID, label e combinação tipo+label;
- perguntas de sistema `sys-nome` e `sys-email` criadas localmente;
- validação inline de CPF;
- busca de CEP, preenchimento automático de endereço e bloqueio de campos dependentes;
- seleção de arquivos, mas sem ciclo de upload observável;
- submissão pública e decisão visual de sucesso.

**Chamadas diretas da página:**

| Linhas | Chamada | Finalidade |
|---:|---|---|
| 10, 66, 90, 102, 133, 357, 386 | `useSupabaseClient().auth` | login, cadastro, login de conta existente, refresh, leitura de sessão e logout |
| 45 | `$fetch('/api/auth/verificar-email')` | descobrir se o email já existe/pode ser vinculado |
| 120 | `$fetch('/api/auth/vincular-conta')` | vincular o auth user ao usuário expandido |
| 156, 349 | `$fetch('/api/public/editais-docentes')` | buscar o edital por entidade e ID |
| 165 | `$fetch('/api/formularios/form_config')` | buscar configuração global de formulário docente |
| 303 | `$fetch('/api/public/inscrever-edital')` | submeter edital, entidade e respostas |
| 367 | `$fetch('/api/public/verificar-inscricoes')` | detectar inscrição anterior |
| 3, 328 | `buscarCEP`/`mascaraCEP` | consulta e normalização de endereço |

**Arquivos:** `onFileChange` (`[id].vue:259-269`) salva o nome do arquivo em `respostas`. Não há `FormData`, `useFormFiles` ou chamada visível a `/api/r2/upload`, `/api/r2/sign` ou `/api/r2/delete`. A implementação futura precisa primeiro estabelecer se o BFF público aceita arquivos, qual registro deve ser criado e como a RLS autoriza o vínculo. Não é seguro simplesmente reutilizar `useFormFiles`, pois ele envia `escopo=respostas_user`, `user_expandido_id` e `id_entidade` para outro contrato.

**Classificação:** P0-A/P0-B. A página não é apenas um orquestrador; é uma implementação paralela de autenticação e formulário. O caminho recomendado é extrair por etapas, preservando os BFFs públicos e confirmando o contrato de arquivos antes de unificar qualquer peça.

### 3.2 Formulário seletivo/matrícula

**Página:** `front_end/app/pages/form/[tipo_proc]/[tipo_cand]/[area_id]/[programa_id].vue` — 630 linhas.

**Componentes principais:**

- `front_end/app/components/form/FormPergunta.vue`: recebe pergunta, respostas, estados de salvamento, links/nomes de arquivo e callback de endereço; apenas renderiza tipos de campo e emite eventos.
- `front_end/app/components/checkout/CheckoutResumo.vue`: apresentação do resumo de oferta/pagamento.

**Composables conectados:**

| Composable | Responsabilidade observada |
|---|---|
| `useFormConfig` | busca `/api/form/config`, injeta perguntas de sistema e expõe blocos/IDs |
| `useFormAnswers` | estado das respostas, salvamento individual, carregamento e normalização de datas |
| `useFormFiles` | upload, assinatura, visualização, remoção e persistência do ID do arquivo |
| `useFormCep` | máscara, ViaCEP, desbloqueio de endereço e salvamento dos campos dependentes |
| `useFormInscricao` | verificar/criar inscrição via `/api/form/inscricao` |
| `useFormMatricula` | verificar/criar matrícula via `/api/form/matricula` |
| `useToast` | feedback de validação e submissão |

Essa composição é a parte mais alinhada ao contrato do lote. O problema principal restante é a coordenação de fluxo ainda estar na página.

**Chamadas diretas da página:**

| Linhas | Chamada | Regra acoplada |
|---:|---|---|
| 97 | `/api/comercial/checkout/criar` | cria checkout e redireciona para o pagamento |
| 161 | `/api/public/ofertas` | descobre se matrícula é gratuita ou paga |
| 254 | `/api/form/validar` | valida obrigatórios no servidor antes da inscrição |
| 294-345 | sequência de inicialização | sessão, inscrição existente, config, respostas, arquivos e oferta |

**Lógica ainda inline:**

- duas cópias da validação de campos obrigatórios, para matrícula e seletivo (`194-211` e `234-251`);
- seleção entre matrícula gratuita, aba de checkout e inscrição seletiva (`186-290`);
- contrato de checkout, formatação de valor e estado de pagamento (`69-110`);
- carregamento de oferta e escolha por `programa_id` (`159-171`);
- extração dos campos de arquivo e chamada de `fetchFileInfo` na inicialização (`322-339`);
- handlers que apenas repassam eventos para composables (`127-156`), bons candidatos a permanecer como adaptadores da página;
- `onPerguntaCpfInput` é no-op (`142-144`) e deve ser esclarecido antes de ser removido;
- `toastCheckout` é criado (`73`), mas não há uso observado no arquivo.

**Classificação:** P1 arquitetural, com atenção P0 para os limites de identidade nos BFFs usados por `useFormAnswers` e `/api/form/validar`. A base não deve ser reescrita: a extração deve retirar apenas coordenação de fluxo e validação duplicada, mantendo os seis composables e os endpoints atuais.

### 3.3 Pós-submissão

**Página:** `front_end/app/pages/form/sucesso.vue` — 179 linhas.

**Estado/regras:** inicializa sessão, decide o texto por `tipo`, escolhe destino, carrega a inscrição quando o tipo é seletivo e mostra estado de carregamento/erro/sucesso.

**Chamada direta:** `$fetch('/api/form/inscricao', { params: { id_inscricao } })` em `50-53`.

**Observações:**

- para matrícula, `id_matricula` está na URL de destino do fluxo, mas a página não o valida nem consulta a matrícula; ela mostra sucesso após `store.initSession()`;
- para seletivo, a página busca uma inscrição por ID, mas a garantia de que o registro pertence à sessão depende do handler/RLS;
- a apresentação é simples e pode permanecer no componente/página depois que o carregamento for movido para `useFormSuccess`.

**Classificação:** P1 por acesso direto a dados em página pequena; P0 como verificação de autorização do endpoint de leitura, sem alterar o contrato nesta rodada.

### 3.4 Administração de formulários

**Página:** `front_end/app/pages/formularios/index.vue` — 113 linhas.

**Componentes:**

- `FormulariosTabPerguntas.vue` — renderização da lista e modal de perguntas, recebe `perguntasCtx`;
- `FormulariosTabConfiguracoes.vue` — lista de configurações e builder, 971 linhas;
- `ModalPergunta.vue` — editor de uma pergunta, conectado por `onSave`/`onSaved`.

**Composables:**

- `useFormulariosCore`: escolha da entidade acadêmica e garantia de sessão/entidade;
- `useFormulariosPerguntas`: CRUD de perguntas e estado/modal;
- `useFormulariosLista`: formulários salvos e contextos de áreas/programas;
- `useFormulariosBuilder`: blocos, drag-and-drop, largura, obrigatoriedade, carregamento/salvamento de configuração;
- `useToast`: feedback.

**Chamadas de dados:** a página não usa `$fetch`, `useSupabaseClient` ou `.rpc` diretamente. Os composables chamam:

| Composable | BFF | Contrato de banco mediado |
|---|---|---|
| `useFormulariosPerguntas` | `/api/formularios/perguntas` GET/POST/DELETE | `frm_get_perguntas`, `frm_upsert_pergunta`, `frm_delete_pergunta` |
| `useFormulariosLista` | `/api/formularios`, `/api/areas`, `/api/programas` | lista e contextos do domínio |
| `useFormulariosBuilder` | `/api/formularios/form_config` GET/POST | `frm_get_form_config`, `frm_upsert_form_config` |

**Acoplamentos observados:**

- a página cria `core` e `perguntasCtx`;
- `FormulariosTabConfiguracoes` cria novamente `useFormulariosCore`, `useFormulariosLista` e `useFormulariosBuilder`, em vez de receber um contexto de domínio já coordenado;
- `idEntidade` é recebido pela tab, mas o builder usa o próprio `core.garantirEntidade`;
- o `watch(activeTab)` da página recarrega perguntas em qualquer troca de tab, enquanto `init` da tab de configurações carrega contextos e lista; há responsabilidades paralelas, ainda que não haja `$fetch` no componente;
- o builder mantém a lógica de domínio corretamente em `useFormulariosBuilder`, mas sua superfície de contexto é muito ampla e o template acessa diretamente muitos `ref.value` e handlers.

**Classificação:** P1 para unificar o dono do contexto e evitar fetch/regras duplicados; P2 para decomposição visual do builder. Não há motivo para extrair lógica para a página: o movimento correto é reduzir a superfície do componente e manter o domínio nos composables.

### 3.5 Gestão de processos

**Página:** `front_end/app/pages/processos/index.vue` — 157 linhas.

**Componentes:**

- `ProcessosTabInscritos.vue` — tabs de área, filtros, cards, status e paginação;
- `ProcessosModalDetalhes.vue` — detalhes, respostas e arquivos;
- `ProcessosModalAvaliar.vue` — alteração dos três status da inscrição.

**Composables:**

- `useProcessosCore`: entidade, áreas, tab ativa e URL `tab`;
- `useProcessos`: listagem, filtros, paginação, opções de semestre/programas e fotos.

**Chamadas:**

| Local | BFF | RPC/consulta mediada |
|---|---|---|
| `useProcessosCore` | `/api/processos` | `aca_get_areas_para_processos` |
| `useProcessos` | `/api/processos/inscricoes` | `aca_get_inscricoes_filtradas` |
| `useProcessos` | `/api/r2/sign` | assinatura de fotos |
| `ProcessosModalDetalhes` | `/api/processos/detalhes` | consulta da inscrição; `aca_get_form_config_completo`; `aca_get_respostas_usuario` |
| `ProcessosModalDetalhes` | `/api/r2/sign` | assinatura dos anexos |
| `ProcessosModalAvaliar` | `/api/processos/avaliar` | `aca_avaliar_inscricao` |

**Acoplamentos:**

- `ProcessosTabInscritos` recebe o objeto inteiro retornado por `useProcessos` (`ctx`) e, dentro do componente, usa `watch` para disparar `fetchInscricoes` (`25-32`); isso mistura renderização com efeito de dados;
- a mesma tab decide filtragem local por programa, formatação de data e mapeamento dos estados de negócio `pendente/aprovado/reprovado`;
- os modais conhecem endpoints e tratamento de resposta. `ProcessosModalAvaliar` é uma escrita de domínio dentro do componente;
- `ProcessosModalDetalhes` acumula estado de carregamento, abas, consulta de dados e assinatura de arquivos;
- a página muta diretamente o item de `ctx.inscricoes` em `onAvaliado`, criando um segundo ponto de atualização do mesmo estado.

**Classificação:** P0-D para mover as leituras/escritas para composables e verificar autorização; P1 para eliminar o `ctx` amplo e o `watch` de fetch no componente; P2 para dividir o template de cards/status depois de estabilizar o contrato.

### 3.6 Meus processos

**Página:** `front_end/app/pages/meus-processos/index.vue` — 558 linhas.

**Composables/componentes:**

- `useMeusProcessos` concentra a consulta paginada a `/api/meus-processos`, formatação de semestre/data e navegação de página;
- a página renderiza cards, status, ações e calcula `paginasVisiveis` localmente;
- `ProcessosModalDetalhes` é reutilizado diretamente.

**Chamada de dados:** `useMeusProcessos` chama `/api/meus-processos`, que invoca `aca_get_minhas_inscricoes`. A página não chama `$fetch`/`.rpc` diretamente.

**Acoplamentos e duplicações:**

- o estudante usa o modal que foi desenhado para o contexto de gestão de processos;
- a paginação visual é calculada na página, enquanto a busca/página atual fica no composable;
- formatação de data/semestre e badges de status são paralelas às implementações em `ProcessosTabInscritos`;
- `irParaMatricula` conhece a rota e o valor sentinela `area_id=0`, regra que deve permanecer em uma fronteira de navegação explicitamente testada.

**Classificação:** P1 para separar o detalhe de candidato do detalhe administrativo e consolidar paginação/formatação; P2 para decomposição visual. A consulta principal já está no lugar correto.

## 4. Inventário consolidado de acesso a dados

### 4.1 Páginas e componentes

| Arquivo | `$fetch`/Supabase/RPC direto | Avaliação |
|---|---|---|
| `inscricao-edital/[id].vue` | Sim: Supabase Auth e seis grupos de BFF | P0: máquina de fluxo e contrato público inteiro na página |
| `form/[...].vue` | Sim: checkout, ofertas e validação | P1: coordenação legítima, mas regras e validação duplicadas |
| `form/sucesso.vue` | Sim: leitura da inscrição | P1/P0: mover para composable e confirmar ownership |
| `formularios/index.vue` | Não | Bom orquestrador; precisa alinhar contexto da tab |
| `processos/index.vue` | Não | Bom orquestrador parcial; muta item após avaliação |
| `meus-processos/index.vue` | Não | Bom uso de composable; modal de detalhes é a exceção indireta |
| `ProcessosModalDetalhes.vue` | Sim: dois BFFs | P0/P1: leitura e arquivos no componente |
| `ProcessosModalAvaliar.vue` | Sim: BFF de escrita | P0: mutação de domínio no componente |
| `ProcessosTabInscritos.vue` | Não diretamente | P1: watcher dispara fetch e recebe contexto excessivo |
| `FormPergunta.vue` | Não | Boa fronteira visual baseada em props/emits |
| `FormulariosTabPerguntas.vue` | Não | Boa fronteira visual |
| `FormulariosTabConfiguracoes.vue` | Não diretamente | P1/P2: contexto grande e 971 linhas, mas lógica de dados nos composables |

Não foi encontrado `.rpc()` no conjunto de páginas/componentes do lote. As RPCs aparecem nos BFFs, nos composables por meio dos BFFs e no contrato de servidor. A exceção de acesso direto do front é o Supabase Auth em `inscricao-edital/[id].vue`, que deve ser encapsulado em composable de autenticação do fluxo sem alterar o mecanismo OAuth/login.

### 4.2 BFFs e pontos de verificação antes da extração

Os BFFs preservam os nomes de RPC e payloads atuais e devem continuar sendo a fronteira de persistência. Contudo, os seguintes pontos precisam de confirmação documental/testável:

- `server/api/form/respostas.get.ts` aceita `user_expandido_id` da query e encaminha para `aca_get_respostas_usuario`;
- `server/api/form/save.post.ts` obtém `serverSupabaseUser`, mas não o usa para comparar o `id_user_expandido` recebido; encaminha o ID para `aca_update_user_sys_fields` ou `aca_upsert_resposta_form`;
- `server/api/form/validar.post.ts` recebe `user_expandido_id` e não obtém a sessão no handler;
- `server/api/form/inscricao.get.ts` valida a sessão e usa RPC para o caso de processo, mas o caso `id_inscricao` faz `.from(...).select('*').eq('id', ...).single()`; a propriedade do registro precisa ser garantida por RLS ou por uma validação explícita do contrato;
- `server/api/processos/detalhes.get.ts` faz consulta direta da inscrição, nome/email do usuário e respostas; não há `serverSupabaseUser` visível no handler;
- `server/api/processos/avaliar.post.ts`, `processos/index.get.ts` e `processos/inscricoes.get.ts` usam o cliente Supabase, mas não mostram validação de sessão no próprio BFF;
- os BFFs de `formularios` também não mostram `serverSupabaseUser`; a autorização pode estar nas RPCs/RLS, mas isso precisa ser evidenciado, não presumido;
- `server/api/form/matricula.post.ts` é o melhor padrão do lote: deriva `user_expandido` por `auth.uid()`, compara o `id_usuario` recebido e envia o ID derivado à RPC. Esse padrão deve ser referência para os demais casos, sem alterar os contratos compartilhados antes da revisão de banco.

Esses itens não são autorização para corrigir o servidor nesta auditoria. São dependências de segurança e contrato que devem permanecer explicitamente no plano de implementação/revisão RPC-RLS.

## 5. Duplicações e dependências entre páginas

### 5.1 Duplicações

1. **Dois motores de formulário:** o edital público implementa perguntas, respostas, CEP, CPF e arquivos inline; a rota genérica implementa os mesmos conceitos via `form/*` e `FormPergunta`. A semelhança não basta para compartilhar código: os endpoints de submissão e o contexto de autenticação são diferentes.
2. **Validação obrigatória duplicada:** a página genérica repete o mesmo loop para matrícula e seletivo. Deve virar uma função/composable pura com a mesma lista de labels e sem alterar o endpoint de validação remota.
3. **CEP/endereço:** existe `useFormCep`, mas o edital público reimplementa `mascaraCEP`, `buscarCEP`, preenchimento e bloqueio de endereço.
4. **Arquivos:** `useFormFiles` tem ciclo completo R2 no formulário genérico; o edital público possui outro fluxo incompleto/independente.
5. **Status e datas de processos:** `ProcessosTabInscritos` e `meus-processos/index.vue` formatam data/status de maneiras distintas.
6. **Paginação:** `useProcessos`, `useMeusProcessos`, `ProcessosTabInscritos` e `meus-processos/index.vue` dividem a responsabilidade entre estado, fetch, limites e cálculo visual.
7. **Entidade fallback:** o UUID fallback aparece em `inscricao-edital`, na página de formulário e em `useProcessosCore`; a origem da entidade deve ser centralizada sem alterar o valor atual.
8. **Contexto de formulários:** a página `/formularios` e `FormulariosTabConfiguracoes` instanciam `useFormulariosCore` separadamente.

### 5.2 Dependências funcionais

```text
/trabalhe-conosco
  → /inscricao-edital/:id
      → auth Supabase + vinculação user_expandido
      → config de formulário docente
      → /api/public/inscrever-edital

/oferta ou /meus-processos
  → /form/matricula/estudante/0/:programa_id
      → config + respostas + arquivos
      → matrícula gratuita OU checkout
      → /form/sucesso?tipo=matricula

/oferta
  → /form/seletivo/estudante/:area_id/:programa_id?id_processo_seletivo=...
      → config + respostas + arquivos
      → validação local + /api/form/validar
      → /api/form/inscricao
      → /form/sucesso?tipo=seletivo&id_inscricao=...

/formularios
  → banco de perguntas
  → configuração de formulário por escopo/tipo
  → consumido por /form/... e /inscricao-edital/:id

/processos
  → áreas + inscrições filtradas
  → modal de detalhes
  → modal de avaliação

/meus-processos
  → minhas inscrições
  → mesmo modal de detalhes de /processos
  → /form/matricula/... quando aprovado
```

O ponto mais sensível é `/formularios`: alterações no builder podem mudar simultaneamente o formulário autenticado e a inscrição pública de edital. Toda extração deve preservar `escopo`, `area_id`, `programa_id`, `tipo_proc`, `tipo_cand`, ordem dos blocos, ordem das perguntas, `largura`, `obrigatorio` e os campos de sistema.

## 6. Proposta de fronteiras de extração

Esta é uma proposta de desenho, não uma autorização de implementação.

### Lote 2A — contrato e identidade do formulário

Antes de mover UI:

1. catalogar os retornos reais de cada BFF e RPC por fluxo;
2. confirmar que `user_expandido` é derivado/validado de forma segura em leitura, salvamento e validação;
3. confirmar o contrato público de arquivos do edital;
4. definir tipos compartilhados para pergunta, bloco, resposta, inscrição, matrícula e arquivo sem mudar payloads;
5. registrar as diferenças entre `public/inscrever-edital` e `/api/form/inscricao`.

Critério de saída: uma matriz de assinatura/payload/retorno, incluindo auth, entidade, `user_expandido`, arquivos e RPCs, revisada antes de qualquer extração.

### Lote 2B — inscrição pública de edital

**Página futura:** permanece como orquestradora de rota e etapa.

**Fronteiras sugeridas:**

- `useInscricaoEditalAuth`: verificar email, login, criação, vinculação e logout;
- `useInscricaoEditalData`: carregar edital e configuração pública;
- `useInscricaoEditalQuestions`: normalizar/deduplicar perguntas e preencher campos de sistema;
- adaptador de arquivos público, somente depois da confirmação do BFF;
- `useInscricaoEditalSubmit`: CPF, validação final e submissão pública;
- `InscricaoEditalAuthStep`, `InscricaoEditalQuestionsStep` e estados de resultado para renderização.

Preservar exatamente: `id`, `id_entidade`, `/api/public/editais-docentes`, `/api/formularios/form_config`, `/api/public/verificar-inscricoes`, `/api/public/inscrever-edital`, mensagens e etapas visíveis. Não reutilizar os composables autenticados por semelhança nominal antes de confirmar equivalência de contrato.

### Lote 2C — formulário genérico, matrícula e checkout

Manter `useFormConfig`, `useFormAnswers`, `useFormFiles`, `useFormCep`, `useFormInscricao` e `useFormMatricula` como donos de seus subdomínios.

Extrair somente a coordenação:

- `useFormRequiredFields` ou função pura para a validação local única;
- `useFormSubmissionFlow` para decidir seletivo/matrícula, validar, finalizar e indicar o destino;
- `useFormCheckout` para oferta, valor, criação do checkout e estado de redirecionamento;
- `useFormInitialization` para ordenar sessão, inscrição existente, config, respostas, arquivos e oferta.

A página deve continuar fornecendo os parâmetros de rota e conectando os eventos de `FormPergunta`. Os payloads atuais devem permanecer:

- `/api/form/validar`: entidade, área/programa, tipos e `user_expandido_id`;
- `/api/form/inscricao`: processo, tipo de processo e tipo de candidatura;
- `/api/form/matricula`: entidade, programa e usuário;
- `/api/comercial/checkout/criar`: `id_oferta`;
- `/api/public/ofertas`: `id_entidade`.

### Lote 2D — sucesso

Criar `useFormSuccess` para sessão, validação de query e leitura da inscrição. Manter a página como renderizador/orquestrador de estado visual. Não trocar `tipo`, `id_inscricao`, `id_matricula` ou os destinos sem uma revisão de contrato.

### Lote 2E — administração de formulários

Escolher um único dono do contexto. A opção mais segura é a página criar `core`, `perguntas`, `lista` e `builder` e passar contratos tipados às tabs. Alternativamente, a tab pode ser dona de todo o seu subfluxo, mas nesse caso a página não deve duplicar `core`/carregamentos.

Depois disso, decompor visualmente `FormulariosTabConfiguracoes` em:

- cabeçalho/contexto;
- lista de formulários;
- canvas de blocos;
- item do canvas;
- modal de novo bloco;
- feedback de salvamento.

O drag-and-drop, a ordem, `largura`, `obrigatorio`, regra de docente como escopo global e os payloads de `frm_upsert_form_config` devem permanecer no composable, não nos subcomponentes.

### Lote 2F — processos e meus processos

- criar `useProcessosDetalhes` para consulta, respostas e assinatura de anexos;
- criar `useProcessosAvaliacao` para carregar status, alternar estado, chamar o BFF e atualizar o dono da lista;
- fazer `ProcessosModalDetalhes` e `ProcessosModalAvaliar` receberem dados/ações via props e emits, sem `$fetch`;
- mover o `watch` que dispara `fetchInscricoes` para `useProcessos` ou para a página, deixando `ProcessosTabInscritos` com filtros visuais, props e emits;
- separar o detalhe administrativo do detalhe do candidato, mesmo que compartilhem um componente visual menor;
- consolidar paginação, datas e estados de status somente depois de validar que os rótulos e valores atuais são equivalentes.

Preservar `/api/processos`, `/api/processos/inscricoes`, `/api/processos/detalhes`, `/api/processos/avaliar`, `/api/meus-processos`, `/api/r2/sign` e as RPCs relacionadas. Não substituir consulta por RPC, nem RPC por consulta direta, durante uma refatoração de UI.

## 7. Critérios de aceite

### Arquitetura

- páginas ficam limitadas à leitura de rota, montagem dos composables, composição de componentes, navegação e decisões de alto nível do fluxo;
- componentes não fazem `$fetch`, não usam `useSupabaseClient` para dados e não conhecem RPC, token, R2 ou persistência;
- composables são o único dono de estado de dados, filtros, paginação, validações e regras de submissão;
- cada estado reativo tem um dono; não há cópia concorrente entre página, tab e modal;
- tipos de pergunta, bloco, resposta, arquivo, inscrição e matrícula substituem `any` somente quando isso não alterar o JSON existente.

### Contrato e comportamento

- nenhum endpoint, método, query param, body, RPC, argumento, retorno ou permissão muda sem revisão específica;
- `user_expandido` continua sendo a identidade de negócio; nenhum registro do fluxo é reancorado diretamente em `auth.uid()` no front;
- login, criação/vinculação de conta, sessão existente, logout e mensagens da inscrição de edital continuam iguais;
- configuração de formulário preserva entidade, escopo, área/programa, tipo de processo/candidatura, blocos, ordem, largura e obrigatoriedade;
- salvamento automático, respostas antigas, normalização de datas, CEP, CPF, upload, assinatura, remoção e visualização de arquivos continuam funcionando;
- inscrição duplicada continua sendo identificada antes e durante a submissão;
- matrícula gratuita, matrícula paga, checkout e retorno de sucesso continuam com as mesmas rotas/query strings;
- processos preservam filtros, tabs, paginação, detalhe, status e avaliação;
- candidato e gestor só veem/alteram dados permitidos pelo contrato atual de sessão/RLS.

### Verificação

- `npm run typecheck` passa;
- smoke E2E dos perfis existentes continua passando;
- roteiro manual/E2E cobre: inscrição pública com login e criação de conta; formulário seletivo; matrícula gratuita; matrícula paga; campos obrigatórios; CPF; CEP; upload/remoção/visualização; inscrição duplicada; sucesso; CRUD de perguntas; builder por área/programa/global; lista de processos; detalhes; avaliação; meus processos; encaminhamento para matrícula;
- testes negativos cobrem sessão ausente, entidade inválida, `user_expandido` de outra pessoa, inscrição de outro candidato, papel sem permissão e IDs inexistentes;
- nenhum teste depende de alterar o banco compartilhado ou de remover RPC;
- o relatório de implementação registra arquivos, contratos preservados, evidências e rollback lógico.

## 8. Riscos e decisões que permanecem abertas

1. **Banco compartilhado:** três sistemas usam o banco; nenhuma refatoração de front deve pressupor que uma RPC ou endpoint só tenha o consumidor EduClick.
2. **Fluxos público e autenticado:** a inscrição de edital e o formulário genérico parecem semelhantes, mas possuem BFFs e etapas distintas. A unificação prematura pode quebrar clientes docentes.
3. **Identidade expandida:** mudanças em validação de sessão precisam manter a possibilidade de trocar o `auth_id` sem perder o histórico do usuário expandido.
4. **RLS/RPC:** a presença de `serverSupabaseClient` ou de uma RPC no BFF não prova, por si só, que o chamador está autorizado. A matriz de RLS/RPC deve ser revisada antes de mover chamadas.
5. **Arquivos/R2:** o fluxo autenticado usa registro em `global_arquivos` e URLs assinadas; o fluxo público não mostra o mesmo ciclo. É uma fronteira funcional, não apenas uma oportunidade de reutilização.
6. **Checkout:** criação de pedido, matrícula e redirecionamento têm efeitos externos; qualquer extração exige teste de idempotência e não pode duplicar submissões.
7. **Modal compartilhado:** detalhes de gestor e detalhes de candidato podem ter níveis de exposição diferentes. Reutilizar o componente inteiro é mais arriscado que compartilhar apenas subcomponentes visuais.
8. **Fallback de entidade:** centralizar a origem é desejável, mas a troca do UUID fallback pode alterar domínios já funcionando; primeiro medir e testar os domínios existentes.

## 9. Ordem recomendada para os agentes

1. **Agente de contrato:** produzir a matriz P0-A/B/C/D, sem editar código.
2. **Agente 2B:** inventariar/extrair o fluxo público de edital, somente depois da aprovação da matriz.
3. **Agente 2C:** extrair coordenação do formulário genérico, sem tocar nos BFFs.
4. **Agente 2E:** alinhar o dono do contexto e decompor visualmente o builder.
5. **Agente 2F:** remover acesso a dados dos modais e separar processos de gestão/candidato.
6. **Agente 2D:** finalizar a página de sucesso e consolidar utilitários de paginação/formatação.

Cada agente deve entregar inventário/diff pequeno, com contratos preservados e sem migrations. A revisão deve ocorrer lote a lote antes de autorizar o próximo.

## Decisão desta auditoria

O lote está suficientemente mapeado para avançar, mas **não está pronto para implementação direta**. O próximo passo recomendado é o **Lote 2A — matriz de contrato e identidade**, principalmente para resolver a diferença entre inscrição pública e formulário autenticado, confirmar o ciclo de arquivos e verificar a derivação segura de `user_expandido`. Depois da aprovação dessa matriz, a primeira implementação deve ser pequena e isolada, começando pela coordenação do formulário genérico ou pela retirada do fetch dos modais de processos, conforme a prioridade de negócio.
