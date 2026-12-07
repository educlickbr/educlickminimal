# Auditoria vertical — Ilha Comercial

**Data do inventário:** 2026-12-03  
**Escopo:** catálogo público, checkout, produtos/ofertas e gateway de pagamento.  
**Estado:** `/oferta`, checkout, `/produtos` e a configuração administrativa do
gateway fechados localmente. As migrations comerciais `20261203100000` a
`20261203140000` foram confirmadas no remoto. Os secrets do canal técnico estão
configurados e a Edge Function `stripe-webhook` foi publicada no projeto EMPRESA.
O teste funcional com evento Stripe assinado ainda está pendente. `/vendas` e
`/dashboard_vendas` continuam fora do escopo por ainda não existirem.

## Regra de fechamento

Cada fluxo será fechado pela cadeia:

```text
página → componentes → composable → BFF → RPC/tabela → RLS → testes
```

O inventário desta etapa é somente leitura. Não serão removidos RPCs,
overloads, grants, tabelas ou callbacks compartilhados sem correspondência de
callers locais e externos.

## Superfície real da ilha

### Itens do menu Comercial

| Item | Rota | Estado local |
|---|---|---|
| Produtos | `/produtos` | Página implementada |
| Gateway | `/configuracoes/pagamento` | Página implementada |
| Vendas | `/vendas` | Rota ainda não implementada |
| Dashboard | `/dashboard_vendas` | Rota ainda não implementada |

### Fluxos comerciais relacionados

| Fluxo | Rota | Estado |
|---|---|---|
| Catálogo público | `/oferta` | Implementação revisada; migrations aplicadas; 3 smoke públicos e 1 autenticado aprovados; validação manual nos domínios reais pendente |
| Checkout | `/checkout/:slug` | Implementação local revisada; migration aplicada e conferida no remoto |
| Retorno do checkout | `/checkout/sucesso` | Implementado; tela simples sem lógica de dados |
| Cursos adquiridos | `/meus-cursos` | Auditado no lote do Portal do Aluno; reutiliza BFF comercial de pedidos |

## Inventário arquitetural local

### `/oferta`

- `pages/oferta.vue` compõe o layout público e renderiza componentes de oferta.
- `useCatalogoPublico` concentra carregamento, filtros derivados, estados de erro
  parcial e verificação de inscrições.
- O catálogo usa BFFs públicos e resolve a entidade do domínio por
  `resolvePublicCatalogEntity` nos endpoints de lista.
- O endpoint público de oferta por slug ignora `id_entidade` recebido por query;
  a fonte de verdade é o domínio resolvido no servidor, preservando apenas a
  compatibilidade da URL para callers antigos.

### `/checkout/:slug`

- A página é orquestradora: inicializa sessão, chama o composable e conecta
  estado/eventos ao `CheckoutResumo`; não acessa Supabase nem contém regra de
  tenant/pedido.
- `CheckoutResumo` permanece visual e emite apenas o slot de ações.
- `useCheckout` concentra oferta, autenticação, formatação, criação do pedido,
  redirecionamento e erro. A busca por slug não envia mais entidade escolhida
  pelo store; o BFF resolve o host.
- O BFF público por slug valida `id_entidade` contra o domínio. O BFF por UUID
  valida domínio, visibilidade, atividade e janela antes de retornar a oferta.
- `checkout/criar.post.ts` deriva `user_expandido.id` pela RPC de sessão,
  valida a oferta contra o host e usa o mesmo ID expandido no pedido, auditoria,
  metadados Stripe e matrícula. A leitura autenticada dos dados do programa usa
  `com_get_oferta_publica_por_id` para o resumo não sensível, e os helpers
  autenticados estreitos para pedido/gateway. O email do checkout prioriza o
  cadastro expandido, usando o email Auth somente como fallback de contato.
- O BFF usa somente RPCs para ler oferta/gateway, criar pedido e registrar
  `stripe_checkout_id`; não há `.from()`, persistência ou leitura direta de
  tabelas no BFF, página, componente ou composable cliente.

### `/produtos`

- `pages/produtos/index.vue` usa `useProdutosCore` e `useProdutosActions`.
- `ProdutosTabLista`, `ModalProduto` e `ModalOferta` permanecem visuais e
  emitem eventos; os formulários e chamadas de elegibilidade estão em
  `useProdutoForm` e `useOfertaForm`.
- `useProdutosCore` concentra carregamento lazy e estado hierárquico; `useProdutosActions`
  concentra CRUD, estado dos modais e atualização local de ofertas.
- `pages/produtos/index.vue` não acessa mais `$fetch`, `useAppStore` ou
  `user_expandido_id`: limita-se a montar composables, props e eventos.
- Os BFFs `produtos`, `ofertas` e `oferta-elegivel` usam
  `requireAuthenticatedEntity`; `id_entidade` recebido, quando presente, é
  apenas asserção compatível e nunca a fonte de escopo. O BFF deriva
  `user_expandido.id` com `nxt_get_user_session_v2` para auditoria.
- Não há `.from()` nos BFFs deste sublote; todos os CRUDs continuam passando
  pelas RPCs legadas e preservam seus payloads/retornos JSON.

### `/configuracoes/pagamento`

- A página usa `useConfigGateway` e `ConfigGatewayStatus`; não faz consulta
  direta.
- `useConfigGateway` não envia mais entidade ou identidade para escolher o
  escopo; os BFFs derivam a entidade ativa pelo host/sessão autenticada.
- `config-gateway.get.ts` e `config-gateway.post.ts` usam as RPCs administrativas
  `com_get_config_gateway_admin` e `com_upsert_config_gateway_admin`; não fazem
  `.from()`, `.insert()` ou `.update()` direto.
- `id_entidade` recebido por callers antigos permanece somente como asserção de
  compatibilidade e é rejeitado quando diverge da entidade resolvida. O antigo
  `usuario_id` não é usado; `criado_por` e `modificado_por` são derivados de
  `auth.uid()` → `user_expandido.id` dentro da RPC.
- A entrada do Connect agora também exige sessão e resolve a entidade no
  servidor. O callback OAuth continua fora deste sublote: ainda usa state e
  persistência próprios, a serem tratados com validação de estado, RPC/máquina
  e auditoria separadas.

### Rotas ainda inexistentes

`/vendas` e `/dashboard_vendas` aparecem no catálogo/menu, mas não possuem
arquivos em `front_end/app/pages`. Ficam registrados como backlog de produto e
não entram na auditoria vertical até serem implementados.

## Inventário remoto somente leitura

As funções comerciais consultadas retornam `jsonb` e estão, em geral, como
`SECURITY INVOKER`, porém o catálogo público tem exceções deliberadas:

| Grupo | Segurança | `search_path` | ACL observada |
|---|---|---|---|
| `com_get_produtos`, `com_upsert_produto`, `com_delete_produto` | INVOKER | não fixado | PUBLIC/anon/authenticated/service_role |
| `com_get_ofertas`, `com_upsert_oferta`, `com_delete_oferta` | INVOKER | não fixado | PUBLIC/anon/authenticated/service_role |
| `com_get_elegiveis`, `com_upsert_elegivel`, `com_delete_elegivel` | INVOKER | não fixado | PUBLIC/anon/authenticated/service_role |
| `com_criar_pedido` | INVOKER | não fixado | PUBLIC/anon/authenticated/service_role |
| `aca_criar_matricula` | INVOKER | não fixado | PUBLIC/anon/authenticated/service_role |
| `com_get_pedidos(uuid,uuid,text,integer,integer)` | INVOKER | `public, pg_temp` | ACL comercial compartilhada preservada |
| `com_get_pedidos(uuid,text,integer,integer)` | INVOKER | não fixado | overload compartilhado preservado |
| `com_get_ofertas_publicas` | DEFINER | `public, pg_temp` | anon/authenticated, sem service_role |
| `com_get_oferta_por_slug` | DEFINER | `public, pg_temp` | PUBLIC/anon/authenticated/service_role |

As tabelas `com_produto`, `com_oferta`, `com_oferta_elegivel`, `com_pedido`,
`com_config_gateway`, `entidade_produto` e `aca_matricula` estão com RLS
habilitado. As policies atuais usam claims de papel/entidade para acesso
administrativo, `user_expandido` para pedidos próprios e filtros públicos para
ofertas ativas.

## Riscos e gates para a próxima etapa

1. Nenhuma identidade (`usuario_id`, `user_expandido_id`) deve ser aceita como
   autoridade vinda do cliente.
2. `id_entidade` recebido pelo cliente deve ser apenas uma asserção validada
   contra host/sessão, não a fonte de escopo.
3. BFFs administrativos não devem fazer `.from()` direto quando houver RPC de
   domínio compatível; a cadeia deve permanecer BFF → RPC → RLS/helper.
4. RPCs INVOKER comerciais precisam de `search_path` fixo e grants mínimos,
   mas a ACL compartilhada não será reduzida sem inventário de CRM/financeiro.
5. RPCs públicas DEFINER devem permanecer limitadas ao catálogo público mínimo;
   não devem ser usadas para pedidos, usuários, matrículas ou gateway.
6. Checkout grátis, checkout Stripe, callback Connect e webhook devem ser
   separados em contratos de usuário e de máquina.
7. Qualquer alteração de assinatura exige `DROP` explícito da assinatura antiga
   e validação de todos os callers.

## Lotes propostos

### Lote 1 — Catálogo e checkout

`/checkout/:slug` e `/checkout/sucesso`: host/branding,
oferta pública, identidade do comprador, pedido grátis, sessão Stripe e
retorno. Primeiro inventariar o contrato público e a exceção machine-to-machine
antes de criar migrations.

Os subfluxos `/oferta` e checkout foram concluídos localmente. Produtos e
gateway permanecem nos lotes seguintes.

### Lote 2 — Produtos, ofertas e elegibilidade

`/produtos` e todos os BFFs de produtos/ofertas/elegibilidade. Corrigir a
chamada direta existente na página, centralizar ações no composable e validar
entidade, papel, ownership e contratos das RPCs.

#### Fechamento local do sublote — 2026-12-03

Arquivos principais alterados:

- `front_end/app/pages/produtos/index.vue`
- `front_end/app/composables/produtos/useProdutosCore.ts`
- `front_end/app/composables/produtos/useProdutosActions.ts`
- `front_end/app/composables/produtos/useProdutoForm.ts`
- `front_end/app/composables/produtos/useOfertaForm.ts`
- `front_end/app/components/produtos/ModalProduto.vue`
- `front_end/app/components/produtos/ModalOferta.vue`
- BFFs `produtos.*`, `ofertas.*` e `oferta-elegivel.*`
- `supabase/migrations/20261203110000_comercial_produtos_search_path.sql`

Contratos preservados:

- assinaturas das RPCs `com_get/upsert/delete_produto`,
  `com_get/upsert/delete_oferta` e `com_get/upsert/delete_elegivel` não foram
  alteradas;
- CRUD, lazy loading, CPF elegível, slug, valor em centavos, vigência e
  respostas JSON continuam com o mesmo formato;
- não foram alterados checkout, `/oferta`, gateway, Stripe, `/vendas`,
  `/dashboard_vendas` ou `pedidos.get.ts`.

Segurança:

- as RPCs remotas consultadas já são `SECURITY INVOKER` e as tabelas têm RLS;
- a migration fixa `search_path = public, pg_temp` e reafirma `SECURITY INVOKER`
  sem alterar assinatura, corpo ou grants;
- os grants não foram reduzidos nesta etapa porque o ACL é compartilhado e os
  callers externos de CRM/financeiro ainda não foram inventariados;
- os BFFs desta página usam a sessão autenticada, nunca `service_role`, e o
  usuário de auditoria é resolvido no servidor.

Validações locais:

- `npm --prefix front_end run typecheck`;
- `git diff --check`.

Roteiro manual após aplicar a migration:

1. Abrir `/produtos` autenticado no domínio da entidade e confirmar a lista de
   programas.
2. Expandir programa e produto; confirmar carregamento lazy sem dados de outra
   entidade.
3. Criar e editar produto; confirmar nome, descrição e ativo/inativo.
4. Criar e editar oferta, validando slug, preço único/recorrente, vigência,
   visibilidade e atualização imediata da lista.
5. Marcar elegibilidade, adicionar/remover CPF e reabrir a oferta para conferir
   persistência.
6. Repetir a chamada usando uma `id_entidade` diferente no request e confirmar
   resposta `403`; repetir deslogado e confirmar `401`.

### Lote 3 — Gateway e integração Stripe

`/configuracoes/pagamento`, Connect callback e contratos do webhook. Separar
admin autenticado de máquina Stripe e revisar persistência de `com_config_gateway`.

#### Fechamento local do canal Stripe — 2026-12-03

- `supabase/functions/stripe-webhook/index.ts` valida a assinatura Stripe e
  conecta ao banco apenas por `STRIPE_DATABASE_URL`.
- A Edge Function é única para todos os tenants; ela deriva a entidade do
  pedido e confere o `stripe_account_id` configurado para essa entidade.
- A migration `20261203140000_stripe_webhook_machine_channel.sql` cria a
  inbox/idempotência em `com_stripe_webhook_evento`, o papel técnico
  `stripe_webhook_worker` e a RPC `com_stripe_webhook_confirmar_checkout`.
- A RPC é `SECURITY INVOKER` machine-only, com grants de colunas e policies
  específicas; não é executável por usuários, `anon` ou `service_role`.
- Entidade, programa e `user_expandido` são derivados do pedido; não são
  aceitos como autoridade a partir dos metadados do evento.
- A função suporta `checkout.session.completed` e
  `checkout.session.async_payment_succeeded`, sem depender da página de
  sucesso do navegador.

Pendências antes do teste real:

1. Aplicar a migration local.
2. Criar o login técnico `stripe_webhook_runtime` fora do repositório e
   conceder-lhe apenas o papel `stripe_webhook_worker`.
3. Configurar `STRIPE_DATABASE_URL`, `STRIPE_WEBHOOK_SECRET` e
   `STRIPE_SECRET_KEY` nos secrets da Edge Function.
4. Fazer deploy com `verify_jwt = false` e testar assinatura inválida,
   pagamento confirmado, evento duplicado e pagamento assíncrono.

### Fora do escopo até existir página

`/vendas` e `/dashboard_vendas` permanecem como páginas não implementadas.

## Fechamento do subfluxo `/oferta`

O executor revisou somente o catálogo público:

- `front_end/app/pages/oferta.vue` permanece como orquestradora;
- `useCatalogoPublico` concentra carregamento, filtros derivados, estados
  parciais, CTAs e verificação de inscrições próprias;
- `components/oferta/*` contém apresentação e emissão de eventos;
- os BFFs usam RPCs e `resolvePublicCatalogEntity`; em produção, a query de
  entidade só é aceita como asserção igual ao host, e localhost usa apenas o
  fallback local configurado;
- nenhuma identidade (`auth_id` ou `user_expandido_id`) é enviada pelo cliente
  para a consulta de inscrições;
- não foram criadas migrations novas neste executor. As três migrations do
  subfluxo já aplicadas foram apenas conferidas no remoto.

Validações executadas:

- `npm --prefix front_end run typecheck`: aprovado, com apenas o warning
  conhecido de `addCustomTab` depreciado;
- `npx playwright test tests/e2e/oferta.smoke.spec.ts --project=public`: 3
  aprovados;
- `npx playwright test tests/e2e/oferta.auth.smoke.spec.ts
  --project=authenticated-public --no-deps`: 1 aprovado;
- `git diff --check`: aprovado.

O primeiro Playwright em sandbox falhou antes de iniciar o Chromium por
restrição ambiental; a execução autorizada posterior passou integralmente.

Pendências do subfluxo:

- teste manual nos hosts `educlick.com.br` e `ensi.educlick.com.br`;
- checkout por slug/UUID, produtos, gateway e callbacks Stripe, que não fazem
  parte deste lote;
- o BFF compartilhado de branding ainda aceita query de entidade para outros
  fluxos; isso não é usado pelo `/oferta` sem query e deve ser revisto no lote
  de branding, sem ampliar este escopo.

## Fechamento local do sublote checkout — 2026-12-03

### Arquivos alterados

- `front_end/app/composables/checkout/useCheckout.ts`
- `front_end/server/api/public/ofertas/[slug].get.ts`
- `front_end/server/api/public/ofertas/uuid.get.ts`
- `front_end/server/api/comercial/checkout/criar.post.ts`
- `supabase/migrations/20261203100000_comercial_checkout_search_path.sql`

`front_end/app/pages/checkout/[slug].vue`,
`front_end/app/pages/checkout/sucesso.vue` e
`front_end/app/components/checkout/CheckoutResumo.vue` foram revisados sem
necessidade de alteração: a primeira continua orquestradora, a segunda é uma
tela visual de retorno e o componente não possui acesso a dados.

### Contratos preservados

- Rotas, métodos e payload `{ id_oferta }` permanecem iguais.
- RPCs legadas `com_criar_pedido`, `aca_criar_matricula`,
  `com_get_oferta_por_id`, `com_get_oferta_por_slug` e
  `nxt_get_user_session_v2` mantêm assinaturas e callers.
- O UUID público passou a usar `com_get_oferta_publica_por_id(uuid, uuid)`,
  uma RPC nova, mínima e filtrada por entidade/visibilidade/janela. Ela é a
  exceção pública `SECURITY DEFINER` do sublote, limitada a `anon` e
  `authenticated`; não retorna pedido, usuário, gateway ou identidade.
- O BFF autenticado usa a RPC pública mínima
  `com_get_oferta_publica_por_id` para o resumo não sensível e os helpers
  `com_checkout_criar_pedido`, `com_checkout_obter_gateway` e
  `com_checkout_registrar_stripe_checkout`. Os três helpers pós-login são
  `SECURITY INVOKER`, com `search_path` fixo e ACL somente `authenticated`.
  Criação delega a `com_criar_pedido`; gateway retorna somente
  `stripe_account_id`; registro Stripe usa policy de linha e trigger que
  bloqueiam alterações fora do checkout ID e da auditoria. Cada um valida
  `auth.uid()` → `user_expandido`; os helpers de pedido/gateway também validam
  oferta pública, entidade e janela.
- O fluxo gratuito continua criando pedido concluído e matrícula.
- O fluxo Stripe continua criando pedido pendente, sessão, metadados e
  `stripe_checkout_id`; a confirmação do pagamento continua separada no
  sublote máquina-a-máquina abaixo.
- As RPCs legadas não foram removidas, não tiveram assinatura alterada e suas
  ACLs/callers compartilhados foram preservados.
- A correspondência remota foi conferida por leitura somente; nenhuma alteração
  foi aplicada no Supabase.

### Migration local

`20261203100000_comercial_checkout_search_path.sql` cria quatro RPCs novas do
checkout, três policies locais e um trigger de proteção, além de fixar
`search_path = public, pg_temp` nelas e nas RPCs legadas
`com_criar_pedido`/`aca_criar_matricula`. A função pública por UUID usa
`SECURITY DEFINER` com justificativa explícita e é a única exceção pública.
Os três helpers pós-login usam `SECURITY INVOKER` e grants somente
`authenticated`:

- `com_policy_checkout_insert_own_pedido` valida o `user_expandido` de
  `auth.uid()`, autoria, oferta pública/ativa/vigente, valor, status e campos
  de pagamento nulos; a RPC delega a `com_criar_pedido`.
- `com_policy_checkout_select_gateway` libera a linha de gateway somente para
  entidades com oferta pública/ativa/vigente; a RPC projeta apenas
  `stripe_account_id` e não concede `anon`.
- `com_policy_checkout_update_stripe_own` restringe a linha ao pedido próprio
  pendente sem checkout ID; `com_checkout_restringir_update_stripe()` rejeita
  mudanças nas demais colunas e normaliza os dois campos de auditoria.

O privilégio legado de tabela é amplo para `authenticated`; por isso a policy
do gateway é de linha e a proteção do registro Stripe combina RLS com trigger.
Esse é um risco residual documentado: RLS não é controle de coluna, portanto a
leitura direta da tabela de gateway permanece uma superfície compartilhada
que deve ser tratada em auditoria própria de privilégios, sem revogá-la nesta
rodada. Nenhuma RPC nova concede `service_role`. A migration ainda não foi
aplicada.

As policies remotas observadas permitem o caminho de `aca_estudante`: o papel
`aca_estudante` satisfaz as policies de catálogo/pedido que usam `papel LIKE
'aca_%'`, a entidade é restringida pelos claims e a matrícula própria usa
`user_expandido.id`. O caller machine-to-machine do webhook não foi autorizado
por esta migration: a RPC legada `aca_criar_matricula` permanece `SECURITY
INVOKER` e depende de uma sessão de usuário.

### Validações executadas

- `git diff --check`: aprovado.
- `npm --prefix front_end run typecheck`: aprovado; apenas o warning conhecido
  de `addCustomTab` depreciado.
- Conferência de contratos: os nomes e assinaturas usados pelo BFF batem com
  `com_get_oferta_publica_por_id(uuid, uuid)`,
  `com_checkout_criar_pedido(uuid, uuid, uuid, uuid)`,
  `com_checkout_obter_gateway(uuid, uuid)` e
  `com_checkout_registrar_stripe_checkout(uuid, text)`.
- Verificação estática: `checkout/criar.post.ts` não contém `.from()`,
  `.insert()` ou `.update()`; todo acesso passa pelas RPCs do lote.
- Não há spec Playwright de checkout existente no repositório; portanto nenhum
  teste Playwright foi inventado ou declarado aprovado.

### Roteiro manual pendente

1. Abrir `/checkout/<slug>` em cada domínio válido e confirmar que a oferta
   pertence ao host atual; testar também um UUID de outra entidade e esperar
   “Oferta não encontrada”.
2. Deslogado: clicar no CTA e confirmar redirect para `/auth/login` com
   `redirectTo` preservado.
3. Logado como `aca_estudante`: testar oferta gratuita e conferir pedido
   `concluido`, matrícula ativa e acesso em `/meus-cursos`/`/meus-processos`.
4. Testar oferta paga em modo Stripe de teste: pedido `pendente`, conta
   conectada correta, retorno em `/checkout/sucesso` e atualização posterior
   pelo webhook.
5. Testar oferta inativa, privada, futura e expirada; nenhuma deve ser
   exibida nem aceita pelo POST de criação.

O retorno `/checkout/sucesso` continua sendo visual e não é fonte autoritativa
de pagamento; a confirmação real permanece no webhook Stripe. Isso fica
registrado como dependência do lote posterior de gateway, sem bloquear a
revisão arquitetural local deste sublote.

## Fechamento local do sublote gateway — 2026-12-03

### Arquivos alterados

- `front_end/app/pages/configuracoes/pagamento.vue`
- `front_end/app/composables/configuracao-gateway/useConfigGateway.ts`
- `front_end/server/api/comercial/config-gateway.get.ts`
- `front_end/server/api/comercial/config-gateway.post.ts`
- `front_end/server/api/comercial/stripe-connect/index.get.ts`
- `supabase/migrations/20261203120000_comercial_gateway_admin_security.sql`

### Contrato e segurança

- A página continua orquestradora; o composable concentra carregamento,
  conexão e estado; `ConfigGatewayStatus` permanece visual e orientado a
  eventos.
- Os BFFs exigem `authenticated` por `requireAuthenticatedEntity`, resolvem o
  tenant pelo host/sessão e preservam `id_entidade` apenas como asserção
  compatível para callers legados.
- As duas RPCs novas são `SECURITY INVOKER`, fixam `search_path = public,
  pg_temp` e concedem execução somente a `authenticated`. Nenhuma concede
  `anon` ou `service_role`.
- A RPC de escrita deriva `user_expandido.id` de `auth.uid()` e nunca aceita
  `usuario_id`/`user_expandido_id` do cliente para auditoria.
- A policy remota existente de `com_config_gateway` não foi substituída nem
  ampliada: ela continua sendo a autorização de linha para `admin`/`aca_*` e
  entidades presentes nos claims. O privilégio amplo compartilhado da tabela
  permanece documentado como risco para uma auditoria de privilégios própria;
  não foi revogado nesta rodada para não afetar CRM/financeiro.

### Migration local

`20261203120000_comercial_gateway_admin_security.sql` cria somente:

- `com_get_config_gateway_admin(uuid)` para leitura autenticada;
- `com_upsert_config_gateway_admin(uuid, boolean, text)` para upsert Stripe e
  auditoria derivada da sessão.

Não há alteração de assinatura existente, remoção de objeto compartilhado ou
alteração do callback. A migration foi aplicada e conferida no remoto; a
validação funcional do gateway permanece dependente do teste Stripe assinado.

## Sublote Connect callback e webhook — inventário e fechamento parcial — 2026-12-03

### Callback OAuth Connect

O callback foi corrigido localmente sem reabrir os fluxos anteriores:

- `stripe-connect/index.get.ts` deriva a entidade pela sessão/domínio e emite
  um state opaco aleatório; não há mais payload Base64 com `id_entidade` vindo
  do navegador.
- `com_stripe_connect_state_issue` registra somente o hash do state, a sessão,
  o `user_expandido`, a entidade e uma expiração curta. É `SECURITY INVOKER` e
  só concede execução a `authenticated`.
- `stripe-connect/callback.get.ts` exige a sessão atual, consome o state de
  forma atômica e de uso único, compara a entidade registrada com a entidade
  resolvida pelo host e grava pela RPC administrativa
  `com_upsert_config_gateway_admin`. Não faz `.from()` nem aceita entidade ou
  identidade do callback como autoridade.
- `com_stripe_connect_state_consume` rejeita state inválido, expirado, de outra
  sessão/entidade ou já consumido.

Migration local criada:

`supabase/migrations/20261203130000_comercial_stripe_connect_state.sql`

Ela cria somente a tabela de estado efêmero, RLS próprio e as duas RPCs
`SECURITY INVOKER`; foi aplicada e conferida no remoto.

### Webhook Stripe — canal técnico implementado localmente

O webhook valida a assinatura Stripe antes de qualquer decisão e usa uma única
Edge Function para todos os tenants. Ele não recebe sessão de usuário, não usa
`anon` para gravar dados e não lê `SUPABASE_SECRET_KEYS`/`service_role`.

A migration `20261203140000_stripe_webhook_machine_channel.sql` cria:

- `com_stripe_webhook_evento`, com idempotência por `stripe_event_id`;
- o papel sem login `stripe_webhook_worker`;
- grants de colunas e policies específicas para esse papel;
- `com_stripe_webhook_confirmar_checkout`, `SECURITY INVOKER` machine-only.

A Edge Function conecta ao PostgreSQL como `stripe_webhook_runtime`, membro do
papel técnico. A RPC deriva entidade, programa e `user_expandido` do pedido,
confere a conta Stripe configurada para a entidade e atualiza pedido/matrícula
numa transação. Nenhuma RPC é concedida a `anon`, `authenticated` ou
`service_role`.

A migration falhou na primeira aplicação porque uma versão anterior tentava
`ALTER FUNCTION ... OWNER TO stripe_webhook_owner`, operação não permitida pelo
executor hospedado. A execução foi revertida integralmente e a migration local
foi corrigida para eliminar esse owner customizado e usar `INVOKER` com RLS e
grants mínimos.

### Validações deste sublote

- a primeira tentativa remota foi revertida integralmente pelo Supabase;
- a migration corrigida `20261203140000_stripe_webhook_machine_channel.sql` foi
  aplicada; o banco remoto foi confirmado como atualizado;
- `stripe_webhook_runtime` foi criado fora do repositório e recebeu o papel
  `stripe_webhook_worker`;
- `STRIPE_DATABASE_URL`, `STRIPE_WEBHOOK_SECRET` e `STRIPE_SECRET_KEY` foram
  configurados como secrets da Edge Function;
- Edge Function `stripe-webhook` publicada no projeto EMPRESA;
- smoke HTTP sem assinatura aprovado: `HTTP 400` com
  `{"error":"stripe-signature ausente"}`;
- `deno check`, `deno fmt --check` e `git diff --check` permanecem aprovados;
- permanece pendente o teste funcional com evento Stripe assinado em modo de
  teste, incluindo atualização do pedido, criação/atualização da matrícula e
  reenvio do mesmo evento para confirmar idempotência.

`/vendas` e `/dashboard_vendas` seguem como rotas não implementadas.

## Auditoria final das páginas existentes — 2026-12-03

As páginas `/produtos` e `/configuracoes/pagamento` foram validadas como as
duas páginas comerciais atualmente implementadas:

- `/produtos` mantém a hierarquia Programa → Produto → Oferta em componentes;
  a rota apenas instancia os composables, carrega o primeiro nível e conecta
  eventos. Os BFFs resolvem sessão/entidade e chamam RPCs, sem `.from()`.
- `/configuracoes/pagamento` mantém a página como orquestradora,
  `useConfigGateway` como dono de carregamento/conexão e `ConfigGatewayStatus`
  como componente visual.
- As migrations `20261203100000`–`20261203140000` foram confirmadas na tabela
  remota de migrations.
- As RPCs de produtos/ofertas/elegibilidade estão invoker com
  `search_path = public, pg_temp`; os grants legados `PUBLIC/anon/service_role`
  foram preservados por serem superfície comercial compartilhada com outros
  sistemas.
- As RPCs administrativas de Gateway e Connect estão invoker, com
  `search_path` fixado e `EXECUTE` apenas para `authenticated`.
- O teste `tests/e2e/comercial.admin.smoke.spec.ts` passou 5/5: hierarquia de
  produtos, Gateway, 401 sem sessão, 403 para entidade divergente e abertura
  real das duas rotas.
- Typecheck e `git diff --check` passaram. Nenhuma migration nova ou alteração
  de assinatura/corpo de RPC foi necessária nesta auditoria.

`/vendas` e `/dashboard_vendas` continuam fora do escopo por não possuírem
rotas implementadas.

## Próxima etapa

Executar o teste funcional Stripe em modo de teste: criar um checkout real,
confirmar o processamento do webhook, conferir pedido/matrícula e reenviar o
mesmo evento para validar idempotência. Depois registrar o resultado e decidir
se o plano comercial pode ser movido para `realizados`, mantendo `/vendas` e
`/dashboard_vendas` como backlog separado.
