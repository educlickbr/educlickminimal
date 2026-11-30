# Multientidade e permissões — pontos 1 e 2

## Status

**Status:** guards de sessão do LMS aplicados apenas localmente e revisados; migrations LMS, Financeiro e Acadêmico/ACD continuam drafts bloqueados. O Lote 2 de identidade/onboarding permanece bloqueado por contratos ainda não fechados. Nenhum lote foi aplicado no Supabase. Não houve commit/push.

As três migrations SQL do Lote 1 foram criadas localmente. Nenhuma migration foi aplicada remotamente, e não houve operação mutante no Supabase, commit ou push.

Nesta rodada foi feita uma varredura local das migrations/callers e uma consulta MCP somente leitura ao catálogo remoto. O `proacl` e a efetividade dos papéis estão registrados no artefato 10; isso ainda não autoriza qualquer migration.

Os drafts de ACL preparados nesta etapa são: LMS com 34 assinaturas e 2 suspensas por falta de caller; Financeiro com 17 assinaturas catalogadas e 0 aprovadas por falta de caller runtime; Acadêmico/ACD com 88 assinaturas de trabalho, com funções sem caller, definição local ou evidência de RLS mantidas pendentes. Todos continuam bloqueados até fechar callers, RLS/helpers e testes allow/deny.

No LMS, os 31 endpoints BFF agora exigem sessão localmente, mas ainda não estão autorizados a retirar `anon`: identidade, entidade, matrícula, helpers transitivos e RLS continuam em fechamento.

## Escopo

Este pacote trata somente:

1. resolução pública de domínio/branding e RPCs de sessão;
2. remoção/restrição de `service_role` e revisão de `SECURITY DEFINER` em RPCs que lidam com identidade, entidades ou dados de usuários.

Ficam fora deste pacote os pontos 3–6 do plano: gate de produto, roteamento, constante legada de roles, menu, tema/front-end e demais mudanças funcionais.

## Artefatos

- [`01-inventario-estado-atual.md`](./01-inventario-estado-atual.md) — evidências locais e remotas, chamadas e riscos.
- [`02-matriz-rpcs-roles-grants-rls.md`](./02-matriz-rpcs-roles-grants-rls.md) — matriz de funções, papéis, grants e políticas relevantes.
- [`03-proposta-de-solucao.md`](./03-proposta-de-solucao.md) — proposta técnica, decisões pendentes e critérios de segurança.
- [`04-migrations-previstas.md`](./04-migrations-previstas.md) — registro das três migrations locais do Lote 1 e planejamento das próximas etapas.
- [`05-inventario-rpcs-identidade.md`](./05-inventario-rpcs-identidade.md) — inventário função a função de sessão, domínio, onboarding e pré-login.
- [`06-inventario-rpcs-academico-acd.md`](./06-inventario-rpcs-academico-acd.md) — inventário função a função de Acadêmico/ACD.
- [`07-inventario-rpcs-lms.md`](./07-inventario-rpcs-lms.md) — inventário função a função de LMS.
- [`08-inventario-rpcs-comercial-formularios.md`](./08-inventario-rpcs-comercial-formularios.md) — inventário função a função de Comercial/Formulários.
- [`09-inventario-rpcs-financeiro.md`](./09-inventario-rpcs-financeiro.md) — inventário função a função de Financeiro/categorias.
- [`10-inventario-acl-remoto-20261122.md`](./10-inventario-acl-remoto-20261122.md) — fotografia remota completa de `pg_proc`/ACL e efetividade dos papéis.
- [`11-correspondencia-assinaturas-callers.md`](./11-correspondencia-assinaturas-callers.md) — correspondência OID/assinatura remota versus migrations locais e callers runtime, excluindo `database.types.ts`.
- [`12-matriz-rls-helpers-excecoes.md`](./12-matriz-rls-helpers-excecoes.md) — viabilidade de `INVOKER`, policies/helpers, identidade por `auth.uid()` e exceções individualizadas.
- [`13-evidencias-rls-remotas-20261123.md`](./13-evidencias-rls-remotas-20261123.md) — fotografia read-only das policies/RLS das tabelas críticas.
- [`14-proposta-lote-2-identidade-onboarding.md`](./14-proposta-lote-2-identidade-onboarding.md) — proposta documental resumida para identidade, onboarding e exceções pré-login.
- [`15-registro-lote-lms.md`](./15-registro-lote-lms.md) — registro do lote local de privilégios LMS para revisão.
- [`16-registro-lote-financeiro.md`](./16-registro-lote-financeiro.md) — registro financeiro; todas as 17 assinaturas permanecem draft não aprovado por falta de caller runtime.
- [`17-registro-lote-academico.md`](./17-registro-lote-academico.md) — registro Acadêmico/ACD; 88 pares de trabalho e pendências explícitas de caller/RLS/helpers.
- [`18-reconciliacao-lote-2-identidade-onboarding.md`](./18-reconciliacao-lote-2-identidade-onboarding.md) — reconciliação local do Lote 2; nenhuma migration criada porque nenhuma operação satisfez as pré-condições de `INVOKER`/`authenticated`.
- [`19-triagem-rpcs-sem-caller.md`](./19-triagem-rpcs-sem-caller.md) — triagem das 27 assinaturas sem caller runtime local.
- [`20-matriz-fechamento-lms.md`](./20-matriz-fechamento-lms.md) — matriz de callers, sessão, RLS/helpers e testes das 34 assinaturas LMS draft.
- [`21-adendo-matriz-lms-dependencia-e-guards.md`](./21-adendo-matriz-lms-dependencia-e-guards.md) — quinto helper transitivo e lista dos 31 endpoints que precisavam de guard.
- [`22-plano-derivacao-identidade-lms.md`](./22-plano-derivacao-identidade-lms.md) — plano para derivar usuário, autoria, matrícula e entidade com segurança.
- [`23-inventario-higiene-rpcs-compatibilidade.md`](./23-inventario-higiene-rpcs-compatibilidade.md) — inventário das 45 RPCs `SECURITY DEFINER`, `search_path`, grants, overloads e compatibilidade com o banco compartilhado.
- [`24-revisao-lote-1-hardening-search-path.md`](./24-revisao-lote-1-hardening-search-path.md) — revisão do primeiro lote local com 19 ajustes de `search_path`, sem alteração de ACL, contrato ou `SECURITY`.
- [`25-revisao-resolvers-auth-aditivo.md`](./25-revisao-resolvers-auth-aditivo.md) — revisão do microbloco aditivo dos dois resolvers autenticados usados pelo BFF.
- [`26-revisao-session-v2.md`](./26-revisao-session-v2.md) — revisão da sessão autenticada versionada, mantendo `nxt_get_user_session_v1` intacta.
- [`27-inventario-gate-produto.md`](./27-inventario-gate-produto.md) — inventário do gate por domínio, produtos, fallback de entidade e matriz de regressão.
- [`28-reconciliacao-remota-item1-2.md`](./28-reconciliacao-remota-item1-2.md) — reconciliação read-only entre os drafts locais e o catálogo, RPCs, RLS, domínios e produtos remotos.
- [`29-mapa-revisao-aplicacao-lote1.md`](./29-mapa-revisao-aplicacao-lote1.md) — mapa local das divergências entre migrations, contratos remotos e correções necessárias antes da aplicação única.
- [`../_referencia/01-rpcs-candidatas-a-remocao.md`](../_referencia/01-rpcs-candidatas-a-remocao.md) — tarefa futura com as RPCs sem caller local evidenciado que podem ser deprecadas/removidas após confirmar consumidores externos.

## Regra de avanço

O agente principal deve revisar as migrations locais e aprová-las explicitamente antes de qualquer aplicação remota. As migrations não serão aplicadas automaticamente, não haverá commit/push nesta etapa e nenhum `execute_sql` de escrita será usado. Cada domínio será revisado separadamente; onboarding permanece fora desta atualização.

No item 1, o inventário foi revisado no artefato 23, o lote de hardening foi revisado no artefato 24, o microbloco de resolvers autenticados foi revisado e corrigido no artefato 25 e a sessão versionada foi revisada no artefato 26. As migrations `20261125100000_lote1_hardening_search_path_compat.sql`, `20261125110000_lote1_resolvers_auth_aditivo.sql` e `20261125120000_lote1_session_v2_aditivo.sql` estão prontas apenas como drafts locais. A primeira contém 19 ajustes de `search_path`; a segunda cria apenas os dois nomes novos `_auth`, com `success: true`, `SECURITY INVOKER` e `authenticated`; a terceira cria a sessão v2 `INVOKER` e migra somente o BFF do EduClick, mantendo a v1 intacta. A aplicação continua condicionada à consulta remota read-only de `proconfig`/existência, confirmação de consumidores externos e smoke tests, com publicação coordenada da função e do caller. As três migrations anteriores do Lote 1 continuam não aprovadas para aplicação porque alteram contratos/ACLs compartilhados.

O item 2 foi inventariado no artefato 27. A implementação está bloqueada até confirmar remotamente o mapeamento de domínio para produto, especialmente para `educlick.com.br` e `ava.educlick.com.br`; não será usado o primeiro produto ativo nem a primeira entidade como substituto silencioso.

O acesso MCP read-only foi confirmado em 2026-11-27. A reconciliação remota do artefato 28 confirmou que os drafts locais de 24/25 de novembro ainda não foram aplicados, que `educlick_modelo → academico` é o único vínculo ativo comprovado e que `ava.educlick.com.br` não está cadastrado. Nenhuma alteração remota foi autorizada.

**Resultado desta rodada:** a triagem de callers foi concluída, a correspondência LMS foi corrigida e os 31 guards de sessão foram aplicados localmente. Os registros LMS, Financeiro e Acadêmico/ACD permanecem drafts bloqueados, sem aplicação remota. O Lote 2 foi reconciliado no artefato 18 e não recebeu SQL porque os contratos de identidade, pré-login, convite e admin-da-entidade ainda não estão fechados. Não houve SQL remoto, commit ou push.

