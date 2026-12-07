# Auditoria vertical — `/formularios`

**Página alvo:** `front_end/app/pages/formularios/index.vue`  
**Rota:** `/formularios`  
**Fluxo:** banco de perguntas → configuração de formulários → builder drag-and-drop  
**Data:** 2026-12-01  
**Etapa:** implementação validada; migrations aplicadas no remoto; última revisão arquitetural aprovada; teste manual funcional pendente

## 1. Contrato local observado

```text
/formularios
  → FormulariosTabPerguntas / FormulariosTabConfiguracoes
  → useFormulariosPerguntas / useFormulariosLista / useFormulariosBuilder
  → BFFs /api/formularios/*, /api/areas, /api/programas
  → frm_* e aca_get_programas_paginado
  → cmct_pergunta_form, aca_form_config, aca_area, aca_programa
  → RLS por entidade e papel
```

A página não chama `$fetch`, `.from()` ou `.rpc()` diretamente. Header de abas,
estado de perguntas e operações do builder foram extraídos para componentes e
composables. Isso é uma boa base, mas ainda não fecha o contrato completo.

## 2. Achados prioritários

### P0 — contexto de entidade não é a entidade ativa autoritativa

`useFormulariosCore.getEntidadeAtivaId()` percorre `store.entidades` e escolhe a
primeira empresa com produto `academico`, depois `entidades[0]` ou `company.id`.
Ele não usa `store.entidade_ativa.id` como fonte de verdade.

Além disso, `FormulariosTabConfiguracoes` instancia um segundo
`useFormulariosCore`, separado do contexto criado pela página. A tab recebe
`idEntidade`, mas suas operações usam o core duplicado e podem resolver outra
entidade.

**Risco:** leitura, edição ou exclusão de perguntas/configurações no tenant
errado, especialmente em usuários com mais de uma entidade.

**Correção local:** `useFormulariosCore` agora usa somente
`store.entidade_ativa.id`, e os BFFs administrativos resolvem a entidade pela
sessão/domínio. Um `id_entidade` legado, quando enviado, é apenas comparado
com o contexto resolvido; nunca escolhe o tenant.

### P0 — BFFs administrativos aceitam `id_entidade` controlado pelo cliente

Os handlers de `server/api/formularios/*` usam `serverSupabaseClient(event)` e
recebem `id_entidade` por query/body. Não há `serverSupabaseUser(event)` nem
checagem explícita de sessão, entidade ativa ou papel gestor.

As RPCs invoker e as policies podem bloquear parte do abuso, mas isso precisa
ser uma consequência verificável do contrato, não uma autorização implícita do
cliente. O padrão recomendado é derivar o sujeito no BFF e validar o escopo da
entidade antes da chamada RPC.

### P1 — ACL das RPCs administrativas está ampla demais

Consulta remota somente leitura confirmou:

| RPC | Segurança | `search_path` | ACL observada |
|---|---|---|---|
| `frm_get_perguntas(uuid)` | invoker | não configurado | `PUBLIC`, `anon`, `authenticated`, `service_role` |
| `frm_upsert_pergunta(...)` | invoker | não configurado | `PUBLIC`, `anon`, `authenticated`, `service_role` |
| `frm_delete_pergunta(uuid,uuid)` | invoker | não configurado | `PUBLIC`, `anon`, `authenticated`, `service_role` |
| `frm_get_formularios_salvos(uuid)` | invoker | não configurado | `PUBLIC`, `anon`, `authenticated`, `service_role` |
| `frm_upsert_form_config(...)` | invoker | não configurado | `PUBLIC`, `anon`, `authenticated`, `service_role` |
| `frm_get_form_config(..., text)` | definer | `public, pg_temp` | pública; usada por fluxo pré-login |
| `aca_get_programas_paginado(...)` | invoker | não configurado | somente `authenticated` |

As RPCs administrativas devem ser corrigidas em migration separada, preservando
todas as assinaturas e overloads: `authenticated`, `search_path = public, pg_temp`
e sem `PUBLIC`, `anon` ou `service_role` quando não houver caller legítimo.

**Correção local:** as migrations
`20261201110000_harden_formularios_admin_acl.sql` e
`20261201111000_add_frm_admin_read_rpc.sql` foram criadas com esse escopo.
O builder usa a RPC de nome único `frm_get_form_config_admin`, evitando a
ambiguidade do PostgREST entre overloads com parâmetros `DEFAULT`. As duas
migrations foram aplicadas no banco remoto e a correção de overload foi
validada no fluxo da página.

A overload `frm_get_form_config(..., text)` é uma exceção pública real: é usada
por inscrição/formulário pré-login e permanece `SECURITY DEFINER` até existir uma
alternativa pública equivalente com o mesmo contrato.

### P1 — acesso direto a tabela no BFF de áreas

`server/api/areas.get.ts` faz `.from('aca_area').select('*')` diretamente. A
página de formulários chega a esse BFF por `useFormulariosLista.fetchContexts`.
Isso quebra a fronteira BFF → RPC adotada no contrato e retorna `*`, além de
confiar apenas na RLS da tabela.

O fechamento deve decidir entre reutilizar uma RPC de áreas autenticada ou criar
uma alteração local compatível, sem remover o BFF antigo nem afetar outros
sistemas.

**Correção local:** o fluxo de formulários passou a usar o novo BFF
`/api/formularios/contextos`, que consulta RPCs autenticadas para áreas e
programas. O endpoint genérico `/api/areas` não foi alterado para não quebrar
callers compartilhados.

### P1 — responsabilidades duplicadas entre página e tab

`/formularios` cria `core` e `perguntasCtx`, enquanto
`FormulariosTabConfiguracoes` cria outro `core`, `listaCtx` e `builderCtx`.
Trocar de aba dispara `fetchPerguntas()` novamente e a tab de configurações
executa `init()` com outra resolução de entidade.

A correção deve manter a página como orquestradora e passar um contexto único,
ou expor uma API de domínio única no composable, sem deixar a tab decidir tenant
ou sessão por conta própria.

**Correção local:** `useFormularios` agora monta um contexto único com core,
perguntas, lista e builder. `FormulariosTabConfiguracoes` não cria mais
composables nem expõe métodos imperativos para a página.

### P2 — superfície e tipagem do builder

`FormulariosTabConfiguracoes.vue` tem aproximadamente 970 linhas, usa vários
`any` e expõe `init`/`novoFormulario` imperativamente via `defineExpose`.
Isso não é bloqueio para o primeiro hardening de segurança, mas deve ser reduzido
em etapas após o contexto único estar correto.

## 3. Dependências compartilhadas

- `frm_get_form_config(..., text)` também é chamado por
  `inscricao-edital/[id].vue` e por fluxos públicos de formulário; não pode ser
  endurecido como RPC administrativa sem separar callers.
- `frm_get_formularios_salvos` e as RPCs de perguntas são específicas da gestão
  de formulários, mas o BFF de configuração é compartilhado pelo builder e pela
  inscrição docente.
- `ModalEdital.vue` consome `/api/docentes/formularios-disponiveis`; qualquer
  mudança no contrato de lista/configuração deve ser verificada contra esse
  caller.
- O contrato de identidade permanece `user_expandido.id` nas tabelas de negócio;
  `auth.users.id` só pode resolver a sessão no servidor.

## 4. Critérios de aceite antes de fechar a página

1. `store.entidade_ativa.id`/contexto único é a fonte de entidade; nenhum
   composable administrativo escolhe `entidades[0]` silenciosamente.
2. BFFs administrativos validam sessão e escopo sem aceitar troca arbitrária de
   `id_entidade` pelo cliente.
3. RPCs administrativas têm assinaturas preservadas, `SECURITY INVOKER`,
   `search_path` fixo e grants mínimos; a exceção pública fica documentada.
4. A leitura de áreas/programas segue a fronteira BFF → RPC ou tem justificativa
   documentada e RLS/escopo equivalente.
5. A tab de configurações reutiliza o contexto da página; não duplica resolução
   de entidade nem dispara fetch redundante sem necessidade.
6. Typecheck, parser do Playwright e o fluxo autenticado de administração
   passam; a matriz completa de acessos negativos continua como cobertura
   complementar.
7. Testes cobrem: acesso permitido, entidade errada, anon, troca de aba, criar/
   editar/excluir pergunta, criar/editar formulário e caminho público de leitura
   da configuração.

## 5. Estado

As correções de código foram aplicadas e as migrations
`20261201110000_harden_formularios_admin_acl.sql` e
`20261201111000_add_frm_admin_read_rpc.sql` estão aplicadas no remoto. Typecheck,
parser e o fluxo funcional autenticado foram validados. A matriz de acessos
negativos e a revisão dos callers públicos da configuração pré-login ficam como
testes complementares, sem bloqueio arquitetural identificado nesta página.

## 6. Última passada — 2026-12-03

### Arquitetura local

- `front_end/app/pages/formularios/index.vue` permanece orquestradora: rota,
  abas, contexto único e inicialização;
- `useFormularios` compõe `core`, perguntas, lista e builder em um único
  contexto compartilhado;
- `FormulariosTabPerguntas`, `FormulariosTabConfiguracoes` e `ModalPergunta`
  não fazem chamadas diretas ao Supabase; as operações ficam nos composables e
  BFFs;
- os BFFs administrativos usam `requireAuthenticatedEntity`, derivam a
  entidade no servidor e tratam `id_entidade` do cliente somente como asserção;
- o builder lê configuração pela RPC nomeada
  `frm_get_form_config_admin`, eliminando a ambiguidade dos overloads legados.

### Contrato remoto conferido por leitura somente

As RPCs administrativas abaixo estão `SECURITY INVOKER`, com
`search_path = public, pg_temp`, sem execução para `PUBLIC`, `anon` ou
`service_role`, e somente com execução para `authenticated`:

- `frm_get_perguntas`;
- `frm_upsert_pergunta`;
- `frm_delete_pergunta`;
- `frm_get_formularios_salvos`;
- todas as três assinaturas de `frm_upsert_form_config`;
- `frm_get_form_config_admin`;
- `aca_get_areas_para_processos`;
- `aca_get_programas_paginado`.

A única exceção é `frm_get_form_config(..., p_escopo text)`: ela permanece
`SECURITY DEFINER` para o fluxo público/pré-login, com retorno mínimo,
`search_path` fixo e execução somente para `anon`/`authenticated`. Ela não é o
caller do builder administrativo.

### Validações adicionais

- `npm --prefix front_end run typecheck`: aprovado; apenas o warning conhecido
  de `addCustomTab` depreciado permanece;
- `git diff --check`: aprovado;
- produção sem sessão: `/formularios` redireciona para `/auth/login`;
- produção sem sessão: `/api/formularios/perguntas` e
  `/api/formularios/admin/form_config` retornam `401 Usuário não autenticado`;
- não houve alteração de migration, banco ou Design System nesta revisão.

### Fechamento desta revisão

Não há pendência arquitetural nova para `/formularios`. A matriz negativa fica
registrada como cobertura complementar de teste, e a exceção pública permanece
documentada por possuir caller pré-login legítimo. O próximo passo é o teste
manual autenticado de perguntas e builder; depois o relatório pode ser movido
para `realizados` conforme o protocolo do plano-mãe.
