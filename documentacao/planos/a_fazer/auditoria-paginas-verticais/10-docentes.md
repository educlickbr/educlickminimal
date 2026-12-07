# Auditoria vertical — `/docentes`

## Estado

Inventário local e remoto concluído. A primeira fatia de hardening e
componentização foi implementada, a migration foi aplicada no remoto e passou
no typecheck, build e smoke da rota. As quatro abas foram validadas no fluxo
administrativo. Permanece pendente o tratamento do problema de hidratação do
shell compartilhado.

## Fluxo da página

`/docentes` é uma tela administrativa com quatro abas:

- Editais: CRUD de editais e associação opcional de formulário;
- Seleção: inscrições e avaliação de candidatos;
- Docentes: cadastro, edição, vínculos, convites e valor hora/aula;
- Currículos: leitura e tratamento de propostas públicas.

O contrato desejado permanece:

```text
página orquestradora → componentes visuais → composables → BFF → RPC → RLS
```

`user_expandido.id` continua sendo a identidade de negócio. `auth.uid()` só
deve ser usado para validar a sessão e as relações de autenticação.

## Inventário de chamadas

### BFFs administrativos

Os endpoints abaixo são usados pela tela e devem exigir sessão autenticada e
entidade resolvida pelo domínio. O `id_entidade` enviado pelo cliente pode
permanecer apenas como asserção de compatibilidade, validada contra a entidade
da sessão:

| Grupo | Endpoints | RPCs principais |
|---|---|---|
| Editais | `editais.get/post/delete`, `editais-dropdown.get` | `aca_get_editais_docente`, `aca_upsert_edital_docente`, `aca_delete_edital_docente`, `aca_get_editais_para_dropdown` |
| Seleção | `inscricoes.get/post` | `aca_get_inscricoes_edital`, `aca_avaliar_inscricao_docente` |
| Docentes | `docentes.get/post/delete`, `cadastro-completo.post`, `docente-detalhes.get` | `aca_get_docentes`, `aca_upsert_docente`, `aca_toggle_docente`, `aca_criar_docente_completo` |
| Vínculos | `componentes.get`, `vinculos.get/post` | `aca_get_componentes_para_vinculo`, `aca_get_vinculos_docente`, `aca_upsert_vinculos_docente` |
| Dados | `atualizar-dados.post`, `valor-hora-aula.post` | `aca_upsert_resposta_form`, `aca_set_valor_hora_aula` |
| Currículos administrativos | `curriculos.get/post/delete` | `aca_get_propostas_docente`, `aca_marcar_visto_proposta`, `aca_considerar_proposta`, `aca_delete_proposta_docente` |

As rotas de convite por webhook não são RPCs e precisam validar a sessão antes
de disparar uma ação administrativa.

### Exceções públicas preservadas

`curriculos.post` também atende o envio público de proposta (`acao=
enviar_proposta`). Esse ramo não deve ser misturado com as ações administrativas
de marcar, considerar ou excluir. A RPC pública `aca_inserir_proposta_publica`
é uma exceção explícita, com escopo mínimo, `search_path` fixo e somente
grants necessários para o fluxo público. Ela não deve expor leitura de dados
administrativos.

`gerar-codigo` e `verificar-codigo` participam do onboarding do docente e
precisam de revisão própria de caller e identidade antes de remover
`SECURITY DEFINER`; não são autorização para manter `service_role` como
caller da aplicação.

## Achados locais

### P0 — autorização no BFF

Os BFFs de `server/api/docentes/*.ts` em geral criam o cliente Supabase e
chamam RPCs sem `requireAuthenticatedEntity`. Isso deixa a autorização
dependente apenas da RPC/RLS e permite que o cliente forneça a entidade como
seleção. A correção foi aplicada localmente seguindo o padrão já usado em
processos e matrículas:

```ts
const query = getQuery(event)
const { client, idEntidade } = await requireAuthenticatedEntity(
  event,
  typeof query.id_entidade === "string" ? query.id_entidade : null,
)
```

Para mutações, a entidade vem da sessão; IDs de edital, docente ou inscrição
continuam sendo validados pela RPC/RLS dentro dessa entidade.

### P0 — detalhes usam acesso direto a tabelas

`server/api/docentes/docente-detalhes.get.ts` consultava diretamente
`aca_docente` e `user_expandido` com `.from()`. A primeira correção local
substituiu isso por `aca_get_docente_detalhes_admin`, `SECURITY INVOKER`, com
retorno compatível e leitura protegida pelas RLS de `aca_docente`,
`user_expandido` e `aca_resposta_form`.

### P1 — entidade hardcoded no cliente

O fallback fixo foi removido de `useDocentesCore.ts`. A entidade agora vem da
sessão/entidade ativa e o servidor resolve e valida a entidade; não existe mais
fallback de uma empresa específica na página.

### P1 — página e componentes fazem coordenação de dados

As chamadas `$fetch` e a coordenação de carregamento das abas foram movidas
para composables (`useDocentesAcoes` e `useDocentesCadastroApi` incluídos), e
`ModalEdital` passou a receber dados por props. Ainda falta revisar a divisão
de validação/estado dos modais e confirmar que componentes compartilhados não
regrediram fora desta página.

### P1 — hidratação do shell compartilhado — resolvido localmente

O shell agora mantém o primeiro render SSR/client estável e só monta o
`FullPageMenu` e os controles dependentes da sessão após `sessionReady`, depois
de `initSession()`. O smoke do calendário também verifica que o console não
contém `hydration`/`mismatch`; a validação local passou.

### P1 — contrato de identidade

Os payloads administrativos usam `id_user_expandido` para respostas e
cadastro, o que deve ser preservado. Campos de auditoria hoje recebem
`event.context.user.id`, que é `auth.users.id`; isso só é válido se as colunas
de auditoria forem realmente `auth.users` e não `user_expandido`. A assinatura
remota e as colunas precisam ser conferidas antes de qualquer alteração.

## Contrato remoto verificado

As RPCs administrativas consultadas estão concedidas a `authenticated`, mas
várias ainda não têm `search_path` explícito: `aca_get_editais_docente`,
`aca_get_editais_para_dropdown`, `aca_get_inscricoes_edital`,
`aca_get_propostas_docente`, `aca_get_vinculos_docente`,
`aca_set_valor_hora_aula`, `aca_toggle_docente`, `aca_upsert_docente`,
`aca_upsert_edital_docente` e `aca_upsert_vinculos_docente`, entre outras.

Também foram confirmados estes pontos:

- `aca_get_docentes(uuid,text,integer,integer)` é `SECURITY DEFINER` e ainda
  tem ACL pública/`anon`/`service_role`; é candidata a `INVOKER` depois de
  comprovar a leitura via RLS.
- `aca_criar_docente_completo` possui duas assinaturas remotas, ambas
  `SECURITY DEFINER`, e a assinatura antiga deve ser preservada enquanto
  callers legados existirem. A mudança exige decidir se o fluxo administrativo
  pode operar com RLS como `authenticated` ou se precisa de helper limitado.
- `aca_inserir_proposta_publica` é uma exceção pública de escrita mínima; deve
  permanecer isolada do fluxo administrativo e não conceder `service_role` de
  forma explícita.
- `aca_gerar_codigo_verificacao` e `aca_verificar_codigo` são `SECURITY
  DEFINER` e concedidas a `anon` e `authenticated`; isso precisa ser comparado
  com os callers públicos de onboarding antes de qualquer patch.
- `frm_get_formularios_salvos` já está `SECURITY INVOKER`, com
  `search_path = public, pg_temp` e execução para `authenticated`.

## Implementação desta rodada

1. Hardening dos BFFs administrativos com `requireAuthenticatedEntity`, sem
   alterar payloads públicos nem remover rotas.
2. Criar a RPC de detalhes do docente, preservando a resposta observada.
3. Remover o fallback hardcoded de entidade e consolidar o bootstrap no
   composable/página.
4. Extrair ações dos componentes para composables, sem alterar o contrato
   visual nem os endpoints.
5. Criar e aplicar a migration `20261202100000_harden_docentes_vertical.sql` para
   a RPC de detalhes e a correção de `search_path` das RPCs administrativas
   confirmadas.
6. Rodar typecheck/build, smoke mockado e smoke real da rota `/docentes`.

## Pendências para fechar a página

- revisão final da migration aplicada e da RPC de detalhes, incluindo grants e RLS;
- revisão das duas assinaturas de cadastro completo;
- confirmar callers legados dos fluxos públicos de convite/código;
- repetir o teste administrativo após qualquer alteração no shell compartilhado;
- validação manual do usuário em produção após commit/push.

## Última passada — 2026-12-03

### Arquitetura e comportamento

- `front_end/app/pages/docentes/index.vue` permanece a orquestradora das quatro
  abas, dos modais e do painel; não acessa Supabase diretamente.
- Busca, paginação, mutações, convites, cadastro, avaliação e dashboard ficam
  nos composables/BFFs; os componentes de aba e modais renderizam e emitem
  intenções.
- Os BFFs administrativos resolvem sessão e entidade no servidor. A exceção
  pública de `curriculos.post` continua isolada no ramo explícito
  `enviar_proposta`.
- A identidade de negócio dos docentes permanece `user_expandido.id`.

### Achado corrigido no código local

`server/api/docentes/enviar-convite.post.ts` disparava o webhook do Power
Automate sem sessão, apesar de ser chamado pelo painel administrativo. O BFF
agora exige `requireAuthenticatedEntity` antes de aceitar o envio. O endpoint
`verificar-codigo` continua público de forma intencional para o onboarding do
docente convidado; ele não é usado como autorização administrativa.

### Migration local preparada

Arquivo: `supabase/migrations/20261203152100_harden_docentes_admin_acl.sql`.

- `aca_get_docentes(uuid,text,integer,integer)` passa a `SECURITY INVOKER`,
  fixa `search_path` e fica somente para `authenticated`.
- As duas assinaturas de `aca_criar_docente_completo` permanecem `DEFINER`
  apenas pela operação transacional que atravessa várias tabelas com RLS;
  ambas ganham guarda de sessão, papel e entidade e ficam sem `anon`,
  `service_role` e `PUBLIC`.
- `aca_gerar_codigo_verificacao` fica somente para `authenticated`.
- `aca_verificar_codigo` mantém `anon`/`authenticated` por ser onboarding
  público, mas perde `service_role`.
- `aca_inserir_proposta_publica` mantém somente `anon`/`authenticated` para o
  envio público de proposta e perde `service_role`/`PUBLIC`.

Essa migration ainda não foi aplicada no remoto nesta rodada. A consulta MCP
confirmou que, antes dela, `aca_get_docentes` ainda está `DEFINER` com ACL para
`PUBLIC`/`anon`/`service_role`; portanto a página só deve ser marcada como
fechada depois de aplicar e reconferir essa migration.

### Testes executados

- `npm --prefix front_end run typecheck`: aprovado; apenas o aviso conhecido
  de `addCustomTab` depreciado permaneceu.
- `git diff --check`: aprovado.
- `tests/e2e/docentes.admin.smoke.spec.ts`: aprovado isoladamente, cobrindo as
  quatro abas.
- `tests/e2e/docentes.admin.real.smoke.spec.ts`: aprovado localmente com RPCs
  reais e sem respostas `5xx` dos BFFs.
- A execução paralela inicial do mockado apresentou somente colisão de
  artefatos (`ENOENT` no trace); a repetição isolada passou.
- Produção sem sessão: `/docentes` redireciona para login, `/api/docentes/editais`
  retorna `401` e o dashboard redireciona para login. Localmente, o novo
  `/api/docentes/enviar-convite` retorna `401` sem sessão.

### Estado para fechamento

A interface está pronta para validação manual, mas o fechamento arquitetural
fica pendente da aplicação da migration `20261203152100`, da reconferência
remota de ACL/RLS e do teste manual das quatro abas, incluindo cadastro,
convite, vínculos, avaliação e currículos.
