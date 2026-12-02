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

Os endpoints de feriados e eventos fazem `.from()` diretamente em tabelas. O
endpoint de opções de aula também consulta diretamente `aca_ciclo`,
`aca_modulo_componente`, `aca_docente_modulo_componente_ciclo`,
`aca_componente` e `aca_docente`. Isso mantém o BFF como camada de acesso a
dados sem uma RPC de contrato e deixa a segurança depender apenas da RLS.

A correção foi aplicada nos BFFs: eles agora usam
`requireAuthenticatedEntity`, validam a entidade recebida como asserção e usam
a entidade resolvida pela sessão para filtros e mutações. Nos writes de
feriados e eventos, `criado_por` e `modificado_por` são derivados no servidor
da sessão autenticada e gravam o `user_expandido.id`; o `usuario_id` do cliente
é ignorado. As rotas e respostas foram preservadas; a decisão sobre
encapsular cada leitura direta em RPC/helper fica para a próxima revisão.

### P0 — RPC de calendário com exceção pública ampla

No remoto, `aca_get_calendario_programa(uuid, uuid)` está:

- `SECURITY DEFINER`;
- `search_path = public, pg_temp`;
- executável por `anon`, `authenticated` e `service_role`.

O caller administrativo local é `/api/programas/calendario`, mas a RPC tem
grant público. Ela é candidata à revisão para `authenticated`/`INVOKER`, porém
não deve ser alterada mecanicamente: é preciso confirmar callers legados e o
contrato das rotas públicas antes de remover `anon` ou o `DEFINER`.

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
exatamente cada assinatura. A exceção `aca_get_calendario_programa` permanece
fora desse lote por causa dos callers públicos/legados.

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
4. Criada e aplicada a migration
   `20261202120000_harden_calendario_vertical.sql` para `search_path` e grants
   das RPCs `INVOKER` confirmadas.
5. Criados smoke mockado e real das três abas.
6. Auditoria de feriados e eventos corrigida no servidor para usar
   `user_expandido.id` da sessão autenticada.

## Próximas revisões da página

1. Confirmar callers administrativos e públicos da RPC
   `aca_get_calendario_programa`.
2. Revisar se `programas/opcoes_aula` deve permanecer como leitura BFF direta
   ou ganhar uma RPC específica.
3. Tipar os contextos das três abas e reduzir mutações diretas de `.value` no
   template.
4. Atualizar a tipagem dos contextos quando a página voltar a receber uma fatia
   de componentização.

## Acompanhamentos posteriores

- caller/contrato da `aca_get_calendario_programa` pública;
- revisão de acesso direto a tabelas e da rota de opções de aula;
- tipagem dos contextos e revisão da rota de opções de aula;
