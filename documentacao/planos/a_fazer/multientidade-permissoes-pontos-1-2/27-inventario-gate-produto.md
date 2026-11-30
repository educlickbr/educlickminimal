# Inventário e proposta — gate do produto esperado pelo domínio

**Item:** 2 do plano de multientidade/permissões
**Data:** 2026-11-27
**Escopo desta entrega:** inventário e proposta local. Não houve alteração de código, criação de migration, acesso remoto, commit ou push.

> **Atualização 2026-11-30:** o gate foi implementado localmente no BFF `front_end/server/api/me.ts`, sem alteração de RPC ou migration. O produto esperado é derivado server-side por host, com mapa padrão para os domínios atuais e extensão opcional via `EDUCLICK_PRODUCT_BY_HOST`. Domínio desconhecido e produto esperado inativo falham fechados. O typecheck do front-end passou; ainda faltam smoke tests autenticados nos domínios reais.

Validações locais do patch:

- `productGate checks: ok` — normalização de host, host desconhecido, produto exato, produto inativo e override por configuração.
- `npm run typecheck` em `front_end/` — aprovado.
- Nenhuma RPC ou migration foi alterada para implementar este item.

## 1. Conclusão executiva

O gate atual não valida o produto esperado pelo domínio. Em `front_end/server/api/me.ts`, ele considera suficiente que a entidade resolvida tenha **qualquer** produto ativo:

```ts
const temProdutoAtivo = Array.isArray(produtosEntidade)
    ? produtosEntidade.some((p: any) => p.ativo === true)
    : false;
```

Isso permite, por exemplo, que uma entidade com apenas `financeiro` ativo passe pelo `/api/me` do EduClick, embora o host esteja servindo uma frente acadêmica. Se a entidade possuir `academico` e `financeiro`, o gate também não distingue qual produto está sendo acessado.

O fluxo atual resolve principalmente **host → entidade**. O produto aparece como catálogo da entidade, mas não existe uma derivação confiável de **host → produto esperado** no caminho do `/api/me`. O campo `entidade_produto.url_acesso` foi criado para esse propósito no modelo, porém não há, no material local, mapeamento de valores que prove como `educlick.com.br`, `ava.educlick.com.br` ou `localhost` devem ser associados aos produtos.

Há ainda uma inconsistência de contrato que pode impedir a resolução por domínio no `/api/me`: o BFF exige `resolved.success === true`, mas os resolvers autenticados aditivos locais retornam o objeto da entidade sem acrescentar `success: true` no caminho de sucesso. Nesse caso, o código pode cair no fallback da primeira entidade do usuário, mascarando o problema do domínio e tornando o gate ainda menos confiável.

### Decisão recomendada

O gate deve ser calculado no servidor, a partir de um produto esperado derivado do host por uma fonte explícita e auditável. A regra deve ser:

```text
host → entidade + produto esperado
usuário autenticado → user_expandido.id → vínculo com entidade
entidade_produto(da entidade, produto esperado, ativo = true)
    → permite
caso contrário → sem_acesso
```

O front não deve enviar nem escolher o produto esperado. `user_expandido.id` continua sendo a identidade de negócio; `auth.users.id`/`auth.uid()` serve apenas para localizar o registro expandido e validar a sessão.

Antes de qualquer SQL ou alteração de runtime, é necessário decidir se o host aponta diretamente para um produto ou apenas para uma entidade. Essa decisão não pode ser inferida somente pelos nomes dos domínios.

## 2. Fluxo local atual

### 2.1 Host/domínio → resolver → entidade

| Etapa | Evidência local | Comportamento observado |
|---|---|---|
| Leitura do host | `front_end/server/api/entidade/dominio.get.ts:23-28`; `front_end/server/api/me.ts:8-24` | Remove apenas a porta. Não há normalização explícita de esquema, `www`, maiúsculas ou trailing dot. |
| Resolver público/autenticado | `front_end/server/api/entidade/dominio.get.ts:30-37` | Sem sessão usa o resolver público; com sessão usa `*_auth`. |
| Domínio → entidade | `supabase/migrations/20260821110000_multientidade_rpc_sessao.sql:41-47`; `20261125110000_lote1_resolvers_auth_aditivo.sql:64-75` | Procura `user_entidades.dominios @> to_jsonb(p_dominio)` ou `user_entidades.url = p_dominio`. Não faz join com `entidade_produto.url_acesso`. |
| Query de entidade | `front_end/server/api/entidade/dominio.get.ts:19-21,52-65` | `?id=`, `?id_entidade=` e `?id_empresa=` têm prioridade sobre o host nessa rota. É um contrato de deep link público, não uma prova de produto. |
| Fallback local | `front_end/server/api/entidade/dominio.get.ts:39-65`; `front_end/nuxt.config.ts:60-62` | Em localhost, `EDUCLICK_FALLBACK_ENTIDADE_ID` pode substituir a resolução por host. |
| Resposta pública | `front_end/server/api/entidade/dominio.get.ts:75-90` | Retorna `id`, nome, URL, tema e branding. Não retorna `produtos[]`; isso é adequado para o contrato público mínimo. |

O resolver público é consumido por `useTemaEntidade()` e pela página inicial para aplicar branding. A seleção visual da landing ENSI em `front_end/app/pages/index.vue:18-24` usa o nome da entidade (`nome.includes("ensi")`), não um produto.

### 2.2 Resolver → sessão do usuário → `/api/me`

O fluxo autenticado atual é:

```text
serverSupabaseUser(event)
  → nxt_get_user_session_v2(p_auth_id)
  → resolver autenticado por domínio
  → fallback local, quando aplicável
  → fallback da primeira entidade do usuário
  → gate por algum produto ativo
  → app_get_minha_sessao(p_id_entidade)
  → resposta do /api/me
```

Evidências:

1. `/api/me` confirma a sessão em `front_end/server/api/me.ts:43-51`.
2. A sessão versionada deriva `auth.uid()` para `user_expandido.id_user` e retorna o `user_expandido.id` em `supabase/migrations/20261125120000_lote1_session_v2_aditivo.sql:34-55`.
3. As entidades do usuário são montadas pelo vínculo `user_entidade_user.id_user = user_expandido.id` em `20261125120000_lote1_session_v2_aditivo.sql:64-99`.
4. O `/api/me` tenta resolver a entidade pelo domínio em `front_end/server/api/me.ts:81-83`.
5. Se não houver `entidadeAtivaId`, o código escolhe a primeira empresa ou a primeira entidade em `front_end/server/api/me.ts:130-137`.
6. O gate atual verifica apenas `some(p.ativo === true)` em `front_end/server/api/me.ts:140-155`.
7. Somente depois disso a sessão de permissões é buscada por `app_get_minha_sessao` em `front_end/server/api/me.ts:158-196`.

### 2.3 `/api/me` → store → `sem_acesso`/front

| Camada | Evidência | Efeito |
|---|---|---|
| BFF | `front_end/server/api/me.ts:149-155` | Retorna `sem_acesso: true` apenas quando não encontra nenhum produto ativo. |
| BFF em sucesso | `front_end/server/api/me.ts:229-233` | Expõe todos os produtos ativos encontrados, sem marcar qual é o esperado. |
| Store | `front_end/stores/app.ts:85-109` | Copia `data.sem_acesso` para `store.sem_acesso`; não calcula produto. |
| Layout `base` | `front_end/app/layouts/base.vue:7-14,42-69` | Mostra overlay e chama logout quando `store.sem_acesso`. |
| Layout `wide` | `front_end/app/layouts/wide.vue:7-15,35-49` | Repete o mesmo comportamento. |
| Página `/` | `front_end/app/pages/index.vue:29-37` | Desloga e retorna à landing quando o gate falha. |
| Middleware | `front_end/app/middleware/permissao.global.ts:20-36` | Inicializa sessão e aplica permissões de rota; não valida produto. |

Não há metadado `produto_esperado` ou equivalente nas páginas protegidas. Os layouts são genéricos e o gate depende exclusivamente da resposta global do `/api/me`.

## 3. Onde o código aceita qualquer produto ativo

### 3.1 Ponto principal — gate do BFF

O erro está em `front_end/server/api/me.ts:140-147`:

```ts
const produtosEntidade = entidadeAtivaObj?.produtos || [];
const temProdutoAtivo = Array.isArray(produtosEntidade)
    ? produtosEntidade.some((p: any) => p.ativo === true)
    : false;
```

A condição não contém `slug`, `id_produto`, `url_acesso` ou qualquer valor derivado do host. Portanto:

- `academico` ativo e `financeiro` inativo → passa;
- somente `financeiro` ativo → também passa;
- `academico` e `financeiro` ativos → passa sem saber qual frente está sendo acessada;
- nenhum produto ativo → falha;
- entidade não resolvida pelo host, mas com uma primeira entidade contendo produto ativo → pode passar pelo fallback errado.

### 3.2 Ponto secundário — fallback de entidade

O trecho `front_end/server/api/me.ts:130-137` transforma a falha de resolução do host em seleção da primeira entidade do usuário. Isso é especialmente perigoso para o item 2 porque o produto esperado deveria depender do host. Um domínio desconhecido ou uma falha de RLS não deveria silenciosamente virar outra entidade e, em seguida, ser aprovado por “qualquer produto ativo”.

### 3.3 Inconsistência de retorno do resolver autenticado

`resolveEntidadeAtiva()` só aceita a resolução quando `resolved.success && resolved.id` (`front_end/server/api/me.ts:17-24`). Entretanto, o corpo local de `app_resolver_entidade_por_dominio_auth` em `supabase/migrations/20261125110000_lote1_resolvers_auth_aditivo.sql:29-82` retorna o objeto com `id`, nome, branding e produtos, mas não adiciona `success: true` no caminho de sucesso.

O resolver público é tratado de maneira diferente em `dominio.get.ts:75-85`, que verifica somente `entidade?.id` e monta `success: true` no HTTP. Assim, a página pública pode resolver uma entidade enquanto `/api/me` autenticado descarta a resolução RPC e usa o fallback.

Este relatório não corrige a inconsistência; ela deve ser resolvida ou explicitamente descartada antes da implementação do gate.

### 3.4 Heurísticas de produto no front não são um gate

Há vários fallbacks client-side que procuram `p.slug === "academico"` e, se não encontram, usam a primeira entidade:

- `front_end/app/composables/academico_oferta/useOfertaCore.ts:14-25`;
- `front_end/app/composables/calendario/useCalendarioCore.ts:10-18`;
- `front_end/app/composables/formularios/useFormulariosCore.ts:17-26`;
- `front_end/app/composables/programacao_atividades/useProgAtividadesCore.ts:14-29`;
- `front_end/app/composables/checkout/useCheckout.ts:31-40`;
- `front_end/app/pages/meus-cursos/index.vue:69-74`.

Essas heurísticas podem apoiar compatibilidade de UI, mas não podem decidir autorização nem corrigir o gate. A autoridade deve continuar no BFF/RPC/RLS.

## 4. Inventário de produtos, slugs e URLs

### 4.1 Catálogo de produtos encontrado localmente

| Produto | Slug | Evidência | Grau de certeza |
|---|---|---|---|
| Educlick Acadêmico | `academico` | Seed em `supabase/migrations/20260319141500_create_product_architecture.sql:34-38`; referências em permissões e composables | Confirmado no histórico local do catálogo |
| Controle Financeiro | `financeiro` | Seed na mesma migration, linha 37 | Confirmado no histórico local do catálogo |
| CRM | — | O papel `user_crm` aparece em `20260821100000_multientidade_permissoes.sql:70,149-150`, mas não foi encontrado seed local de um produto com slug `crm` | Não confirmado como produto no catálogo |

A existência no histórico local não comprova que o registro esteja atualmente no banco remoto, nem que esteja vinculado a alguma entidade. Isso exige leitura remota posterior.

### 4.2 Modelo de vínculo entidade × produto

`supabase/migrations/20260319141500_create_product_architecture.sql:15-29` define:

- `entidade_produto.id_entidade`;
- `entidade_produto.id_produto`;
- `entidade_produto.url_acesso TEXT UNIQUE`;
- `entidade_produto.configuracoes JSONB`;
- `entidade_produto.ativo BOOLEAN DEFAULT TRUE`;
- unicidade de `(id_entidade, id_produto)`;
- índice em `url_acesso`.

O tipo gerado localmente mantém `url_acesso: string | null` em `front_end/app/types/database.types.ts:2859-2902`. Não há tipo específico que declare o formato — host puro, URL completa, caminho ou outro identificador — nem uma constante de produto esperado por aplicação.

### 4.3 RPC legada que pretende resolver produto por URL

`aca_get_contexto_por_url(p_url text)` em `supabase/migrations/20260319141500_create_product_architecture.sql:63-99` faz join entre `entidade_produto`, `produto` e `user_entidades` e procura:

```sql
WHERE ep.url_acesso = p_url OR e.url = p_url
```

Ela retorna `id_entidade`, `id_produto`, `slug_produto`, nome do produto, entidade, configurações e branding. Porém:

- o fluxo atual do `/api/me` não chama essa RPC;
- a condição `e.url = p_url` resolve entidade, não necessariamente produto;
- não há evidência local de valores concretos de `url_acesso`;
- a função é `SECURITY DEFINER` no histórico local e tem contrato compartilhado potencial, portanto não deve ser alterada neste item sem inventário de callers e ACLs.

O tipo gerado ainda lista a assinatura em `front_end/app/types/database.types.ts:4830-4834`, mas isso só prova que ela faz parte do contrato local gerado, não que seja usada pelo BFF atual.

### 4.4 Domínios e URLs encontrados

| Valor/contexto | Evidência local | O que pode ser afirmado |
|---|---|---|
| `educlick.com.br` | Informado pelo usuário como domínio de regressão; também aparece como exemplo em documentação histórica do plano | Deve ser preservado como caso de regressão. Não há seed local que ligue o host a um produto específico. |
| `ava.educlick.com.br` | Informado pelo usuário como domínio de regressão | Deve ser preservado como caso de regressão. Não há mapeamento local comprovado de entidade/produto. |
| `app.educlick.com.br` | Exemplos em `documentacao/planos/a_fazer/plano-multientidade-permissoes.md:46` e URLs de Stripe em `documentacao/paginas/integracao_stripe.md:115-117` | É referência documental adicional; não foi adotado como domínio de regressão deste item. |
| `localhost` | `front_end/server/api/me.ts:96-100`; `dominio.get.ts:42-46`; `20261006120000_auth_cadastro_rpc.sql:47-53` | Há suporte explícito a localhost e a uma entidade padrão por `dominios @> '["localhost"]'`. O valor atual no banco não foi confirmado localmente. |
| `127.0.0.1` | `front_end/server/api/me.ts:96-100`; `dominio.get.ts:42-46` | É tratado como localhost pelo código, mas não aparece como seed local de domínio. |
| `EDUCLICK_FALLBACK_ENTIDADE_ID` | `front_end/nuxt.config.ts:60-62`; uso em `/api/me` e `dominio.get.ts` | É um override de desenvolvimento por entidade. Não define o produto esperado. |
| `url_acesso` | Schema e RPC legada acima | Campo previsto para URL de produto, mas sem valores locais concretos. |
| `ensi.com.br` | Exemplo alvo no plano e conteúdo/contato da documentação ENSI | Não deve ser usado como evidência de mapeamento atual nem como regressão deste item sem confirmação. |

A busca local não encontrou `INSERT`, `UPDATE` ou seed com os valores `educlick.com.br` ou `ava.educlick.com.br` em `user_entidades.dominios`, nem valores concretos de `entidade_produto.url_acesso`. Portanto, a atribuição desses hosts a `academico`, `financeiro` ou qualquer outro produto permanece pendente.

## 5. Contratos compartilhados com CRM e financeiro

O banco é compartilhado com CRM e financeiro familiar. Este workspace não contém os deploys desses dois sistemas; portanto, “sem caller local” não significa “sem consumidor externo”.

Contratos que não devem ser alterados por inferência neste item:

- `aca_get_contexto_por_url`, que possui contrato de contexto entidade × produto;
- `app_resolver_entidade_por_dominio` e demais resolvers legados;
- funções com `SECURITY DEFINER`, `anon`, `service_role` ou overloads inventariadas nos relatórios do item 1;
- `entidade_produto.url_acesso`, porque pode ser consumido por outro sistema mesmo que o EduClick atual não o use;
- tabela `produto`, inclusive o slug `financeiro`;
- tabelas de identidade, mantendo `user_expandido.id` como identidade de negócio;
- permissões e roles legadas (`user_fin`, `user_crm`) até que os consumidores sejam confirmados.

Não há autorização neste relatório para `DROP`, `REVOKE`, substituição de corpo de RPC compartilhada ou mudança de `SECURITY DEFINER`.

## 6. Proposta compatível para o gate

### 6.1 Princípio de autoridade

O produto esperado deve nascer de uma fonte server-side ligada ao request, nunca de:

- flag enviada pelo front;
- `slug` selecionado no browser;
- `id_produto` recebido de query/body sem validação;
- primeiro produto ativo da entidade;
- primeiro produto que aparece no array da sessão;
- primeiro produto que o usuário possui em qualquer entidade.

O fluxo deve preservar:

```text
auth.uid()
  → user_expandido.id_user
  → user_expandido.id
  → user_entidade_user.id_user
  → entidade_produto(id_entidade, id_produto, ativo)
```

O `user_expandido.id` continua sendo o identificador dos registros de negócio. O gate não deve criar vínculo de negócio direto com `auth.users.id`.

### 6.2 Fonte recomendada para o produto esperado

A recomendação é fechar um contrato explícito de contexto, preferencialmente em um resolver aditivo/versionado:

```text
host normalizado
  → contexto do host
  → id_entidade
  → id_produto esperado / slug esperado
```

Há duas formas compatíveis, que dependem de uma decisão ainda pendente:

#### Opção A — host aponta diretamente para entidade + produto

Usar `entidade_produto.url_acesso` como mapeamento canônico, caso a leitura remota confirme que seus valores são hosts ou URLs normalizáveis para hosts. O resolver deve retornar o par entidade/produto e só considerar `entidade_produto.ativo = true` como licença válida.

Essa opção aproveita o modelo existente, mas exige definir:

- se `url_acesso` contém `ava.educlick.com.br`, uma URL completa ou um caminho;
- como normalizar porta, protocolo, `www`, maiúsculas e barra final;
- o que acontece quando `url_acesso` e `user_entidades.dominios` apontam para entidades/produtos diferentes;
- se a unicidade global atual de `url_acesso` é suficiente para o compartilhamento.

#### Opção B — host aponta para entidade; o produto é da aplicação

Se `educlick.com.br` e `ava.educlick.com.br` forem apenas aliases da mesma entidade, o BFF precisa conhecer o produto servido por cada deployment/host por uma configuração server-side explícita, por exemplo uma tabela/registro de contexto ou variável de runtime validada no servidor. O host ainda resolve a entidade; a aplicação deriva o produto esperado sem consultar flag do front.

Essa opção é adequada quando um mesmo domínio não deve ser cadastrado como URL de produto, mas não pode ser codificada definitivamente sem confirmar o desenho operacional do `ava`.

#### Não recomendado — usar somente `user_entidades.dominios`

Esse campo resolve entidade, mas não distingue produto. Usá-lo sozinho e continuar testando “qualquer produto ativo” reproduz exatamente o bug do item 2.

### 6.3 Contrato proposto para BFF/RPC

Sem escolher ainda a opção A ou B, o contrato-alvo deve conter informação suficiente para auditar a decisão:

```json
{
  "entidade": { "id": "..." },
  "produto_esperado": { "id": "...", "slug": "academico" },
  "produto_ativo_na_entidade": true,
  "usuario_membro_da_entidade": true,
  "sem_acesso": false
}
```

O retorno público de branding deve continuar mínimo e não precisa expor produtos. O contrato autenticado do `/api/me` pode informar o produto esperado e o resultado do gate, desde que não exponha dados de outras entidades/produtos e permaneça sob o escopo da sessão.

Uma implementação posterior deve preferir um resolver aditivo que derive o contexto a partir do host e uma RPC autenticada que valide o par entidade × produto. A RPC não deve confiar em um `id_produto` solto enviado pelo cliente. Se o BFF passar um valor derivado do host, a relação host → produto também deve ser validada contra uma fonte server-side ou contra o contexto persistido; o parâmetro isolado não é autorização.

### 6.4 Comportamento de fallback

- Host de produção desconhecido: falhar fechado; não selecionar a primeira entidade do usuário.
- Host conhecido sem produto esperado: `sem_acesso`.
- Host conhecido, entidade correta, usuário sem vínculo: negar sessão daquela entidade.
- Localhost sem fallback: usar somente um mapeamento local explícito; não usar primeira entidade como substituto silencioso do host.
- Localhost com `EDUCLICK_FALLBACK_ENTIDADE_ID`: tratar como cenário de teste explícito. O produto esperado também precisa estar definido; o fallback não deve aprovar automaticamente qualquer produto ativo.
- `isDevBypass`: continuar sendo uma exceção de desenvolvimento isolada e documentada, sem ser critério de produção/regressão. O comportamento atual de pular o gate nesse modo precisa ser deliberado antes da implementação.

## 7. Matriz allow/deny proposta

A matriz abaixo é comportamental. As células de `educlick.com.br` e `ava.educlick.com.br` permanecem “pendentes” porque o repositório local não prova qual produto cada host deve atender.

| Caso | Host → entidade | Produto esperado | Licença `entidade_produto` | Vínculo do usuário | Resultado |
|---|---|---|---|---|---|
| Host conhecido, produto esperado ativo | único e válido | resolvido server-side | mesmo produto + `ativo = true` | usuário pertence à entidade | **allow** |
| Host conhecido, só outro produto ativo | válido | `academico` | apenas `financeiro` ativo, por exemplo | usuário pertence | **deny / sem_acesso** |
| Host conhecido, produto esperado inativo | válido | resolvido | vínculo existe, `ativo = false` | usuário pertence | **deny / sem_acesso** |
| Host conhecido, entidade sem esse produto | válido | resolvido | nenhum vínculo correspondente | usuário pertence | **deny / sem_acesso** |
| Entidade tem produto esperado e outros | válido | resolvido | esperado e outros ativos | usuário pertence | **allow**; os outros não satisfazem o gate desta frente |
| Usuário não pertence à entidade | válido | resolvido | produto ativo | sem `user_entidade_user` compatível | **deny** |
| Host desconhecido | nenhum | indeterminado | qualquer produto do usuário | qualquer | **deny**; não cair para primeira entidade |
| `educlick.com.br` | não comprovado localmente | pendente | pendente | pendente | **não concluir allow/deny antes da leitura remota/decisão** |
| `ava.educlick.com.br` | não comprovado localmente | pendente | pendente | pendente | **não concluir allow/deny antes da leitura remota/decisão** |
| localhost sem fallback | depende do contexto cadastrado | pendente | correspondente ao produto esperado | usuário pertence | **allow somente com mapeamento explícito** |
| localhost com fallback | entidade do fallback | produto esperado também explícito | correspondente e ativo | usuário pertence, ou bypass de teste explicitamente habilitado | **allow condicional**; não usar como prova de produção |
| Query `?id_entidade` em página pública | ID solicitado | não derivado | branding público apenas | deslogado ou logado | **não autoriza produto**; deep link não deve substituir o gate do `/api/me` |

## 8. Regressão proposta

### 8.1 Antes de implementar

- [ ] Confirmar remotamente os registros de `produto`, `entidade_produto`, `user_entidades.url`, `user_entidades.dominios` e `entidade_produto.url_acesso`.
- [ ] Confirmar se as assinaturas/retornos de `aca_get_contexto_por_url` e resolvers legados são usados por CRM, financeiro familiar ou outros jobs.
- [ ] Decidir se `educlick.com.br` e `ava.educlick.com.br` apontam para o mesmo produto, para produtos diferentes ou apenas para a mesma entidade.
- [ ] Definir o formato canônico de domínio/URL e sua normalização.
- [ ] Corrigir ou documentar a inconsistência `success` do resolver autenticado antes de usar esse resultado no gate.
- [ ] Definir o produto esperado para localhost/fallback.

### 8.2 Casos funcionais

1. Deslogado em `educlick.com.br`: branding resolve pelo host, sem expor produtos.
2. Deslogado em `ava.educlick.com.br`: branding resolve pelo host, sem presumir que o produto seja acadêmico.
3. Logado no host com o produto esperado ativo: `/api/me` retorna `sem_acesso: false`.
4. Logado no host com apenas outro produto ativo: `/api/me` retorna `sem_acesso: true`.
5. Logado no host com produto esperado e produto adicional ativos: permite a frente correta e não escolhe o produto por posição no array.
6. Produto esperado inativado: nega depois de nova sessão, sem depender de cache do front.
7. Usuário pertence a duas entidades: o host seleciona somente a entidade mapeada; não usa a primeira empresa.
8. Host desconhecido: não retorna sessão de uma entidade arbitrária do usuário.
9. Localhost sem fallback: comportamento explícito e reproduzível.
10. Localhost com fallback: entidade e produto esperado são verificáveis; `isDevBypass` não é contado como regressão de produção.
11. Troca de conta de autenticação: o gate continua encontrando o mesmo `user_expandido.id` após atualizar `user_expandido.id_user`; nenhum registro de negócio muda de identidade.
12. Consulta direta pelo browser com flag/slug de produto alterado: não muda o resultado server-side.

### 8.3 Compatibilidade compartilhada

- Executar smoke tests dos contratos legados sem alterar suas assinaturas.
- Verificar que o CRM continua resolvendo seus hosts/entidades.
- Verificar que o financeiro familiar não perde acesso por uma alteração feita para o EduClick.
- Verificar que funções públicas de branding continuam retornando somente seu contrato público mínimo.
- Verificar que nenhuma alteração do gate exige `service_role` em RPC de dados autenticados.

## 9. Ambiguidades que exigem decisão ou leitura remota

1. `educlick.com.br` aponta para `academico`, `financeiro` ou apenas para uma entidade?
2. `ava.educlick.com.br` é uma frente acadêmica distinta, um alias da mesma aplicação ou um produto diferente?
3. O host identifica diretamente o produto ou a aplicação/deployment identifica o produto?
4. `entidade_produto.url_acesso` contém host, URL completa, caminho, subdomínio ou está sem uso real?
5. Quais são os valores atuais remotos de `user_entidades.dominios`, `user_entidades.url` e `entidade_produto.url_acesso`?
6. Existem múltiplos produtos ativos por entidade no banco remoto?
7. Existe algum produto `crm` no catálogo remoto ou apenas o papel `user_crm`?
8. A RPC `aca_get_contexto_por_url` ainda é consumida por CRM, financeiro, worker, webhook ou integração externa?
9. A assinatura autenticada `app_resolver_entidade_por_dominio_auth` já existe remotamente? Se sim, seu contrato real inclui `success`?
10. As migrations locais `20261124100000`–`20261125120000` estão aplicadas ou são somente drafts? O status não foi consultado nesta tarefa.
11. O bypass de localhost deve ignorar produto para testes ou deve respeitar o mesmo gate com dados de teste?
12. Há necessidade de uma entidade com o mesmo host servindo mais de um produto por caminho/rota? Se sim, host sozinho não basta e o contexto precisará incluir path ou deployment.

## 10. Próxima etapa proposta

1. Revisar este inventário e fechar a decisão “host → entidade” versus “host → entidade + produto”.
2. Fazer somente a leitura remota das linhas e contratos listados na seção 9.
3. Atualizar a matriz com os valores reais dos três contextos de regressão.
4. Só então desenhar o lote de implementação, preferencialmente aditivo, preservando RPCs, overloads e contratos compartilhados.
5. Revisar o lote antes de qualquer migration local e manter a regra de não aplicar nada no banco sem autorização posterior.

## 11. Verificações realizadas

- Busca e leitura read-only de `front_end`, `supabase/migrations` e `documentacao`.
- Conferência da presença/ausência de mapeamentos literais para os domínios e `url_acesso`.
- `git diff --check` executado após a criação deste relatório.

Nenhum arquivo de código, migration, README ou documentação existente foi alterado nesta tarefa; somente este relatório novo foi criado.
