# Reconciliação remota — itens 1 e 2

**Data:** 2026-11-27  
**Escopo:** reconciliar os drafts locais de higiene de RPCs e do gate de produto com o estado remoto observado por consultas read-only.  
**Status:** relatório documental para revisão. Nenhum SQL de escrita foi executado.

## 1. Limites e fonte da evidência

As constatações remotas deste relatório vêm exclusivamente de consultas read-only executadas pelo MCP Supabase conectado ao projeto. O contexto remoto respondeu:

- `current_user`: `supabase_read_only_user`;
- PostgreSQL: `17.4`;
- lista remota de migrations encerrada em `20261006120000` (`auth_cadastro_rpc`);
- as migrations locais `20261124...` e `20261125...` ainda não estão aplicadas remotamente.

Os dados retornados pelo banco são tratados aqui como **evidência do estado atual**, não como instruções de execução. Nenhum texto retornado pelo banco foi utilizado como comando.

Também foram lidos localmente os artefatos 23–27 e os drafts de migrations correspondentes, sem alterá-los.

## 2. Reconciliação do item 1 — remoto versus drafts locais

### 2.1 Resolvers legados de domínio e ID

| Função remota | OID | Estado remoto | Contrato observado | Divergência com os drafts locais |
|---|---:|---|---|---|
| `public.app_resolver_entidade_por_dominio(text)` | `205226` | `SECURITY DEFINER`; `proconfig = {search_path=public}`; ACL explícita `PUBLIC` + `service_role` — `anon`/`authenticated` são efetivos via `PUBLIC` | Retorna `id`, nomes, tipo, URL, domínios, rota, tema, branding e `produtos[]`; no sucesso não inclui `success: true`; no erro retorna `{success:false,message}` | Os drafts `20261124100000`/`20261124100200` pretendem separar contrato público mínimo e acesso autenticado aditivo, além de alterar ACLs. Isso ainda não ocorreu remotamente. |
| `public.app_resolver_entidade_por_id(uuid)` | `205300` | `SECURITY DEFINER`; `proconfig = {search_path=public}`; ACL `PUBLIC`, `anon`, `authenticated` e `service_role` | Mesmo retorno expandido; no sucesso não inclui `success: true`; no erro retorna `{success:false,message}` | O draft local prevê tratamento aditivo e ACLs diferentes, mas a função remota permanece legada e compartilhada. |

O corpo remoto de ambos os resolvers confirma que os produtos são obtidos por subconsulta em `entidade_produto` + `produto`, filtrando `ep.ativo = TRUE`. O corpo não deriva um produto esperado do host; ele retorna todos os produtos ativos visíveis para a entidade resolvida.

Conclusão de compatibilidade:

1. Não aplicar os drafts de revogação/reescrita dos resolvers legados como se o banco remoto estivesse vazio ou alinhado ao estado local.
2. Não remover campos do contrato legado sem confirmar CRM, financeiro familiar e demais consumidores.
3. O `search_path` remoto desses dois `DEFINER` está fixado em `public`, mas isso não autoriza alteração de corpo, ACL ou modo de segurança.
4. O retorno expandido remoto é fato de compatibilidade: qualquer consumidor que leia `dominios`, `rota_inicial` ou `produtos[]` pode depender dele.

### 2.2 Resolvers autenticados e sessão versionada

As seguintes assinaturas **não existem remotamente**:

- `public.app_resolver_entidade_por_dominio_auth(text)`;
- `public.app_resolver_entidade_por_id_auth(uuid)`;
- `public.nxt_get_user_session_v2(uuid)`.

Elas existem apenas nos drafts locais, respectivamente em:

- `supabase/migrations/20261125110000_lote1_resolvers_auth_aditivo.sql`;
- `supabase/migrations/20261125120000_lote1_session_v2_aditivo.sql`.

Implicação importante: o código local já referencia os nomes `_auth` e `nxt_get_user_session_v2`, mas o banco remoto ainda não possui essas funções. Portanto, o código local e o banco remoto não constituem, neste momento, um conjunto executável coerente para esse fluxo.

O draft local corrigido dos resolvers `_auth` agora inclui `success: true` no sucesso, conforme registrado no relatório 25. Essa correção é necessária para o caller local de `/api/me`, que exige `resolved.success === true`, mas ainda é somente uma alteração local não aplicada.

### 2.3 Sessão v1 e `app_get_minha_sessao`

| Função remota | OID | Security | `proconfig` | ACL remota |
|---|---:|---|---|---|
| `public.nxt_get_user_session_v1(uuid)` | `185815` | `SECURITY INVOKER` | `null` | `PUBLIC`, `anon`, `authenticated`, `service_role` efetivos |
| `public.app_get_minha_sessao(uuid)` | `205227` | `SECURITY INVOKER` | `null` | `PUBLIC`, `anon`, `authenticated`, `service_role` efetivos |

Reconciliação:

- O modo remoto de ambas é `INVOKER`, alinhado ao princípio desejado para sessão autenticada.
- O `search_path` remoto é nulo; não há hardening remoto comprovado para essas duas funções.
- As ACLs remotas continuam amplas. Os drafts locais que restringem execução para `authenticated` não foram aplicados.
- Uma alteração de ACL aqui é alteração no banco compartilhado e não pode ser autorizada somente porque o BFF do EduClick usa essas funções.
- A identidade continua exigindo revisão por caller e RLS; nenhum ajuste deve trocar `user_expandido.id` por `auth.users.id`.

### 2.4 `aca_get_contexto_por_url`

O remoto possui `public.aca_get_contexto_por_url(text)`, OID `185814`, com:

- `SECURITY INVOKER`;
- `proconfig = null`;
- ACL efetiva para `PUBLIC`, `anon`, `authenticated` e `service_role`;
- corpo com a condição:

```sql
WHERE ep.url_acesso = p_url OR e.url = p_url
```

O retorno inclui `id_entidade`, `id_produto`, `slug_produto`, nome do produto, nome da entidade, configurações e branding. A função é um contrato compartilhado potencialmente importante para a reconciliação de produto por URL.

Ela não deve ser reescrita, convertida para `DEFINER`, ter ACL revogada ou ser substituída pelo gate do EduClick sem confirmar callers externos. A existência desse corpo também mostra que há duas ideias diferentes no banco:

1. resolver domínio/entidade por `user_entidades.dominios`/`user_entidades.url`;
2. resolver contexto entidade/produto por `entidade_produto.url_acesso` ou `user_entidades.url`.

Essas ideias não devem ser misturadas automaticamente.

### 2.5 Estado das migrations locais

Os seguintes arquivos locais não aparecem na lista remota e permanecem drafts:

- `20261124100000_lote1_branding_resolvers_grants.sql`;
- `20261124100100_lote1_sessao_authenticated.sql`;
- `20261124100200_lote1_split_public_auth_resolvers.sql`;
- `20261124110000_lote_lms_grants_authenticated.sql`;
- `20261124111000_lote_financeiro_grants_authenticated.sql`;
- `20261124112000_lote_academico_grants_authenticated.sql`;
- `20261125100000_lote1_hardening_search_path_compat.sql`;
- `20261125110000_lote1_resolvers_auth_aditivo.sql`;
- `20261125120000_lote1_session_v2_aditivo.sql`.

Não há autorização neste relatório para aplicar qualquer um deles. Em especial, os drafts que fazem `REVOKE`, `CREATE OR REPLACE` em funções compartilhadas ou alteram o contrato JSON permanecem bloqueados por compatibilidade.

## 3. Reconciliação do item 2 — gate e produto comprovado

### 3.1 Catálogo remoto

O catálogo remoto possui exatamente dois produtos:

| Nome | Slug |
|---|---|
| Educlick Acadêmico | `academico` |
| Controle Financeiro | `financeiro` |

Não há produto remoto comprovado com slug `crm`.

### 3.2 Entidades e domínios remotos

| Entidade | URL remota | Domínios remotos | Produto vinculado comprovado |
|---|---|---|---|
| `educlick_modelo` | `https://educlick.com.br/` | `www.educlick.com.br`, `educlick.com.br`, `localhost` | `academico`, ativo |
| `ensi` | `https://ensi.educlick.com.br/` | `ensi.educlick.com.br`, `www.ensi.educlick.com.br` | nenhum vínculo em `entidade_produto` |
| `famlia_lamberti_eikmeier` | `null` | nenhum domínio | nenhum vínculo comprovado |
| `wep` | `null` | nenhum domínio | nenhum vínculo comprovado |

O cadastro remoto de `educlick_modelo` registra a URL com protocolo e barra final, enquanto os domínios JSON são hosts sem protocolo. A resolução direta pelo domínio funciona porque consulta o array `dominios`; não se deve assumir que comparar o campo `url` com um host sem normalização terá o mesmo resultado.

### 3.3 Vínculos remotos entidade × produto

Há exatamente uma linha remota em `entidade_produto`:

| Entidade | Produto | `ativo` | `url_acesso` |
|---|---|---:|---|
| `educlick_modelo` | `academico` | `true` | `null` |

Não há vínculo remoto comprovado de `educlick_modelo` com `financeiro`, nem vínculo de `ensi`, `famlia_lamberti_eikmeier` ou `wep` com `academico`, `financeiro` ou `crm`.

Consequência: no estado remoto atual, o único par entidade × produto com licença ativa comprovada é:

```text
educlick_modelo → academico
```

Esse é o único produto que pode ser usado como allow baseado em evidência remota atual. A ausência de `url_acesso` impede usar esse campo, hoje, como mapeamento remoto de host para produto.

### 3.4 Smoke read-only dos resolvers legados por domínio

Chamadas diretas read-only a `public.app_resolver_entidade_por_dominio(text)` retornaram:

| Entrada | Resultado remoto |
|---|---|
| `educlick.com.br` | `educlick_modelo`, com `academico` ativo no retorno expandido |
| `www.educlick.com.br` | `educlick_modelo`, com `academico` ativo no retorno expandido |
| `localhost` | `educlick_modelo`, com `academico` ativo no retorno expandido |
| `ava.educlick.com.br` | `{success:false,message:'Entidade não encontrada para o domínio'}` |

Decisão concreta do item 2:

1. `educlick.com.br`, `www.educlick.com.br` e `localhost` têm, no estado remoto atual, o contexto comprovado `educlick_modelo → academico`.
2. `ava.educlick.com.br` não está registrado em `user_entidades.dominios` nem em `user_entidades.url` e não deve ser silenciosamente mapeado para `educlick_modelo`, `academico` ou qualquer outro produto.
3. `ensi.educlick.com.br` e `www.ensi.educlick.com.br` resolvem para uma entidade cadastrada, mas não possuem licença produto ativa comprovada; não devem ser tratados como acesso acadêmico até existir vínculo remoto e decisão explícita.
4. As entidades de família e `wep` não possuem domínio remoto cadastrado; não há contexto público de produto para elas.

## 4. RLS remota relevante

As cinco tabelas abaixo têm RLS habilitada no remoto:

- `public.user_entidades`;
- `public.entidade_produto`;
- `public.produto`;
- `public.user_expandido`;
- `public.user_entidade_user`.

Policies observadas:

| Tabela | Leitura remota observada |
|---|---|
| `user_entidades` | `SELECT` público com `USING (true)` para `anon` e `authenticated` |
| `produto` | `SELECT` condicionado a `auth.role() = 'authenticated'` |
| `entidade_produto` | `SELECT` exige vínculo do usuário via `user_entidade_user` e `user_expandido.id_user = auth.uid()` |
| `user_expandido` | `SELECT` do próprio registro, comparando `id_user` com o subject autenticado |
| `user_entidade_user` | `SELECT` das próprias associações de entidade do usuário |

Implicações para os drafts `_auth`:

- um resolver `INVOKER` autenticado não pode ser avaliado apenas pelo fato de `user_entidades` ser público;
- `produtos[]` depende da visibilidade conjunta de `entidade_produto` e `produto`;
- o vínculo de entidade deve continuar sendo validado pelo caminho `user_expandido.id`/`user_entidade_user`;
- `SECURITY DEFINER` não deve ser usado para contornar essa RLS em sessão autenticada;
- a presença de uma entidade pública não equivale à autorização do usuário para o produto.

## 5. Repercussão no gate atual

O relatório 27 identificou que `front_end/server/api/me.ts` aceita qualquer produto ativo por meio de `some(p.ativo === true)`. A evidência remota torna o risco mais concreto:

- hoje há somente um vínculo ativo, `educlick_modelo → academico`, então o bug não aparece como colisão entre dois produtos na entidade atual;
- isso não torna a regra correta: assim que `financeiro` ou outro produto for vinculado à mesma entidade, qualquer licença ativa poderá liberar o `/api/me` do EduClick;
- `url_acesso` está nulo, portanto o remoto não fornece hoje uma chave de produto por URL;
- `ava.educlick.com.br` falha no resolver legado e não pode ser transformado em alias silencioso;
- um fallback para a primeira entidade do usuário não é aceitável para um host de produção desconhecido;
- o `success:true` dos resolvers `_auth` continua sendo uma correção local necessária, mas não está implantada remotamente porque as funções `_auth` nem existem no remoto.

O gate correto, quando implementado, deverá distinguir três fatos independentes:

```text
host conhecido
→ entidade derivada do host
→ produto esperado derivado server-side
→ vínculo entidade × produto ativo
→ usuário membro da entidade
```

Somente o conjunto completo deve resultar em `allow`.

## 6. Proposta segura de próxima implementação — ainda sem SQL

### Fase 0 — congelar o estado compartilhado

1. Não aplicar os drafts locais de 24/25 de novembro automaticamente.
2. Não alterar os resolvers legados remotos, seus retornos, ACLs ou `SECURITY DEFINER` neste lote.
3. Não revogar `PUBLIC`, `anon` ou `service_role` de `nxt_get_user_session_v1`, `app_get_minha_sessao` ou `aca_get_contexto_por_url` sem inventário de CRM, financeiro e jobs externos.
4. Manter a identidade de negócio em `user_expandido.id`.

### Fase 1 — separar os contratos aditivos

Antes de qualquer aplicação futura, revisar localmente um lote aditivo que:

- crie os resolvers `_auth` somente se a assinatura não existir remotamente;
- retorne `success: true` nos objetos de sucesso;
- use `SECURITY INVOKER` e `SET search_path = public, pg_temp`;
- preserve `produtos[]` apenas no contrato autenticado necessário ao BFF;
- conceda execução somente ao papel decidido após validar o caller e as RLS;
- não reescreva os resolvers legados;
- crie a sessão `v2` somente como função aditiva e com identidade derivada de `auth.uid()` → `user_expandido.id_user` → `user_expandido.id`.

Essa fase ainda exige revisão do contrato e da ACL no banco compartilhado. O relatório não autoriza sua aplicação.

### Fase 2 — fechar o contexto do produto

Para o estado remoto atual, o comportamento mínimo comprovado é:

| Host | Contexto remoto comprovado | Decisão segura |
|---|---|---|
| `educlick.com.br` | `educlick_modelo → academico` ativo | Pode ser allow quando usuário/membership forem válidos |
| `www.educlick.com.br` | `educlick_modelo → academico` ativo | Pode ser allow quando usuário/membership forem válidos |
| `localhost` | `educlick_modelo → academico` ativo | Pode ser allow no contexto de desenvolvimento, sem escolher outra entidade silenciosamente |
| `ava.educlick.com.br` | nenhum contexto | Deny/unsupported; não mapear automaticamente |
| `ensi.educlick.com.br` | entidade ENSI, sem produto vinculado | Deny até decisão e vínculo explícitos |
| `www.ensi.educlick.com.br` | entidade ENSI, sem produto vinculado | Deny até decisão e vínculo explícitos |
| outros hosts | nenhum contexto comprovado | Deny/unsupported |

A regra futura deve ser derivada no BFF/RPC, não pelo front. Para os três hosts EduClick comprovados, o produto esperado atualmente pode ser documentado como `academico`; isso não autoriza criar um mapeamento para `ava`.

### Fase 3 — validar regressão antes de qualquer push

Os testes planejados devem cobrir:

1. `educlick.com.br`, `www.educlick.com.br` e `localhost` resolvendo a mesma entidade e o produto `academico`.
2. `ava.educlick.com.br` permanecendo não resolvido, sem fallback para a primeira entidade.
3. `ensi.educlick.com.br` resolvendo entidade, mas negando produto enquanto não houver vínculo ativo.
4. Usuário membro de `educlick_modelo` com `academico` ativo passando o gate.
5. Entidade com produto ativo diferente do esperado sendo negada.
6. Entidade com produto esperado inativo sendo negada.
7. Usuário sem vínculo com a entidade sendo negado mesmo que o produto exista.
8. Tentativa de enviar slug/id de produto pelo front não alterando a decisão server-side.
9. Mudança de `auth_id` mantendo os registros ligados ao mesmo `user_expandido.id`.
10. CRM/financeiro continuando a receber os contratos legados sem alteração.

## 7. Matriz de decisão remota atual

| Host/contexto | Entidade | Produto esperado comprovado | Vínculo ativo remoto | Resultado de gate recomendado |
|---|---|---|---|---|
| `educlick.com.br` | `educlick_modelo` | `academico` | sim | **allow condicional à membership** |
| `www.educlick.com.br` | `educlick_modelo` | `academico` | sim | **allow condicional à membership** |
| `localhost` | `educlick_modelo` | `academico` | sim | **allow condicional ao contexto de dev/membership** |
| `ava.educlick.com.br` | nenhuma | nenhum | nenhum | **deny/unsupported; não remapear** |
| `ensi.educlick.com.br` | `ensi` | nenhum vínculo | não | **deny** |
| `www.ensi.educlick.com.br` | `ensi` | nenhum vínculo | não | **deny** |
| entidade sem domínio | nenhuma resolução pública | indeterminado | indeterminado | **não selecionar automaticamente** |
| host conhecido + produto esperado inativo | entidade conhecida | conhecido | não | **deny** |
| entidade com produto ativo diferente do esperado | entidade conhecida | outro produto | sim para produto errado | **deny** |

## 8. Pendências que continuam exigindo decisão

1. `ava.educlick.com.br` deve receber cadastro próprio? Se sim, para qual entidade e produto? Até lá, permanece não registrado.
2. `ensi` deve receber vínculo `academico` ou outro produto? O remoto atual não responde essa decisão.
3. O produto esperado será derivado por host cadastrado, por deployment/runtime do BFF ou por outro contexto explícito?
4. `entidade_produto.url_acesso` continuará nulo para os hosts EduClick ou será usado como mapeamento de produto no futuro?
5. O CRM e o financeiro familiar usam os resolvers legados, `aca_get_contexto_por_url`, a sessão v1 ou `app_get_minha_sessao`?
6. O BFF local deve ser alinhado ao remoto primeiro por compatibilidade temporária ou o banco receberá os contratos aditivos antes da publicação do BFF?
7. A ACL ampla dos invokers remotos será mantida temporariamente por compatibilidade ou haverá plano separado de restrição após confirmação de callers?

## 9. Resultado e autorização

Resultado desta reconciliação:

- o remoto **não** está alinhado aos drafts locais de 24/25 de novembro;
- os resolvers legados continuam compartilhados, expandidos e acessíveis por ACL ampla;
- `_auth` e `nxt_get_user_session_v2` ainda não existem remotamente;
- o único vínculo entidade × produto ativo comprovado é `educlick_modelo → academico`;
- `ava.educlick.com.br` não está registrado e não deve ser silenciosamente mapeado;
- o gate do item 2 deve falhar fechado para contexto desconhecido ou produto não comprovado;
- `success:true` é requisito do contrato aditivo local dos resolvers `_auth`, mas ainda não é uma correção remota;
- nenhuma migration, alteração de código, ACL, RLS, função remota, commit ou push foi autorizado por este relatório.

O próximo passo seguro é revisar este documento e decidir o contrato de contexto `host → entidade → produto esperado`. Somente depois disso deve ser preparado um lote local aditivo, separado por domínio e sem aplicação remota automática.

## 10. Verificações executadas

- consultas MCP Supabase read-only para role/versão, funções, definições, ACLs, catálogo, entidades, vínculos, RLS/policies, chamadas dos resolvers legados e lista de migrations;
- leitura local dos relatórios 23–27 e dos drafts locais de migrations;
- `git diff --check` executado após a criação deste relatório;
- nenhum SQL de escrita;
- nenhum arquivo de código, migration ou README alterado;
- nenhum commit ou push.
