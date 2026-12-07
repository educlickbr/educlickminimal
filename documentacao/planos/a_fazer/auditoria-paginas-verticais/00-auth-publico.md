# Auditoria vertical — autenticação pública

**Data:** 2026-12-04  
**Escopo:** `/auth/cadastro`, `/auth/recuperar_senha` e `/auth/trocar_senha`.  
**Estado:** implementação local e smoke E2E público concluídos; migration e fluxo real ainda pendentes de aplicação/conferência.

## Contrato fechado

- A página continua sendo orquestradora de formulário, feedback, tema e navegação.
- Auth, validação de senha, recuperação PKCE e onboarding ficam em composables.
- O BFF `/api/auth/cadastro` exige sessão `authenticated`.
- O BFF não aceita `auth_id`, e-mail, papel ou entidade como autoridade do corpo.
- `auth.uid()` é derivado no banco.
- A entidade é resolvida pelo host da requisição através do resolver público mínimo.
- `auth_onboard_self_identity` é `SECURITY INVOKER` e só cria a própria identidade/papel candidato.
- `auth_onboard_self_entity(text)` é a única exceção `SECURITY DEFINER`: deriva o próprio usuário, resolve o domínio dentro do banco e permite apenas o primeiro vínculo de candidato. Não recebe `anon`, `PUBLIC` ou `service_role`.
- O fluxo de confirmação de e-mail conclui o onboarding no primeiro login usando metadados não sensíveis (`nome`, `sobrenome`, marcador de fluxo).
- Recuperação preserva `redirectTo = origin + /auth/trocar_senha`, troca PKCE, listener de `PASSWORD_RECOVERY`/`SIGNED_IN` e bloqueio sem sessão.

## Arquivos locais

- `front_end/app/composables/auth/usePublicSignup.ts`
- `front_end/app/composables/auth/usePasswordRecovery.ts`
- `front_end/app/pages/auth/cadastro.vue`
- `front_end/app/pages/auth/login.vue` — conclusão do cadastro confirmado no primeiro login
- `front_end/app/pages/auth/recuperar_senha.vue`
- `front_end/app/pages/auth/trocar_senha.vue`
- `front_end/server/api/auth/cadastro.post.ts`
- `supabase/migrations/20261204100000_auth_self_onboarding.sql`
- `front_end/tests/e2e/auth.public.smoke.spec.ts`
- `front_end/playwright.config.ts`

## Evidências já obtidas

- `npm --prefix front_end run typecheck`: passou.
- `git diff --check`: passou.
- Consulta remota somente leitura confirmou que `user_entidade_user` permite INSERT apenas a admin, justificando a exceção estreita enquanto a policy não for redesenhada.
- Consulta remota confirmou que o resolver público de domínio executa para `anon` e `authenticated` e retorna o mínimo de branding/produtos.

## Pendências de validação

- [ ] Aplicar a migration local no banco remoto.
- [ ] Conferir as assinaturas/ACLs remotas após a aplicação.
- [x] Rodar `auth-public` no Playwright com o servidor local configurado — 4/4 passaram.
- [ ] Testar manualmente cadastro em `educlick.com.br` e `ensi.educlick.com.br`.
- [ ] Testar confirmação de e-mail e primeiro login, sem reutilizar conta real indevidamente.
- [ ] Testar recuperação e troca de senha com link real.
- [ ] Só depois considerar o bloco fechado e mover o relatório para `realizados`.

