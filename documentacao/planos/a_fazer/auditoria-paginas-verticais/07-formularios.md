# Auditoria vertical — `/formularios`

**Página alvo:** `front_end/app/pages/formularios/index.vue`  
**Rota:** `/formularios`  
**Fluxo:** banco de perguntas → configuração de formulários → builder drag-and-drop  
**Data:** 2026-12-01  
**Etapa:** inventário revisado; implementação ainda não autorizada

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

### P1 — responsabilidades duplicadas entre página e tab

`/formularios` cria `core` e `perguntasCtx`, enquanto
`FormulariosTabConfiguracoes` cria outro `core`, `listaCtx` e `builderCtx`.
Trocar de aba dispara `fetchPerguntas()` novamente e a tab de configurações
executa `init()` com outra resolução de entidade.

A correção deve manter a página como orquestradora e passar um contexto único,
ou expor uma API de domínio única no composable, sem deixar a tab decidir tenant
ou sessão por conta própria.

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
6. Typecheck, parser do Playwright e testes autenticados de admin passam.
7. Testes cobrem: acesso permitido, entidade errada, anon, troca de aba, criar/
   editar/excluir pergunta, criar/editar formulário e caminho público de leitura
   da configuração.

## 5. Estado

Nenhuma alteração de código, RPC, RLS, migration ou banco foi feita nesta
auditoria. A próxima etapa é revisar e aprovar este inventário; só então criar
migrations locais separadas para ACL/search_path e corrigir o contexto dos BFFs.
