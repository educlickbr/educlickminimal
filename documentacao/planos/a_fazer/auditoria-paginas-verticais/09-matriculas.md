# Auditoria vertical — `/matriculas`

## Escopo

Fechar a página de matrículas como uma unidade verificável: página,
componentes, composables, BFF, RPC, tabelas, RLS e testes. A identidade de
negócio permanece `user_expandido.id`; `auth.users.id` só participa das
policies por meio da sessão.

## Inventário

| Camada | Estado encontrado | Decisão |
|---|---|---|
| Página | Inicializava sessão, modais, `$fetch` de inativação e estado de modal | Página reduzida a orquestração via `useMatriculasPage` |
| Lista | Watchers de carregamento e funções de apresentação no componente | Watchers e funções movidos para `useMatriculas`/`useMatriculasPage` |
| Detalhes | Componente chamava BFF diretamente | Estado e carregamento movidos para `useMatriculasDetalhes` |
| Inativação | Modal e mutação ficavam na página | Estado e ação movidos para `useMatriculasAcoes` e componente próprio |
| BFFs | Aceitavam entidade/fallback do cliente; detalhes fazia `.from()` direto | Entidade resolvida por `requireAuthenticatedEntity`; BFFs usam RPC |
| Listagem | Filtro de turma era apenas client-side sobre a página carregada | Filtro passa `id_turma` para a RPC; opções vêm de `/api/matriculas/turmas` |

## Contrato de banco conferido

Tabelas relevantes: `aca_matricula`, `aca_programa`, `aca_area`, `aca_ciclo`,
`aca_ciclo_programa`, `aca_resposta_form`, `aca_form_config`,
`cmct_pergunta_form`, `user_expandido` e `com_pedido`.

RPCs legadas conferidas no remoto:

- `aca_get_matriculas_filtradas(uuid, uuid, text, uuid, text, text, integer, integer)` — `INVOKER`, grant atual somente para `authenticated`;
- `aca_get_turmas_para_matriculas(uuid)` — `INVOKER`, grant atual somente para `authenticated`;
- `aca_inativar_matricula(uuid, text)` — `INVOKER`, grant atual somente para `authenticated`, mas sem autorização explícita de gestor no corpo;
- `aca_get_respostas_usuario(uuid, uuid[])` — `INVOKER`, grant atual somente para `authenticated`;
- `aca_get_form_config_completo` — duas assinaturas compartilhadas continuam `DEFINER`; não foram removidas nem convertidas mecanicamente porque têm callers em formulários, processos e matrículas.

Todas as tabelas relevantes estão com RLS habilitada. A migration local adiciona
apenas uma policy para perguntas globais de formulário destinadas a gestores
autenticados, necessária para a nova RPC `INVOKER` de detalhes.

## Implementação local

- `useMatriculasPage`, `useMatriculasDetalhes` e `useMatriculasAcoes` concentram o fluxo;
- `front_end/app/pages/matriculas/index.vue` ficou orquestradora;
- BFFs usam `requireAuthenticatedEntity` e não recebem fallback hardcoded;
- nova RPC local `aca_get_matricula_detalhes_admin(uuid)` preserva o retorno usado pelo modal;
- `aca_inativar_matricula` mantém assinatura e retorno, mas exige papel `admin` ou `aca_%` com a entidade no JWT;
- nenhuma RPC, tabela, policy ou rota legada foi removida.

Migration local: `supabase/migrations/20261201130000_harden_matriculas_vertical.sql`.

## Validação

- `npm --prefix front_end run typecheck`: aprovado;
- `git diff --check`: aprovado;
- migration `20261201130000_harden_matriculas_vertical.sql`: aplicada no remoto;
- Playwright mockado e smoke real: aprovados;
- teste funcional da página: aprovado, sem regressão observada.

## Pendências para fechar

1. Mover este relatório para `realizados` após o commit do lote.
2. Manter em acompanhamento a autorização negativa da RPC de inativação e as
   RPCs compartilhadas de configuração de formulário.

## Última passada — 2026-12-03

### Arquitetura e contrato

- `front_end/app/pages/matriculas/index.vue` permanece uma página
  orquestradora: inicializa `useMatriculasPage`, monta a lista, os modais e o
  painel lateral, e encaminha eventos.
- Busca, filtros, paginação, dashboard, detalhes, URLs assinadas, inativação,
  exportação e formatação ficam nos composables de matrículas. Os componentes
  mantêm apenas estado visual local, apresentação e emissão de intenções.
- Os BFFs de `/api/matriculas/*` resolvem a entidade no servidor por sessão e
  domínio; o `id_entidade` recebido do cliente só funciona como assertion. Não
  há `.from()` direto nos handlers da página.
- A identidade de negócio segue em `user_expandido.id`; `id_usuario`/`auth.uid()`
  não substituem essa identidade no fluxo de negócio.

### Banco remoto conferido via MCP

As migrations `20261201130000_harden_matriculas_vertical` e
`20261203150000_rpc_aca_get_matriculas_dashboard` constam como aplicadas no
histórico remoto. As RPCs usadas pela página foram conferidas novamente:

| RPC | Segurança | `search_path` | ACL observada |
|---|---|---|---|
| `aca_get_matriculas_filtradas(...)` | invoker | `public, pg_temp` | somente `authenticated` |
| `aca_get_turmas_para_matriculas(uuid)` | invoker | `public, pg_temp` | somente `authenticated` |
| `aca_get_matricula_detalhes_admin(uuid)` | invoker | `public, pg_temp` | somente `authenticated` |
| `aca_get_matriculas_dashboard(uuid,text,uuid)` | invoker | `public, pg_temp` | somente `authenticated` |
| `aca_inativar_matricula(uuid,text)` | invoker | `public, pg_temp` | somente `authenticated` |
| `aca_get_respostas_usuario(uuid,uuid[])` | invoker | `public, pg_temp` | somente `authenticated` |

As tabelas relevantes estão com RLS habilitada. A leitura do detalhe continua
dependendo de `aca_matricula`, `aca_programa`, `aca_form_config`,
`cmct_pergunta_form` e `aca_resposta_form` sob as policies da sessão. A policy
de perguntas globais para gestores permanece documentada na migration; não foi
criado acesso anônimo nem `service_role` para a página.

`aca_get_form_config_completo` continua sendo a exceção compartilhada em
`SECURITY DEFINER`, com callers fora desta vertical. Ela não foi removida nem
convertida cegamente.

### Testes executados

- `npm --prefix front_end run typecheck`: aprovado, mantendo apenas o aviso
  conhecido de `addCustomTab` depreciado.
- `git diff --check`: aprovado.
- `tests/e2e/matriculas.admin.smoke.spec.ts`: aprovado; listagem, detalhes e
  inativação com BFFs mockados.
- `tests/e2e/matriculas.admin.real.smoke.spec.ts`: aprovado localmente com
  sessão administrativa renovada e RPCs reais; nenhuma resposta `5xx` dos
  BFFs de matrículas.
- Guards HTTP em produção, sem sessão: `/matriculas` redireciona para login;
  listagem, turmas, detalhes com identificador e inativação retornam `401`;
  detalhes sem identificador retornam `400`; dashboard redireciona para login
  (`302`) sem retornar dados.
- O primeiro resultado negativo do smoke real foi classificado como erro do
  teste: ele procurava `.filter-bar`, classe que não existe no layout atual. O
  seletor foi atualizado para `.ed-filter-box` e o mesmo teste passou na
  repetição.

### Resultado

Não houve alteração funcional na página nem nova migration nesta passada; foi
ajustado apenas o seletor obsoleto do smoke test e este relatório. A página está
pronta para validação manual do usuário. O relatório permanece em `a_fazer`
até essa validação e o commit do lote; depois pode ser movido para
`documentacao/planos/realizados`.
