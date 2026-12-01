# Lote 5 — Comercial, oferta e pagamentos

**Status:** inventário e análise concluídos; aguardando revisão
**Data:** 2026-11-30
**Escopo:** catálogo público, produtos/ofertas administrativas, checkout, retorno de pagamento e conexão do gateway Stripe

## 0. Limites desta rodada

Esta rodada foi somente de leitura. Não houve alteração de código, migration,
banco, RPC, RLS, endpoint, commit ou push.

O contrato usado na análise é:

> Páginas orquestram; componentes renderizam; composables concentram estado,
> dados, validações e regras; BFFs medeiam; RPCs persistem e aplicam as regras
> de dados.

As classificações abaixo representam prioridade de revisão arquitetural e de
contrato. Não autorizam implementação automática nem remoção de código.

## 1. Mapa do fluxo

```text
Vitrine pública
  /oferta
  LandingCursos.vue
       │ áreas, programas, ofertas e inscrições
       ▼
  /form/...  ───────────────┐
       │ matrícula/formulário│
       │ checkout inline     │
       └──────────────┐      │
                      ▼      ▼
                /checkout/:slug
                      │
                      │ POST /api/comercial/checkout/criar
                      ▼
             pedido pendente / Stripe Checkout
                      │
             callback/retorno externo
                      ▼
                /checkout/sucesso

Administração comercial
  /produtos
       │ programas → produtos → ofertas → elegíveis
       ▼
  RPCs com_* via BFF comercial

Configuração financeira
  /configuracoes/pagamento
       │ conexão/reconexão OAuth
       ▼
  Stripe Connect → callback → com_config_gateway
```

Há uma fronteira importante entre dois conceitos que hoje aparecem próximos:

- o **catálogo/oferta** descreve o que pode ser comprado;
- o **pedido/pagamento** registra a tentativa e o resultado da compra.

A refatoração deve manter esses contratos separados. Não se deve transformar um
retorno visual do Stripe em prova de pagamento sem confirmação persistida.

## 2. Páginas e rotas do lote

| Rota | Arquivo | Papel observado | Classificação |
|---|---|---|---|
| `/oferta` | `front_end/app/pages/oferta.vue` | Vitrine pública, filtros, status de inscrição e decisão do próximo destino | P1 |
| `/produtos` | `front_end/app/pages/produtos/index.vue` | Orquestra catálogo administrativo e modais | P1 |
| `/checkout/:slug` | `front_end/app/pages/checkout/[slug].vue` | Carrega oferta e inicia matrícula/pagamento | P0/P1 |
| `/checkout/sucesso` | `front_end/app/pages/checkout/sucesso.vue` | Tela visual após retorno do checkout | P0 |
| `/configuracoes/pagamento` | `front_end/app/pages/configuracoes/pagamento.vue` | Exibe configuração do gateway e inicia Stripe Connect | P1 |

Dependências de outros fluxos que precisam entrar na revisão do contrato:

- `front_end/app/pages/form/[tipo_proc]/[tipo_cand]/[area_id]/[programa_id].vue`
  possui checkout inline e chama o mesmo BFF de checkout.
- `front_end/app/components/landing/ensi/LandingCursos.vue` duplica o
  carregamento público de áreas, programas e ofertas.
- `front_end/app/pages/meus-cursos/index.vue` consome pedidos concluídos e
  transforma o status do pedido em acesso ao LMS.
- `front_end/app/pages/meus-processos/index.vue` é o destino de parte do fluxo
  de inscrição, embora não seja a tela de pagamento.

## 3. Componentes e composables principais

### 3.1 Catálogo público

`oferta.vue` concentra no mesmo arquivo:

- estado de carregamento, programas, áreas, ofertas e inscrições;
- carregamento paralelo dos três catálogos públicos;
- verificação em lote das inscrições do usuário;
- filtro por área;
- decisão entre formulário seletivo, checkout e fallback;
- cálculo de preço, datas e branding da entidade;
- renderização integral da vitrine, cards, rodapé e navegação.

Não há composable específico para o catálogo público desta página. A lógica de
catálogo é parcialmente repetida em `LandingCursos.vue`.

### 3.2 Produtos e ofertas administrativas

`/produtos` usa:

- `useOfertaCore`: descobre a entidade ativa com base no produto acadêmico e
  inicializa a sessão quando necessário;
- `useProdutosCore`: carrega programas, produtos e ofertas sob demanda, mantém
  cache reativo e faz `upsert` local;
- `useProdutosActions`: abre/fecha o modal de produto e salva produto;
- `ProdutosTabLista.vue`: árvore visual programa → produto → oferta, com estados
  de expansão e eventos;
- `ModalProduto.vue`: formulário de produto;
- `ModalOferta.vue`: formulário de oferta e administração de elegíveis.

O desenho já possui uma boa intenção de separação, mas a página ainda salva
oferta diretamente e `ModalOferta.vue` ainda acessa dados e executa mutações.

### 3.3 Checkout

`/checkout/:slug` usa:

- `useCheckout`: oferta, estado de pedido, carregamento, criação de checkout,
  formatação de valor e redirecionamento para o Stripe;
- `CheckoutResumo.vue`: componente essencialmente presentacional, reutilizado
  também no formulário de inscrição.

`checkout/sucesso.vue` é visual e não possui composable nem consulta de pedido.

### 3.4 Gateway

`/configuracoes/pagamento` usa:

- `useOfertaCore` para resolver a entidade;
- `useConfigGateway` para carregar a configuração e gerar a URL de Stripe
  Connect;
- `ConfigGatewayStatus.vue`, que permanece presentacional e emite `conectar` e
  `reconectar`.

Este é o trecho mais próximo do contrato desejado no front-end, mas depende de
callbacks server-side que ainda precisam de revisão de autorização e estado.

## 4. Chamadas diretas a dados e contratos envolvidos

### 4.1 Página `/oferta`

`front_end/app/pages/oferta.vue` chama diretamente:

| Método | Endpoint | Uso |
|---|---|---|
| `GET` | `/api/public/programas` | programas da entidade |
| `GET` | `/api/public/areas` | áreas da entidade |
| `GET` | `/api/public/ofertas` | ofertas públicas |
| `POST` | `/api/form/inscricoes-lote` | verifica inscrição por processo seletivo |

Também usa `useSupabaseUser()` para decidir o destino do usuário e
`useTemaEntidade()` para branding.

Os BFFs públicos chamam:

- `aca_get_programas_publicos`;
- `aca_get_areas_publicas`;
- `com_get_ofertas_publicas`;
- `aca_verificar_inscricoes_lote`.

Há fallback de entidade hardcoded no front-end e também nos BFFs públicos:
`00ca60ea-6667-482d-8a96-09b877707b08`. A origem da entidade por domínio/branding
deve ser definida uma única vez antes de extrair o catálogo.

Há ainda uma inconsistência concreta a confirmar: `getFormUrl()` gera
`/login?redirectTo=...`, enquanto a página encontrada no projeto é
`/auth/login.vue` e os links explícitos da própria vitrine apontam para
`/auth/login`. Pode existir rewrite externo, mas ele não foi localizado no
escopo do front-end.

### 4.2 Página `/produtos`

Chamadas feitas pelos composables:

| Arquivo | Endpoint | Observação |
|---|---|---|
| `useProdutosCore.ts` | `GET /api/programas` | lista programas da entidade |
| `useProdutosCore.ts` | `GET /api/comercial/produtos` | produtos por programa, lazy-load |
| `useProdutosCore.ts` | `GET /api/comercial/ofertas` | ofertas por produto, lazy-load |
| `useProdutosActions.ts` | `POST /api/comercial/produtos` | cria/atualiza produto |
| `produtos/index.vue` | `POST /api/comercial/ofertas` | cria/atualiza oferta |

Os payloads observados incluem `id_entidade`, `id_programa`, `id_produto`, dados
de preço/vigência e `usuario_id`. A página obtém `usuario_id` de
`store.user_expandido_id`; essa identidade deve continuar sendo a identidade
de negócio expandida, não o `auth.users.id`, durante qualquer extração.

Os BFFs encaminham para:

- `com_get_produtos`;
- `com_upsert_produto`;
- `com_get_ofertas`;
- `com_upsert_oferta`.

Os componentes não chamam `useSupabaseClient()` nem `.rpc()` diretamente neste
lote. A persistência passa por `$fetch` para BFFs, o que é positivo. O problema
é a distribuição da responsabilidade: a página salva ofertas, enquanto o modal
mantém o estado e a validação e também chama os BFFs de elegibilidade.

### 4.3 `ModalOferta.vue` e elegibilidade

`front_end/app/components/produtos/ModalOferta.vue` chama diretamente:

| Método | Endpoint | Operação |
|---|---|---|
| `GET` | `/api/comercial/oferta-elegivel` | lista CPFs autorizados |
| `POST` | `/api/comercial/oferta-elegivel` | inclui CPF autorizado |
| `DELETE` | `/api/comercial/oferta-elegivel` | remove elegível |

Os BFFs usam `com_get_elegiveis`, `com_upsert_elegivel` e
`com_delete_elegivel`. O componente também resolve entidade por
`store.entidades?.[0]?.id` ou `store.company?.id`, enquanto a página usa
`garantirEntidade()`. Essa diferença pode selecionar entidades distintas e deve
ser eliminada apenas depois de definir o contrato de entidade ativa.

### 4.4 Checkout por slug

`useCheckout.ts` chama:

| Método | Endpoint | Uso |
|---|---|---|
| `GET` | `/api/public/ofertas/uuid` | oferta por `id_oferta`, quando query presente |
| `GET` | `/api/public/ofertas/:slug` | fallback por slug e entidade |
| `POST` | `/api/comercial/checkout/criar` | cria pedido grátis ou sessão Stripe |

As RPCs dos endpoints públicos são `com_get_oferta_por_id` e
`com_get_oferta_por_slug`.

O BFF `checkout/criar.post.ts` faz mais do que um simples adaptador:

1. exige usuário autenticado com `serverSupabaseUser(event)`;
2. busca `com_oferta`, `com_produto` e `aca_programa` diretamente;
3. resolve `user_expandido` por `id_user`;
4. no fluxo gratuito chama `com_criar_pedido` e `aca_criar_matricula`;
5. no fluxo pago cria diretamente `com_pedido` com status `pendente`;
6. cria a sessão Stripe, grava `stripe_checkout_id` e devolve `redirect`.

Esse BFF é o dono da transação de início do checkout. A extração do front-end
não deve mover SQL, segredo Stripe, RPC ou decisão de matrícula para o
navegador.

### 4.5 Estado de pagamento, callback e retorno

O estado observado no fluxo pago é:

```text
POST checkout/criar
  → com_pedido.status = 'pendente'
  → Stripe Checkout
  → success_url = /checkout/sucesso
  → página visual de sucesso
```

No repositório não foi localizado endpoint de webhook Stripe que valide o
evento, atualize `com_pedido.status`, grave `stripe_payment_intent_id` ou
dispare a matrícula paga. Também não há parâmetro de pedido no `success_url`.
`checkout/sucesso.vue` não consulta o pedido e permite ser acessada diretamente.

Isso precisa ser tratado como lacuna de contrato de pagamento, não como simples
problema de componentização. A URL de retorno do provedor não pode ser a fonte
autoritativa do estado pago.

Há ainda duas apresentações diferentes de conclusão:

- `/checkout/:slug` mostra conclusão e aponta para `/meus-processos`;
- `/checkout/sucesso` mostra conclusão e aponta para `/meus-cursos`.

Essa diferença pode ser intencional para matrícula versus compra, mas precisa
ser explicitamente decidida e testada.

### 4.6 Configuração e Stripe Connect

`useConfigGateway.ts` chama:

| Método | Endpoint | Uso |
|---|---|---|
| `GET` | `/api/comercial/config-gateway` | lê configuração da entidade |
| `GET` | `/api/comercial/stripe-connect` | gera URL OAuth |

O BFF de configuração lê diretamente `com_config_gateway`. O BFF de conexão:

- lê `id_entidade` da query;
- cria `state` Base64 contendo entidade e timestamp;
- monta a URL OAuth do Stripe.

O callback:

- decodifica `state`;
- troca `code` por token no Stripe;
- grava `com_config_gateway` com `stripe_account_id`;
- redireciona para `/configuracoes/pagamento?stripe=connected`.

Antes de qualquer refatoração, deve ser revisado se o `state` é assinado,
expira, fica vinculado ao usuário/entidade e é validado contra replay. O código
observado contém timestamp no payload, mas a leitura do callback não mostra
validação de expiração, assinatura ou sessão autenticada. Isso é um risco do
BFF/callback, não deve ser “resolvido” dentro de um componente.

## 5. Estado, validações e regras acoplados à UI

### P1 — regras de fluxo em páginas/componentes

1. `oferta.vue` decide, dentro de `getFormUrl()`, se o programa vai para
   processo seletivo, checkout ou formulário genérico; também decide se deve
   passar por login.
2. `oferta.vue` transforma e indexa ofertas, filtra programas e verifica
   inscrições, além de renderizar os cards.
3. `produtos/index.vue` contém o handler de persistência de oferta e atualiza o
   cache local após o BFF retornar.
4. `ModalOferta.vue` concentra draft, conversão reais/centavos, slug,
   recorrência, datas, elegibilidade, validação e três operações de dados.
5. `useCheckout.ts` mistura carregamento público, autenticação, criação de
   pedido, redirecionamento de navegador e interpretação de status.
6. A página de formulário repete parte do checkout: busca ofertas públicas,
   decide se é grátis/pago e chama o mesmo BFF de criação de checkout.

### P2 — estado visual aceitável, mas grande demais ou pouco tipado

1. `ProdutosTabLista.vue` mantém estado de expansão local, o que é aceitável
   como estado efêmero de UI, mas também calcula preço e badges comerciais.
2. `ModalProduto.vue` mantém o draft e valida o mínimo do formulário; a chamada
   de persistência está corretamente delegada por `onSave`, mas a validação e o
   estado ainda são específicos do componente.
3. Vários contratos usam `any`, inclusive oferta, produto, programa, elegível,
   pedido e respostas dos BFFs. Isso dificulta distinguir estado de tela de
   contrato comercial.
4. `CheckoutResumo.vue` é bem isolado visualmente, porém aceita `oferta: any` e
   é compartilhado entre checkout por slug e formulário inline sem um tipo
   explícito de resumo.

## 6. Duplicações e dependências entre páginas

### 6.1 Catálogo público duplicado

`/oferta`, `LandingCursos.vue` e a página de formulário carregam ofertas ou
programas usando os mesmos BFFs, mas cada um mantém:

- resolução/fallback de entidade;
- carregamento paralelo;
- normalização de respostas;
- indexação de ofertas por programa;
- formatação monetária.

O primeiro candidato é um composable de leitura pública do catálogo, sem mover a
decisão visual de cada vitrine. A extração deve manter os quatro endpoints e
seus formatos atuais até haver revisão de contrato.

### 6.2 Entidade ativa duplicada

Há pelo menos três formas de resolver entidade:

- `useOfertaCore`: procura empresa com produto `academico`, depois primeira
  entidade e depois `store.company`;
- `oferta.vue`/BFFs públicos: query `id_entidade` e fallback hardcoded;
- `ModalOferta.vue`: primeira entidade ou `company` diretamente.

Isso pode causar carregamento de um catálogo e gravação em outra entidade. Não se
deve consolidar cegamente: é necessário decidir primeiro a precedência entre
domínio, entidade da sessão, query explícita e fallback legado.

### 6.3 Checkout duplicado

`useCheckout.ts` e a página de formulário possuem dois coordenadores para o mesmo
`POST /api/comercial/checkout/criar`, com diferenças de estado e mensagens. O
payload atual deve permanecer `{ id_oferta }`; a duplicação pode ser removida
somente depois de comparar todos os redirecionamentos e o caso gratuito.

### 6.4 Dependência entre comercial e acadêmico

O catálogo comercial depende de `aca_programa`, áreas e produto acadêmico. A
identificação da entidade usa o slug `academico`. Portanto, a extração deve
preservar a dependência de leitura, mas evitar que componentes comerciais
conheçam diretamente o store ou detalhes internos das tabs acadêmicas.

## 7. Classificação consolidada

### P0 — bloquear qualquer refatoração de pagamento até esclarecer

- `checkout/sucesso.vue` trata o retorno visual como matrícula confirmada sem
  consultar pedido, status ou identidade do comprador.
- Não foi localizado webhook Stripe no repositório para transformar eventos
  confirmados em estado persistido e, quando aplicável, matrícula.
- `success_url` não carrega identificador de pedido nem outro contexto verificável.
- O callback Stripe Connect precisa de revisão de state, expiração, replay,
  sessão e vínculo com entidade antes de ser encapsulado ou reutilizado.

P0 aqui significa “contrato de pagamento não pode ser considerado fechado”, não
que esta auditoria esteja autorizando criar webhook ou alterar banco.

### P1 — primeira onda de desacoplamento

- extrair catálogo público de `oferta.vue` e compartilhar leitura com
  `LandingCursos.vue` e o formulário;
- retirar o `POST /api/comercial/ofertas` da página e concentrá-lo em um
  composable de ações comerciais;
- retirar leitura/escrita de elegíveis de `ModalOferta.vue`;
- unificar resolução de entidade depois de definir sua precedência;
- unificar checkout da rota por slug e checkout inline do formulário;
- confirmar a rota de login gerada por `oferta.vue`;
- tornar explícita a guarda de autenticação no checkout, evitando o retorno
  silencioso quando `user` não existe;
- revisar limites de autorização dos BFFs de configuração, Connect e operações
  comerciais antes de mover chamadas.

### P2 — segunda onda

- decompor `oferta.vue` em blocos de vitrine, filtros e card;
- decompor `ProdutosTabLista.vue` sem mover estado comercial para componentes
  visuais;
- criar tipos de contrato para oferta, produto, programa, pedido e elegível;
- substituir formatadores duplicados de reais, datas e badges;
- padronizar mensagens de erro e estados vazios.

## 8. Fronteiras de extração propostas

As fronteiras abaixo são propostas de arquitetura, não implementação autorizada.

### 8.1 `useCatalogoPublicoComercial`

Responsabilidades:

- receber o contexto de entidade já resolvido;
- carregar áreas, programas e ofertas pelos endpoints públicos existentes;
- normalizar a resposta sem mudar o payload do BFF;
- indexar ofertas por programa;
- expor loading, erro e dados.

Não deve decidir markup, classes, navegação do router ou branding visual.

Uma segunda unidade, `useDestinoOferta`, pode receber programa, oferta e estado
de sessão e devolver o destino de processo, checkout ou login. O contrato de
login deve ser confirmado antes de trocar `/login` por `/auth/login`.

### 8.2 `useCatalogoProdutos` e `useOfertaEditor`

`useCatalogoProdutos` deve concentrar:

- programas da entidade;
- carregamento lazy de produtos e ofertas;
- cache e invalidação local;
- criação/edição de produto e oferta por BFF;
- atualização local após sucesso.

`useOfertaEditor` deve concentrar o draft e as regras de conversão/validação:

- reais ↔ centavos;
- slug;
- único ↔ recorrente;
- datas ISO ↔ `datetime-local`;
- elegibilidade;
- payload final do `POST /api/comercial/ofertas`.

O modal deve renderizar campos, estados e eventos. O composable deve continuar
chamando apenas BFFs e preservar os endpoints, RPCs, `usuario_id` legado,
permissões e comportamento de erro até a revisão específica do contrato.

### 8.3 `useCheckoutFlow`

Responsabilidades:

- carregar oferta por UUID ou slug;
- declarar estado de autenticação e estado de carregamento;
- criar pedido pelo mesmo `POST /api/comercial/checkout/criar`;
- distinguir fluxo gratuito de redirecionamento pago;
- expor estado pendente, concluído e erro;
- centralizar regras de retorno e cancelamento, depois que o contrato Stripe
  estiver definido.

`CheckoutResumo.vue` permanece renderizador de dados. A página por slug e a
página de formulário devem compartilhar a operação, mas continuar livres para
compor layouts e etapas diferentes.

### 8.4 `useGatewayConnection`

`useConfigGateway` já é um candidato válido. A fronteira deve ser refinada para
que ele exponha apenas estado de configuração, conectar e reconectar. Segredos,
troca OAuth, gravação de `com_config_gateway`, validação de `state` e
permissões ficam exclusivamente nos BFFs/callbacks.

O componente `ConfigGatewayStatus.vue` deve continuar recebendo props e emitindo
eventos, sem conhecer entidade, Stripe ou endpoints.

### 8.5 Tipos e contratos

Antes da implementação, definir tipos locais para:

- `ProgramaComercial`;
- `ProdutoComercial`;
- `OfertaComercial`;
- `ElegivelOferta`;
- `ResumoCheckout`;
- `PedidoComercial`;
- respostas `{ success, itens, oferta, status, redirect, message }`.

Os tipos devem documentar o contrato observado, não inventar campos nem alterar
nomes de parâmetros dos RPCs.

## 9. Contratos que precisam ser preservados

Qualquer lote de implementação deve comprovar que não alterou, sem revisão
específica:

- endpoints, métodos HTTP e nomes de query/body;
- `id_oferta`, `id_entidade`, `id_programa`, `id_produto` e `usuario_id`;
- associação de negócio por `user_expandido`, sem substituir por `auth.users.id`;
- RPCs `aca_get_programas_publicos`, `aca_get_areas_publicas`,
  `aca_verificar_inscricoes_lote`, `com_get_ofertas_publicas`,
  `com_get_oferta_por_id`, `com_get_oferta_por_slug`, `com_get_produtos`,
  `com_get_ofertas`, `com_upsert_produto`, `com_upsert_oferta`,
  `com_get_elegiveis`, `com_upsert_elegivel`, `com_delete_elegivel`,
  `com_criar_pedido` e `aca_criar_matricula`;
- RLS, grants e papel efetivo dos BFFs;
- diferença entre fluxo gratuito, pagamento pendente, pagamento confirmado,
  cancelamento e reembolso;
- redirecionamentos de login, checkout, cancelamento, retorno e LMS;
- branding/entidade resolvidos pelo domínio e os fallbacks legados enquanto
  ainda forem necessários para os outros sistemas do banco compartilhado.

Não há autorização, neste relatório, para apagar RPC, tabela, rota, componente,
fallback ou migration.

## 10. Critérios de aceite

### Catálogo público

- visitante deslogado consegue carregar áreas, programas e ofertas públicas;
- usuário logado vê corretamente o estado de inscrição;
- entidade por domínio, query e fallback tem precedência documentada;
- o caminho para processo seletivo, checkout e login é testado;
- os três BFFs públicos mantêm resposta e RPCs atuais;
- `LandingCursos.vue`, `/oferta` e o formulário não implementam três versões
  divergentes do mesmo carregamento.

### Produtos e ofertas

- programas, produtos e ofertas continuam em lazy-load;
- criar e editar produto preserva payload, entidade e identidade expandida;
- criar e editar oferta preserva preço, recorrência, vigência, visibilidade,
  elegibilidade e status ativo;
- listar, incluir e remover elegíveis mantém os três endpoints atuais;
- uma entidade não pode ser trocada silenciosamente por outra durante a edição;
- componentes não chamam BFF, store global ou RPC diretamente após a extração.

### Checkout e pagamento

- oferta por slug e por UUID continuam funcionando;
- usuário deslogado recebe um estado explícito de autenticação;
- oferta gratuita mantém criação de pedido e matrícula pelos RPCs atuais;
- oferta paga cria apenas um pedido pendente e redireciona para Stripe;
- sucesso, cancelamento, falha, atualização da página e acesso direto têm
  comportamento definido;
- a confirmação de pagamento vem de estado persistido/verificável, não somente
  da `success_url`;
- duplicidade de clique e repetição de retorno não criam pedidos indevidos.

### Gateway

- configuração ausente, conectada e reconexão continuam visíveis;
- `state` OAuth é validado no callback e vinculado ao contexto correto;
- nenhum segredo Stripe chega ao navegador;
- a entidade salva no callback é a mesma entidade autorizada que iniciou o
  fluxo;
- retorno válido, inválido, expirado e repetido são testados.

### Qualidade arquitetural

- páginas ficam como coordenadoras de fluxo;
- componentes ficam com props, emits, v-model e apresentação;
- composables concentram estado, dados, validações e regras;
- BFFs continuam sendo a única fronteira do navegador com Supabase/Stripe;
- `npm run typecheck` passa;
- smoke E2E cobre visitante, usuário autenticado, fluxo gratuito, fluxo pago
  simulado, retorno inválido e configuração do gateway;
- nenhuma migration, RPC, RLS, grant ou remoção é incluída sem revisão separada.

## 11. Riscos e ordem recomendada

1. **Pagamento não confirmado:** tratar como primeiro bloqueio de contrato antes
   de extrair a tela de sucesso.
2. **OAuth Connect:** revisar state e autorização no BFF antes de reutilizar o
   composable.
3. **Banco compartilhado:** preservar RPCs e payloads; não “limpar” funções ou
   tabelas por causa da refatoração do front-end.
4. **Identidade expandida:** manter o vínculo comercial por `user_expandido`;
   não trocar por ID de autenticação.
5. **Entidade ambígua:** definir precedência de domínio, sessão, query e
   fallback antes de consolidar composables.
6. **Duplicação entre fluxos:** extrair leitura e checkout somente depois de
   comparar as diferenças entre vitrine, formulário e portal do aluno.
7. **Regressão de navegação:** confirmar `/login` versus `/auth/login` e
   `/meus-processos` versus `/meus-cursos` antes de alterar qualquer link.

Ordem recomendada para uma futura implementação, após aprovação deste
relatório:

1. fechar o contrato de estado do pedido, webhook/retorno e Stripe Connect;
2. extrair o catálogo público sem alterar endpoints;
3. extrair ações e editor de produtos/ofertas;
4. unificar o checkout por slug com o checkout inline do formulário;
5. decompor visualmente `oferta.vue` e `ProdutosTabLista.vue`;
6. executar typecheck, smoke E2E e testes de contrato dos BFFs.

## 12. Conclusão para revisão

O lote já tem bons pontos de partida: `useCheckout`, `useProdutosCore`,
`useProdutosActions`, `useConfigGateway` e `CheckoutResumo` formam fronteiras
parciais úteis. A principal dívida não é apenas o tamanho dos arquivos: é a
duplicação do catálogo, a resolução inconsistente de entidade, o editor de
oferta com acesso direto a dados e a ausência, no escopo do repositório, de uma
confirmação persistida visível para o retorno pago.

Nenhuma extração deve ser autorizada antes de revisar esses contratos,
especialmente o estado Stripe e o vínculo `user_expandido`/entidade. Depois que
essas decisões forem aprovadas, o primeiro sublote seguro é a leitura do
catálogo público, mantendo intactos endpoints, payloads, RPCs, RLS,
permissões e redirecionamentos.
