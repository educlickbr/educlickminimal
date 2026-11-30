# Revisão do microbloco — resolvers autenticados aditivos

**Data:** 2026-11-25
**Última revisão:** 2026-11-27
**Status:** draft local corrigido, aguardando nova revisão. Não aplicado no Supabase.
**Migration:** [`20261125110000_lote1_resolvers_auth_aditivo.sql`](../../../../supabase/migrations/20261125110000_lote1_resolvers_auth_aditivo.sql)

## 1. Escopo

Foi criada uma migration posterior ao lote `20261125100000` para os dois nomes novos já referenciados pelo BFF:

- `public.app_resolver_entidade_por_dominio_auth(text)`;
- `public.app_resolver_entidade_por_id_auth(uuid)`.

A migration não contém nenhuma referência aos resolvers legados sem o sufixo `_auth`. Também não altera RLS, policies, `user_expandido.id`, identidade, grants ou comportamento de outras RPCs.

Como a migration local `20261124100200` já contém drafts desses dois nomes, foi usado `CREATE OR REPLACE FUNCTION` somente para essas funções novas. Isso permite que a sequência local seja executada sem colisão e não representa alteração de função legada.

## 2. Caller e contrato BFF

### `app_resolver_entidade_por_dominio_auth(text)`

- Caller em `front_end/server/api/entidade/dominio.get.ts`, quando existe sessão.
- Caller em `front_end/server/api/me.ts`, na resolução da entidade ativa pelo host.
- Parâmetro: `p_dominio text`.
- Retorno: `jsonb`.
- Retorno de sucesso preservado:
  - `success: true`;
  - `id`;
  - `nome` e `nome_entidade`;
  - `tipo`;
  - `url`;
  - `dominios`;
  - `rota_inicial`;
  - `tema`;
  - `branding`;
  - `produtos[]`, com `id`, `nome`, `slug`, `url_acesso` e `ativo`.
- Retorno de falha preservado: `{ success: false, message: ... }`.

### `app_resolver_entidade_por_id_auth(uuid)`

- Caller em `front_end/server/api/entidade/dominio.get.ts`, quando existe sessão e chega `?id=`, `?id_entidade=` ou `?id_empresa=`.
- Caller em `front_end/server/api/me.ts`, no fallback de desenvolvimento.
- Parâmetro: `p_id uuid`.
- Retorno: mesmo contrato JSON do resolver por domínio, incluindo `produtos[]`.
- Retorno de sucesso: `{ success: true, id, nome, nome_entidade, tipo, url, dominios, rota_inicial, tema, branding, produtos[] }`.
- Retorno de falha preservado: `{ success: false, message: 'Entidade não encontrada' }`.

O endpoint `dominio.get.ts` continua serializando apenas branding mínimo na resposta HTTP. O endpoint `/api/me` usa `produtos[]` para o gate local de produto.

### Correção de compatibilidade com o BFF

Na revisão do item 2 foi identificado que `front_end/server/api/me.ts:17-24` só aceita o resolver por domínio quando `resolved.success === true`. Os dois objetos de sucesso desta migration retornavam os campos da entidade, mas não incluíam esse marcador.

Correção aplicada somente nesta migration local:

- `app_resolver_entidade_por_dominio_auth` agora inicia o JSON de sucesso com `'success', true`;
- `app_resolver_entidade_por_id_auth` agora inicia o JSON de sucesso com `'success', true`;
- todos os campos existentes, inclusive `produtos[]`, foram preservados;
- os retornos de falha continuam `{ success: false, message: ... }`;
- não houve alteração de nomes, assinaturas, `SECURITY INVOKER`, `search_path`, ACLs ou resolvers legados.

Com isso, o contrato real dos dois resolvers `_auth` fica coerente com o caller autenticado do `/api/me`, sem implementar o gate do item 2.

## 3. Segurança da migration

As duas funções são declaradas como:

- `SECURITY INVOKER`;
- `SET search_path = public, pg_temp`;
- tabelas explicitamente qualificadas como `public.user_entidades`, `public.entidade_produto` e `public.produto`;
- funções de JSON e conversão qualificadas em `pg_catalog`;
- tipos de assinatura/retorno qualificados em `pg_catalog`.

O SQL não usa `SECURITY DEFINER`, não cria exceção para `anon` e não usa `service_role`.

ACL das funções novas:

- `REVOKE ALL` somente de `PUBLIC`, `anon` e `service_role` nas duas funções `_auth`;
- `GRANT EXECUTE` somente para `authenticated`;
- nenhuma ACL de `app_resolver_entidade_por_dominio(text)` ou `app_resolver_entidade_por_id(uuid)` é tocada.

## 4. Dependências RLS

O comportamento depende do contexto do chamador porque as funções são `INVOKER`.

### `public.user_entidades`

O artefato 13 registra RLS habilitada e policy de leitura ampla para `anon`/`authenticated`. A função não amplia esse acesso e não altera a policy. A resolução por domínio/ID pode encontrar uma entidade visível pela policy atual.

### `public.entidade_produto`

O artefato 13 registra leitura condicionada ao vínculo do usuário com a entidade, resolvido por `user_entidade_user` e `user_expandido.id_user = auth.uid()`. Portanto, um usuário autenticado pode receber branding da entidade conforme `user_entidades`, mas `produtos[]` deve ser filtrado pela RLS da relação de produtos.

### `public.produto`

O artefato 13 registra leitura para o papel `authenticated`. A função não bypassa essa policy.

### Identidade canônica

As funções não consultam nem alteram `user_expandido`. Não substituem `user_expandido.id` por `auth.users.id` e não introduzem nenhuma regra nova de identidade. O escopo é apenas resolução de entidade e catálogo de produtos sob RLS.

## 5. Compatibilidade e riscos

### Compatibilidades preservadas

- nomes novos e assinaturas preservados;
- contrato JSON do BFF preservado;
- `produtos[]` preservado;
- `SECURITY INVOKER` mantido;
- nenhum resolver legado reescrito;
- nenhum overload antigo alterado;
- nenhuma policy, tabela ou helper alterado;
- nenhuma mudança no gate, roteamento ou frontend.

### Riscos pendentes

1. A policy atual de `user_entidades` pode permitir branding de uma entidade que não pertence ao usuário. Isso já era parte do comportamento documentado do fallback de desenvolvimento; este microbloco não o amplia nem o corrige.
2. `produtos[]` depende de duas RLS consecutivas. Se `entidade_produto` ou `produto` não permitirem leitura no contexto real da sessão, o BFF receberá lista vazia e o gate poderá retornar `sem_acesso`.
3. Não foi executado smoke test remoto para `educlick.com.br`, `ava.educlick.com.br`, localhost ou fallback por ID.
4. A existência e o `proconfig` remotos das duas funções não foram confirmados nesta etapa.
5. Como o banco é compartilhado, a aplicação ainda depende da revisão read-only e da confirmação de que nenhum consumidor externo usa esses nomes novos com expectativa diferente.
6. Antes de qualquer `db push`, a consulta read-only deve confirmar que as duas assinaturas `_auth` estão ausentes ou correspondem exatamente ao contrato deste draft. Se já existir definição externa divergente, não usar `CREATE OR REPLACE` nem aplicar esta migration sem nova revisão.

## 6. Evidências locais

- Lógica-base: `supabase/migrations/20261124100200_lote1_split_public_auth_resolvers.sql`.
- Caller de domínio/ID: `front_end/server/api/entidade/dominio.get.ts`.
- Caller de sessão/gate: `front_end/server/api/me.ts`.
- Contratos de tipos: `front_end/app/types/database.types.ts`.
- Evidência de RLS: `documentacao/planos/a_fazer/multientidade-permissoes-pontos-1-2/13-evidencias-rls-remotas-20261123.md`.
- Inventário ACL/callers: artefatos 10 e 11.

## 7. Validações executadas

- conferência das duas assinaturas contra os callers BFF;
- conferência do retorno usado pelo BFF, incluindo `produtos[]`;
- conferência de `success: true` nos dois objetos de sucesso, exigido por `front_end/server/api/me.ts`;
- conferência de que a migration não contém os nomes dos resolvers legados;
- conferência de `SECURITY INVOKER` e `search_path = public, pg_temp` nas duas funções;
- conferência de que somente as novas funções recebem `REVOKE`/`GRANT`;
- `git diff --check`: aprovado;
- nenhum smoke test remoto;
- nenhum acesso ou escrita remota;
- nenhum commit ou push;
- README não foi alterado nesta tarefa.

## 8. Próximo passo após revisão

1. Revisar o SQL e este relatório localmente.
2. Executar `git diff --check`.
3. Fazer consulta read-only remota para confirmar que as duas assinaturas `_auth` estão ausentes ou correspondem exatamente a este draft, além de consultar `proconfig`, ACL e policies efetivas.
4. Testar localmente os casos de entidade membro, entidade não vinculada, produto ativo, produto bloqueado, `anon` e `service_role`.
5. Só depois decidir se a migration pode ser aplicada no banco compartilhado.
