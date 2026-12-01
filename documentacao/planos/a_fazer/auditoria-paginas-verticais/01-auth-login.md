# Auditoria vertical — /auth/login

**Data:** 2026-11-30  
**Escopo:** front_end/app/pages/auth/login.vue e os fluxos de login normal e onboarding de usuário pré-cadastrado.  
**Modo:** somente inventário e verificação.  
**Alterações:** somente este relatório. Não houve alteração de código-fonte, migration, banco, commit ou push.

## Resultado executivo

A página contém dois fluxos:

1. login normal via Supabase Auth;
2. onboarding inline de usuário pré-cadastrado, com código por webhook, criação de Auth no cliente e vinculação posterior.

O fluxo normal é coerente com o caminho atual de sessão expandida:

página → Supabase Auth → useAppStore.initSession() → GET /api/me → RPCs de sessão/entidade → user_expandido, entidade, papel e permissões.

O onboarding não deve ser liberado para refatoração sem resolver dois bloqueios:

- o banco remoto ainda permite anon executar aca_vincular_auth_user e aca_atribuir_papel_auth;
- os BFFs aceitam id_user e id_user_expandido vindos do cliente sem derivar ou validar a identidade no servidor.

Isso é um bloqueio de autorização/contrato, não um problema que possa ser resolvido movendo lógica para componente ou composable.

Há divergência comprovada entre local e remoto: a migration local 20260713100037_remove_anon_grants_pos_signup.sql revoga PUBLIC e concede somente authenticated para essas duas RPCs, mas o ACL remoto ainda informa anon_exec = true.

## 1. Evidência local da rota e sessão

### 1.1 Rota e guards

Confirmado em front_end/app/pages/auth/login.vue e front_end/nuxt.config.ts:

- a rota é /auth/login;
- não há definePageMeta nem guard específico na página;
- o módulo Supabase define login como /auth/login e callback como /confirm;
- /auth/** está excluído do redirect automático do módulo;
- o middleware global permissao.global.ts roda somente no cliente;
- esse middleware chama store.initSession() se o store não estiver inicializado;
- o middleware deixa o módulo Supabase cuidar do redirect de autenticação;
- a página não usa useAuth;
- useAuth.ts contém apenas validatePassword(password, confirmPassword);
- a página cria diretamente useSupabaseClient, useAppStore, useRouter e useRoute.

Ao montar, a página resolve branding/tema público. Depois de login ou onboarding, chama store.initSession() e navega para route.query.redirectTo, rota inicial da sessão ou /.

A página não instala listener local de onAuthStateChange. O resultado de signInWithPassword/signUp e a leitura posterior de /api/me são usados como continuidade.

### 1.2 Componentes e composables

| Camada | Evidência | Responsabilidade atual |
|---|---|---|
| Página | auth/login.vue | Toda UI, estados, validações, Auth, BFFs e navegação |
| Componentes próprios | nenhum | Só Icon e NuxtLink são usados |
| useAppStore | stores/app.ts | sessão, entidade, papel, permissões, tema e branding |
| useTemaEntidade | app/composables/useTemaEntidade.ts | domínio público e branding |
| useAuth | não chamado | validação compartilhada existente, mas duplicada |
| Supabase client | useSupabaseClient() | signInWithPassword e signUp |

A página é, portanto, mais que uma orquestradora: concentra a lógica de login, pré-cadastro, código, senha, mensagens e navegação. A extração de composables é recomendável, mas fica depois dos bloqueios de identidade e autorização.

## 2. Fluxos e momentos de leitura/escrita

### 2.1 Montagem e branding

Ao executar onMounted:

1. useTemaEntidade.aplicarTemaDaEntidadePublica();
2. GET /api/entidade/dominio;
3. o BFF resolve por host ou query;
4. a RPC retorna tema/branding mínimo;
5. o composable escreve variáveis CSS e data-theme;
6. em falha, store.initTheme() aplica o tema local/default.

Sem sessão, o BFF usa app_resolver_entidade_por_dominio, que é a exceção pública de branding pré-login. Com sessão, seleciona o resolver autenticado.

### 2.2 Login normal

1. O email dispara verificarEmail() após debounce de 500 ms e também no blur.
2. handleLogin() chama supabase.auth.signInWithPassword().
3. Em sucesso, a página chama store.initSession().
4. O store faz GET /api/me.
5. /api/me confirma a sessão, monta a sessão expandida e retorna entidade, papel, permissões e rota.
6. A página navega para redirectTo, rota inicial ou /.

A página não grava tabelas públicas no login normal. O Supabase Auth administra auth.users; o negócio é carregado depois da sessão.

### 2.3 Verificação de pré-cadastro

verificarEmail() faz GET /api/auth/verificar-email?email=... e guarda nome e id_user_expandido quando a resposta contém pode_criar_conta.

O BFF chama auth_verificar_email(text). A função remota lê user_expandido e auth.users. Se encontra user_expandido sem id_user, mas encontra a mesma conta em auth.users, atualiza user_expandido.id_user automaticamente.

Essa é uma escrita provocada por uma consulta pública de email. O relatório não presume que seja proibida, mas registra como decisão pendente: a troca do auth_id associado deve ter ponto deliberado no contrato de identidade.

### 2.4 Envio do código

A página chama POST /api/auth/enviar-codigo com:

- id_user_expandido;
- email;
- nome.

O BFF chama aca_gerar_codigo_verificacao(uuid, integer). A RPC grava em user_expandido:

- codigo_verificacao_hash;
- codigo_verificacao_expira;
- codigo_verificacao_tentativas.

O BFF dispara webhook Power Automate com email, nome e código e não devolve o código à página.

### 2.5 Código, criação Auth e vinculação

A sequência atual é:

1. POST /api/auth/criar-conta com id_user_expandido, email, codigo e senha.
2. aca_verificar_codigo lê o hash e incrementa tentativas; em sucesso limpa hash, expiração e contador.
3. supabase.auth.signUp({ email, password }) cria auth.users e pode criar sessão conforme a configuração Auth.
4. POST /api/auth/vincular-conta com id_user_expandido, id_user e email.
5. aca_vincular_auth_user atualiza user_expandido.id_user.
6. o BFF consulta aca_docente ou aca_matricula para determinar papel.
7. consulta user_papeis e chama aca_atribuir_papel_auth.
8. opcionalmente lê user_expandido.nome_completo e dispara webhook.
9. store.initSession() chama /api/me e a página redireciona.

## 3. Identidade, entidade e papel

### 3.1 Contrato confirmado no remoto

| Conceito | Fonte | Significado |
|---|---|---|
| auth_id | auth.users.id | identidade técnica atual do login |
| pessoa | user_expandido.id | identidade de negócio estável |
| vínculo atual | user_expandido.id_user | auth_id atualmente associado à pessoa |
| entidade da pessoa | user_entidade_user.id_user | FK para user_expandido.id |
| papel Auth | user_papeis_auth.id_user | FK para auth.users.id |
| papel catalogado | user_papeis.id / nome | catálogo de papéis |
| docente | aca_docente.id_user_expandido | FK para user_expandido.id |
| matrícula | aca_matricula.id_usuario | FK para user_expandido.id |

O uso de auth_id em user_papeis_auth é uma projeção de autorização. Não autoriza trocar a identidade funcional de aca_docente, aca_matricula ou campos criado_por/modificado_por por auth_id.

### 3.2 Campos de auditoria

Confirmado nas colunas remotas:

- user_expandido tem criado_em, mas não criado_por nem modificado_por;
- user_entidades tem criado_por, modificado_por e modificado_em;
- aca_docente e aca_matricula têm criado_por/criado_em e modificado_por/modificado_em;
- os campos de autoria de aca_docente e aca_matricula referenciam user_expandido.id;
- user_entidade_user tem criado_em, sem autor de criação observado;
- entidade_produto e produto têm criado_em.

Não confirmado: não apareceu FK de user_entidades.criado_por/modificado_por para user_expandido na consulta de constraints. Consulta usada: pg_constraint para as tabelas citadas. Essa semântica precisa ser confirmada antes de preencher ou refatorar auditoria de entidade.

## 4. BFFs, callers, payloads e respostas

| Caller | Endpoint | RPC/tabela | Resposta |
|---|---|---|---|
| onMounted/useTemaEntidade | GET /api/entidade/dominio | resolver por domínio/ID | success, id, nome, tema, branding |
| verificarEmail | GET /api/auth/verificar-email | auth_verificar_email | pode_criar_conta, nome, id_user_expandido |
| enviarCodigo | POST /api/auth/enviar-codigo | aca_gerar_codigo_verificacao + webhook | success/mensagem |
| criarConta etapa 1 | POST /api/auth/criar-conta | aca_verificar_codigo | success, email, id_user_expandido |
| criarConta etapa 2 | Supabase Auth signUp | auth.users | authData.user.id e eventual sessão |
| criarConta etapa 3 | POST /api/auth/vincular-conta | aca_vincular_auth_user, SELECTs diretos, aca_atribuir_papel_auth | success, papel, id_user_expandido |
| login/onboarding final | GET /api/me | hash_app, nxt_get_user_session_v2, resolver de domínio, app_get_minha_sessao | sessão, entidade, papel, permissões, rota |

Nos BFFs auditados não foi encontrado serverSupabaseServiceRole. Eles usam serverSupabaseClient(event). Isso preserva a sessão/cookies do caller, mas não torna os IDs enviados pelo cliente confiáveis.

### 4.1 Caller e payload não validados

Confirmado:

- verificar-email, enviar-codigo, criar-conta e vincular-conta não chamam serverSupabaseUser(event);
- enviar-codigo confia em id_user_expandido, email e nome do corpo;
- criar-conta confia em id_user_expandido e email do corpo e valida presença, senha mínima e resultado do código;
- vincular-conta confia em id_user_expandido, id_user e email do corpo;
- vincular-conta não compara id_user com a sessão Auth nem email com o email Auth;
- aca_find_or_create_user_expandido é fallback quando o ID é omitido, embora a página atual sempre envie o ID;
- buscarEntidadeDoUsuario existe no BFF, mas não é chamada.

## 5. RPCs remotas

Consulta somente leitura em pg_proc, com pg_get_function_identity_arguments, pg_get_function_result, prosecdef, proconfig e ACL.

| RPC | Assinatura | Segurança | search_path | Caller remoto |
|---|---|---|---|---|
| auth_verificar_email | text → jsonb | DEFINER | public, pg_temp | anon, authenticated, service_role |
| aca_gerar_codigo_verificacao | uuid, integer → jsonb | DEFINER | public, pg_temp | anon, authenticated, service_role |
| aca_verificar_codigo | uuid, text → jsonb | DEFINER | public, pg_temp | anon, authenticated, service_role |
| aca_find_or_create_user_expandido | text, text → uuid | DEFINER | public | PUBLIC, anon, authenticated, service_role |
| aca_vincular_auth_user | uuid, uuid → jsonb | DEFINER | public | anon, authenticated, service_role |
| aca_atribuir_papel_auth | uuid, uuid → jsonb | DEFINER | public | anon, authenticated, service_role |
| app_resolver_entidade_por_dominio | text → jsonb | DEFINER | public | PUBLIC, anon, authenticated, service_role |
| app_resolver_entidade_por_dominio_auth | text → jsonb | INVOKER | public, pg_temp | authenticated |
| app_resolver_entidade_por_id | uuid → jsonb | DEFINER | public | PUBLIC, anon, authenticated, service_role |
| app_resolver_entidade_por_id_auth | uuid → jsonb | INVOKER | public, pg_temp | authenticated |
| nxt_get_user_session_v2 | uuid → jsonb | INVOKER | public, pg_temp | authenticated |
| app_get_minha_sessao | uuid → jsonb | INVOKER | não configurado | PUBLIC, anon, authenticated, service_role |

### 5.1 Correspondência com os BFFs

- nxt_get_user_session_v2 corresponde ao /api/me: deriva auth.uid() para user_expandido.id_user, exige que o parâmetro seja o mesmo auth.uid() e retorna usuario, entidades e produtos[].
- os resolvers *_auth são INVOKER, têm search_path fixado e não permitem anon.
- app_resolver_entidade_por_dominio é a exceção pública pré-login; retorna branding, entidade e produtos públicos do domínio.
- app_get_minha_sessao usa auth.uid() e verifica pertencimento, mas não fixa search_path e tem ACL mais ampla que o caller autenticado.

Não foi confirmado o motivo histórico para a ACL service_role de app_get_minha_sessao. Não há uso de chave service role no BFF auditado; há grant remoto para esse papel.

### 5.2 Divergência local/remota de grants

Evidência confirmada:

- local: 20260713100037_remove_anon_grants_pos_signup.sql revoga PUBLIC e concede authenticated para aca_vincular_auth_user e aca_atribuir_papel_auth;
- remoto: has_function_privilege retornou anon_exec = true para ambas;
- logo, a migration local não representa o ACL remoto efetivo ou foi contrariada por estado/migration posterior.

Nenhuma tentativa de reparo foi feita.

## 6. RLS/helpers e cenários

### 6.1 Policies remotas observadas

As tabelas consultadas têm RLS habilitado e não forçado.

| Tabela | Allow | Deny/limite |
|---|---|---|
| user_expandido | próprio registro quando id_user = auth.uid(); admin escreve via claim | anon não lê a tabela; escritas dependem de admin |
| user_entidade_user | usuário lê vínculos resolvidos pelo próprio user_expandido.id | escrita depende de admin |
| user_papeis_auth | usuário lê próprio papel por auth.uid() | escrita depende de admin |
| user_entidades | authenticated lê pela policy USING true | escrita depende de admin |
| user_papeis | authenticated lê catálogo | sem escrita comum do fluxo |
| entidade_produto | membro da entidade lê | não membro não lê pela policy observada |
| produto | authenticated lê | anon não é coberto pela policy observada |
| aca_docente | admin ou papel aca_* com entidade no JWT | depende de claims papel/entidades |
| aca_matricula | próprio aluno por id_usuario expandido ou membro da entidade | demais linhas são negadas pelas policies observadas |

app_get_minha_sessao faz a cadeia auth.uid() → user_expandido.id_user → user_expandido.id → user_entidade_user e rejeita entidade sem vínculo. Papéis são lidos por auth_id em user_papeis_auth; dados de negócio continuam ligados ao user_expandido.

### 6.2 Cenários allow/deny

| Cenário | Evidência |
|---|---|
| anônimo abre login | branding público pode ser resolvido; a página não lê tabela diretamente |
| anônimo chama auth_verificar_email | RPC DEFINER consegue ler user_expandido/auth.users |
| anônimo chama aca_gerar_codigo_verificacao | grant remoto permite e a RPC grava campos de verificação |
| anônimo chama aca_vincular_auth_user | grant remoto permite e a RPC atualiza user_expandido pelos UUIDs |
| anônimo chama aca_atribuir_papel_auth | grant remoto permite e a RPC insere papel pelos UUIDs |
| autenticado chama nxt_get com outro auth_id | retorna Não autorizado |
| autenticado chama app_get_minha_sessao sem vínculo | retorna Usuário não pertence à entidade |
| autenticado resolve domínio | resolver _auth usa RLS do caller |

As mutações anônimas não foram executadas. O risco é baseado em ACL, corpo das RPCs e payload do BFF; não houve exploração nem escrita remota.

## 7. Achados

### P0 — bloqueios de contrato

#### P0-1 — onboarding pós-signUp com caminho anon para mutação

Confirmado: aca_vincular_auth_user e aca_atribuir_papel_auth são DEFINER e executáveis por anon no remoto. O BFF aceita os UUIDs do corpo sem serverSupabaseUser. A migration local de correção não está refletida remotamente.

Isso impede declarar que o onboarding está limitado ao usuário que criou a conta. Não é corrigido por componentização.

#### P0-2 — vínculo entre código, email, pessoa e auth_id não é validado no servidor

O fluxo não reconfirma no servidor que:

- o código pertence ao mesmo email;
- o user_expandido ainda está sem conta;
- id_user do corpo é a sessão Auth;
- email da sessão Auth é o email do pré-cadastro.

Isso deixa a identidade de negócio dependente de dados controlados pelo cliente.

### P1 — contrato e hardening

#### P1-1 — auth_verificar_email tem efeito colateral e enumera estados

A RPC pública retorna estados distintos para email inexistente, conta Auth existente e pré-cadastro. Também pode atualizar id_user como efeito colateral. A intenção de negócio precisa ser aprovada.

#### P1-2 — app_get_minha_sessao sem search_path fixado e com ACL ampla

É INVOKER e usa auth.uid(), mas o remoto informa proconfig nulo e execução para PUBLIC, anon, authenticated e service_role. O BFF não usa chave service role; a ACL continua mais ampla que o contrato autenticado.

#### P1-3 — BFF de vínculo consulta tabelas diretamente

vincular-conta consulta user_papeis, user_expandido, aca_docente e aca_matricula diretamente. Isso diverge do padrão arquitetural BFF → RPC e torna o papel dependente das claims do token logo após signUp.

#### P1-4 — papel pós-signUp não confirmado

aca_docente depende de claims papel/entidades. Não foi confirmado se o token recém-criado já possui claims atualizadas quando determinarPapel() faz os SELECTs. Isso é hipótese bloqueada para teste, não bug confirmado.

#### P1-5 — código é consumido antes de signUp/vínculo

Se signUp ou vínculo falhar depois da verificação, o código já foi consumido. Pode ser uma escolha aceitável, mas precisa estar no contrato e no roteiro de erro.

### P2 — componentização e comportamento

- login.vue concentra UI, debounce, Auth, BFF, onboarding, mensagens e navegação;
- useAuth existe, mas não é usado;
- verificarEmail pode ser disparada por debounce e blur sem cancelar resposta anterior;
- debounceTimer não é limpo no desmontagem;
- redirectTo não passa por função explícita de validação de destino interno;
- não há teste Playwright dedicado ao onboarding; o setup existente usa login normal como pré-condição dos testes de perfis.

## 8. Recomendações, sem autorização de implementação

1. Aprovar uma matriz única de identidade: auth.users.id ↔ user_expandido.id_user ↔ user_expandido.id.
2. Reconciliar ACL remoto das duas RPCs de vínculo com o contrato do banco compartilhado, preservando CRM e financeiro e sem apagar RPCs.
3. Fazer o BFF derivar/validar a sessão Auth após signUp e validar o vínculo com email/código; não aceitar IDs do cliente como autoridade isolada.
4. Decidir formalmente se auth_verificar_email pode alterar user_expandido.id_user durante uma consulta pública.
5. Revisar search_path e grants de app_get_minha_sessao, mantendo branding público como exceção separada e sem uso de service role para dados de usuário.
6. Confirmar atualização de claims após signUp e testar docente/estudante pré-cadastrados.
7. Só depois extrair useLogin e useOnboardingPreCadastro, mantendo a página como orquestradora e preservando payloads/retornos.

## 9. Roteiro Playwright proposto

Este roteiro não foi adicionado nem executado nesta auditoria.

### Login normal

1. Abrir /auth/login em educlick.com.br e ensi.educlick.com.br.
2. Confirmar branding/tema correspondente ao domínio.
3. Entrar com cada perfil autorizado e confirmar que não permanece no login.
4. Confirmar chamada de /api/me depois do login.
5. Confirmar user_expandido_id, entidade, papel e rota inicial.
6. Testar senha errada e confirmar mensagem sem navegação.
7. Testar campos vazios e redirectTo interno.
8. Testar domínio sem produto esperado somente em ambiente autorizado.

### Onboarding

1. Usar pré-cadastrado estudante e docente controlados.
2. Digitar email e confirmar banner sem expor código na UI.
3. Solicitar código e confirmar sucesso.
4. Testar código inválido, expirado e limite de tentativas.
5. Criar conta e capturar Auth → vínculo → sessão.
6. Confirmar que id_user é o authData.user.id e id_user_expandido é a pessoa pré-cadastrada.
7. Confirmar que o papel não vira candidato por claims antigas.
8. Testar falha posterior ao consumo do código.
9. Trocar rapidamente o email e confirmar que resposta antiga não exibe onboarding do email anterior.

## 10. Roteiro manual para o usuário

### Login normal

1. Abrir o domínio desejado.
2. Confirmar tema e branding.
3. Entrar com conta de teste.
4. Confirmar rota inicial e papel.
5. Repetir com senha incorreta.

### Pré-cadastrado

1. Usar uma conta que ainda não tenha senha.
2. Informar o email e abrir o banner.
3. Solicitar e receber o código.
4. Criar a senha.
5. Confirmar produto e papel esperados.
6. Se falhar, registrar domínio, etapa, horário, mensagem e console; não copiar IDs/tokens manualmente.

## 11. Implementação local revisada do onboarding pós-signUp

Foi preparada e revisada, sem aplicação remota, a migration
`supabase/migrations/20261130100000_harden_post_signup_account_link.sql`.

- `aca_vincular_auth_user` e `aca_atribuir_papel_auth` permanecem com as
  assinaturas e o JSON existentes, mas passam a `SECURITY INVOKER`;
- `PUBLIC`, `anon` e `service_role` não recebem execução nessas duas RPCs;
- policies mínimas cobrem somente o pré-cadastro do próprio email autenticado,
  a leitura do próprio docente ativo durante o onboarding e a inserção dos
  papéis acadêmicos permitidos;
- `auth.uid()` é a única origem aceita para o vínculo; o `id_user` do corpo é
  apenas uma confirmação e o email também é conferido contra a sessão;
- o vínculo é idempotente e mantém a identidade de negócio em
  `user_expandido`, sem substituir essa identidade por `auth.users.id`;
- o BFF `vincular-conta.post.ts` exige sessão autenticada e não confia em
  `id_user` fornecido pelo cliente;
- a primeira busca/criação pública de `user_expandido` continua separada como
  exceção pré-login; não foi removida nesta etapa.

Validações locais:

- `git diff --check`: aprovado;
- `npm --prefix front_end run typecheck`: aprovado;
- smoke Playwright público da vitrine: `1 passed`;
- banco remoto, commit e push: não realizados.

Pré-condição explícita: o fluxo que chama o BFF após `signUp` precisa ter uma
sessão autenticada. Se a confirmação de email estiver habilitada e o `signUp`
retornar sem sessão, o BFF responde `401` para que o fluxo de confirmação seja
tratado separadamente; isso não deve ser mascarado.

## 12. Critério de fechamento

A página não deve ser considerada pronta para implementação enquanto P0-1 e P0-2 não tiverem decisão e evidência.

O fechamento exige:

- matriz de identidade aprovada;
- ACL remoto reconciliado com a migration local;
- caller e vínculo validados no onboarding;
- decisão sobre o efeito colateral de auth_verificar_email;
- confirmação das claims pós-signUp;
- composables extraídos sem alteração de contrato;
- typecheck aprovado;
- Playwright cobrindo login normal, erro e onboarding completo;
- roteiro manual executado pelo usuário.
