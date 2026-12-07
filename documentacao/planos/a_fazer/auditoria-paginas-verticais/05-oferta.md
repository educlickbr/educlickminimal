# Auditoria vertical — `/oferta`

**Página alvo:** `front_end/app/pages/oferta.vue`  
**Rota:** `/oferta`  
**Fluxo:** catálogo público → inscrição seletiva ou checkout  
**Data:** 2026-12-01  
**Etapa:** implementação revisada; migrations aplicadas no remoto; smoke local validado; resolução real de domínios validada; teste funcional com catálogo vigente pendente

## 0. Limites e resultado executivo

O inventário inicial abaixo foi preservado como histórico. A implementação
posterior foi feita somente na working tree: não houve aplicação de SQL remoto,
commit ou push.

O contrato foi percorrido como:

```text
página → componentes → composables → BFF → RPC → tabelas → RLS/helpers → testes
```

### Resultado do inventário inicial

Há quatro bloqueios de contrato que precisam ser resolvidos antes de extrair a
lógica para composables ou componentes:

1. **P0 — entidade do catálogo não acompanha o domínio.** O branding resolve a
   entidade pelo host, mas o catálogo da página usa um UUID fixo. No banco remoto,
   `ensi.educlick.com.br` pertence à entidade `ensi`, enquanto o UUID fixo é
   `educlick_modelo`. A página pode, portanto, exibir branding ENSI com catálogo
   da EduClick modelo.
2. **P1 — retorno de login quebrado.** As CTAs de usuário deslogado geram
   `/login?redirectTo=...`, mas o único arquivo de login encontrado é
   `/auth/login.vue`. O destino gerado não corresponde a uma rota local confirmada.
3. **P1 — a página não é apenas orquestradora.** Ela concentra carregamento,
   estado, filtragem, decisão de fluxo, formatação e toda a renderização, sem
   componentes próprios e com apenas `useTemaEntidade` extraído.
4. **P1 — contrato público permite seleção de entidade por query sem vínculo
   confirmado com o host.** Isso pode ser aceitável para catálogo público, mas a
   regra precisa ser explícita antes de consolidar o composable compartilhado.

Também foram encontrados riscos P1/P2 de contrato entre catálogo e checkout,
principalmente a seleção silenciosa de uma única oferta por programa e a
existência de uma RPC por UUID com `SECURITY INVOKER` que não é usada pela CTA
normal da página, mas é usada pelo checkout quando há `id_oferta` na query.

Esses achados orientaram a implementação local. Não foram apagadas RPCs,
tabelas, policies, grants ou rotas compartilhadas.

## 1. Evidências locais confirmadas

### 1.1 Rota, guardas e sessão

| Elemento | Evidência | Resultado |
|---|---|---|
| Rota | `front_end/app/pages/oferta.vue` | Rota pública `/oferta`. |
| Layout | `oferta.vue:4` | `definePageMeta({ layout: false })`; não passa pelo layout autenticado. |
| Redirect do módulo Supabase | `front_end/nuxt.config.ts:32-42` | `/oferta` está em `redirectOptions.exclude`. |
| Middleware global | `front_end/app/middleware/permissao.global.ts:15-36` | Inicializa a sessão, mas usuário anônimo passa; usuário logado só é barrado se a rota estiver no catálogo de permissões. |
| Catálogo de permissões | `front_end/app/utils/catalogoPermissoes.ts:13-40` | `/oferta` não está catalogada; não há gate de papel para a vitrine. |
| Sessão na página | `oferta.vue:7` | `useSupabaseUser()` é usado somente para CTA e consulta de inscrições. |
| Escrita direta | busca completa | Não há `$fetch` de escrita nem `supabase.auth`/`.from()` diretamente na página. |

O comportamento pretendido é coerente com uma vitrine pública: anônimo pode
ler o catálogo; sessão apenas altera o botão e habilita a verificação de
inscrições próprias. Porém, `fetchData()` não espera explicitamente a hidratação
da sessão: se `user.value` ainda estiver nulo no momento da leitura, a verificação
de inscrições não é repetida.

### 1.2 Componentes e composables

`oferta.vue` não importa componentes de domínio. Toda a árvore visual está no
template da própria página:

- header, navegação, logo e CTA de sessão: `oferta.vue:164-213`;
- hero/branding textual: `oferta.vue:215-238`;
- filtro por área: `oferta.vue:240-274`;
- skeleton, vazio e grid: `oferta.vue:276-304`;
- card, preço, carga horária, datas e CTA: `oferta.vue:305-440`;
- rodapé: `oferta.vue:444-460`.

O único composable chamado é `useTemaEntidade()` (`oferta.vue:140-161`). Ele
resolve e aplica branding, tema e logo, mas não carrega o catálogo nem decide o
destino da inscrição.

Não há, nesta página, um `useCatalogoPublico`, `useOfertaPublica` ou equivalente.
Os tipos também são predominantemente `any[]`, `Record<string, any>` e
parâmetros `prog: any`/`of: any`.

### 1.3 Leituras e momentos em que ocorrem

| Momento | Leitura/chamada | Condição | Efeito |
|---|---|---|---|
| `onMounted` (`oferta.vue:144-151`) | `GET /api/entidade/dominio` via `aplicarTemaDaEntidadePublica` | Sempre | Resolve branding/tema por domínio ou `id_entidade` da query. |
| `onMounted` → `fetchData` | `GET /api/public/programas` | Sempre | Carrega programas com `id_entidade` local. |
| `onMounted` → `fetchData` | `GET /api/public/areas` | Sempre | Carrega filtros de área com `id_entidade` local. |
| `onMounted` → `fetchData` | `GET /api/public/ofertas` | Sempre | Carrega ofertas públicas com `id_entidade` local. |
| Após catálogo | `POST /api/form/inscricoes-lote` | Somente se `user.value` existir e houver processos | Consulta somente inscrições do usuário, por IDs coletados dos programas. |
| Clique em área | Nenhuma chamada | Sempre local | Apenas muda `activeArea` e o `computed` `filteredProgramas`. |
| Clique em CTA | Navegação | Conforme programa/sessão | Vai para formulário, checkout ou `/login` legado. |

As três leituras de catálogo usam `Promise.allSettled`; uma falha não impede as
outras. O `loading` termina mesmo com respostas parciais. A página só registra
explicitamente a falha de ofertas; falhas de programas e áreas resultam em
listas vazias sem mensagem específica.

Não há escrita em tabela nesta página. As escritas começam somente nos destinos:

- formulário seletivo: respostas, arquivos e inscrição/matrícula;
- checkout: pedido, eventual matrícula gratuita e/ou sessão Stripe.

### 1.4 Decisão de destino

`getFormUrl(prog)` (`oferta.vue:98-122`) implementa:

1. `exige_processo_seletivo = true` →
   `/form/seletivo/estudante/:area/:programa?id_processo_seletivo=...`;
2. sem processo seletivo, mas com oferta → `/checkout/:slug`;
3. sem processo e sem oferta → formulário seletivo genérico;
4. em todos os casos, usuário deslogado recebe `/login?redirectTo=...`.

O caso 4 é uma inconsistência local confirmada: os links existentes e o módulo
usam `/auth/login`, e `front_end/app/pages/auth/login.vue` é o único arquivo de
login encontrado. O `redirectTo` é aceito por `auth/login.vue:143-171`, mas a
rota gerada pela página não é `/auth/login`.

Há ainda uma decisão silenciosa de cardinalidade:

```ts
for (const of of ofertas.value) {
  map[of.programa_id] = of
}
```

Se houver mais de uma oferta pública para o mesmo programa, a última resposta
recebida na ordenação da RPC vence sem regra de preço, período ou prioridade.
O banco remoto hoje possui uma oferta, mas a constraint observada é única por
`(id_entidade, slug)`, não por programa.

## 2. Branding, domínio e catálogo multi-entidade

### 2.1 Caminhos locais

O branding usa `useTemaEntidade`:

- sem query, chama `/api/entidade/dominio` sem ID e deixa o BFF resolver pelo
  host (`useTemaEntidade.ts:70-82`);
- com `?id_entidade=`, passa esse ID ao BFF;
- guarda o ID retornado em `entidadePublica`, mas `oferta.vue` não usa esse ID
  para carregar programas, áreas ou ofertas.

O catálogo usa outro caminho:

```ts
const idEntidade = computed(
  () => (route.query.id_entidade as string) || fallbackId,
)
```

com `fallbackId = 00ca60ea-6667-482d-8a96-09b877707b08` (`oferta.vue:16-19`).

### 2.2 BFF e RPC de branding

`front_end/server/api/entidade/dominio.get.ts`:

- aceita `id`, `id_entidade` ou `id_empresa` na query;
- sem ID, resolve o host da requisição;
- sem sessão, chama `app_resolver_entidade_por_dominio` ou
  `app_resolver_entidade_por_id`;
- com sessão, chama os resolvers `_auth`;
- retorna somente `success`, `id`, `nome`, `url`, `tema` e `branding` para o
  navegador (`dominio.get.ts:82-90`).

No remoto, confirmado por `pg_proc`:

| RPC | SECURITY | `search_path` | Execução observada |
|---|---|---|---|
| `app_resolver_entidade_por_dominio(text)` | `DEFINER` | `public` | `PUBLIC`, `service_role`; retorna também `dominios` e `produtos` quando chamado diretamente. |
| `app_resolver_entidade_por_id(uuid)` | `DEFINER` | `public` | `PUBLIC`, `anon`, `authenticated`, `service_role`; também retorna `dominios` e `produtos` diretamente. |
| `app_resolver_entidade_por_dominio_auth(text)` | `INVOKER` | `public, pg_temp` | `authenticated` בלבד. |
| `app_resolver_entidade_por_id_auth(uuid)` | `INVOKER` | `public, pg_temp` | `authenticated` בלבד. |

O texto `בלבד` acima significa “somente”; a observação é deliberada: os dois
resolvers autenticados não têm grant para `anon` no snapshot remoto.

A exceção `DEFINER` para a resolução pública de branding é compatível com o
fluxo pré-login, mas há duas decisões ainda abertas:

- o RPC público devolve mais campos diretamente do que o BFF expõe;
- o `search_path` remoto do resolver público está em `public`, enquanto o padrão
  de hardening local usa `public, pg_temp`.

Isso deve ser tratado como revisão específica do resolver, não como extração de
componente.

### 2.3 Evidência remota da divergência

Consulta read-only ao banco remoto encontrou:

| Entidade | ID | Domínios | Áreas | Programas | Ofertas públicas ativas |
|---|---|---|---:|---:|---:|
| `educlick_modelo` | `00ca60ea-6667-482d-8a96-09b877707b08` | `educlick.com.br`, `www.educlick.com.br`, `localhost` | 2 | 1 | 1 |
| `ensi` | `a556bb28-92ef-4a36-9c62-0a6dff5217db` | `ensi.educlick.com.br`, `www.ensi.educlick.com.br` | 0 | 0 | 0 |

Logo, em `ensi.educlick.com.br`:

- branding: tende a resolver `ensi` pelo host;
- catálogo de `/oferta`: usa comprovadamente o fallback `educlick_modelo`, na
  ausência de `?id_entidade`;
- resultado esperado: branding ENSI com áreas/programas/ofertas da entidade
  modelo, em vez de catálogo vazio da ENSI.

Este é o principal bloqueio do lote. A correção deve definir uma fonte única de
verdade para entidade antes de criar um composable de catálogo.

## 3. Cadeia BFF → RPC → tabelas

### 3.1 Catálogo de programas

**Caller:** `oferta.vue:25-27`; também `LandingCursos.vue:40-43`.  
**BFF:** `server/api/public/programas.get.ts`.

O BFF:

- cria `serverSupabaseClient(event)`;
- aceita `id_entidade` da query;
- aplica o mesmo UUID fallback `educlick_modelo` se ausente;
- chama `aca_get_programas_publicos(p_id_entidade uuid)`;
- retorna `{ success: true, itens: data }`.

RPC remota confirmada:

- `SECURITY DEFINER`;
- `SET search_path TO public, pg_temp`;
- executável por `anon`, `authenticated` e `service_role`;
- filtra `aca_programa.id_entidade = p_id_entidade`;
- exige `aca_processo_seletivo` relacionado à entidade e
  `ps.data_fim >= NOW()`;
- retorna `id`, `id_processo_seletivo`, curso, área, descrição, flags de
  processo/gratuidade, datas e carga horária calculada.

Tabelas lidas pelo corpo remoto:

- `aca_programa`;
- `aca_processo_seletivo`;
- `aca_curso`;
- `aca_area`;
- `aca_ciclo_programa`;
- `aca_ciclo`;
- `aca_modulo_componente`.

Ponto de contrato: a RPC usa `INNER JOIN aca_processo_seletivo`. Portanto, um
programa de matrícula direta sem processo relacionado não chega ao array de
programas, embora a página contenha uma branch para checkout direto.

### 3.2 Áreas

**Caller:** `oferta.vue:28-30`; também `LandingCursos.vue:40-43`.  
**BFF:** `server/api/public/areas.get.ts`.

O BFF aceita `id_entidade`, aplica fallback e chama
`aca_get_areas_publicas(uuid)`. A RPC remota:

- é `SECURITY DEFINER`;
- usa `search_path = public, pg_temp`;
- possui grant para `anon`, `authenticated` e `service_role`;
- lê somente `aca_area` filtrando `id_entidade`;
- retorna apenas `id` e `nome_area`.

### 3.3 Ofertas públicas

**Caller:** `oferta.vue:31-33`; também `LandingCursos.vue` e a página de
formulário.  
**BFF:** `server/api/public/ofertas.get.ts`.

O BFF exige `id_entidade`, aceita opcionalmente `id_area`, chama
`com_get_ofertas_publicas(uuid, uuid)` e devolve o JSON da RPC diretamente.

RPC remota confirmada:

- `SECURITY DEFINER`;
- `SET search_path TO public, pg_temp`;
- executável por `PUBLIC`, portanto também por `anon`, além de
  `authenticated` e `service_role`;
- filtra `com_oferta.id_entidade = p_id_entidade`;
- exige oferta ativa, visibilidade `publica` e janela de disponibilidade;
- opcionalmente filtra a área pelo programa;
- retorna preço, pagamento, recorrência, produto, programa, curso, área e
  processo seletivo ativo, quando houver.

Tabelas lidas:

- `com_oferta`;
- `com_produto`;
- `aca_programa`;
- `aca_curso`;
- `aca_area`;
- `aca_processo_seletivo`.

O remoto não possui inconsistência atual entre as entidades desses três níveis:
consulta read-only encontrou zero divergências `oferta.id_entidade` versus
`produto.id_entidade` e zero divergências `produto.id_entidade` versus
`programa.id_entidade`, em um total remoto de uma oferta. Isso é evidência do
estado atual, não uma constraint que impeça divergência futura.

### 3.4 Verificação de inscrição própria

**Caller:** somente `oferta.vue:75-78` no inventário local.  
**BFF:** `server/api/form/inscricoes-lote.post.ts`.

O BFF não exige sessão explicitamente. Ele recebe `ids_processos` e chama
`aca_verificar_inscricoes_lote(uuid[])`.

RPC remota confirmada:

- `SECURITY DEFINER`;
- `SET search_path TO public, pg_temp`;
- `proacl` remoto contém `PUBLIC`, `anon`, `authenticated` e `service_role`;
- ignora um `user_expandido` enviado pelo cliente;
- resolve `user_expandido.id` por `user_expandido.id_user = auth.uid()`;
- consulta `aca_processo_seletivo_inscricoes` somente para esse ID;
- retorna `{ success: true, inscritos: { [id_processo]: true } }`.

A identidade de negócio está, portanto, no `user_expandido`; a página não envia
`auth.users.id` nem `user_expandido` no payload. Para anônimo, `auth.uid()` tende
a não encontrar usuário e o retorno esperado é mapa vazio; isso precisa ser
confirmado por teste HTTP com anon, porque a execução direta da função pelo
executor MCP retornou `permission denied` para outra RPC e não reproduz o papel
HTTP do BFF.

## 4. Tabelas, identidade e auditoria

### 4.1 Colunas relevantes confirmadas no remoto

| Tabela | Colunas consumidas pelo fluxo | Identidade/auditoria |
|---|---|---|
| `aca_area` | `id`, `nome_area`, `id_entidade` | `criado_por → user_expandido(id)`, `criado_em`. |
| `aca_programa` | `id`, `id_curso`, `descricao`, `id_entidade`, `id_area`, `gratuito`, `exige_processo_seletivo` | `criado_por` e `modificado_por → user_expandido(id)`, timestamps. |
| `aca_processo_seletivo` | `id`, `id_programa`, `id_entidade`, nome e datas | `criado_por` e `modificado_por → user_expandido(id)`, timestamps. |
| `aca_ciclo_programa` / `aca_ciclo` | vínculos de ciclo e datas para carga horária | `criado_por`/`modificado_por → user_expandido(id)` quando presentes. |
| `aca_modulo_componente` | `id_modulo`, `carga_horaria` | `criado_por`/`modificado_por → user_expandido(id)`. |
| `com_produto` | `id`, `id_entidade`, `id_programa`, `nome_produto`, `is_ativo` | `criado_por`/`modificado_por → user_expandido(id)`. |
| `com_oferta` | `id`, `id_entidade`, `id_produto`, `slug`, preço, visibilidade, janela | `criado_por`/`modificado_por → user_expandido(id)`. |
| `aca_processo_seletivo_inscricoes` | `id_usuario`, `id_programa`, `id_processo`, `id_entidade` | `id_usuario → user_expandido(id)`; `criado_por`/`modificado_por → user_expandido(id)`. |
| `user_expandido` | `id`, `id_user` | `id_user → auth.users(id)`; é a ponte para a sessão, não a identidade de negócio das inscrições. |

Na página `/oferta` não há preenchimento de `criado_por`, `modificado_por`,
`id_usuario` ou qualquer outra coluna de auditoria. A única leitura de identidade
é feita dentro da RPC de inscrições próprias, por `auth.uid()` →
`user_expandido.id_user` → `user_expandido.id`.

### 4.2 RLS/helpers e cenários allow/deny

Todas as tabelas de catálogo e inscrição observadas no remoto estão com RLS
habilitada. Os cenários são:

| Cenário | Evidência | Resultado esperado |
|---|---|---|
| Anon lê diretamente `aca_programa`, `aca_area`, `aca_processo_seletivo` | Policies são administrativas/membros autenticados | Negado ou sem linhas; a vitrine depende das RPCs públicas. |
| Anon lê diretamente oferta pública | `com_policy_select_public_oferta` filtra ativa, pública e janela | Pode ler somente linhas que a policy permitir; produto/programa ainda têm policies próprias. |
| Anon chama RPCs de catálogo | Grants públicos e funções `DEFINER` | A RPC aplica seus filtros por entidade/status; RLS das tabelas não é o controle efetivo dentro do corpo `DEFINER`. |
| Usuário autenticado consulta própria inscrição | RPC usa `auth.uid()` e `user_expandido` | Pode retornar somente o próprio mapa de processos. |
| Usuário tenta consultar inscrição de terceiro | Não há `p_id_usuario` aceito pela RPC | O ID do cliente não controla o sujeito; a RPC deriva o sujeito da sessão. |
| Admin/membro lê catálogo diretamente | Policies usam papel e claim `entidades` | Permitido conforme papel/entidade, fora do caminho público da página. |
| Usuário lê `user_expandido` de terceiro | Policy limita `id_user = auth.jwt()->>'sub'` | Negado; a RPC de inscrição usa `DEFINER` para fazer a resolução necessária. |

As RPCs públicas de catálogo não usam helper de domínio para validar se
`p_id_entidade` corresponde ao host. Elas confiam no UUID recebido e aplicam
escopo por entidade dentro da consulta. Como o BFF aceita query e o catálogo
público não é secreto, isso pode ser uma decisão válida, mas não está
documentada como contrato multi-tenant da página.

## 5. Comparação com `LandingCursos.vue`

`front_end/app/components/landing/ensi/LandingCursos.vue` é a referência mais
próxima, mas não é um componente reutilizado por `/oferta`.

### Semelhanças

- ambas fazem três chamadas públicas para programas, áreas e ofertas;
- ambas mantêm `programas`, `areas`, `ofertas` e `activeArea` locais;
- ambas criam `ofertasPorPrograma` por `programa_id`;
- ambas filtram por área e exibem preço/carga horária;
- ambas concentram fetch, regras e renderização em um único arquivo;
- a landing encaminha o usuário para `/oferta` para continuar.

### Diferenças relevantes

| Ponto | `/oferta` | `LandingCursos.vue` |
|---|---|---|
| Entidade | query ou UUID fixo local | aguarda `aplicarTemaDaEntidadePublica()` e usa o ID retornado. |
| Sessão | usa `useSupabaseUser()` | não verifica sessão. |
| Inscrições | chama `inscricoes-lote` | não chama. |
| CTA | formulário/checkout/login | somente `/oferta`. |
| Paginação | não tem | pagina quatro cursos. |
| Resposta de ofertas | espera objeto `{ success, itens }` | aceita array ou objeto. |
| Branding | aplica em paralelo ao catálogo | resolve branding antes de montar as chamadas. |

A diferença de resolução de entidade é a evidência de que os dois arquivos não
compartilham um contrato único. A extração deve partir de uma regra de entidade
aprovada, não simplesmente copiar a lógica de um para o outro.

## 6. Classificação de riscos

### P0 — bloquear implementação da página

**P0.1 — entidade do branding e entidade do catálogo divergentes.**  
Confirmado pelo código e pelo estado remoto: `ensi` tem domínio próprio e zero
programas/ofertas, enquanto o fallback da página aponta para `educlick_modelo`,
que tem catálogo ativo. Não chamar isto de falha de autorização sem testar a
intenção de negócio; é, entretanto, um bloqueio de contrato multi-entidade.

### P1 — corrigir antes de considerar o fluxo fechado

**P1.1 — login de visitante aponta para `/login`.**  
A rota encontrada é `/auth/login`; a query `redirectTo` só é processada nessa
segunda rota. O caminho de CTA deslogado precisa ser testado e corrigido antes
do aceite.

**P1.2 — página não respeita a fronteira de componentização.**  
Fetch, estado, filtros, regra de destino e markup estão juntos. Componentizar
sem primeiro fechar entidade, cardinalidade de oferta e contratos BFF/RPC apenas
distribuiria uma regra ainda ambígua.

**P1.3 — seleção de entidade via query sem contrato de host.**  
`?id_entidade` sobrepõe domínio no BFF de branding e no catálogo. A validade de
expor o catálogo público de outra entidade precisa ser decisão explícita.

**P1.4 — branch de matrícula direta depende de RPC de programas que exige
processo seletivo ativo.**  
O ramo existe na página, mas a RPC de programas usa `INNER JOIN` em processo
seletivo. O banco atual não tem programa direto para confirmar o caso, portanto
é um risco de contrato, não uma regressão observada.

**P1.5 — oferta por UUID no checkout tem contrato diferente.**  
`com_get_oferta_por_id(uuid)` está `SECURITY INVOKER`, tem grant público no
snapshot e não tem `search_path` explícito. A CTA normal de `/oferta` usa slug,
mas `useCheckout` usa a rota por UUID quando `?id_oferta` existe. Esse caminho
precisa de teste autenticado/anônimo e revisão própria; não deve ser alterado
nesta auditoria.

**P1.6 — hardening do resolver público não está alinhado com o padrão local.**  
O remoto mostra `search_path=public` para os resolvers públicos, enquanto a
migration local de hardening usa `public, pg_temp` para outras funções. A decisão
de ajustar isso deve ficar no lote de RPCs/branding, preservando assinatura e
retorno.

### P2 — melhoria depois dos contratos

**P2.1 — tipos de catálogo são `any`.**  
Isso oculta divergências entre respostas de programas/ofertas e torna arriscada
a extração.

**P2.2 — falhas parciais não têm estado visual específico.**  
`Promise.allSettled` permite que a página mostre “nenhum programa” quando uma
RPC falha, sem diferenciar erro de catálogo vazio.

**P2.3 — duplicação com `LandingCursos`.**  
A duplicação deve ser removida somente depois de definir entidade, formato de
resposta e política de sessão.

**P2.4 — formatação e markup na página.**  
`formatDate`, `formatValor`, logo, header, card e footer podem virar unidades
testáveis após o contrato ser fechado.

## 7. Hipóteses, bloqueios e limites da confirmação

### Confirmado

- rota pública, exclusão do redirect Supabase e ausência de permissão catalogada;
- chamadas locais, payloads e respostas esperadas de cada BFF;
- assinaturas, `SECURITY`, `search_path`, grants e definições remotas das RPCs
  principais;
- tabelas, colunas de entidade e FKs de auditoria para `user_expandido`;
- RLS habilitada e policies relevantes;
- divergência entre o UUID fallback e os domínios/entidades remotos;
- ausência de inconsistência atual entre entidade de oferta, produto e programa
  no único registro de oferta remoto;
- `npm run typecheck` passou.

### Não confirmado e que deve permanecer bloqueado

- comportamento HTTP real em produção de `/oferta` nos hosts educlick e ENSI;
- resposta da RPC quando chamada como `anon` e como `authenticated` pelo BFF;
- hidratação efetiva de `useSupabaseUser()` antes de `fetchData()` em navegador;
- existência futura de múltiplas ofertas públicas para o mesmo programa;
- contrato pretendido para permitir `?id_entidade` diferente do domínio;
- comportamento do checkout por UUID com anon/authenticated.

A execução direta de `SELECT public.aca_get_programas_publicos(...)` pelo
executor MCP não foi aceita por `permission denied for function`; isso não é
tratado como comportamento anon/authenticated, pois o executor não reproduziu o
papel HTTP do BFF. A análise remota de metadata, definições, policies e dados
agregados permaneceu somente leitura.

## 8. Roteiro Playwright do inventário inicial

Esta seção preserva o roteiro definido antes da implementação. A especificação
executada e seus resultados estão registrados na atualização final da seção 12.

### 8.1 Visitante no domínio EduClick

1. Abrir `https://educlick.com.br/oferta` sem storage state.
2. Interceptar:
   - `GET /api/entidade/dominio`;
   - `GET /api/public/programas`;
   - `GET /api/public/areas`;
   - `GET /api/public/ofertas`.
3. Confirmar que as três respostas têm status esperado e o mesmo
   `id_entidade` do branding.
4. Confirmar que áreas, programas e ofertas ficam no mesmo tenant.
5. Selecionar uma área e verificar que somente os cards daquela área aparecem.
6. Clicar numa CTA de processo seletivo e confirmar a rota de login. O teste
   deve falhar na versão atual se o destino continuar `/login`.

### 8.2 Visitante no domínio ENSI

1. Abrir `https://ensi.educlick.com.br/oferta` sem sessão.
2. Confirmar `branding.id = a556bb28-92ef-4a36-9c62-0a6dff5217db`.
3. Confirmar que os três endpoints de catálogo recebem esse mesmo ID, ou que a
   tela fica vazia se essa entidade continuar sem catálogo.
4. Proibir como regressão: branding ENSI com itens cujo `id_entidade` seja
   `educlick_modelo`.

### 8.3 Usuário autenticado

1. Abrir `/oferta` com storage state de aluno.
2. Confirmar que `POST /api/form/inscricoes-lote` só ocorre depois do catálogo.
3. Confirmar payload com `ids_processos` e ausência de `id_user`/`auth_id` do
   cliente.
4. Para um processo inscrito, verificar “Já Inscrito”.
5. Para um processo não inscrito, verificar CTA normal.

### 8.4 Caminho de checkout

1. Selecionar programa sem processo e com oferta.
2. Confirmar navegação para `/checkout/:slug`.
3. Confirmar que o checkout carrega a oferta pela mesma entidade.
4. Não confirmar pagamento apenas pela URL de retorno; o estado persistido e o
   webhook devem ser testados no lote de pagamentos.

### 8.5 Falhas e segurança de exposição

- simular falha de `/api/public/areas` e verificar estado distinto de “zero áreas”;
- chamar `/api/form/inscricoes-lote` sem sessão e confirmar mapa vazio sem erro
  que revele dados;
- chamar catálogo com UUID de outra entidade e registrar se isso é permitido
  pelo contrato público aprovado;
- testar query `id_oferta` no checkout anônimo e autenticado separadamente.

## 9. Roteiro manual para o usuário

Depois de uma implementação autorizada, testar:

1. `educlick.com.br/oferta`: branding EduClick, áreas, cursos e preços;
2. `ensi.educlick.com.br/oferta`: branding ENSI e catálogo correspondente;
3. visitante: clicar em “Acessar”, “Comprar” e “Matricular” e confirmar retorno
   para `/auth/login` com preservação do destino;
4. usuário logado sem inscrição: confirmar CTA e abertura do formulário/checkout;
5. usuário logado já inscrito: confirmar “Já Inscrito”;
6. filtro de cada área e estado vazio;
7. voltar da página de login e verificar que o destino original é preservado;
8. abrir um checkout por slug e conferir que a oferta pertence ao tenant ativo;
9. abrir diretamente um checkout com `id_oferta` apenas depois de o contrato da
   RPC por UUID ser aprovado.

## 10. Recomendações registradas antes da implementação

As recomendações abaixo são o histórico da ordem de trabalho; elas foram
executadas na implementação local descrita na seção 12:

1. decidir e documentar a fonte única da entidade: domínio, query, sessão e
   fallback local;
2. corrigir/verificar a rota de login das CTAs;
3. decidir se programas de matrícula direta precisam aparecer na RPC de
   programas ou se devem ser derivados exclusivamente do catálogo de ofertas;
4. decidir a cardinalidade de ofertas por programa e o critério de seleção;
5. revisar o lote de branding/RPCs: resolver público `DEFINER`, retorno mínimo,
   grants e `search_path`;
6. extrair um composable de catálogo público que receba o ID de entidade já
   resolvido e preserve os BFFs atuais;
7. separar componentes de filtro, card e estados de catálogo;
8. adicionar Playwright para educlick, ENSI, anônimo, autenticado, erro e
   redirecionamento;
9. somente depois comparar o diff com `LandingCursos.vue` e decidir o que pode
   ser compartilhado.

### Arquivos alterados nesta etapa

- `documentacao/planos/a_fazer/auditoria-paginas-verticais/05-oferta.md`

## 11. Histórico da implementação parcial posterior à auditoria

Foi aplicado somente o sublote de leitura pública da vitrine:

- a página aguarda a resolução de branding/domínio antes de carregar o catálogo;
- programas, áreas e ofertas usam o `id_entidade` resolvido, sem fallback fixo
  dentro da página;
- a leitura foi extraída para `front_end/app/composables/useCatalogoPublico.ts`;
- CTAs anônimas apontam para `/auth/login`;
- estados de erro de resolução/carregamento passaram a ser visíveis;
- os endpoints, payloads, RPCs e BFFs existentes foram preservados;
- nenhum banco, migration, RPC, RLS, grant ou callback de pagamento foi alterado.

Evidências locais:

- `npm run typecheck`: aprovado;
- Playwright público: `1 passed` na primeira iteração;
- os três BFFs `/api/public/programas`, `/api/public/areas` e
  `/api/public/ofertas` responderam `200` no teste com fallback de entidade
  configurado somente no processo local.

Validação manual do usuário em 2026-11-30: a vitrine abriu corretamente e os
fluxos visuais observados funcionaram sem regressão.

Esse registro descreve apenas a primeira iteração e foi superado pela revisão
final da seção 12.

## 12. Revisão final da página — 2026-12-01

O fluxo público foi fechado localmente como unidade vertical:

```text
/oferta → componentes oferta/* → useCatalogoPublico
→ /api/public/{programas,areas,ofertas}
→ RPCs de catálogo → tabelas acadêmicas/comerciais → RLS/ACL
```

Também foi revisada a consulta de inscrições próprias:

```text
/oferta → /api/form/inscricoes-lote
→ aca_verificar_inscricoes_lote → user_expandido + inscrições próprias
```

Evidências da revisão:

- entidade do catálogo passa a ser resolvida pelo host; o fallback fica restrito
  ao localhost e a query não pode trocar o tenant de um domínio real;
- header, hero, filtros, estado, card e footer foram extraídos da página;
- sessão aceita a hidratação do Supabase e do store global; o BFF continua
  derivando a identidade no servidor;
- CTAs anônimas preservam o destino em `/auth/login?redirectTo=...`;
- múltiplas ofertas por programa não são reduzidas silenciosamente a uma só;
- a migration local mantém `SECURITY DEFINER` apenas nas leituras públicas de
  catálogo, fixa `search_path`, remove `PUBLIC/service_role` e limita a
  verificação de inscrições a `authenticated` com `SECURITY INVOKER`;
- a revisão remota confirmou assinaturas, corpos, `search_path`, grants e
  policies relevantes por leitura somente;
- `npm run typecheck`: aprovado;
- suíte oficial Playwright público + autenticado: 7 testes aprovados, sendo 4
  cenários da página e 3 autenticações do setup;
- o teste manual do usuário confirmou a abertura da vitrine.

`supabase db lint --local` não pôde executar porque o stack local não estava
escutando em `127.0.0.1:54322`; isso foi classificado como pré-condição de
ambiente, não como falha de sintaxe da migration. A validação final da
migration deve ocorrer quando o stack local estiver disponível.

O código da página está fechado e as migrations
`20261130100000_harden_post_signup_account_link.sql`,
`20261130110000_harden_public_edital_inscription_identity.sql` e
`20261201100000_harden_oferta_public_catalog_acl.sql` aparecem como aplicadas
no remoto. A validação restante é comportamental nos domínios reais
`educlick.com.br` e `ensi.educlick.com.br`; por isso o relatório ainda não foi
movido para `realizados`.

### 12.1 Revisão do executor — 2026-12-03

A revisão adicional confirmou que o lote `/oferta` está fechado no código local
sem ampliar o escopo para checkout ou outras páginas comerciais:

- `oferta.vue` apenas coordena resolução de branding, estado do catálogo e
  composição dos componentes;
- o estado autenticado do header aguarda a hidratação da sessão, evitando
  mismatch entre SSR (`Entrar`) e cliente (`Meus Cursos`);
- `useCatalogoPublico` concentra as chamadas BFF, o estado `activeArea`, a
  lista `filteredProgramas`, a ação `selectArea`, CTAs, estados de erro e
  verificação de inscrições próprias;
- os componentes `oferta/*` não fazem leitura de dados nem acessam Supabase;
- os BFFs públicos resolvem a entidade no servidor; em host real, um
  `id_entidade` enviado pelo cliente só é aceito se coincidir com o host, e o
  fluxo normal da página não o inventa;
- a consulta pós-login usa `aca_verificar_inscricoes_lote` como `INVOKER`,
  somente `authenticated`, derivando o sujeito por `auth.uid()` →
  `user_expandido`;
- as leituras públicas permanecem `DEFINER` por serem a exceção pré-login,
  com `search_path` fixo e sem `service_role`;
- `git diff --check` passou e não há `.from()` no escopo da página, composable,
  componentes e BFFs do catálogo;
- `npm --prefix front_end run typecheck` passou;
- Playwright público: 3 testes aprovados;
- Playwright autenticado: 1 teste aprovado usando o storage state existente.

O primeiro erro do Playwright ocorreu antes da execução dos testes porque o
Chromium foi bloqueado pelo sandbox; a repetição autorizada passou. Não foi
criada migration nova nesta revisão e nenhum SQL remoto foi executado por este
executor.

### 12.2 Validação dos domínios reais — 2026-12-03

Os dois domínios responderam `HTTP 200` em `/oferta` e nos BFFs públicos.
Também foi confirmada a resolução correta do tenant:

| Domínio | Entidade resolvida | Catálogo retornado |
|---|---|---|
| `educlick.com.br` | `educlick_modelo` (`00ca60ea-6667-482d-8a96-09b877707b08`) | vazio |
| `ensi.educlick.com.br` | `ensi` (`a556bb28-92ef-4a36-9c62-0a6dff5217db`) | vazio |

A consulta read-only ao remoto explicou o catálogo vazio:

- `educlick_modelo` possui 1 programa, 1 produto e 1 oferta, mas o processo
  seletivo terminou em `10/07/2026` e a oferta terminou em `01/08/2026`;
- `ensi` não possui áreas, programas, produtos ou ofertas cadastrados;
- as RPCs públicas filtram corretamente por entidade, visibilidade, atividade e
  janela de disponibilidade, portanto não devem retornar esses registros fora
  da janela.

Resultado: a resolução de domínio/tenant está aprovada. Ainda não é possível
validar visualmente os cards, filtros e CTAs em produção porque não existe uma
oferta vigente em nenhum dos dois domínios. Isso é uma pendência de dados de
teste/produto, não uma falha confirmada da página.

O teste manual final deve ser repetido depois que houver uma oferta vigente,
cobrindo catálogo, filtro por área, CTA anônima para `/auth/login` e, quando
aplicável, checkout ou formulário seletivo. A auditoria de checkout permanece
separada.
