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
