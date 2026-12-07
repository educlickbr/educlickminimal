# Plano — Migração do Supabase para PostgreSQL Monolítico (com Shim SQL)

**Status:** 🔴 A fazer  
**Data:** 2026-12-03  
**Objetivo:** Eliminar a dependência do ecossistema gerenciado do Supabase (Auth, PostgREST, Edge Functions e CLI cloud) consolidando o projeto em **Nuxt 4 / Nitro persistente + PostgreSQL monolítico**, mantendo **100% das RPCs `SECURITY INVOKER` e policies de RLS intactas** por meio de um shim SQL para `auth.*` e `SET LOCAL request.jwt.claims`, além de desacoplar storage/streaming de mídia para operar integralmente na VPS (com opção de acoplar conta Bunny.net por entidade).

---

## 1. Inventário Atual de Acoplamento ao Supabase

Levantamento direto no repositório atual para delimitar o escopo exato da migração:

| Camada | Situação Atual | Observação |
|---|---|---|
| **BFF (`front_end/server/`)** | 102 arquivos importam `#supabase/server` (`serverSupabaseClient`, `serverSupabaseUser`, além de `serverSupabaseServiceRole` em `front_end/server/api/debug.ts`) | 29 arquivos em `front_end/server/` usam `.from(...)` além de `.rpc(...)` |
| **Front-end (`front_end/app/` + `front_end/stores/`)** | 10 arquivos em `front_end/app/` usam `useSupabaseClient()` / `useSupabaseUser()` (auth, `useCheckout.ts`, `index.vue`, `oferta.vue`, `trabalhe-conosco.vue`, `inscricao-edital/[id].vue`, `cadastro-docente/[token].vue`) + `front_end/stores/app.ts` (`signOut`) | Zero chamadas diretas `.from()`, `.rpc()`, `.storage()` ou `.channel()` na camada de UI/composables |
| **Banco (`supabase/migrations/`)** | Policies RLS e RPCs usam `auth.uid()`, `auth.jwt()` (`jsonb`: `papel`, `entidades`, `empresa_id`, etc.) e `auth.role()` | Algumas RPCs/migrations consultam `auth.users` (ex.: `20260713100035_fix_auth_flows.sql`, `20261006120000_auth_cadastro_rpc.sql`) e `user_expandido.id_user` referencia o UUID de usuário |
| **Edge Functions (`supabase/functions/`)** | `hash_app` invocada por `front_end/server/api/me.ts` e `front_end/server/api/refresh-hash.ts`; `stripe-webhook` em `supabase/functions/stripe-webhook/index.ts` | Ambas devem migrar para rotas/utils internos do Nitro (`front_end/server/`) |
| **Storage e Vídeo** | Cloudflare R2 + S3 SDK + Worker (`front_end/server/api/r2/*`, `workers/src/index.ts`, metadados em `global_arquivos`) + assinatura `hash_base` para Bunny.net | Já desacoplado do Supabase Storage; evoluirá para driver plugável (VPS S3 / Disco+Nginx / R2 / Bunny.net por entidade) |
| **Geração de Tipos** | Script raiz `db:type` usa `supabase gen types --remote=...` | Trocar para gerador direto sobre Postgres local/monolítico |

---

## 2. Arquitetura de Pastas e Infraestrutura Alvo (Monólito)

Substituição gradual da pasta `supabase/` pela pasta **`postgres/`** na raiz (mantendo `db/` apenas como workspace legado do DBeaver, ou limpando-a posteriormente):

```text
educlickminimal/
├── front_end/                 ← App Fullstack Nuxt 4 + Nitro (UI Vue + BFF Node + SSE/WebSocket + Webhooks + Storage/Media drivers)
├── postgres/                  ← Estrutura declarativa + evolutiva do PostgreSQL monolítico
│   ├── docker-compose.yml     ← Postgres 15/16 + (opcional) container S3 local (Garage/MinIO/RustFS)
│   ├── init/                  ← Executa apenas na inicialização do banco do zero
│   │   ├── 01_extensions.sql  ← uuid-ossp, pgcrypto, unaccent, etc.
│   │   ├── 02_roles.sql       ← anon, authenticated, educlick_app (sem BYPASSRLS/SUPERUSER)
│   │   └── 03_auth_shim.sql   ← schema auth + tabela auth.users + auth.uid/jwt/role
│   ├── migrations/            ← DDL estrutural em ordem cronológica (CREATE/ALTER TABLE, INDEX)
│   │   ├── 20261203000000_baseline_public.sql
│   │   └── ...                ← Novas alterações estruturais (ex.: evt_*)
│   ├── schema_referencia/     ← (Opcional) Visão consolidada das tabelas atuais por domínio para leitura rápida
│   ├── rpcs/                  ← Funções SQL idempotentes agrupadas por domínio (eventos/, academico/, docentes/...)
│   ├── rls/                   ← Policies RLS idempotentes agrupadas por tabela/domínio
│   ├── seeds/                 ← Dados iniciais obrigatórios/dev versionados no Git (INSERT ... ON CONFLICT DO NOTHING)
│   └── scripts/               ← Runner de migrations/rpcs/rls, backup pg_dump e gerador de tipos TS
├── workers/                   ← (Opcional se mantiver R2) Worker de borda Cloudflare R2
├── documentacao/
├── package.json               ← Scripts raiz (db:migrate, db:apply-logic, db:type, db:typecheck)
└── (futuro) desktop/          ← Cliente Tauri para operação ao vivo offline/LAN autenticando via JWT
```

### 2.1 Onde ficam as tabelas vs onde ficam os dados
- **No Git (`postgres/`):** apenas o **código SQL** que define estrutura e lógica (`init/`, `migrations/`, `rpcs/`, `rls/`, `seeds/`).
- **No disco da VPS (Volume Persistente Docker `pgdata`):** é onde o PostgreSQL armazena fisicamente todas as **tabelas e os dados vivos** gravados pelo sistema (ex.: volume nomeado `educlick_pgdata:/var/lib/postgresql/data` na VPS ou `./postgres/data/` no ambiente local — **sempre no `.gitignore`**).
- **Regra para `rpcs/` e `rls/`:** como são idempotentes (`CREATE OR REPLACE FUNCTION` / `DROP POLICY IF EXISTS ...; CREATE POLICY ...`), o runner aplica primeiro `migrations/` (cronológico, 1 vez por arquivo) e depois reaplica `rls/` e `rpcs/`. Sempre incluir `DROP FUNCTION IF EXISTS` caso uma RPC mude a assinatura de parâmetros para evitar *overloads* acidentais.

```text
Navegador / App Tauri (futuro)
  │  Cookie HttpOnly (web) ou Bearer JWT (desktop/API)
  ▼
Nuxt 4 / Nitro Server (Node persistente na VPS)
  ├── Auth próprio (/api/auth/*) → valida senha + assina JWT (HS256/RS256)
  ├── BFF (/api/*) → valida JWT → abre transação pg (withDbContext)
  │     ├── SELECT set_config('request.jwt.claims', claimsJson, true)
  │     ├── SET LOCAL ROLE authenticated | anon
  │     └── Executa RPC SECURITY INVOKER / SQL parametrizado
  ├── Driver de Mídia & Streaming (/api/storage/*)
  │     ├── S3 local na VPS (Garage/MinIO) ou Disco local + Nginx X-Accel-Redirect
  │     ├── Cloudflare R2 (opcional)
  │     └── Bunny.net Stream/CDN acoplado por entidade (BYO Account)
  ├── Webhooks & Utils internos (Stripe webhook + hash Bunny.net)
  └── SSE / WebSockets + LISTEN/NOTIFY (habilitado no Postgres nativo)
  ▼
PostgreSQL Monolítico (Volume persistente + backup pg_dump)
```

---

## 3. O Shim SQL de Autenticação e RLS

Para que todas as policies e RPCs existentes continuem funcionando sem reescrita:

### 3.1 Funções do Shim (`schema auth`)

```sql
CREATE SCHEMA IF NOT EXISTS auth;

CREATE OR REPLACE FUNCTION auth.jwt()
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT COALESCE(
    NULLIF(current_setting('request.jwt.claims', true), ''),
    '{}'
  )::jsonb;
$$;

CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid
LANGUAGE sql
STABLE
AS $$
  SELECT NULLIF(auth.jwt() ->> 'sub', '')::uuid;
$$;

CREATE OR REPLACE FUNCTION auth.role()
RETURNS text
LANGUAGE sql
STABLE
AS $$
  SELECT NULLIF(auth.jwt() ->> 'role', '');
$$;
```

### 3.2 Regras Críticas de Segurança do Shim (Obrigatórias)

1. **`STABLE`, nunca `IMMUTABLE`:** os claims mudam por transação no mesmo worker/conexão.
2. **Escopo estritamente transacional (`set_config(..., true)` e `SET LOCAL ROLE`):**
   - Toda chamada autenticada ou pública no pool (`pg.Pool`) deve ocorrer dentro de `BEGIN ... COMMIT` (com `ROLLBACK` em erro).
   - **Proibido** usar `SET` de sessão fora de transação, pois conexões recicladas no pool vazariam o JWT de um usuário para a requisição seguinte.
3. **O usuário de conexão do pool NÃO pode burlar RLS:**
   - A role de conexão da aplicação (ex.: `educlick_app`) **não pode** ser `SUPERUSER`, **não pode** ter `BYPASSRLS` e **não deve** ser *owner* das tabelas do schema `public` (ou todas as tabelas devem ter `FORCE ROW LEVEL SECURITY`).
   - A role de conexão precisa ter permissão de assumir `authenticated` e `anon` (`GRANT anon, authenticated TO educlick_app`).
4. **Compatibilidade com `auth.users`:**
   - Criar/migrar a tabela enxuta `auth.users` (`id uuid PRIMARY KEY`, `email text UNIQUE`, `encrypted_password text`, `raw_app_meta_data jsonb`, `raw_user_meta_data jsonb`, `email_confirmed_at timestamptz`, `created_at timestamptz`, `updated_at timestamptz`) preservando os `id` existentes para não quebrar foreign keys (como `user_expandido.id_user`) nem as RPCs que leem `auth.users`.
5. **Compatibilidade dos claims no JWT:**
   - Garantir que o token assinado pelo Nitro inclua os claims consumidos pelas policies atuais: `sub` (UUID de `auth.users.id`), `role` (`'authenticated'`), `email`, além de claims customizados usados no banco (`papel`, `entidades`, `empresa_id` onde aplicável).

---

## 4. Estratégia de Blob Storage & Streaming de Vídeo (VPS + Opção Bunny.net)

Desacoplar a camada de arquivos de um único provedor por meio de uma interface única de storage/mídia no Nitro (`server/utils/mediaStorage.ts`), registrando `storage_provider` e `storage_config` em `global_arquivos` / configuração da entidade.

### 4.1 Comparativo das Opções de Armazenamento e Streaming

| Opção | Onde roda | Streaming de Vídeo | Melhor uso |
|---|---|---|---|
| **A. S3-compatível na VPS (Garage / MinIO / RustFS)** | Container Docker + volume local na VPS | ✅ **Sim (HTTP Range `206` nativo)** para MP4/WebM e serve HLS (`.m3u8`/`.ts`) se pré-transcodificado | Substituir o R2 sem reescrever `@aws-sdk/client-s3` e `@aws-sdk/s3-request-presigner`, mantendo Presigned PUT URLs |
| **B. Pasta local na VPS + Nitro + Nginx (`X-Accel-Redirect`)** | Disco da VPS + Nginx na frente do Nitro | ✅ **Sim (HTTP Range `206` nativo do Nginx)** com consumo quase zero de RAM do Node | Máxima simplicidade (zero container extra); ótimo para imagens, PDFs, áudios e vídeos leves/médios |
| **C. Cloudflare R2 + Worker** | Nuvem Cloudflare (já existente) | ✅ **Sim**, após adicionar suporte a `Range` (`206`) em `workers/src/index.ts` | Quando precisar de CDN global sem egress para arquivos gerais |
| **D. Conta Bunny.net acoplável por Entidade (BYO Bunny Stream / CDN)** | Conta Bunny.net do próprio cliente/entidade | ✅ **Sim (HLS Adaptativo ABR 360p–1080p)** com transcodificação e Token Auth fora da VPS | Vídeos pesados de LMS/cursos ou eventos gravados sem gastar CPU (FFmpeg) nem banda da VPS |

### 4.2 Como funciona o Streaming na VPS (Opções A e B) vs Bunny.net (Opção D)
- **Nas opções A (S3 local) e B (Disco + Nginx):** ambos entregam **streaming progressivo (`206 Partial Content`)** nativamente — o player pede apenas os bytes da faixa de tempo atual, permitindo dar *seek* instantâneo sem baixar o arquivo todo. O upload na Opção B deve gravar em disco via *stream* (evitando `readMultipartFormData` em memória), e o Nitro valida o HMAC/sessão devolvendo `X-Accel-Redirect` para o Nginx entregar direto do disco.
- **Limitação da VPS sem transcodificador:** S3 e Nginx não convertem automaticamente `.mov`/MP4 pesado em múltiplas resoluções adaptativas (**ABR HLS**). Rodar `ffmpeg` na VPS consome muita CPU.
- **Acoplamento BYO Bunny.net por Entidade (Opção D):**
  - Tabela/configuração por entidade (com segredos criptografados em repouso no Postgres usando chave do servidor Nitro, nunca expostos ao front-end): `bunny_library_id`, `bunny_api_key_enc`, `bunny_cdn_hostname`, `bunny_token_auth_key_enc`, `habilitado`.
  - Se a entidade tiver **Bunny.net acoplada**, vídeos marcados para streaming vão direto para a API do **Bunny Stream** (que transcodifica para HLS multi-resolução e gera thumbnails) e o Nitro gera URLs/embeds assinados com expiração por Token Auth (substituindo a antiga Edge Function `hash_app` por um utilitário local).
  - Se a entidade **não acoplar** Bunny.net (ou para imagens, PDFs, áudios de evento e uploads simples), tudo cai transparentemente no **Blob Storage local da VPS (Opção A ou B)**.

---

## 5. Plano de Execução em Fases

### Fase 0 — Infraestrutura e Banco Alvo (`postgres/`)
- [ ] Estruturar a pasta `postgres/` (`docker-compose.yml`, `init/`, `migrations/`, `rpcs/`, `rls/`, `seeds/`, `scripts/`) e adicionar volumes de dados/storage locais no `.gitignore`.
- [ ] Provisionar PostgreSQL alvo com volume persistente (`pgdata`) e rotina automática de backup (`pg_dump`).
- [ ] Criar `init/01_extensions.sql`, `init/02_roles.sql` (`anon`, `authenticated`, `educlick_app` sem `SUPERUSER`/`BYPASSRLS`) e `init/03_auth_shim.sql` (`auth.jwt()`, `auth.uid()`, `auth.role()`, `auth.users`).
- [ ] Gerar baseline limpo do schema `public` atual (`pg_dump` sem schemas proprietários do Supabase) como `postgres/migrations/20261203000000_baseline_public.sql` e extrair RPCs/policies atuais para `postgres/rpcs/` e `postgres/rls/` (mantendo `supabase/migrations/` arquivada como histórico até a virada).
- [ ] Garantir `FORCE ROW LEVEL SECURITY` ou ownership separado do `educlick_app` em todas as tabelas do `public`.

### Fase 1 — Autenticação Própria + JWT no Nitro
- [ ] Instalar driver Postgres (`pg` ou `postgres`) e biblioteca JWT/crypto (`jose` + hash de senha `argon2` ou `scrypt` nativo do Node).
- [ ] Implementar emissão/validação de JWT (cookie `HttpOnly`, `Secure`, `SameSite=Lax` para Nuxt web + suporte a header `Authorization: Bearer <token>` para clientes externos como futuro app Tauri).
- [ ] Implementar endpoints próprios no Nitro:
  - `POST /api/auth/login` (valida email/senha em `auth.users`, carrega claims equivalentes a `jwt_custom_claims`, gera JWT + refresh token);
  - `POST /api/auth/logout`;
  - `POST /api/auth/refresh`;
  - `POST /api/auth/recuperar-senha` e `POST /api/auth/trocar-senha` (fluxo de token com expiração);
  - Migrar rotas existentes em `front_end/server/api/auth/` (`cadastro.post.ts`, `criar-conta.post.ts`, `enviar-codigo.post.ts`, `verificar-email.get.ts`, `vincular-conta.post.ts`) para não dependerem de `supabase.auth.*`.

### Fase 2 — Camada `server/utils/db.ts` e Migração dos BFFs
- [ ] Criar `front_end/server/utils/db.ts` com:
  - `requireSessionUser(event)` (substitui `serverSupabaseUser(event)`);
  - `withDbContext(event, callback)` (abre transação, injeta `request.jwt.claims` + `SET LOCAL ROLE`, garante `COMMIT`/`ROLLBACK` e liberação da conexão);
  - helper `callRpc(tx, nomeRpc, params)` preservando contrato de retorno e tratamento de erro esperado pelos BFFs.
- [ ] Atualizar `front_end/server/utils/authenticatedEntity.ts` e `front_end/server/utils/publicCatalogEntity.ts` para usar `db.ts`.
- [ ] Migrar os 29 endpoints/utils que ainda usam `.from(...)` direto para RPCs ou queries SQL parametrizadas dentro de `withDbContext`.
- [ ] Migrar os demais BFFs em `front_end/server/api/` (102 arquivos com `#supabase/server`), em lotes por domínio vertical (`me.ts`, `auth/*`, `r2/*`, `academico_oferta/*`, `formularios/*`, `processos/*`, `matriculas/*`, `docentes/*`, `comercial/*`, `minhas_atividades/*`, `programacao_atividades/*`, `public/*`).
- [ ] Auditar/remover ou blindar `front_end/server/api/debug.ts` (eliminação de `serverSupabaseServiceRole`).

### Fase 3 — Migração das Edge Functions + Blob Storage & Bunny.net Pluggável
- [ ] Substituir chamadas `client.functions.invoke("hash_app")` em `front_end/server/api/me.ts` e `front_end/server/api/refresh-hash.ts` por utilitário server-side local (`front_end/server/utils/bunnyHash.ts`).
- [ ] Migrar `supabase/functions/stripe-webhook/index.ts` para `front_end/server/api/webhooks/stripe.post.ts` (validando assinatura Stripe com `readRawBody(event, false)` e executando atualização de `com_pedido` + RPC `aca_criar_matricula` no Postgres monolítico com role técnica controlada).
- [ ] Definir driver de storage da VPS (`S3 local` com Garage/MinIO ou `Disco local + Nginx X-Accel-Redirect`) via `server/utils/mediaStorage.ts`, garantindo streaming `Range 206` e upload sem buffer total em RAM.
- [ ] Implementar suporte opcional **BYO Bunny.net por entidade**: tela de configuração da entidade (chaves criptografadas no banco), endpoint de criação/upload de vídeo no Bunny Stream e geração de URL/embed assinado no BFF.

### Fase 4 — Limpeza do Front-end, Dependências e Tipagem
- [ ] Criar composable `useSession()` / integrar na store `front_end/stores/app.ts` substituindo `useSupabaseUser()` e `useSupabaseClient().auth.signOut()`.
- [ ] Atualizar os 10 arquivos em `front_end/app/` que ainda usam `useSupabaseClient` / `useSupabaseUser` (`login.vue`, `cadastro.vue`, `recuperar_senha.vue`, `trocar_senha.vue`, `index.vue`, `oferta.vue`, `trabalhe-conosco.vue`, `inscricao-edital/[id].vue`, `cadastro-docente/[token].vue`, `useCheckout.ts`).
- [ ] Remover `@nuxtjs/supabase` de `front_end/nuxt.config.ts` e `front_end/package.json`; atualizar script `db:type` no `package.json` raiz para introspecção direta do PostgreSQL monolítico (ex.: `kysely-codegen` / `pg-to-ts` ou script próprio gerando `front_end/app/types/database.types.ts`).
- [ ] Remover variáveis exclusivas do Supabase dos `.env` de produção após janela de transição.

### Fase 5 — Validação e Habilitação de Recursos Monolíticos
- [ ] Executar matriz de testes allow/deny de RLS garantindo que:
  - usuário sem sessão cai na role `anon` e não acessa dados protegidos;
  - usuário autenticado só acessa sua entidade e registros autorizados via `auth.uid()` / `auth.jwt()`;
  - duas requisições concorrentes no pool não misturam contexto de `request.jwt.claims`.
- [ ] Validar streaming `206 Partial Content` no driver de Blob Storage local e reprodução assinada em conta Bunny.net acoplada.
- [ ] Rodar `npm --prefix front_end run typecheck`, `build` e bateria E2E Playwright (`test:e2e`).
- [ ] Configurar deploy do Nuxt/Nitro como servidor Node persistente junto do Postgres monolítico (habilitando SSE/WebSockets + `LISTEN/NOTIFY` para módulos ao vivo como o de Eventos).

---

## 6. Riscos e Mitigações

| Risco | Mitigação |
|---|---|
| Pool `pg` vazar contexto de usuário entre requisições | Encapsular todo acesso em `withDbContext` com transação explícita + `set_config(..., true)` + `SET LOCAL ROLE` e `try/finally` liberando o client apenas após `COMMIT`/`ROLLBACK` |
| RLS não disparar por privilégio do usuário de conexão | Garantir em teste automatizado que `SELECT current_user, rolbypassrls, rolsuper FROM pg_roles` na conexão da app tenha `rolbypassrls = false` e `rolsuper = false`, e aplicar `FORCE ROW LEVEL SECURITY` |
| *Overload* acidental ao reaplicar arquivos de `postgres/rpcs/` | Padronizar `DROP FUNCTION IF EXISTS` antes do `CREATE OR REPLACE` quando houver mudança de parâmetros (ou registrar alterações de assinatura em `migrations/`) |
| Perda de dados ou mídias na VPS | Volume persistente montado fora do container (`pgdata` + `blob_storage`) com `pg_dump` diário e sync/backup externo |
| Exposição de credenciais Bunny.net da entidade | Armazenar `api_key` e `token_auth_key` criptografados (AES-256-GCM com chave no `.env` do Nitro) e nunca retornar chaves privadas ao cliente |
| Quebra de autenticação de usuários legados na virada | Importar `encrypted_password` do Supabase (`bcrypt` `$2a$`/`$2b$`) ou prever fallback de migração transparente de hash no primeiro login |
| Assinatura de webhook Stripe falhar no Nitro | Usar `readRawBody(event, false)` exatamente sobre o payload bruto antes de chamar `stripe.webhooks.constructEvent` |

---

## 7. Critérios de Conclusão

- Pasta `postgres/` ativa e versionada (`init/`, `migrations/`, `rpcs/`, `rls/`, `seeds/`) com dados persistindo em volume dedicado e backups configurados.
- Zero imports de `#supabase/server`, `@nuxtjs/supabase`, `useSupabaseClient` ou `useSupabaseUser` no projeto.
- Todas as RPCs `SECURITY INVOKER` e policies RLS operando sobre o shim `auth.*` no PostgreSQL monolítico.
- Blob Storage local na VPS funcionando com streaming `Range 206` e driver opcional de Bunny.net acoplável por entidade operacional.
- `hash_app` e `stripe-webhook` rodando integralmente dentro de `front_end/server/`.
- `typecheck`, build de produção e suíte E2E aprovados em ambiente monolítico.
