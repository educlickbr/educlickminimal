# Mapa de revisão e aplicação — Lote 1

**Data:** 2026-11-27  
**Status:** drafts incompatíveis neutralizados localmente em 2026-11-30; nenhuma alteração remota foi aplicada.

## 1. Objetivo

Este documento consolida o que será corrigido antes de aplicar as migrations do Lote 1 em uma única execução. O critério é preservar o banco compartilhado por EduClick, CRM e financeiro, sem alterar contratos legados por inferência.

Aplicar tudo em uma execução só será permitido depois que os drafts incompatíveis forem corrigidos ou retirados do caminho de aplicação. O comando não deve aplicar, por acidente, uma versão intermediária quebrada.

Os três drafts incompatíveis foram neutralizados com `SELECT 1`, preservando os nomes/versões na sequência local. As implementações aditivas corrigidas de 25/11 continuam executáveis.

## 2. Fotografia remota usada como referência

Consulta MCP read-only realizada em 2026-11-27.

| Função | Estado remoto atual | Observação |
|---|---|---|
| `app_resolver_entidade_por_dominio(text)` | `SECURITY DEFINER`, `search_path=public`, ACL `PUBLIC` + `service_role` | Contrato expandido com entidade, branding e `produtos[]`; não inclui `success: true` no sucesso. |
| `app_resolver_entidade_por_id(uuid)` | `SECURITY DEFINER`, `search_path=public`, ACL `PUBLIC` + `anon` + `authenticated` + `service_role` | Contrato expandido; também é usado no endpoint público/fallback de desenvolvimento. |
| `app_get_minha_sessao(uuid)` | `SECURITY INVOKER`, `search_path` não fixado, ACL `PUBLIC` + `anon` + `authenticated` + `service_role` | Sessão/permissões; a RPC já é `INVOKER`. |
| `nxt_get_user_session_v1(uuid)` | `SECURITY INVOKER`, `search_path` não fixado, ACL `PUBLIC` + `anon` + `authenticated` + `service_role` | Contrato legado de usuário, entidades e produtos. |
| `aca_get_contexto_por_url(text)` | `SECURITY INVOKER`, ACL `PUBLIC` + `anon` + `authenticated` + `service_role` | Contrato compartilhado de contexto entidade × produto; não pertence ao lote de alteração automática. |
| `app_resolver_entidade_por_dominio_auth(text)` | ausente | Deve ser criada aditivamente. |
| `app_resolver_entidade_por_id_auth(uuid)` | ausente | Deve ser criada aditivamente. |
| `nxt_get_user_session_v2(uuid)` | ausente | Deve ser criada aditivamente. |

### Assinaturas dos lotes de grants

As 139 assinaturas referenciadas pelos lotes LMS, Financeiro e Acadêmico/ACD foram comparadas por identidade PostgreSQL e existem no catálogo remoto. Não foram encontrados, nessa comparação, nomes ou overloads inexistentes.

Isso confirma a existência da função, mas não confirma que retirar `anon`/`service_role` seja compatível com todos os consumidores externos.

## 3. Migrations que não correspondem ao contrato remoto

### 3.1 `20261124100000_lote1_branding_resolvers_grants.sql`

**Problema:** usa `CREATE OR REPLACE` nos resolvers legados e reduz o retorno remoto expandido para um objeto mínimo.

**Risco:** quebra consumidores que leem `tipo`, `dominios`, `rota_inicial` ou `produtos[]`. Também restringe os grants para `anon`, sem evidência de que CRM/financeiro não utilizem essas funções.

**Correção no mapa:** não substituir o corpo dos resolvers legados neste lote. Preservar assinatura, retorno e comportamento. O contrato público mínimo deve ser obtido pelo endpoint BFF ou por uma RPC nova/versionada.

### 3.2 `20261124100100_lote1_sessao_authenticated.sql`

**Problema:** altera o comportamento da `nxt_get_user_session_v1` para exigir `auth.uid()` e revoga `PUBLIC`, `anon` e `service_role`.

**Risco:** o formato principal do JSON é compatível, mas a autorização de execução e a semântica para callers não autenticados mudam. `app_get_minha_sessao` já é `INVOKER`, então seu `ALTER` não corrige o corpo nem aumenta a segurança por si só; apenas altera ACL.

**Correção no mapa:** manter a `v1` legada intacta e usar `nxt_get_user_session_v2` para o BFF do EduClick. A redução de ACL de `app_get_minha_sessao` e `v1` só entra depois de confirmar callers externos.

### 3.3 `20261124100200_lote1_split_public_auth_resolvers.sql`

**Problema:** mistura três coisas no mesmo arquivo: ACL dos resolvers legados, hardening de `search_path` e criação dos resolvers autenticados.

**Risco:** as funções `_auth` dessa versão não retornam `success: true` no caminho de sucesso, mas o BFF autenticado exige esse marcador. Além disso, o arquivo depende do contrato reduzido criado pela migration anterior.

**Correção no mapa:** substituir pelas migrations aditivas corrigidas:

- `20261125100000_lote1_hardening_search_path_compat.sql`;
- `20261125110000_lote1_resolvers_auth_aditivo.sql`;
- `20261125120000_lote1_session_v2_aditivo.sql`.

Os resolvers legados não devem ser reescritos nesse bloco.

## 4. Migrations compatíveis, mas condicionadas a testes

### `20261125100000_lote1_hardening_search_path_compat.sql`

Altera somente `search_path` de 19 funções remotas existentes. Não muda corpo, retorno, `SECURITY`, assinatura ou ACL. É o patch mecânico do lote.

### `20261125110000_lote1_resolvers_auth_aditivo.sql`

Cria duas funções novas, `SECURITY INVOKER`, com `success: true`, `search_path` fixado e execução somente para `authenticated`. Exige segunda revisão de contrato porque introduz RPCs novas.

### `20261125120000_lote1_session_v2_aditivo.sql`

Cria a sessão `v2`, mantém a identidade de negócio em `user_expandido.id` e valida `auth.uid()` somente como resolução da conta autenticada. Exige segunda revisão de contrato e teste com usuário real.

### Lotes LMS, Financeiro e Acadêmico/ACD

Alteram somente privilégios `EXECUTE`, sem recriar funções. São candidatos a aplicação depois que forem confirmados:

- callers locais e externos;
- RLS e helpers para cada operação;
- fluxos de webhook e máquina;
- regressão de anon, authenticated e service role.

O Financeiro permanece o ponto mais sensível, porque o caller do sistema financeiro não está neste workspace.

## 5. Resultado esperado após a correção

1. Resolvers legados continuam com o retorno expandido atual.
2. Branding público continua funcionando sem login.
3. Fluxos autenticados do EduClick usam somente os resolvers `_auth` e a sessão `v2`.
4. RPCs de dados de usuário não dependem de `service_role` no BFF.
5. `user_expandido.id` continua sendo a identidade de negócio.
6. As 19 funções escolhidas recebem `search_path=public, pg_temp`.
7. Os grants são reduzidos somente onde o caller e a RLS foram validados.
8. Nenhuma assinatura, overload ou retorno legado é removido.

## 6. Verificações antes da aplicação única

- `supabase db push --dry-run` deve listar somente migrations aprovadas.
- Nenhuma das versões antigas incompatíveis pode continuar no caminho executável.
- As assinaturas legadas devem continuar presentes.
- Os três nomes aditivos devem aparecer como ausentes antes e presentes depois.
- O retorno dos resolvers legados deve ser comparado antes/depois.
- O BFF `/api/me` deve funcionar com usuário autenticado.
- Usuário sem `user_expandido` deve falhar sem exposição de dados.
- `p_auth_id` divergente deve retornar não autorizado na sessão v2.
- Usuário sem vínculo de entidade não deve receber produtos dessa entidade.
- Domínios `educlick.com.br` e `ensi.educlick.com.br` devem manter seus contextos atuais.
- Chamadas públicas de branding devem continuar funcionando.

## 7. Decisão de aplicação

Este mapa ainda não autoriza o push. Ele define a ordem segura:

1. corrigir/neutralizar os três drafts incompatíveis — **feito localmente em 2026-11-30**;
2. manter as migrations corrigidas no diretório executável;
3. revisar o SQL final completo;
4. executar dry-run;
5. aplicar tudo em uma única execução;
6. executar as verificações pós-aplicação;
7. só depois fazer commit e push do código/documentação.

## 8. Validação do CLI

O primeiro teste usou `SUPABASE_SPED_ACCESS_TOKEN`, que pertence a outro projeto, e falhou com `403` ao inicializar a login role.

O teste corrigido usou:

```text
SUPABASE_EDK_ACCESS_TOKEN
```

Resultado do `supabase db push --dry-run --linked --yes` em 2026-11-30:

- projeto identificado corretamente: `uipgyvlmcvvvadguyjsa`;
- login role inicializada;
- nove migrations locais listadas;
- nenhum erro SQL no dry-run;
- nenhuma alteração remota aplicada.

O problema era o token de outro projeto, não a configuração do projeto `sup_edk` nem o SQL das migrations.
