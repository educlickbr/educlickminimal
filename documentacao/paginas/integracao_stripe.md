# Integração Stripe — Camada Comercial

## Visão Geral

Integração de pagamentos via **Stripe Connect** com suporte a múltiplas entidades (cada escola/conta tem sua própria conta Stripe conectada).

Arquitetura:

```
Aluno → /checkout/[slug] → Stripe Checkout → Paga → Webhook (Edge Function) → Atualiza pedido + Cria matrícula
```

---

## Componentes

### 1. Stripe Connect (OAuth)

Cada entidade (escola) conecta sua conta Stripe via fluxo OAuth.

**Frontend:** `pages/configuracoes/pagamento.vue`
**BFFs:**
- `server/api/comercial/stripe-connect/index.get.ts` — inicia OAuth, redireciona pro Stripe
- `server/api/comercial/stripe-connect/callback.get.ts` — recebe o código de autorização, troca por `stripe_account_id` e salva no banco

**Tabela:** `com_config_gateway`
| Coluna | Tipo | Descrição |
|---|---|---|
| `id_entidade` | UUID FK | Entidade dona da conta |
| `gateway_name` | text | `'stripe'` |
| `stripe_account_id` | text | ID da conta conectada Stripe |
| `is_sandbox` | boolean | true = modo teste |

### 2. Checkout (Criação de Sessão)

**BFF:** `server/api/comercial/checkout/criar.post.ts`

**Fluxo:**
1. Recebe `id_oferta`
2. Busca dados da oferta + produto + programa
3. Cria pedido com status `pendente`
4. Cria sessão Stripe Checkout com `stripeAccount` (conta conectada)
5. Metadados da sessão:
   - `pedido_id` — UUID do pedido
   - `id_oferta` — UUID da oferta
   - `id_programa` — UUID do programa (para criar matrícula)
   - `id_entidade` — UUID da entidade
   - `id_usuario` — UUID do user_expandido

### 3. Webhook (Confirmação de Pagamento)

**Edge Function:** `supabase/functions/stripe-webhook/index.ts`

**Fluxo:**
1. Stripe envia evento `checkout.session.completed` ou `checkout.session.async_payment_succeeded`
2. Edge Function valida a assinatura com `constructEventAsync`
3. A Edge Function conecta ao PostgreSQL usando `STRIPE_DATABASE_URL`, com uma identidade técnica exclusiva
4. A RPC `com_stripe_webhook_confirmar_checkout` valida a conta Stripe contra a entidade do pedido
5. A RPC confirma o pedido e cria/associa a matrícula de forma idempotente

A Edge Function é única para todos os tenants. Ela não recebe sessão de usuário, não chama RPC como
`anon` e não usa `service_role`. O tenant é derivado do pedido e conferido contra
`com_config_gateway.stripe_account_id`.

`com_stripe_webhook_confirmar_checkout` é uma RPC machine-only `SECURITY INVOKER` deste fluxo.
Ela usa policies e grants específicos do papel técnico e não é executável por `public`, `anon`,
`authenticated` ou `service_role`; somente pelo papel `stripe_webhook_worker`.

**Deploy:**
```sh
npx supabase functions deploy stripe-webhook --no-verify-jwt
```

**URL no Stripe Dashboard:**
```
https://[PROJECT_REF].supabase.co/functions/v1/stripe-webhook
```

**Escopo:** Contas conectadas

### 4. Fluxo Grátis

Quando `valor_centavos = 0`, o checkout/criar já define o pedido como `concluido` e cria a matrícula imediatamente — sem passar pelo Stripe.

---

## Segredos (Edge Function)

| Secret | Origem | Obrigatório |
|---|---|---|
| `STRIPE_SECRET_KEY` | `.env` local | Sim |
| `STRIPE_WEBHOOK_SECRET` | Stripe Dashboard (Webhooks) | Sim |
| `STRIPE_DATABASE_URL` | Connection string do papel técnico PostgreSQL | Sim |

### Papel técnico do webhook

A migration `20261203140000_stripe_webhook_machine_channel.sql` cria o papel sem login
`stripe_webhook_worker`, com grants de colunas e policies específicas. O segredo da conexão não
deve ser colocado na migration.

Uma única vez por ambiente, criar um usuário de conexão sem privilégios gerais e torná-lo membro
do papel executor:

```sql
CREATE ROLE stripe_webhook_runtime LOGIN INHERIT PASSWORD 'definir-fora-do-repositório';
GRANT stripe_webhook_worker TO stripe_webhook_runtime;
```

Salvar a connection string desse usuário como `STRIPE_DATABASE_URL` nos secrets da Edge Function.
O usuário runtime herda somente os grants técnicos mínimos do papel `stripe_webhook_worker`.
Esse mesmo contrato pode ser usado depois por uma Azure Function ou worker no Azure, trocando apenas
o adaptador HTTP/segredo de conexão.

---

## Tabelas Envolvidas

| Tabela | Função |
|---|---|
| `com_config_gateway` | Configuração do Stripe por entidade |
| `com_pedido` | Registro de cada transação |
| `com_oferta` | Oferta com valor em centavos |
| `com_produto` | Produto vinculado ao programa |
| `aca_matricula` | Matrícula acadêmica criada após pagamento |
| `aca_programa` | Programa (gratuito, exige_processo_seletivo) |

---

## Preparação para Produção

### 1. Stripe — Modo Live

- No Stripe Dashboard, ativar chaves **live** (`sk_live_...`, `pk_live_...`)
- Atualizar `STRIPE_SECRET_KEY` nos segredos da Edge Function
- Criar **Conta Connect** em modo live para as entidades
- Atualizar URLs de redirecionamento (OAuth + webhook) para produção

### 2. URLs

| Finalidade | Desenvolvimento | Produção |
|---|---|---|
| Connect OAuth callback | ngrok + `/stripe-connect/callback` | `https://app.educlick.com.br/api/comercial/stripe-connect/callback` |
| Webhook | Edge Function do Supabase | Mesma Edge Function (já pública) |
| Checkout redirect | `http://localhost:3006/checkout/sucesso` | `https://app.educlick.com.br/checkout/sucesso` |

### 3. Webhook

- Já configurado via Edge Function (pública, sem verificação JWT)
- Criar endpoint em **Developers → Webhooks** com escopo **Contas conectadas**
- Eventos: `checkout.session.completed` e `checkout.session.async_payment_succeeded`
- Signing secret deve ser atualizado nos segredos da Edge Function

### 4. Ambiente

- Remover dependência de `stripe listen` CLI
- Ngrok só é necessário para conectar NOVAS contas Stripe (OAuth)

---

## Histórico

### 2026-12-03 — Canal machine-only sem service_role

- Edge Function passou a usar `STRIPE_DATABASE_URL` com papel técnico dedicado
- Criada a inbox/idempotência `com_stripe_webhook_evento`
- Criada a RPC machine-only `com_stripe_webhook_confirmar_checkout` como `SECURITY INVOKER`
- A RPC deriva entidade, programa e `user_expandido` do pedido; não confia nesses campos do payload
- Removida a dependência arquitetural de `SUPABASE_SECRET_KEYS`/`service_role`

### 2026-07-10 — Webhook migrado para Edge Function

- **Antes:** webhook no Nuxt BFF (`server/api/comercial/checkout/webhook.post.ts`) — removido
- **Agora:** Edge Function `stripe-webhook` no Supabase
- Razão: endpoint público validado pela assinatura Stripe e processamento no servidor
- `constructEventAsync` obrigatório no Deno Edge Runtime (SubtleCrypto assíncrono)
