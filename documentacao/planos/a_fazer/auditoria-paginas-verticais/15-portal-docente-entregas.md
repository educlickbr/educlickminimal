# Auditoria vertical — `/portal-docente/entregas`

## Escopo

O Portal Docente lista conteúdos com entregas, apresenta as submissões dos
alunos e permite corrigir somente conteúdos criados pelo docente. Conteúdos de
programas lecionados aparecem como somente leitura. A página de Avaliações do
menu não faz parte desta auditoria: ela ainda não existe.

## Contrato arquitetural

```text
entregas.vue (orquestrador)
  → DocenteEntregasPage/Lista/Correção (renderização e eventos)
  → useDocenteEntregas (estado, chamadas e fluxo)
  → /api/docente/* (BFF autenticado)
  → lms_* (RPC invoker)
  → RLS/helpers e tabelas LMS
```

O BFF não aceita `id_usuario` do cliente. Ele resolve a sessão com
`serverSupabaseUser`, a entidade pelo domínio/asserção compatível e o
`user_expandido_id` por `nxt_get_user_session_v2`. O cliente só pode fornecer a
entidade como uma asserção de compatibilidade; uma entidade divergente retorna
403.

A abertura de arquivos de resposta é responsabilidade do composable
`useDocenteEntregas`, não do componente visual. A página chama
`fetchConteudos` no próprio orquestrador e usa `definePageMeta({ layout: false })`
porque o layout é explícito.

## BFFs revisados

| Endpoint | Identidade usada | RPC |
|---|---|---|
| `GET /api/docente/conteudos` | entidade resolvida + `user_expandido` derivado | `lms_list_conteudos_entregas_docente` |
| `GET /api/docente/entregas` | entidade resolvida + `user_expandido` derivado | `lms_list_entregas_conteudo` |
| `GET /api/docente/entrega` | entidade resolvida + `user_expandido` derivado; `tipo` allowlist | `lms_get_entrega_detalhe` |
| `POST /api/docente/correcao` | entidade resolvida + `user_expandido` derivado; `tipo` allowlist | `lms_salvar_correcao` |

Todos exigem sessão. A gravação continua sujeita ao contrato da RPC: somente
o criador do conteúdo pode corrigir.

## Contrato remoto conferido por MCP — leitura somente

As quatro RPCs públicas do docente estão `SECURITY INVOKER`, com EXECUTE para
`authenticated` e sem EXECUTE remoto para `anon`/`service_role`. O helper
`lms_programas_do_docente(uuid)` ainda tinha ACL legada para PUBLIC, `anon` e
`service_role`, além de `search_path` não fixado. Ele é usado internamente pela
cadeia do docente, portanto não deve ser removido; deve ficar restrito a
`authenticated`.

As RPCs do aluno usadas por esta ilha (`lms_get_*_do_aluno`, submissões,
progresso e arquivos) também foram conferidas como invoker, com
`search_path = public, pg_temp` e EXECUTE apenas para `authenticated`.

## Migration local criada

`supabase/migrations/20261203170000_lms_docente_security_and_identity.sql`

Ela não recria nem altera assinaturas, retornos ou corpos. Apenas fixa
`SECURITY INVOKER`, `search_path = public, pg_temp` e grants do helper e das
quatro RPCs públicas. A migration está local e não foi aplicada remotamente
nesta etapa.

## Componentização e correções locais

- `useDocenteEntregas` concentra fetch, filtros, seleção, correção e abertura de
  arquivos.
- `entregas.vue` é o orquestrador e dispara a carga inicial.
- componentes não chamam BFF/Supabase diretamente.
- `useMinhasAtividades` limpa o intervalo do timer no unmount.
- `ConteudoAvaliacao` registra `visibilitychange` em `onMounted`, evitando
  acesso a `document` durante SSR.

## Testes desta rodada

Foram adicionados:

- `tests/e2e/minhas-atividades.aluno.smoke.spec.ts`: entrada da página com BFFs
  mockados, ausência de erro de hidratação, 401 sem sessão e 403 para entidade
  divergente.
- `tests/e2e/portal-docente.docente.smoke.spec.ts`: entrada do portal com
  BFFs mockados, ausência de erro de hidratação, 401 sem sessão, 403 para
  entidade divergente e 400 para `tipo` inválido.

O typecheck passou, os dois testes mockados passaram (entrada/hidratação e
401/403/400) e o smoke autenticado real existente também passou. A migration
continua local e ainda precisa ser aplicada pelo usuário antes da validação
remota final.

## Roteiro manual após a aplicação

1. Aluno: abrir `/minhas_atividades`, entrar em um programa, abrir material,
   confirmar progresso, salvar rascunho e entregar atividade.
2. Aluno: iniciar avaliação, confirmar timer, responder, anexar arquivo próprio
   e finalizar; tentar abrir arquivo fora do contexto e confirmar negação.
3. Docente: abrir `/portal-docente/entregas`, listar conteúdos, filtrar por tipo
   e pendentes, abrir uma entrega, conferir resposta/anexo e salvar nota +
   comentário em conteúdo próprio.
4. Docente: abrir conteúdo de programa lecionado que não criou e confirmar
   modo somente leitura; testar entidade divergente e tipo inválido.
