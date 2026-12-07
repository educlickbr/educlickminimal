# Auditoria vertical — `/academico_calendario`

## Estado

Inventário local e remoto inicial concluído. A primeira fatia de hardening foi
implementada localmente e validada com typecheck e smoke mockado/real. A
auditoria de feriados e eventos agora é resolvida no servidor por
`user_expandido.id`, sem confiar em `usuario_id` enviado pelo cliente. A
migration foi aplicada no banco e as três abas foram validadas manualmente.

A rota é a próxima do menu após `/docentes` e possui três abas:

- Feriados;
- Eventos;
- Calendário.

O contrato desejado permanece:

```text
página orquestradora → componentes visuais → composables → BFF → RPC/tabelas → RLS
```

`user_expandido.id` continua sendo a identidade de negócio. `auth.uid()` deve
validar a sessão e as relações de autenticação, não substituir essa identidade.

## Inventário local

### Orquestrador

`front_end/app/pages/academico_calendario/index.vue` concentra abas, ano
selecionado, rota, toast e carregamento inicial. Ele compõe:

- `useCalendarioCore`;
- `useCalendarioFeriados`;
- `useCalendarioEventos`;
- `useCalendarioCalendario`.

A página é razoavelmente orquestradora, mas entrega contextos não tipados
(`ctx: any`) e os componentes acessam e mutam diretamente várias `Ref`s com
`.value` no template.

### Feriados

```text
CalendarioTabFeriados
  → useCalendarioFeriados
  → /api/calendario/feriados
  → aca_feriado
  → RLS
```

`ModalFeriado.vue` recebe a ação de salvar por callback; a persistência fica no
composable `useCalendarioFeriados`.

### Eventos

```text
CalendarioTabEventos
  → useCalendarioEventos
  → /api/calendario/eventos
  → aca_evento
  → RLS
```

`ModalEvento.vue` recebe a ação de salvar por callback; a persistência fica no
composable `useCalendarioEventos`.

### Calendário operacional

```text
CalendarioTabCalendario
  → useCalendarioCalendario
  → /api/programas
  → /api/programas/calendario
  → /api/programas/aula
  → RPCs de calendário/aula
  → RLS
```

`useCalendarioCalendario` agora carrega as opções da aula e concentra as
operações de dados. `ModalAula.vue` recebe opções e callbacks por props, sem
chamar `$fetch` diretamente.

## Achados

### P0 — BFFs administrativos sem autenticação explícita — resolvido localmente

O inventário original encontrou BFFs de `calendario/feriados`,
`calendario/eventos`, `programas/calendario`, `programas/aula`,
`programas/opcoes_aula` e `programas.get` aceitando `id_entidade` do cliente
sem validação explícita de sessão/entidade.

Os endpoints de feriados, eventos, calendário de programa e opções de aula não
fazem mais `.from()` direto nas tabelas do domínio. A migration local
`20261202130000_calendario_rpc_leituras.sql` criou RPCs `SECURITY INVOKER` para
essas leituras, sempre concedidas apenas a `authenticated`. A migration
`20261202131000_calendario_rpc_mutacoes.sql` fez o mesmo para os CRUDs de
feriados/eventos.

Os BFFs continuam usando `requireAuthenticatedEntity`, validam a entidade
recebida como asserção e usam a entidade resolvida pela sessão. Nos writes,
`criado_por` e `modificado_por` são resolvidos dentro da RPC a partir de
`auth.uid()` → `user_expandido.id`; a identidade enviada pelo cliente não é
aceita. As respostas das rotas foram preservadas.

### P0 — RPC de calendário com exceção pública ampla — resolvido

No inventário remoto, `aca_get_calendario_programa(uuid, uuid)` estava:

- `SECURITY DEFINER`;
- `search_path = public, pg_temp`;
- executável por `anon`, `authenticated` e `service_role`.

O único caller local era `/api/programas/calendario`. A consulta de
dependências do catálogo (`pg_depend`) não encontrou funções, views ou outros
objetos internos dependentes. O caller foi migrado para
`aca_get_calendario_programa_auth(uuid, uuid)`, que preserva o retorno
`{ success, itens }`, usa `SECURITY INVOKER`, `search_path = public, pg_temp` e
execução somente para `authenticated`. A migration
`20261202132000_remover_rpc_legada_calendario_programa.sql` remove a assinatura
antiga, inclusive o grant público, sem alterar as RPCs públicas específicas de
calendário de ciclo/docente.

### P1 — RPCs invoker sem `search_path` explícito — resolvido na migration

Antes da migration, as seguintes RPCs foram verificadas como
`SECURITY INVOKER`, com execução para `authenticated`, mas sem configuração
explícita de `search_path`:

- `aca_get_programas_paginado`;
- `aca_mover_aula`;
- `aca_cancelar_aula`;
- `aca_reagendar_aula_cancelada`;
- `aca_atualizar_aula_detalhes`;
- `aca_swap_aulas`;
- `aca_dividir_aula`;
- `aca_calcular_cronograma_aulas`;
- `aca_gerar_calendario_ciclo`.

Isso foi corrigido pela migration local/remota de hardening, preservando
exatamente cada assinatura. A antiga `aca_get_calendario_programa` foi tratada
separadamente porque era uma exceção pública; sua substituta administrativa
agora é invoker e autenticada.

### P1 — Componentes ainda concentram estado de formulário

`ModalFeriado`, `ModalEvento` e `ModalAula` ainda combinam apresentação, estado
de formulário, payload e entidade, mas já não fazem chamadas HTTP diretas. A
página e as abas têm uma boa base de composables; a próxima extração pode mover
validações e montagem de payload, mantendo estado efêmero visual nos modais.

### P1 — Contextos não tipados e mutáveis no template

As três abas recebem `ctx: any` e acessam diretamente propriedades como
`loading.value`, `expandedMonths.value`, `showModal.value`, `dragTargetDate`
e `viewMode`. Isso dificulta garantir o contrato entre página, componente e
composable e torna regressões de estado mais prováveis.

### P1 — Resolução de entidade precisa ser consolidada

`useCalendarioCore` procura uma entidade empresa com produto `academico`, mas
faz fallback para a primeira entidade ou `company.id`. O fallback não é um
UUID hardcoded. Os BFFs agora usam a entidade resolvida pelo domínio/sessão
como autoridade e aceitam o `id_entidade` do cliente somente como asserção de
compatibilidade.

## RLS e tabelas verificadas remotamente

Foram encontradas policies para `aca_feriado`, `aca_evento`,
`aca_calendario`, `aca_programa`, `aca_ciclo`, `aca_componente`,
`aca_modulo_componente`, `aca_docente` e
`aca_docente_modulo_componente_ciclo`.

As policies administrativas usam o papel do JWT (`admin` ou `aca_%`) e a lista
de entidades do JWT. Feriados globais têm uma exceção de leitura/escrita para
registros com `id_entidade IS NULL` ou `is_global = true`; isso precisa ser
preservado e explicitamente testado ao endurecer os BFFs.

## Implementação desta rodada

1. BFFs administrativos passaram a exigir sessão e entidade resolvida.
2. Exclusões de feriados/eventos ficaram limitadas à entidade da sessão.
3. Modais deixaram de fazer `$fetch`; ações foram mantidas nos composables.
4. Criadas e aplicadas as migrations `20261202120000_harden_calendario_vertical.sql`,
   `20261202130000_calendario_rpc_leituras.sql`,
   `20261202131000_calendario_rpc_mutacoes.sql` e
   `20261202132000_remover_rpc_legada_calendario_programa.sql`.
5. Criados smoke mockado e real das três abas.
6. Auditoria de feriados e eventos corrigida no servidor para usar
   `user_expandido.id` da sessão autenticada.

## Matriz de acessos negativos

Esta é a matriz de negação intencional que acompanha a página:

| Cenário | Resultado esperado | Evidência |
|---|---:|---|
| BFF de calendário sem sessão | `401` | smoke Playwright |
| Sessão autenticada declarando outra entidade | `403` | smoke Playwright |
| RPCs administrativas chamadas por `anon` | sem execução | `REVOKE` + `GRANT authenticated` nas migrations |
| Usuário autenticado sem entidade/papel compatível | sem linhas ou erro de RLS | policies de cada tabela |
| Sessão válida na entidade correta | dados e mutations da própria entidade | smoke real após aplicar as migrations |
| `criado_por`/`modificado_por` adulterados no body | valores da sessão | RPC deriva `user_expandido.id` de `auth.uid()` |

O objetivo da matriz negativa é provar que “funcionou como admin” não é o
único caso validado: cada caminho indevido precisa ser recusado sem voltar a
usar `service_role` ou `SECURITY DEFINER`.

## Última passada — 2026-12-03

A auditoria foi revalidada depois da validação manual das três abas pelo
usuário. A página continua sendo uma orquestradora: não faz chamadas Supabase,
`.from()` ou `$fetch` diretamente; os composables concentram as chamadas aos
BFFs e os componentes recebem estado e callbacks.

### Evidências revalidadas

- `git diff --check` passou.
- `npm --prefix front_end run typecheck` passou; os únicos avisos são
  deprecações do Nuxt DevTools/CSS sourcemap, sem erro de tipagem.
- Smoke mockado: 3 testes passaram, incluindo sessão ausente (`401`) e
  entidade divergente (`403`).
- Smoke real autenticado: 1 teste passou e não houve resposta `5xx` nos BFFs.
  O teste foi corrigido para procurar as abas com seu papel semântico real,
  `role="tab"`, em vez de tratá-las como botões.
- Guards de produção: a rota sem sessão redireciona para `/auth/login` e os
  BFFs administrativos de feriados, eventos e opções de aula respondem `401`.
- A migration do dashboard (`20261203161000_rpc_aca_get_calendario_dashboard.sql`)
  já consta como aplicada no remoto; não foi necessária migration nova nesta
  passada.

### Exceções públicas preservadas

As RPCs `aca_get_calendario_ciclo_publico(uuid)` e
`aca_get_calendario_docente_publico(uuid)` continuam públicas por serem
endpoints de consulta pública distintos da área administrativa. As RPCs
administrativas verificadas permanecem `SECURITY INVOKER`, com
`search_path = public, pg_temp`, execução para `authenticated` e sem execução
para `anon`/`service_role`.

### Observações não bloqueantes

`useCalendarioCore` ainda mantém fallback compatível para escolher a entidade
quando a store não informou a entidade ativa. Não há UUID fixo nesse fallback,
e o BFF continua tratando a entidade enviada pelo cliente apenas como
asserção; a autoridade permanece na sessão/domínio. A consolidação desse
resolver e a tipagem dos contextos `ctx` seguem como melhoria posterior, não
como falha funcional desta página.

## Hydration mismatch do shell — resolvido

O shell compartilhado inicializava `FullPageMenu` e os controles de autenticação
antes de a sessão client-side terminar. Em um carregamento com sessão já
presente, o navegador podia produzir `Martin` enquanto o SSR havia produzido
`Convidado`/estado anônimo. Isso é uma divergência entre o HTML SSR e o primeiro
render do cliente, não um erro da consulta do calendário.

`base.vue` e `wide.vue` agora só renderizam o menu e os controles dependentes da
sessão depois de `sessionReady`, definido no `onMounted` após `initSession()`.
O smoke mockado percorre as três abas e falha se aparecer console com
`hydration`/`mismatch`; a execução atual passou.

## Fechamento desta rodada

- leituras e mutations do calendário encapsuladas em RPCs `INVOKER`;
- RPC legada pública substituída e migration local de remoção criada;
- grants administrativos limitados a `authenticated`;
- entidade e identidade de auditoria continuam server-side;
- matriz negativa documentada e smoke automatizado;
- hydration mismatch do shell corrigido e verificado localmente;
- `npm run typecheck` passou;
- `db push --dry-run --linked --yes` reconheceu as três migrations;
- MCP confirmou as três migrations aplicadas, a RPC legada removida e os novos
  grants invoker/authenticated;
- smoke real das três abas passou sem respostas `5xx`;
- validação manual do usuário confirmou os fluxos da página.

Com esta revalidação, não há pendência de segurança, contrato BFF/RPC/RLS ou
componentização bloqueando o fechamento do Calendário Acadêmico. As melhorias
não bloqueantes permanecem registradas acima para uma rodada específica de
refatoração, se desejada.
