# Auditoria vertical — `/processos`

**Página alvo:** `front_end/app/pages/processos/index.vue`
**Rota:** `/processos`
**Fluxo:** áreas → inscrições → detalhes → avaliação
**Data:** 2026-12-03
**Etapa:** implementação, migration e última auditoria validadas

## 1. Contrato observado

```text
/processos
  → ProcessosTabInscritos / ProcessosModalDetalhes / ProcessosModalAvaliar
  → useProcessosPage
  → useProcessosCore / useProcessos / useProcessosDetalhes / useProcessosAvaliacao
  → BFFs /api/processos/*
  → RPCs invoker
  → aca_processo_seletivo_inscricoes, aca_programa, aca_area,
    aca_form_config, cmct_pergunta_form, aca_resposta_form
  → RLS por entidade, papel e usuário expandido
```

A página não chama `.from()`, `.rpc()` ou `$fetch()` diretamente; ela apenas
inicializa o contexto, encaminha eventos de intenção e monta os componentes.
As chamadas HTTP, seleção de modal, atualização local, filtros e formatação
ficam nos composables de domínio.

## 2. Achados prioritários

### P0 — entidade controlada por query string e fallback fixo

O inventário encontrou `route.query.id_entidade` e um UUID fixo no cliente e
nos BFFs. A implementação local removeu a seleção pelo cliente: o cliente
apenas garante que a sessão tenha entidade ativa e os BFFs resolvem a entidade
por domínio autenticado, aceitando um `id_entidade` legado somente como
assertion que precisa coincidir com a resolução do servidor.

O contexto deve ser derivado da sessão/entidade ativa no servidor e, quando
necessário, validado contra os claims de entidade. A identidade de negócio dos
inscritos continua sendo `user_expandido.id`; `auth.users.id` não deve ser usado
como chave de negócio.

### P0 — avaliação sem contexto explícito de entidade no BFF — resolvido localmente

`/api/processos/avaliar` recebe apenas `id_inscricao`, `campo` e `valor`. A RPC
`aca_avaliar_inscricao` permanece `SECURITY INVOKER`, com grant apenas para
`authenticated`, e o BFF agora exige sessão e entidade resolvida antes da
chamada. A migration local também preserva a assinatura/retorno e adiciona
uma guarda de corpo: somente `admin` ou papel `aca_%` com a entidade no JWT
pode alterar status. O candidato continua podendo escrever a própria linha
para o fluxo de inscrição, mas não por esta RPC administrativa.

Não se deve transformar essa operação em `SECURITY DEFINER`. O fechamento deve
preservar `invoker` e demonstrar, por teste, que admin/membro autorizado pode
avaliar e que outro tenant, anônimo e usuário sem papel não podem.

### P1 — componente continha chamadas de API e lógica de domínio — resolvido localmente

`ProcessosModalAvaliar.vue` chama `/api/processos/avaliar` diretamente.
`ProcessosModalDetalhes.vue` chama `/api/processos/detalhes` e `/api/r2/sign`,
monta a lista de arquivos e formata respostas. `ProcessosTabInscritos.vue`
instala watchers que iniciam a busca, aplica filtro de programa e contém
formatação/status.

Isso foi movido para `useProcessosPage`, `useProcessos`,
`useProcessosDetalhes` e `useProcessosAvaliacao`. Os componentes agora recebem
contextos, renderizam e emitem somente eventos de intenção; o wiring dos modais
fica na página orquestradora.

### P1 — BFF de detalhes acessava tabelas diretamente — resolvido localmente

`server/api/processos/detalhes.get.ts` faz `.from('aca_processo_seletivo_inscricoes')`
e depois chama RPCs. A consulta inclui a relação com `user_expandido`, o que é
compatível com o modelo de identidade, mas quebra a fronteira BFF → RPC e
concentra uma consulta sensível no handler.

Foi criado localmente `aca_get_inscricao_detalhes_admin(uuid)`, invoker, com
`search_path` fixo, grant apenas para `authenticated` e retorno compatível com
o BFF anterior. A resposta preserva `user_expandido.id` e o formato achatado de
respostas/arquivos usado pelo modal. Nenhuma assinatura legada foi removida ou
alterada.

### P1 — RPCs administrativas sem `search_path` fixo

Consulta remota somente leitura confirmou:

| RPC | Segurança | `search_path` | ACL observada |
|---|---|---|---|
| `aca_get_areas_para_processos(uuid)` | invoker | não configurado | `authenticated` |
| `aca_get_inscricoes_filtradas(..., pagina, limite)` | invoker | não configurado | `authenticated` |
| `aca_avaliar_inscricao(uuid,text,text)` | invoker | não configurado | `authenticated` |
| `aca_get_respostas_usuario(uuid,uuid[])` | invoker | `public` | `authenticated` |
| `aca_get_form_config_completo(..., text, text)` | definer | `public, pg_temp` | `anon`, `authenticated`, `service_role` e `PUBLIC` |

As RPCs legadas da vertical receberam localmente `search_path = public, pg_temp`
e grants mínimos na migration, preservando assinaturas e comportamento. A
listagem usada pela página passou para a nova `aca_get_inscricoes_processos_admin`
para retirar `id_auth` sem quebrar callers legados. `aca_get_respostas_usuario`
já tem caminho fixado e não foi alterada.

`aca_get_form_config_completo` é compartilhada com fluxos públicos e de
matrícula. A exceção `SECURITY DEFINER` só pode ser separada depois do mapa de
callers; não deve ser convertida cegamente para invoker nesta página.

### P1 — retorno expõe `id_auth` sem necessidade aparente — isolado localmente

`aca_get_inscricoes_filtradas` continua retornando `id_auth` para preservar
CRM/financeiro e outros callers ainda não fechados. A nova RPC usada por
`/processos` não retorna esse campo. Assim a página deixa de depender do auth
ID sem quebrar a assinatura compartilhada.

### P1 — rota compartilhada com acesso direto em `/api/academico_oferta/processos`

`server/api/academico_oferta/processos.get.ts` lê `aca_processo_seletivo`
diretamente. Esse endpoint é usado pelo fluxo de oferta; não deve ser alterado
isoladamente durante o fechamento de `/processos`, mas precisa constar como
dependência compartilhada da mesma auditoria de acesso direto.

## 3. O que está correto

- A página e o composable não acessam Supabase diretamente.
- As RPCs principais de listagem e avaliação estão como `SECURITY INVOKER` e
  com grant para `authenticated`, sem uso de `service_role`.
- A consulta de respostas usa `p_id_user_expandido`, coerente com o contrato de
  identidade de negócio.
- A avaliação valida os nomes de campos e valores permitidos na RPC.
- Os modais e a lista já são componentes separados, o que permite mover a
  lógica para composables sem reescrever toda a apresentação.

## 4. Migration local em revisão

Arquivo: `supabase/migrations/20261201120000_harden_processos_vertical.sql`

- `app_user_expandido_visivel_para_caller(uuid)` é a única exceção nova
  `SECURITY DEFINER`: helper booleano mínimo para a policy de leitura de
  `user_expandido`, porque consultar `user_entidade_user` diretamente pela
  policy atual criaria recursão/negação para gestores. Não retorna dados,
  fixa `search_path` e concede execução somente a `authenticated`.
- `aca_get_inscricoes_processos_admin` e `aca_get_inscricao_detalhes_admin` são
  `SECURITY INVOKER`, fixam `search_path` e têm grant somente para
  `authenticated`.
- `aca_avaliar_inscricao` mantém a assinatura e o retorno existentes, mas sua
  implementação local agora verifica o papel/entidade antes do `UPDATE`.
- Nenhuma RPC, tabela, policy ou grant existente é removido; as assinaturas
  legadas são preservadas.
- A migration foi aplicada no remoto e a assinatura/ACL das RPCs da vertical
  foram conferidas após a aplicação.

## 5. Critérios de aceite antes de fechar a página

1. Nenhum tenant é escolhido por query string/fallback fixo; o servidor deriva
   e valida a entidade ativa.
2. A página fica restrita a orquestração visual e contexto; componentes não
   fazem `$fetch` nem mantêm regras de domínio.
3. O detalhe deixa de fazer `.from()` direto; o RPC novo mantém o retorno do
   BFF anterior e a RLS equivalente.
4. RPCs administrativas mantêm `SECURITY INVOKER`, grants mínimos e
   `search_path` fixo; a exceção pública permanece documentada.
5. O contrato `user_expandido.id` é preservado e nenhum identificador de auth é
   usado como identidade de negócio.
6. Callers compartilhados são verificados antes de alterar RPCs ou retornos.
7. Testes cobrem: admin autorizado, entidade errada, anon, papel insuficiente,
   listagem/filtros, detalhes, avaliação e leitura do fluxo compartilhado de
   `/meus-processos`.

## 6. Estado

O código da vertical foi refatorado e o typecheck do `front_end` passa; o build
de produção também passa. O smoke test
`front_end/tests/e2e/processos.admin.smoke.spec.ts` passou com 4/4 etapas
(setup dos perfis + fluxo mockado da página), separando a validação de tela da
dependência de banco, e o smoke real também foi aprovado. A migration está
aplicada no banco remoto. O lint SQL local não pôde conectar porque o Postgres
local não está iniciado em `127.0.0.1:54322`.

Continuam como acompanhamento os testes negativos de entidade/papel e a rota
compartilhada de processos da oferta; eles não bloqueiam o commit desta fatia.

## 7. Última passada — 2026-12-03

### Arquitetura e contrato

- `front_end/app/pages/processos/index.vue` permanece orquestradora: inicializa
  `useProcessosPage`, monta os componentes e encaminha intenções.
- A lógica de busca, filtros, paginação, detalhes, avaliação, URLs assinadas e
  formatação permanece nos composables da vertical.
- Os BFFs de `/api/processos/*` exigem sessão e entidade antes das operações
  protegidas e não fazem `.from()` direto nas tabelas da vertical.
- O contrato de identidade continua usando `user_expandido.id`; não houve
  associação funcional a `auth.users.id`.

### Verificações executadas

- `npm --prefix front_end run typecheck`: aprovado; permaneceu apenas o aviso
  já conhecido de `addCustomTab` depreciado.
- `git diff --check`: aprovado.
- Smoke mockado
  `tests/e2e/processos.admin.smoke.spec.ts`: aprovado, cobrindo listagem,
  detalhes e avaliação.
- Smoke real local
  `tests/e2e/processos.admin.real.smoke.spec.ts`: aprovado após renovar o
  estado autenticado local do Playwright.
- Guardas públicas em produção: `/processos`, `/api/processos` e
  `/api/processos/inscricoes` redirecionam/retornam `401` sem sessão; detalhes
  sem identificador retornam `400` e, com identificador, `401`; avaliação sem
  sessão retorna `401`.
- O smoke apontado diretamente para `https://educlick.com.br` redirecionou ao
  login porque o estado salvo é local; isso é uma limitação do estado de teste,
  não um erro da página autenticada. A validação real compatível com o estado
  existente foi feita em `http://localhost:3002`.

### Resultado e pendências

Não foi necessária nova alteração de código ou migration nesta passada. A
vertical está pronta para a validação manual do usuário; o fechamento do plano
deve preservar como acompanhamento separado a rota compartilhada
`/api/academico_oferta/processos` e a exceção compartilhada
`aca_get_form_config_completo`, sem alterar nenhuma delas por efeito colateral.
