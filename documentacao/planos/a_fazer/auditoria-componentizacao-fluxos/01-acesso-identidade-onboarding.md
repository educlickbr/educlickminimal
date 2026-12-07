# Auditoria de componentização por fluxo — Lote 1

## Acesso, identidade e onboarding

**Data da auditoria:** 2026-11-30; atualização local em 2026-12-04
**Status:** inventário concluído; primeiro bloco de autenticação pública implementado localmente; aplicação remota e validação real pendentes
**Escopo:** páginas de acesso, identidade, recuperação, onboarding público, entrada da aplicação e página de mensagem  
**Contrato usado:** páginas orquestram; componentes renderizam; composables concentram estado, dados, validações e regras; BFFs mediam; RPCs persistem.

## 1. Limites desta rodada

O inventário original foi somente de leitura e análise. A atualização de 2026-12-04 implementa localmente o primeiro bloco (`cadastro`, `recuperar_senha` e `trocar_senha`), cria uma migration local e adiciona smoke E2E; não houve execução SQL remota de escrita, commit ou push.

O lote inclui:

- `front_end/app/pages/auth/login.vue`
- `front_end/app/pages/auth/cadastro.vue`
- `front_end/app/pages/auth/recuperar_senha.vue`
- `front_end/app/pages/auth/trocar_senha.vue`
- `front_end/app/pages/cadastro-docente/[token].vue`
- `front_end/app/pages/index.vue`
- `front_end/app/pages/mensagem.vue`
- `front_end/app/composables/auth/useAuth.ts`
- `front_end/app/composables/useTemaEntidade.ts`
- dependências diretamente usadas por essas páginas, especialmente `useAppStore`, `useToast`, o middleware de autenticação, o BFF de domínio/branding e os BFFs de onboarding.

Na página inicial, a análise cobre o bootstrap, branding público, seleção da landing, gate, sessão e redirecionamento. O conteúdo comercial das landings e suas regras de ofertas não foi auditado neste lote.

## 2. Resumo executivo

O lote não está uniformemente componentizado. As páginas de autenticação ainda são responsáveis simultaneamente por:

1. renderizar formulários;
2. manter estado de campos, loading e erros;
3. validar regras de senha;
4. chamar diretamente o Supabase Auth;
5. chamar BFFs de identidade e onboarding;
6. coordenar sessão, branding e redirecionamento.

Os casos mais concentrados são `login.vue`, que contém dois fluxos completos — login normal e criação de conta para usuário pré-cadastrado —, e `cadastro-docente/[token].vue`, que mistura formulário extenso, máscaras, CEP, signup, payload de respostas e conclusão do onboarding.

Há também uma fronteira já existente, mas incompleta: `useAuth.ts` contém apenas uma função de validação e não é usado pelas páginas. `cadastro.vue` reproduz a mesma validação localmente, enquanto login, onboarding docente e troca de senha possuem variações próprias.

O bootstrap público também está duplicado. `index.vue`, `EnsiLanding.vue`, `LandingHeader.vue`, `LandingFooter.vue` e `LandingCursos.vue` podem chamar `useTemaEntidade().aplicarTemaDaEntidadePublica()` para resolver o mesmo domínio. O composable concentra a chamada HTTP e a aplicação de CSS, mas não fornece uma instância compartilhada ou mecanismo de deduplicação.

Não é recomendada uma extração mecânica imediata. Antes, é preciso fechar os contratos de identidade e onboarding, principalmente os campos `id_user`, `id_user_expandido`, `p_user_id`, `p_id_user_expandido`, entidade e papel. A componentização deve preservar exatamente os endpoints, payloads, RPCs, permissões, RLS e redirecionamentos existentes.

## 3. Mapa de rotas e responsabilidade atual

| Rota | Arquivo | Acesso/layout | Responsabilidade observada |
|---|---|---|---|
| `/auth/login` | `pages/auth/login.vue` | pública; excluída do redirect de autenticação | login por senha e onboarding inline de usuário pré-cadastrado |
| `/auth/cadastro` | `pages/auth/cadastro.vue` | pública; excluída do redirect de autenticação | signup público, resolução de entidade, provisionamento e redirecionamento |
| `/auth/recuperar_senha` | `pages/auth/recuperar_senha.vue` | pública; excluída do redirect de autenticação | solicitação de recuperação e passagem para mensagem |
| `/auth/trocar_senha` | `pages/auth/trocar_senha.vue` | pública; excluída do redirect de autenticação | troca do código PKCE por sessão e atualização da senha |
| `/cadastro-docente/:token` | `pages/cadastro-docente/[token].vue` | pública; excluída do redirect de autenticação | onboarding docente por convite/token |
| `/` | `pages/index.vue` | pública, `layout: false` | resolver branding, inicializar sessão, aplicar gate, escolher landing ou rota inicial |
| `/mensagem` | `pages/mensagem.vue` | pública, `layout: false` | renderizar mensagem transitória mantida no `useAppStore` |

O `nuxt.config.ts` exclui `/auth/**` e `/cadastro-docente/**` do redirecionamento automático do Supabase. Isso é parte do contrato de entrada pública e deve permanecer durante qualquer extração.

## 4. Componentes e composables principais

### 4.1 Páginas de autenticação

As quatro páginas `auth/*` não usam um componente compartilhado de formulário. A UI está quase toda inline:

- `login.vue`: usa `Icon` e `NuxtLink`, mas renderiza diretamente os dois fluxos e todos os campos;
- `cadastro.vue`: usa `NuxtLink`, SVGs inline e campos próprios;
- `recuperar_senha.vue`: usa `NuxtLink` e formulário próprio;
- `trocar_senha.vue`: usa `NuxtLink`, SVGs inline e estados próprios de validação do link/senha.

Existe `front_end/app/components/auth/AuthCard.vue`, mas ele não é usado por essas páginas. Portanto, não há hoje uma fronteira visual compartilhada efetiva entre os fluxos de autenticação.

### 4.2 Onboarding docente

`cadastro-docente/[token].vue` é uma página standalone. Não importa componentes de formulário ou endereço. Ela concentra:

- campos de identidade e endereço;
- máscaras de CPF e CEP;
- consulta externa ao ViaCEP;
- validação de senha;
- signup no Supabase Auth;
- composição do objeto `respostas` com UUIDs fixos das perguntas;
- chamada ao BFF público de conclusão;
- redirecionamento para `/`.

### 4.3 Entrada pública

`index.vue` usa:

- `FullPageMenu` para o ambiente já autenticado;
- `EnsiLanding` para a experiência ENSI;
- componentes institucionais para a landing padrão: header, hero, dor, core, funcionalidades, diferencial, formulário e footer.

O conteúdo visual está razoavelmente decomposto, mas a página ainda decide o estado de sessão, o gate de produto, o branding e o roteamento. Além disso, a escolha da landing ENSI é feita por `entidade.nome.toLowerCase().includes("ensi")`, um acoplamento de apresentação ao texto do nome da entidade.

### 4.4 Mensagem

`mensagem.vue` não possui componente filho. Lê e renderiza diretamente `store.statusMessage`, escolhe um SVG em string via `v-html` e controla a ação de navegação.

### 4.5 Composables

#### `auth/useAuth.ts`

Responsabilidade atual: somente `validatePassword(password, confirmPassword)`.

Situação:

- não é consumido por nenhuma das páginas auditadas;
- `cadastro.vue` repete a regra localmente;
- login, cadastro docente e troca de senha mantêm validações próprias;
- não contém sessão, signup, login, recuperação, onboarding ou redirecionamento.

Conclusão: o arquivo é uma fronteira incompleta, não um composable de autenticação efetivo.

#### `useTemaEntidade.ts`

Responsabilidades atuais:

- chamar `GET /api/entidade/dominio`, por domínio ou por `?id=`;
- receber branding e tema público;
- aplicar variáveis CSS no `document.documentElement`;
- respeitar `localStorage.theme`;
- observar `data-theme` por `MutationObserver`;
- devolver `entidadePublica` e `isDark`.

Pontos de atenção:

- cada chamada a `useTemaEntidade()` cria seus próprios refs e seu próprio estado;
- o flag `observerInstalled` é local à instância, portanto múltiplos consumidores podem instalar múltiplos observers;
- o `MutationObserver` não expõe nem executa `disconnect()`;
- não há cache/deduplicação da resolução do domínio;
- `branding` está tipado como `any`;
- o composable faz tanto integração de dados quanto mutação global de tema, o que é aceitável como fronteira de domínio, mas deve ser único por bootstrap público.

## 5. Chamadas diretas e acesso a dados

### 5.1 Páginas

| Arquivo | Acesso direto | Contrato atual que precisa ser preservado |
|---|---|---|
| `auth/login.vue` | `useSupabaseClient().auth.signInWithPassword`, `auth.signUp`; `$fetch` para `verificar-email`, `enviar-codigo`, `criar-conta` e `vincular-conta` | manter debounce de verificação, respostas de onboarding, payloads, `store.initSession()` e `redirectTo`/`rota_inicial` |
| `auth/cadastro.vue` | `useSupabaseClient().auth.signUp`; `$fetch('/api/auth/cadastro')`; `useTemaEntidade` | manter signup, metadados `nome/sobrenome`, entidade por domínio/URL, `id_user`, `id_entidade`, mensagem e retorno ao login |
| `auth/recuperar_senha.vue` | `useSupabaseClient().auth.resetPasswordForEmail` | manter `redirectTo = origin + /auth/trocar_senha` e mensagem de confirmação |
| `auth/trocar_senha.vue` | `getSession`, `exchangeCodeForSession`, `onAuthStateChange`, `updateUser` | manter fluxo PKCE, código de uso único, evento `PASSWORD_RECOVERY`, bloqueio sem sessão e retorno via `/mensagem` |
| `cadastro-docente/[token].vue` | `useDocenteOnboarding`; a página apenas orquestra o formulário | manter token, respostas e signup; o BFF deriva a identidade da sessão e a RPC valida `auth.uid()` |
| `index.vue` | indiretamente `GET /api/entidade/dominio` via tema e `GET /api/me` via `store.initSession()`; `store.logout()` em caso de gate | preservar resolução do host, gate, `rota_inicial`, landing pública e fallback de tema |
| `mensagem.vue` | sem chamada de dados; lê estado transitório do Pinia | preservar mensagens escritas por recuperação/troca de senha e suas ações |

Não foi encontrado `.rpc()` diretamente nas páginas. As páginas chamam Auth ou BFFs; as RPCs ficam atrás dessas fronteiras. O problema de componentização é a localização da coordenação e do estado, não uma autorização para mover ou alterar RPCs.

### 5.2 Composable de branding

`useTemaEntidade.ts` chama diretamente o BFF `/api/entidade/dominio`. Esse BFF escolhe o resolver público ou autenticado conforme exista sessão e devolve somente os campos públicos mínimos de entidade, tema e branding.

Esse desenho deve ser mantido. A extração recomendada é de coordenação e cache no cliente, não de acesso direto do navegador ao Supabase nem de troca do BFF por query em tabela.

### 5.3 Dependências BFF/RPC relevantes

Os fluxos dependem dos seguintes contratos existentes:

| Fluxo | BFF | RPC/Auth envolvido |
|---|---|---|
| verificar email de pré-cadastro | `/api/auth/verificar-email` | `auth_verificar_email` |
| enviar código | `/api/auth/enviar-codigo` | `aca_gerar_codigo_verificacao` |
| validar código | `/api/auth/criar-conta` | `aca_verificar_codigo` |
| vincular conta | `/api/auth/vincular-conta` | `aca_find_or_create_user_expandido`, `aca_vincular_auth_user`, `aca_atribuir_papel_auth` e leituras auxiliares atuais |
| cadastro público | `/api/auth/cadastro` | `auth_onboard_self_identity` (INVOKER) + `auth_onboard_self_entity(text)` (exceção DEFINER estreita) |
| cadastro docente por convite | `/api/public/completar-cadastro-docente` | `aca_completar_cadastro_docente` |
| branding público | `/api/entidade/dominio` | resolvers públicos ou autenticados de entidade por domínio/ID |
| sessão/gate | `/api/me` via `useAppStore.initSession()` | `nxt_get_user_session_v2`, `app_resolver_entidade_por_dominio_auth`, `app_get_minha_sessao` e `hash_app` |

O BFF `auth/vincular-conta.post.ts` ainda faz leituras diretas em `user_papeis`, `user_expandido`, `aca_docente` e `aca_matricula`. O guia de BFF admite uma exceção para onboarding público, mas essa exceção torna a extração sensível: o composable não deve absorver esse acesso nem duplicar essa lógica no navegador.

Na revisão de 2026-12-07, o ponto foi resolvido localmente sem quebrar a assinatura remota: o navegador não envia mais `id_user_expandido`; o BFF exige sessão e repassa apenas `auth.uid()` como argumento legado. A RPC valida o convite, o email da sessão e deriva o vínculo no servidor. A migration local ainda precisa ser aplicada e validada no remoto.

## 6. Lógica de negócio e estado acoplados à UI

### 6.1 `auth/login.vue` — P0

É o maior ponto de concentração do lote, com cerca de 394 linhas. Mistura:

- formulário de login;
- debounce e verificação de e-mail;
- decisão de mostrar onboarding;
- envio e validação de código;
- criação de senha;
- signup;
- vinculação do Auth ao usuário expandido;
- carregamento da sessão;
- cálculo de destino pós-login;
- branding público.

O fluxo de onboarding inline é uma máquina de estados própria (`onboarding`, `showCriarSenha`, `codigoEnviado`, `criandoConta`, erros de código), mas está acoplado ao mesmo arquivo do login normal. A extração deve separar as máquinas de estado sem alterar os quatro endpoints nem os nomes dos campos.

### 6.2 `auth/cadastro.vue` — P0

Atualização de 2026-12-04: a página deixou de provisionar identidade/entidade
e agora chama `usePublicSignup`. O Auth cria a conta; após existir sessão, o
BFF deriva o usuário autenticado, resolve o domínio e chama as duas RPCs novas.
O fluxo de confirmação de e-mail conclui o onboarding no primeiro login.

Além da UI, a página decide:

- regras de preenchimento e senha;
- signup Auth;
- branding público e tema;
- mensagens de sucesso/erro;
- timing do redirecionamento;
- mensagens de sucesso/erro;
- timing do redirecionamento.

O ID de entidade e o payload de provisionamento não são mais autoridade da
página. O ponto sensível restante é a exceção autenticada de vínculo inicial,
registrada na migration `20261204100000_auth_self_onboarding.sql`.

### 6.3 `auth/recuperar_senha.vue` — P1

Atualização de 2026-12-04: a chamada Auth e a montagem do `redirectTo` foram
movidas para `usePasswordRecovery`; a página permanece responsável pela
mensagem transitória e pela navegação.

É um fluxo menor, mas possui uma integração crítica: monta o `redirectTo` usado pelo Supabase Auth. A página também decide a mensagem transitória e a rota de retorno. O candidato natural é um composable de recuperação, desde que preserve a URL absoluta, o caminho de troca e os estados de erro.

### 6.4 `auth/trocar_senha.vue` — P0

Atualização de 2026-12-04: `usePasswordRecovery` agora concentra validação,
troca PKCE, listener de sessão e `updateUser`; a página apenas orquestra os
estados visuais e o retorno para `/mensagem`.

O estado de sessão de recuperação já foi explicitado na página:

- lê `code` e `sb_flow_id`;
- tenta `exchangeCodeForSession`;
- acompanha `PASSWORD_RECOVERY`/`SIGNED_IN`;
- só habilita o formulário com sessão;
- chama `updateUser` e encaminha para mensagem.

Esse fluxo não deve ser misturado ao login normal. A fronteira correta é um composable específico de recuperação, com a página apenas renderizando estados `checking`, `error` e `ready`.

### 6.5 `cadastro-docente/[token].vue` — P0

Os 283 linhas incluem um onboarding público completo. A página contém regras de domínio, não apenas estado visual:

- token de convite;
- UUIDs das perguntas;
- normalização de CPF/CEP;
- consulta de endereço;
- montagem de respostas;
- signup;
- envio do identificador e token ao BFF.

O componente visual deve receber valores e emitir eventos. A regra de montagem do payload deve permanecer num composable de onboarding docente, com testes de contrato específicos.

### 6.6 `index.vue` — P0

É um orquestrador parcialmente correto, pois compõe landings e menu, mas também faz bootstrap de domínio, sessão, gate, logout, escolha de produto/landing e redirecionamento. A decisão de rota inicial está espalhada entre `index.vue`, `login.vue`, `useAppStore` e o middleware.

O primeiro passo não é extrair template: é definir um único resultado de bootstrap, por exemplo `public entry state`, que diferencie claramente:

- branding público resolvido;
- sessão carregada;
- sem sessão;
- sessão sem acesso ao produto;
- sessão com rota inicial;
- landing a renderizar.

### 6.7 `mensagem.vue` — P2, com atenção P1 ao estado

A renderização é simples, mas o estado depende de memória do Pinia. Uma atualização direta ou abertura em nova aba não tem a mensagem. O uso de `v-html` contém hoje apenas SVGs constantes selecionados por tipo, mas mantém a iconografia como string dentro da página. É uma oportunidade de extração visual, não uma prioridade anterior aos fluxos de autenticação.

## 7. Duplicações e dependências entre páginas

### 7.1 Branding público

O mesmo bootstrap aparece em login, cadastro, recuperação, troca de senha e index. Na landing ENSI, `EnsiLanding`, `LandingHeader`, `LandingFooter` e `LandingCursos` também podem resolver a entidade por conta própria.

Risco: múltiplas requisições para o mesmo domínio, corrida entre aplicação de cores e renderização de logos, múltiplos `MutationObserver` e resultado divergente entre `entidadePublica` local de cada instância.

### 7.2 Regras de senha

Há pelo menos quatro variações:

- `useAuth.ts` possui `validatePassword` e não é usado;
- `cadastro.vue` define outra função equivalente;
- `login.vue` valida senha e confirmação inline;
- `cadastro-docente/[token].vue` repete a regra;
- `trocar_senha.vue` repete a regra com mensagens próprias.

A regra mínima pode ser compartilhada, mas as mensagens e requisitos específicos de cada fluxo devem ser mantidos em contrato explícito antes da consolidação.

### 7.3 Signup e vinculação

Existem dois caminhos de criação de conta:

1. cadastro público direto: signup → `/api/auth/cadastro`;
2. usuário pré-cadastrado: verificar e-mail → código → signup → `/api/auth/vincular-conta`;
3. convite docente: signup → `/api/public/completar-cadastro-docente`.

Eles não devem ser fundidos em uma função genérica sem preservar as diferenças de entidade, token, papel, respostas e RPCs.

### 7.4 Sessão e redirecionamento

Após autenticar, login chama `store.initSession()` e calcula `redirectTo || store.rota_inicial || '/'`. Cadastro sempre aponta para login após timeout. Cadastro docente vai diretamente para `/`. Index também chama `initSession()` e pode navegar para `rota_inicial`.

Esses destinos possuem intenções diferentes e precisam continuar explícitos no contrato do composable; uma abstração que sempre redireciona para `rota_inicial` poderia quebrar inscrição, onboarding ou recuperação.

### 7.5 Feedback

`useToast` é usado em cadastro, recuperação e troca de senha, enquanto login e cadastro docente usam estados de erro inline. Recuperação e troca de senha gravam resultado no `useAppStore.statusMessage`. A extração deve evitar duplicar duas formas de feedback para o mesmo caso.

## 8. Classificação de prioridade

A prioridade abaixo indica ordem de extração e risco de regressão, não autorização para modificar o código.

| Prioridade | Área | Motivo |
|---|---|---|
| **P0** | `auth/login.vue` | dois fluxos de autenticação/onboarding e quatro fronteiras de dados no mesmo arquivo |
| **P0** | `cadastro-docente/[token].vue` | onboarding público com token, signup, respostas, UUIDs de domínio e BFF |
| **P0** | `auth/trocar_senha.vue` | sessão de recuperação PKCE e atualização de credencial |
| **P0** | `auth/cadastro.vue` | signup e provisionamento dependentes de entidade e identidade |
| **P0** | `index.vue` | ponto global de entrada, sessão, gate, branding e roteamento |
| **P0** | reconciliação dos contratos de identidade | qualquer troca de `id_user`/`id_user_expandido` pode vincular a conta errada ou quebrar onboarding |
| **P1** | `useTemaEntidade.ts` e bootstrap das landings | chamadas duplicadas, observers sem cleanup, estado não compartilhado e branding transversal |
| **P1** | `auth/recuperar_senha.vue` | fluxo pequeno, mas o `redirectTo` precisa permanecer idêntico |
| **P1** | chamadas de dados nas páginas Auth | retirar acesso direto da UI sem alterar Auth, payloads, BFFs ou RPCs |
| **P1** | contrato de `useAuth.ts` | composable existente, porém não exerce a responsabilidade esperada |
| **P1** | estado transitório de `mensagem.vue` | recuperação/troca de senha dependem do Pinia e de navegação imediata |
| **P2** | componentes visuais compartilhados | `AuthCard`, campo de senha, feedback, ícones e estilos inline podem ser consolidados depois dos fluxos |
| **P2** | tipagem de branding e payloads | reduzir `any` e explicitar contratos depois de confirmar o retorno remoto |

## 9. Fronteiras de extração propostas

As propostas abaixo são fronteiras de implementação. O estado de cada item é
indicado na atualização de 2026-12-04; o restante continua pendente.

### 9.1 Núcleo de identidade e senha

Evoluir `useAuth.ts` ou criar composables de domínio sob `composables/auth/`, mantendo uma API pequena e tipada:

- `usePasswordRules`: regras comuns de senha/confirmar senha;
- `useAuthSession`: login por senha, signup Auth, sessão e destino pós-login;
- `usePasswordRecovery`: solicitar link, trocar código por sessão, escutar recuperação e atualizar senha;
- `useAccountOnboarding`: verificar e-mail, enviar código, validar código, signup do pré-cadastrado e vincular conta.

Implementado parcialmente: `usePublicSignup` concentra o cadastro público e
`usePasswordRecovery` concentra recuperação/troca de senha. Login normal,
onboarding pré-cadastrado e onboarding docente continuam pendentes.

Esses composables podem chamar BFFs e Auth, mas não devem conhecer elementos HTML, classes CSS ou componentes. Devem devolver estado reativo, erros normalizados e ações.

Preservar obrigatoriamente:

- `signInWithPassword`, `signUp`, `resetPasswordForEmail`, `exchangeCodeForSession` e `updateUser`;
- todos os endpoints atuais;
- nomes e tipos de payload até uma reconciliação separada;
- `redirectTo`, `rota_inicial`, `store.initSession()` e `statusMessage`;
- comportamento de sessão, OAuth/PKCE e logout.

### 9.2 Componentes de autenticação

Depois dos composables, extrair componentes puramente visuais, por exemplo:

- shell/cartão de autenticação baseado no `AuthCard` existente;
- campo de senha com mostrar/ocultar;
- bloco de feedback de erro/sucesso;
- formulário de login;
- painel de onboarding pré-cadastrado;
- formulário de cadastro;
- formulário de recuperação e formulário de nova senha.

Cada componente deve receber `props` e emitir eventos ou `v-model`. Nenhum deles deve chamar `$fetch`, `useSupabaseClient`, RPC, `useAppStore` ou `useRouter` para regras de negócio.

### 9.3 Onboarding docente

Criar uma fronteira específica, sem misturá-la ao cadastro público:

- `useDocenteOnboarding`: estado do formulário, máscaras, CEP, validação, composição de `respostas`, signup e submissão;
- componentes de identidade, senha e endereço somente para renderização;
- página `[token].vue` como orquestradora do token, layout e montagem dos componentes.

Antes da implementação, validar o significado remoto do campo `id_user_expandido`, pois a página hoje preenche esse campo com `authData.user.id`.

### 9.4 Bootstrap público e branding

Manter `GET /api/entidade/dominio` como fronteira. Evoluir `useTemaEntidade` para uma instância compartilhada por aplicação ou um composable de bootstrap que:

- deduplicate a resolução por host/query;
- instala um único observer com cleanup;
- separa resultado da entidade de aplicação global de CSS;
- preserva a precedência de `localStorage.theme`;
- mantém o retorno `success`, `entidade`, `branding`, `tema` e `url`.

`index.vue` deve continuar decidindo qual experiência renderizar, mas com o estado de bootstrap vindo de uma única fonte. `EnsiLanding` e seus filhos devem receber branding/logo por props ou consumir o estado compartilhado, sem repetir a resolução pública.

A escolha ENSI deve ser tratada como decisão de produto/tenant explicitamente tipada. Não deve ser ampliada nesta rodada para uma alteração de roteamento; o comportamento atual deve ser preservado enquanto a fonte oficial da decisão não for definida.

### 9.5 Página de mensagem

Manter o Pinia como contrato de transição nesta primeira extração. Depois, extrair:

- `StatusMessageCard` para renderização;
- ícones declarativos por tipo;
- `useStatusMessageNavigation` apenas se houver necessidade real.

Não transformar a mensagem em mecanismo de persistência nem alterar as rotas de retorno durante este lote.

## 10. Critérios de aceite

Uma implementação futura deste lote só deve ser aceita se todos os itens abaixo forem comprovados:

### Contratos e fronteiras

- [ ] Páginas não contêm chamadas diretas novas a `$fetch`, `useSupabaseClient` ou RPC para regras que já foram movidas ao composable.
- [ ] Componentes não chamam BFF, Supabase, RPC ou store de domínio.
- [ ] O BFF continua sendo a fronteira do navegador para o banco.
- [ ] Nenhum nome de endpoint, método HTTP, parâmetro, payload, retorno ou mensagem contratual muda sem revisão própria.
- [ ] Nenhuma RPC, grant, policy, RLS ou permissões é removida ou alterada como efeito colateral.
- [ ] Nenhum `id_user` é substituído por `id_user_expandido` ou vice-versa sem confirmação do contrato remoto.

### Fluxo de usuário

- [ ] Login válido redireciona para `redirectTo`, depois `store.rota_inicial`, depois `/` conforme a regra atual.
- [ ] Login inválido preserva mensagem e não deixa estado de sessão parcial.
- [ ] Verificação de e-mail mantém debounce, resposta `pode_criar_conta` e fallback silencioso atual.
- [ ] Onboarding pré-cadastrado mantém código, signup, vinculação, papel e sessão automática.
- [ ] Cadastro público mantém branding por domínio/URL, signup, provisionamento e retorno ao login.
- [ ] Recuperação envia o link com o mesmo `redirectTo`.
- [ ] Troca de senha funciona com código PKCE válido, rejeita link sem sessão e mantém o fluxo de mensagem.

### Branding, entrada e domínio

- [ ] `educlick.com.br`, `ava.educlick.com.br` e `ensi.educlick.com.br` continuam resolvendo a entidade esperada.
- [ ] Branding público continua funcionando deslogado.
- [ ] Preferência manual em `localStorage.theme` continua prevalecendo.
- [ ] Usuário autenticado com acesso válido continua indo para sua `rota_inicial`.
- [ ] Usuário sem produto esperado continua passando pelo gate existente sem regressão.
- [ ] A landing ENSI e a landing institucional continuam sendo escolhidas como hoje até que haja contrato novo.

### Onboarding docente

- [ ] Token é preservado até o BFF.
- [ ] CPF, CEP e respostas mantêm o formato atual.
- [ ] Falha do ViaCEP não impede edição manual do endereço.
- [ ] Signup e conclusão do cadastro continuam usando as mesmas chamadas.
- [ ] Após sucesso, o destino continua sendo `/`.

### Verificação técnica

- [ ] Typecheck passa.
- [ ] `git diff --check` passa.
- [ ] Smoke E2E dos perfis existentes continua passando.
- [ ] Há testes para login, cadastro, recuperação/troca de senha, onboarding por token e entrada por domínio.
- [ ] O navegador não apresenta chamadas duplicadas de branding no mesmo bootstrap, salvo quando explicitamente justificadas.
- [ ] O relatório do lote registra arquivos alterados, contratos preservados, riscos e evidências.

## 11. Riscos e ordem recomendada de implementação

### Riscos principais

1. **Identidade errada no onboarding:** mover ou renomear os campos de identidade sem confirmar o contrato pode vincular um Auth ID ao usuário expandido incorreto.
2. **Regressão de domínio:** centralizar branding sem respeitar query `id`, host, fallback de desenvolvimento e preferência manual pode alterar a apresentação pública.
3. **Regressão de recuperação:** remover a troca PKCE, o listener ou o `redirectTo` pode voltar a produzir `Auth session missing`.
4. **Redirecionamento incorreto:** unificar todos os pós-login pode quebrar `redirectTo`, `rota_inicial`, cadastro docente ou inscrição.
5. **Duplicação residual:** extrair apenas o template e deixar chamadas em filhos manterá o acoplamento e poderá duplicar requests.
6. **Mudança indevida de segurança:** componentização não deve ser usada para trocar `DEFINER`/`INVOKER`, grants, policies ou RPCs sem lote próprio e revisão de contrato.
7. **Estado transitório perdido:** trocar o `useAppStore.statusMessage` por estado local pode fazer recuperação/troca de senha perder a confirmação durante a navegação.

### Sequência recomendada

1. Fechar a matriz de contratos de identidade e onboarding, sem alterar o banco.
2. Criar testes de caracterização dos fluxos atuais.
3. Extrair primeiro `usePasswordRecovery` e validar troca de senha.
4. Extrair login normal e seu destino pós-login.
5. Separar o onboarding pré-cadastrado de `login.vue`.
6. Extrair cadastro público.
7. Extrair onboarding docente.
8. Consolidar bootstrap público/branding e só então reduzir chamadas duplicadas das landings.
9. Extrair componentes visuais compartilhados e tratar `mensagem.vue` como última etapa.

Essa ordem reduz o risco de misturar uma refatoração visual com mudanças de identidade, produto, RLS ou roteamento.

## 12. Decisão do lote

O inventário do Lote 1 está concluído. O primeiro bloco de autenticação pública
(`/auth/cadastro`, `/auth/recuperar_senha` e `/auth/trocar_senha`) tem
implementação local, migration local e smoke E2E aprovados; ainda depende de
aplicação/conferência remota e validação manual com link/conta de teste.

Login normal, onboarding pré-cadastrado, cadastro docente, entrada pública e
componentes visuais compartilhados permanecem pendentes deste plano.

Não há proposta de remoção destrutiva. Nenhum endpoint, componente, composable, RPC ou fluxo deve ser apagado como resultado desta auditoria.
