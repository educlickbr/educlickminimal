# Auditoria vertical — /inscricao-edital/:id

Data da auditoria: 2026-11-30  
Página-alvo: front_end/app/pages/inscricao-edital/[id].vue  
Fluxo comparado: front_end/app/pages/form/[tipo_proc]/[tipo_cand]/[area_id]/[programa_id].vue

## Escopo e resultado

Esta etapa foi somente de inventário e verificação. Não houve alteração de código-fonte, migration, banco remoto, commit ou push.

O MCP Supabase estava disponível e foi usado apenas para consultas SELECT/read-only. O npm run typecheck local passou.

Resultado: a página não deve ser liberada ainda para implementação vertical nem para teste de submissão em produção. Há pré-condições de contrato de identidade, autorização e dados que precisam de decisão/revisão antes de qualquer refatoração.

## Contrato observado

    rota /inscricao-edital/:id
      → página
      → utilitários CEP/CPF e cliente Supabase
      → BFFs de autenticação, edital, configuração e inscrição
      → RPCs SECURITY DEFINER/INVOKER
      → user_expandido, entidade, edital, configuração,
        perguntas, respostas e inscrição
      → RLS existente e grants das RPCs
      → nenhum teste Playwright específico da página

A página não possui componentes de domínio nem composables próprios. Toda a orquestração e parte da regra de negócio estão no script setup da página.

## 1. Rota, guards e sessão

### Evidência confirmada

- A rota é /inscricao-edital/:id, com id lido de route.params.id.
- A página usa definePageMeta({ layout: false }) e não declara middleware ou guard de rota.
- A entidade vem de route.query.id_entidade ou do fallback fixo 00ca60ea-6667-482d-8a96-09b877707b08.
- Ao montar, a página inicia uma leitura pública de editais, chama supabase.auth.getUser(), permanece em etapa auth quando não há usuário, verifica inscrições quando há sessão e carrega o formulário ou mostra ja-inscrito.
- O login usa supabase.auth.signInWithPassword.
- O cadastro usa supabase.auth.signUp, seguido de /api/auth/vincular-conta e refreshSession().
- O logout chama supabase.auth.signOut() e limpa o estado local.
- A proteção de autenticação é majoritariamente de interface. O POST de inscrição continua exposto por BFF público e a RPC possui grant para anon.

### Bloqueio de contrato

A página aparenta exigir autenticação para submeter, mas o servidor não confirma essa exigência no caminho de submissão. É necessário decidir explicitamente entre:

1. inscrição pública real, em que o login é apenas conveniência; ou
2. inscrição autenticada, em que o BFF rejeita submissões sem sessão e a identidade é derivada no servidor.

Enquanto essa decisão não estiver registrada, o fluxo de autorização não pode ser considerado fechado.

## 2. Componentes, composables e responsabilidades

### Evidência confirmada — página-alvo

inscricao-edital/[id].vue contém diretamente:

- estado de etapas auth, criar-conta, loading, form, sucesso, erro e ja-inscrito;
- login, cadastro, logout e vínculo de conta;
- leitura do edital e da configuração do formulário;
- deduplicação e normalização de perguntas;
- preenchimento de respostas de sistema;
- submissão da inscrição;
- validação e máscara de CPF;
- consulta externa de CEP e preenchimento de endereço;
- seleção de arquivo;
- renderização de todos os tipos de pergunta;
- mensagens de erro, loading e sucesso.

Imports locais usados: buscarCEP, mascaraCEP, CEP_DEPENDENT_FIELDS e validarCPF. Não há import de composable de formulário, componente de pergunta, componente de upload ou componente de autenticação.

### Comparação com a rota form/[...]

A rota comparada já usa:

- useFormConfig;
- useFormAnswers;
- useFormFiles;
- useFormCep;
- useFormInscricao;
- useFormMatricula;
- useToast;
- FormPergunta.vue;
- CheckoutResumo.vue.

Ela é mais próxima de uma página orquestradora, embora ainda tenha decisões de fluxo e checkout no próprio arquivo.

Os fluxos não devem ser fundidos automaticamente:

| Aspecto | /inscricao-edital/:id | /form/[...] |
|---|---|---|
| Entrada | edital docente por id | processo/matrícula por parâmetros de rota e query |
| Acesso | tela própria de login/cadastro | sessão já inicializada pelo store |
| Configuração | global, seletivo, docente | área/programa/tipo do formulário |
| Respostas | enviadas no POST final | carregadas e salvas incrementalmente |
| Arquivos | seleção local sem upload | composable de upload R2 |
| Finalização | RPC pública do edital | BFF de inscrição/matrícula |
| Pós-envio | estado local de sucesso | rota form/sucesso |

## 3. Leituras e escritas por momento

| Momento | Operação | Origem | Destino/efeito |
|---|---|---|---|
| montagem, antes da sessão | GET /api/public/editais-docentes | aca_get_editais_publicos | carrega o edital por entidade |
| blur do e-mail | GET /api/auth/verificar-email | auth_verificar_email | decide login/cadastro e retorna id_user_expandido |
| login | signInWithPassword | Supabase Auth | cria sessão Auth |
| cadastro | signUp | Supabase Auth | cria ou retorna usuário Auth |
| após cadastro | POST /api/auth/vincular-conta | RPCs de vínculo e leituras auxiliares | liga Auth a user_expandido e tenta atribuir papel |
| após login/cadastro | GET /api/public/editais-docentes | aca_get_editais_publicos | busca novamente o edital |
| após login/cadastro | GET /api/formularios/form_config | frm_get_form_config | lê perguntas/configuração global docente |
| montagem autenticada | GET /api/public/verificar-inscricoes | `aca_get_minhas_inscricoes_publicas()` autenticada | decide se já há inscrição do próprio usuário |
| digitação de CEP completo | chamada ViaCEP | serviço externo | preenche respostas somente em memória |
| escolha de arquivo | nenhuma chamada | somente navegador | guarda apenas file.name em respostas |
| envio | POST /api/public/inscrever-edital | aca_inscrever_edital_publico | cria/reusa candidato, entidade, respostas e inscrição |

A leitura inicial de editais acontece duas vezes no caminho autenticado: uma em onMounted e outra em carregarForm().

## 4. BFFs, callers, payloads e respostas

### GET /api/public/editais-docentes

Caller: a página-alvo e trabalhe-conosco.vue. Payload: id_entidade. RPC: aca_get_editais_publicos(uuid). Retorno do BFF: success e itens.

O BFF usa cliente Supabase do servidor e não exige sessão. A RPC filtra id_entidade, status = ativo e data_fim >= CURRENT_DATE.

### GET /api/auth/verificar-email

Caller: a página-alvo, auth/login.vue e o fluxo de login. Payload: email. RPC: auth_verificar_email(text). Retorno: existe, pode_criar_conta, tem_conta, nome e id_user_expandido.

O BFF normaliza o e-mail e retorna fallback silencioso quando a RPC falha. Na RPC remota, além de consultar, há um caminho que atualiza user_expandido.id_user quando encontra a mesma conta em auth.users.

### POST /api/auth/vincular-conta

Caller: a página-alvo depois de signUp ou login de recuperação de conta.

Payload:

    {
      id_user_expandido: opcional,
      id_user: auth.users.id,
      email: "...",
      nome: "..."
    }

Usa aca_find_or_create_user_expandido(text, text), aca_vincular_auth_user(uuid, uuid), SELECT em user_papeis, aca_atribuir_papel_auth(uuid, uuid) e SELECTs auxiliares em user_expandido, aca_docente e aca_matricula.

O BFF captura a falha do vínculo na página com catch e continua o fluxo. Assim, a página pode prosseguir para o formulário sem evidência de que o vínculo foi concluído.

### GET /api/formularios/form_config

Caller: a página-alvo e o builder de formulários. Payload da página:

    {
      id_entidade: "...",
      area_id: null,
      programa_id: null,
      escopo: "global",
      tipo_proc: "seletivo",
      tipo_cand: "docente"
    }

RPC: overload de seis argumentos frm_get_form_config(uuid, uuid, uuid, tipo_processo, tipo_candidatura, text). O retorno esperado contém success e itens. A página injeta sys-nome e sys-email e remove duplicatas por id, label e par tipo/label.

### GET /api/public/verificar-inscricoes

Caller: a página-alvo e trabalhe-conosco.vue. O BFF exige sessão e chama `aca_get_minhas_inscricoes_publicas()` sem aceitar email no query. A RPC deriva `user_expandido.id` a partir de `auth.uid()` e retorna apenas as inscrições do próprio usuário. Retorna success, ids e inscricoes.

Falhas agora são comunicadas como erro HTTP; uma conta autenticada sem `user_expandido` recebe uma lista vazia legítima. O fluxo não enumera mais inscrições por email arbitrário.

### POST /api/public/inscrever-edital

Caller: somente a página-alvo no código local encontrado.

Payload:

    {
      id_edital: "...",
      id_entidade: "...",
      respostas: {
        sys-nome: "...",
        sys-email: "...",
        "<pergunta_uuid>": "..."
      }
    }

O BFF chama serverSupabaseUser(event) e passa user?.id como p_criado_por. Isso é incompatível com o contrato remoto da tabela: criado_por referencia user_expandido(id), não auth.users(id).

## 5. Tabelas, identidade e ownership

### Evidência remota confirmada por MCP

| Tabela | Uso no fluxo | Identidade/ownership relevante |
|---|---|---|
| user_expandido | candidato e vínculo de conta | id é identidade de negócio; id_user referencia auth.users(id) |
| user_entidade_user | vínculo candidato-entidade | id_user referencia user_expandido(id) |
| aca_edital_docente | catálogo do edital | id_entidade, datas, status e id_form_config |
| aca_edital_docente_inscricao | inscrição final | id_candidato e criado_por referenciam user_expandido(id); unique (id_edital, id_candidato) |
| aca_resposta_form | respostas | id_user_expandido, criado_por e modificado_por referenciam user_expandido(id); unique (id_user_expandido, id_pergunta) |
| aca_form_config | configuração | entidade, escopo, tipos de processo/candidatura e perguntas |
| cmct_pergunta_form | metadados | id, nome_interno, label, tipo_pergunta, opções e entidade |
| user_papeis | catálogo de papéis | lido pelo BFF de vínculo |
| user_papeis_auth | associação de papel Auth | alterado pela RPC de atribuição; usa auth.users(id) por desenho legado |

### Bloqueio P0 — auditoria criado_por

No caminho atual:

1. a página autentica pelo Supabase Auth;
2. o BFF lê serverSupabaseUser(event).id;
3. o BFF envia esse UUID como p_criado_por;
4. a RPC insere em aca_edital_docente_inscricao.criado_por;
5. a FK remota exige user_expandido(id).

Para qualquer Auth UUID que não seja também um id de user_expandido, a submissão pode falhar por violação de FK. Mesmo quando não falha, o código não segue o contrato de identidade expandida.

A página também atribui userExpandidoId = user.id após getUser(), misturando o id Auth com o id de negócio. Esse valor não é enviado pelo POST final, mas confirma que o contrato de identidade ainda não está fechado na página.

### Outros pontos de ownership

- A RPC de inscrição deriva id_candidato pelo e-mail enviado em sys-email, e não pelo vínculo da sessão.
- sys-email é desabilitado na UI, mas a autoridade do valor continua no payload do cliente até a RPC.
- aca_resposta_form recebe id_user_expandido derivado na RPC, mas criado_por e modificado_por não são preenchidos pelo caminho dessa RPC.
- Não existe unique constraint remota em user_expandido.email; a RPC usa SELECT ... LIMIT 1, deixando duplicação por concorrência como risco não resolvido.

## 6. RPCs remotas e contrato efetivo

Consulta MCP em 2026-11-30 confirmou:

| RPC e assinatura | SECURITY | search_path | anon | authenticated |
|---|---|---|---:|---:|
| aca_get_editais_publicos(uuid) | DEFINER | public, pg_temp | sim | sim |
| aca_inscrever_edital_publico(uuid, uuid, text, text, jsonb, uuid) | DEFINER | public, pg_temp | sim | sim |
| aca_inscrever_edital_publico(uuid, uuid, text, text, jsonb) | DEFINER | public, pg_temp | sim | sim |
| aca_inscrever_edital_publico(uuid, uuid, jsonb) | DEFINER | public, pg_temp | sim | sim |
| auth_verificar_email(text) | DEFINER | public, pg_temp | sim | sim |
| aca_find_or_create_user_expandido(text, text) | DEFINER | public | sim | sim |
| aca_vincular_auth_user(uuid, uuid) | DEFINER | public | sim | sim |
| aca_atribuir_papel_auth(uuid, uuid) | DEFINER | public | sim | sim |
| frm_get_form_config(uuid, uuid, uuid, tipo_processo, tipo_candidatura, text) | DEFINER | public, pg_temp | sim | sim |
| frm_get_form_config(uuid, uuid, uuid, tipo_processo, tipo_candidatura) | INVOKER | sem proconfig | sim | sim |

### Evidência de contrato preservado

As funções de leitura pública e configuração usam referências qualificadas em public e retornam JSON mínimo para o fluxo. O DEFINER de aca_get_editais_publicos e do overload de seis argumentos de frm_get_form_config tem justificativa funcional: as tabelas têm RLS sem política pública de leitura e a página precisa ler edital/configuração antes de possuir o escopo completo no JWT.

### Bloqueios confirmados

- O remoto mantém grants anon em aca_vincular_auth_user e aca_atribuir_papel_auth, embora a migration local 20260713100037_remove_anon_grants_pos_signup.sql tente restringi-los a authenticated.
- aca_vincular_auth_user aceita os dois UUIDs fornecidos pelo caller e não compara p_id_user com auth.uid().
- aca_atribuir_papel_auth aceita qualquer p_id_user e p_id_papel sem validação do caller no corpo remoto.
- auth_verificar_email é executável por anon, revela estados de existência do e-mail e possui caminho de atualização de user_expandido.id_user.
- aca_inscrever_edital_publico de seis argumentos verifica o edital apenas por id e status; não valida internamente que o edital pertence a p_id_entidade nem que a data final ainda está aberta. O BFF faz verificação anterior, mas o grant público deixa a RPC diretamente chamável.
- A checagem de CPF busca a pergunta nome_interno = cpf globalmente, com LIMIT 1, sem restringir à entidade/configuração do edital.

Esses pontos não autorizam apagar legado nem alterar RPC nesta etapa. São pré-condições para revisão de segurança/contrato.

## 7. RLS, grants e helpers

### Evidência remota confirmada

- aca_edital_docente, aca_edital_docente_inscricao, aca_form_config e cmct_pergunta_form têm RLS habilitada, mas suas políticas de leitura são voltadas a admin/papéis aca_ e entidades do JWT.
- user_expandido permite SELECT somente quando id_user = auth.uid(); não há INSERT público por policy.
- user_entidade_user permite SELECT para o próprio usuário expandido e INSERT somente para admin.
- aca_resposta_form possui policy pública ALL com USING true e WITH CHECK true, além de policy de SELECT para admin, membros da entidade ou o próprio usuário expandido.
- Os grants de tabela para anon existem em várias tabelas, mas RLS determina o resultado efetivo.
- As policies observadas usam diretamente auth.jwt()/auth.uid() e subconsultas; não foi identificado helper de ownership específico para este fluxo.

### Consequência para a página

O acesso público a edital e configuração depende de RPC DEFINER. Isso é exceção coerente com leitura pública controlada. Já a escrita pública de inscrição, o vínculo Auth e a atribuição de papel são operações diferentes e não devem compartilhar automaticamente a mesma exceção de pré-login.

A policy aca_resposta_form: insert/update para todos é um bloqueio de autorização independente da componentização. Não é resolvida por extrair componente ou composable.

## 8. Arquivos e perguntas

### Evidência confirmada

- A configuração remota global seletivo/docente da entidade fallback possui nove perguntas.
- Entre elas estão CEP, endereço, CPF e cpf_arquivo.
- A página renderiza campos file/foto, mas onFileChange() somente grava o nome local do arquivo em respostas; não chama /api/r2/upload e não gera id_arquivo.
- O envio final transforma o mapa inteiro em p_respostas. A RPC salva texto para as perguntas e não recebe um identificador de arquivo no contrato atual.

### Bloqueio P1 funcional

O campo de arquivo aparece para o usuário, mas não está conectado ao fluxo de upload/persistência. Um arquivo selecionado não chega ao R2 nem a global_arquivos. O comportamento de produção precisa ser decidido antes do fechamento da página: remover o campo, implementar upload no contrato da página ou marcar o fluxo como incompleto.

## 9. Estados de erro e destino pós-submissão

### Evidência confirmada

- CPF inválido é bloqueado localmente.
- Erros de login e carregamento aparecem na página.
- O BFF de verificar-inscricoes exige sessão e não aceita email arbitrário; erro de consulta não é convertido silenciosamente em lista vazia.
- Falhas de vínculo de conta são capturadas e ignoradas pela página antes de continuar.
- Em sucesso, a página apenas muda para etapa sucesso.
- O destino pós-submissão é um link de volta para /trabalhe-conosco.
- Não há redirecionamento para /meus-processos, página de detalhes, rota de sucesso com id da inscrição ou confirmação de consulta pelo candidato.

## 10. Riscos classificados

P0 neste relatório significa pré-condição de contrato/autorização que impede considerar a página fechada; não é afirmação de exploração confirmada em produção.

### P0 — bloquear implementação/teste de submissão

1. criado_por recebe Auth UUID, mas a FK remota exige user_expandido.id.
2. RPCs de vínculo e atribuição de papel estão efetivamente executáveis por anon e não vinculam os parâmetros a auth.uid().
3. Ainda não está decidido se o POST de inscrição deve aceitar anon; a UI cria gate de login, mas servidor e RPC mantêm escrita pública.
4. aca_resposta_form tem policy pública de insert/update sem ownership.

### P1 — corrigir ou aceitar explicitamente

1. Arquivo selecionado não é enviado nem persistido.
2. RPC de inscrição não valida internamente entidade, prazo e configuração; depende da validação anterior do BFF.
3. Checagem de CPF é global, não escopada à entidade/configuração.
4. Falha ao verificar inscrições vira “nenhuma inscrição”.
5. Falha de vínculo de conta é ignorada; a página pode seguir com identidade não confirmada.
6. Usuário autenticado sem user_metadata.nome pode chegar ao POST com sys-nome vazio, embora user_expandido.nome_completo exista.
7. Ausência de unique constraint em user_expandido.email deixa concorrência e duplicação como risco não resolvido.

### P2 — componentização e manutenção

1. Página de 620 linhas concentra autenticação, domínio, persistência, validação, CEP, arquivo e renderização.
2. Há duas leituras iniciais de editais.
3. O modelo de perguntas usa any e deduplicação específica dentro da página.
4. Não há componente compartilhado para pergunta, autenticação ou estados de inscrição.
5. O retorno de sucesso não expõe a inscrição criada nem oferece consulta do status.

## 11. Playwright e teste manual

### Evidência atual

O Playwright está instalado e a configuração existente cobre somente os smoke tests de admin, aluno e docente. Não há spec para /inscricao-edital/:id.

No banco remoto, consultado em 2026-11-30, o edital da entidade fallback é:

- id: fec3e82d-8450-4df7-b420-c52d8599e1ca;
- nome: EDITAL EDUCLICK 01;
- status: ativo;
- data_fim: 2026-07-30.

Como a RPC exige data_fim >= CURRENT_DATE, esse edital não está disponível para o caminho público hoje. Não foi criada fixture nem alterado dado remoto. Isso bloqueia o E2E de sucesso com a entidade fallback.

### Spec Playwright a criar depois da resolução dos P0

1. abrir um edital atualmente ativo;
2. verificar que usuário deslogado vê a etapa de autenticação;
3. testar e-mail existente e senha válida;
4. verificar carregamento do edital e das perguntas docente;
5. preencher CPF válido e campos configurados;
6. submeter e confirmar o destino pós-submissão definido;
7. repetir o fluxo e confirmar o estado já inscrito;
8. testar CPF inválido;
9. testar arquivo conforme o contrato decidido;
10. testar falha de sessão e resposta de autorização no POST.

O teste deve usar entidade/edital ativo em ambiente de teste e dados dedicados. Não deve criar inscrição em produção sem autorização explícita.

### Roteiro manual para o usuário, após os bloqueios

1. Entrar em /trabalhe-conosco usando domínio/entidade com edital vigente.
2. Abrir um edital e confirmar nome, descrição e perguntas.
3. Testar login com conta vinculada a user_expandido.
4. Confirmar que inscrição anterior aparece como já realizada.
5. Usar conta de teste sem inscrição, preencher dados e confirmar envio.
6. Verificar no painel/banco de teste o mesmo user_expandido.id em candidato, respostas e auditoria.
7. Testar CPF inválido, duplicado, sessão ausente e arquivo.
8. Confirmar destino e mensagem pós-submissão.

## 12. Recomendações para a próxima etapa

1. Fechar se a inscrição é pública ou autenticada.
2. Corrigir o desenho de identidade para derivar/validar user_expandido.id no servidor; não aceitar auth.users.id em colunas que referenciam user_expandido.
3. Revisar grants remotos e callers de vínculo/atribuição, preservando exceções reais de onboarding sem deixar mutações arbitrárias anônimas.
4. Definir policy/helper de ownership de aca_resposta_form antes de considerar o fluxo seguro.
5. Decidir o contrato de arquivos e somente então reutilizar useFormFiles/api/r2/upload ou retirar o campo.
6. Criar fixture de edital vigente em ambiente de teste e uma spec Playwright da página.
7. Depois da revisão dos contratos, extrair em lotes pequenos:
   - composable de sessão/vínculo;
   - composable de edital/configuração;
   - composable de respostas/CEP/arquivos;
   - componente de pergunta;
   - estados de sucesso/erro.

As correções do BFF e da leitura própria foram implementadas localmente em 2026-12-07; a migration correspondente ainda está pendente de revisão/aplicação remota.

## 13. Follow-up de contrato — revisão complementar

Esta revisão foi feita em 2026-11-30, somente com leitura local e consultas SELECT no MCP Supabase. Não houve alteração de código, migration, banco remoto, commit ou push.

### 13.1 Callers encontrados e fronteiras do fluxo

O inventário local encontrou estes callers relacionados:

| Caller | Operação | Contrato efetivo |
|---|---|---|
| `app/pages/inscricao-edital/[id].vue` | submissão do candidato | `POST /api/public/inscrever-edital` → `aca_inscrever_edital_publico` |
| `app/pages/trabalhe-conosco.vue` | consulta das próprias inscrições | `GET /api/public/verificar-inscricoes` → `aca_get_minhas_inscricoes_publicas()`; sem leitura direta no BFF |
| `server/api/docentes/inscricoes.get.ts` | listagem administrativa | `aca_get_inscricoes_edital`; não é submissão do candidato |
| `server/api/docentes/inscricoes.post.ts` | avaliação administrativa | `aca_avaliar_inscricao_docente`; não é submissão do candidato |
| `app/pages/form/[tipo_proc]/[tipo_cand]/[area_id]/[programa_id].vue` | inscrição autenticada em processo seletivo | `POST /api/form/inscricao` → `aca_criar_inscricao` → `aca_processo_seletivo_inscricoes`; é outro domínio/tabela |

Conclusão: não há um caminho autenticado alternativo que grave `aca_edital_docente_inscricao`. A mesma RPC pública atende o caminho anônimo e o autenticado, conforme a sessão presente no BFF.

### 13.2 Correspondência local/remota das assinaturas

O histórico local cria ou redefine três overloads:

| Assinatura | Origem local relevante | Estado remoto observado |
|---|---|---|
| `(uuid, uuid, jsonb)` | `20260713100030_rpc_inscrever_edital_publico.sql` | existe; `SECURITY DEFINER`; `search_path = public, pg_temp` |
| `(uuid, uuid, text, text, jsonb)` | `20260713100041_add_cpf_duplicate_check.sql` | existe; `SECURITY DEFINER`; `search_path = public, pg_temp` |
| `(uuid, uuid, text, text, jsonb, uuid)` | `20260713100042_add_criado_por_inscricao.sql` | existe; `SECURITY DEFINER`; `search_path = public, pg_temp` |

A definição remota da overload de seis argumentos corresponde ao último corpo local conhecido: procura/cria `user_expandido` por e-mail, vincula a entidade, grava respostas, cria a inscrição e grava `p_criado_por` sem converter nem validar esse valor. Portanto, o problema não é apenas de assinatura desatualizada; é um problema de significado e origem do parâmetro.

Os grants efetivos remotos também precisam entrar na decisão: as três overloads podem ser executadas por `anon`, `authenticated` e `service_role`; as overloads de três e seis argumentos ainda têm execução efetiva por `PUBLIC`, enquanto a de cinco argumentos não. Isso não indica uma chamada interna de service role, mas é uma autorização ampla que deverá ser reduzida em etapa própria sem remover as funções nem quebrar os demais sistemas.

### 13.3 Identidade e momento correto de resolução

O BFF atual faz:

1. lê `serverSupabaseUser(event)`;
2. extrai `user?.id` — um `auth.users.id`;
3. envia esse UUID como `p_criado_por`;
4. a RPC grava o valor em `aca_edital_docente_inscricao.criado_por`, cuja FK remota é `user_expandido(id)`.

Esse caminho viola o contrato de identidade mesmo quando a submissão é autenticada. O `id_user_expandido` consultado no blur do e-mail também não pode ser tratado como autoridade de escrita: é um valor vindo de uma RPC pública e do cliente, e a página ainda possui dois fallbacks incorretos que atribuem `user.id` a `userExpandidoId`.

O momento correto depende do produto:

- **Inscrição pública anônima:** a RPC excepcionalmente `SECURITY DEFINER` pode resolver ou criar o candidato em `user_expandido` a partir de e-mail normalizado. O resultado autoritativo é o `user_expandido.id`, usado em `id_candidato`, respostas e vínculo de entidade. Como não há ator autenticado, `criado_por` deve permanecer nulo, salvo decisão explícita de que o próprio candidato representa o ator de auditoria.
- **Inscrição autenticada:** o servidor deve resolver `user_expandido.id` pela relação `user_expandido.id_user = auth.uid()` depois de confirmar a sessão. Se não houver vínculo, deve interromper o fluxo para onboarding/vínculo; nunca usar `auth.uid()` como fallback em coluna que referencia `user_expandido`.
- **Compatibilidade de assinatura:** o parâmetro legado `p_criado_por` não deve continuar sendo uma passagem livre de UUID do cliente. A implementação futura precisa decidir entre mantê-lo apenas por compatibilidade e derivar/validar o ator no servidor, ou introduzir uma entrada nova sem remover os overloads enquanto os callers do CRM/financeiro forem inventariados.

### 13.4 RLS, helpers e exceções observadas

As consultas remotas confirmaram:

- `user_expandido`, `user_entidade_user`, `aca_edital_docente`, `aca_edital_docente_inscricao`, `aca_resposta_form`, `aca_form_config` e `cmct_pergunta_form` estão com RLS habilitada;
- não há policy pública para inserir `user_expandido` ou `user_entidade_user` como candidato;
- a policy de `aca_edital_docente_inscricao` é administrativa, baseada em papel/entidade do JWT, não uma policy de submissão pública;
- `aca_resposta_form` possui uma policy `ALL` com `USING true` e `WITH CHECK true`, que é uma lacuna independente e não deve ser usada como justificativa para liberar todo o fluxo;
- não foi identificado helper de ownership específico para esta inscrição que permita trocar a RPC inteira por `SECURITY INVOKER` sem primeiro desenhar policies/helpers e preservar o caso anônimo.

Assim, a exceção `SECURITY DEFINER` só é tecnicamente justificável para a entrada pública que precisa criar/relacionar o candidato e escrever sob RLS. Ela deve ser mínima, com `search_path` fixo, validação de edital/entidade/prazo/perguntas, normalização de e-mail, identidade derivada e sem concessão a `service_role`. O caminho autenticado pode ser separado depois, se as policies/helpers permitirem, mas não deve ser presumido como seguro apenas pela presença de sessão.

### 13.5 Opções e recomendação

**Opção A — preservar inscrição pública, com exceção controlada (recomendada para o produto atual).** Manter o anonimato quando o edital/produto exigir, mas separar claramente a exceção pública das autorizações administrativas: restringir callers/grants, validar internamente edital + entidade + janela, derivar sempre `user_expandido.id`, não aceitar `auth.users.id` em auditoria e revisar a policy ampla de respostas. O BFF continua público, mas não decide identidade nem envia um UUID de Auth para `criado_por`.

**Opção B — tornar toda submissão autenticada.** A UI e o BFF exigem sessão; o servidor resolve `user_expandido.id` por `auth.uid()` e retorna erro de onboarding quando não houver vínculo. É mais simples para ownership, mas elimina o requisito de inscrições anônimas e não deve ser adotada sem decisão de produto.

**Opção C — duas entradas explícitas.** Manter uma RPC pública `SECURITY DEFINER` mínima para o produto que aceita anônimo e criar uma entrada autenticada separada, preferencialmente `SECURITY INVOKER` quando helpers/policies cobrirem todo o contrato. É a separação mais clara, mas exige inventário de callers externos e compatibilidade dos overloads existentes.

**Recomendação:** adotar a Opção A como correção de contrato imediata e deixar a Opção C como desenho evolutivo. Antes de implementar, fechar por escrito o significado de `criado_por` no caso anônimo, inventariar callers externos das três overloads e produzir uma migration local que preserve assinaturas, retire a aceitação efetiva de `service_role`/`PUBLIC` onde não for necessária, e não altere nem remova tabelas, RPCs ou policies compartilhadas sem validação adicional.

### 13.6 Verificações executadas

- leitura local dos callers, páginas, BFFs, migrations e políticas relacionadas;
- consulta remota read-only de `pg_proc`, `pg_policies`, RLS, constraints e privilégios efetivos;
- confirmação das FKs `criado_por`/`id_candidato`/`id_user_expandido` para `user_expandido(id)`;
- confirmação da constraint `UNIQUE (id_edital, id_candidato)`;
- nenhuma execução de RPC de escrita, nenhum teste de submissão, nenhuma migration e nenhuma alteração remota.

## 14. Implementação local da correção aprovada

Implementação concluída em 2026-11-30, somente no workspace. Não houve `db push`, execução de SQL remoto, commit ou push.

### 14.1 BFF

O arquivo `front_end/server/api/public/inscrever-edital.post.ts` agora:

- mantém o caller e o payload da rota;
- preserva o caminho anônimo e envia `p_criado_por: null` quando não existe sessão;
- quando existe sessão, resolve no servidor somente `user_expandido.id` cujo `id_user` corresponde ao `auth.users.id` da sessão;
- rejeita a chamada autenticada se não houver vínculo, ou se houver mais de um `user_expandido` para a sessão;
- não lê `id_user_expandido` do corpo e nunca envia `auth.users.id` como `criado_por`.

### 14.2 Migration local

Foi criada a migration:

`supabase/migrations/20261130110000_harden_public_edital_inscription_identity.sql`

Ela recria somente a overload de seis argumentos usada pelo BFF e mantém intactas as overloads de três e cinco argumentos. A função:

- permanece `SECURITY DEFINER` exclusivamente para o caminho anônimo aprovado;
- fixa `search_path = public, pg_temp`;
- normaliza e valida o email;
- valida entidade, edital, status ativo e janela de inscrição;
- valida as chaves de perguntas contra o formulário docente global da entidade;
- deriva `criado_por` da sessão para `user_expandido.id` quando autenticado;
- mantém `criado_por` nulo para anon e rejeita valor informado por anon;
- rejeita `p_criado_por` incompatível com a sessão;
- preserva o retorno, o candidato por `user_expandido` e o CPF duplicado;
- mantém `aca_resposta_form` fora do escopo de policy ampla desta etapa.

ACL desta overload foi restrita a `anon` e `authenticated`, com revogação de `PUBLIC` e `service_role`. Nenhuma ACL das outras overloads foi alterada.

### 14.3 Validações executadas

- `git diff --check`: passou;
- `npm run typecheck` em `front_end`: passou;
- `supabase db lint` local: não executou a análise porque a stack local não estava ativa (`127.0.0.1:54322` recusou conexão); não foi iniciado Docker;
- nenhum SQL foi executado no remoto;
- nenhuma migration foi aplicada.

### 14.4 Riscos e pendências antes de aplicar

- Callers externos não conhecidos podem usar a overload de seis argumentos, inclusive sistemas CRM/financeiro compartilhando o banco; devem ser inventariados antes de aplicar a migration.
- O comportamento passa a rejeitar `auth.users.id` em `criado_por`, conforme o contrato decidido.
- O formulário precisa continuar enviando apenas IDs de perguntas configurados para o escopo docente global da entidade; configurações legadas fora desse escopo precisam ser identificadas antes do teste integrado.
- A policy ampla de `aca_resposta_form` permanece pendente e não foi ampliada nem corrigida nesta etapa.
- A migration aguarda revisão final e autorização explícita antes de qualquer aplicação no banco.

## Arquivos alterados na revisão complementar

Na revisão complementar que originou as seções 13.1–13.6, somente este relatório foi alterado:

documentacao/planos/a_fazer/auditoria-paginas-verticais/02-inscricao-edital.md

