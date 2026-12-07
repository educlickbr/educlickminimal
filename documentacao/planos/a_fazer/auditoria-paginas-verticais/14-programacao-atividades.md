# Auditoria vertical — Programação de Atividades

**Rota:** `/programacao_atividades`  
**Data da revisão:** 2026-12-03  
**Plano paralelo:** `documentacao/planos/realizados/plano-lote-academico-final.md`  
**Estado:** auditoria técnica e smoke automatizado concluídos; migrations
aplicadas e conferidas no remoto; roteiro manual de CRUD/negações pendente.

## Escopo e cadeia auditada

```text
index.vue
  → tabs e modais/componentes programacao_atividades
  → useProgAtividadesCore
  → useProgAtividadesRepositorio / Distribuicao / Curriculo
  → BFFs /api/programacao_atividades/**
  → RPCs lms_* e RLS do domínio LMS
  → lms_conteudo, lms_bloco, lms_conteudo_bloco,
    lms_distribuicao, lms_conteudo_operacional,
    lms_avaliacao, lms_pergunta e lms_resposta_possivel
```

Também foram conferidos os componentes auxiliares consumidos pela página para
arquivo e avaliação: `ConteudoRow.vue`, `UploadMini.vue`, `UploadArquivo.vue`,
`ModalProgAtividadesConteudo.vue` e `DocenteEntregasPage.vue`.

## Achados e correções

1. A página criava os contextos de Repositório e Distribuição dentro dos
   próprios componentes. Os três contextos agora são criados na página e
   passados por `ctx`; os componentes permanecem como renderização e eventos.
2. Componentes tinham `$fetch` direto para assinatura/upload/delete de arquivos,
   assinatura de arquivo em `ConteudoRow`/Currículo e leitura de avaliação no
   modal. Esses acessos foram extraídos para
   `useProgramacaoArquivos`, `useProgAtividadesCurriculo` e
   `useProgAtividadesRepositorio`.
3. BFFs aceitavam `id_entidade` e `usuario_id` como autoridade do cliente.
   Agora a entidade é resolvida por `requireAuthenticatedEntity`; o id recebido
   é somente uma asserção de compatibilidade. Mutations resolvem
   `user_expandido.id` no servidor via `nxt_get_user_session_v2` e ignoram o
   `usuario_id` enviado pelo navegador.
   Os composables e o modal também deixaram de enviar `usuario_id`: a identidade
   de negócio não é mais transportada desnecessariamente pelo cliente.
4. O endpoint legado `curriculo/ativos` fazia `.from()` direto no BFF. Foi
   preservado, mas passou a chamar a nova RPC local
   `lms_list_curriculo_ativos`.
5. `useProgAtividadesCore` não escolhe mais `entidades[0]` nem `company`.
   Ele só retorna a entidade ativa e somente quando ela é empresa com produto
   `academico`, seguindo o contrato de `useAtribuicaoCore`.
6. `avaliacao.get.ts` usa o `idEntidade` retornado pelo helper no argumento da
   RPC, e não o valor bruto da query.
7. O fluxo de arquivos ainda passava pelos endpoints R2 genéricos, que aceitam
   identidade/entidade do cliente. Foi criada a camada autenticada
   `/api/programacao_atividades/arquivos/{sign,upload,delete}`. Ela resolve
   entidade e `user_expandido` no servidor, fixa o escopo
   `programacao_atividades`, valida entidade antes de assinar e valida
   entidade+ownership antes de excluir. Os endpoints R2 compartilhados não
   foram alterados.

## Contrato remoto conferido por MCP — somente leitura

Foram consultadas as assinaturas remotas das RPCs consumidas pela página. A
cadeia da página está com `SECURITY INVOKER` e ACL `authenticated`, sem `anon`
ou `service_role` no `proacl`. As assinaturas confirmadas incluem:

- Repositório: `lms_list_conteudos`, `lms_upsert_conteudo`,
  `lms_delete_conteudo`, `lms_list_blocos`, `lms_upsert_bloco`,
  `lms_delete_bloco`, `lms_list_conteudos_do_bloco`,
  `lms_associar_conteudo_bloco` e `lms_desassociar_conteudo_bloco`.
- Distribuição: `lms_list_distribuicoes`, `lms_upsert_distribuicao`,
  `lms_delete_distribuicao` e `lms_list_escopos_disponiveis`.
- Currículo: `lms_get_curriculo_estrutura`, `lms_get_curriculo_conteudos`,
  `lms_upsert_operacional`, `lms_delete_operacional` e
  `lms_list_programas_para_curriculo`.
- Avaliação: `lms_get_avaliacao_completa` e
  `lms_upsert_avaliacao_completa`.

As RPCs da cadeia estão com `search_path = public, pg_temp`; a correção local
preserva assinaturas, retornos, segurança e ACLs sem recriar, remover ou
renomear funções.

O inventário amplo ainda mostra duas funções LMS fora da cadeia desta página
com ACL legada (`lms_list_itens_do_bloco` sem caller runtime evidenciado e o
helper interno `lms_programas_do_docente`). Elas permanecem registradas nos
planos próprios de RPC/LMS e não foram alteradas nesta auditoria para evitar
misturar domínios ou remover acesso compartilhado sem confirmar callers.

As policies remotas conferidas estão direcionadas a `authenticated`: gestores
têm `ALL` por entidade e estudantes têm `SELECT` nos dados próprios/da
entidade, usando os helpers `lms_usuario_eh_gestor`,
`lms_usuario_eh_estudante`, `lms_usuario_pertence_entidade` e
`lms_user_expandido_id`.

## Arquivos principais alterados

- `front_end/app/pages/programacao_atividades/index.vue`
- `front_end/app/composables/programacao_atividades/useProgAtividadesCore.ts`
- `front_end/app/composables/programacao_atividades/useProgAtividadesRepositorio.ts`
- `front_end/app/composables/programacao_atividades/useProgAtividadesCurriculo.ts`
- `front_end/app/composables/programacao_atividades/useProgramacaoArquivos.ts`
- `front_end/server/utils/programacaoAtividadesAuth.ts`
- `front_end/server/utils/programacaoAtividadesFiles.ts`
- BFFs em `front_end/server/api/programacao_atividades/`
- componentes em `front_end/app/components/programacao_atividades/`

## Migrations locais

- `supabase/migrations/20261202160000_programacao_ativos_rpc_security.sql`
  cria `lms_list_curriculo_ativos(uuid, uuid)` como `SECURITY INVOKER`, com
  `search_path` fixo e `EXECUTE` apenas para `authenticated`.
- `supabase/migrations/20261202161000_programacao_atividades_search_path.sql`
  aplica `ALTER FUNCTION ... SET search_path = public, pg_temp` às RPCs e
  helpers existentes, preservando assinaturas, retornos, segurança e ACLs.

As duas migrations foram aplicadas no remoto. A consulta pós-migration confirmou
que `lms_list_curriculo_ativos(uuid,uuid)` existe como `SECURITY INVOKER`, com
`search_path = public, pg_temp` e `EXECUTE` para `authenticated` e `postgres`,
sem `anon` ou `service_role`. As RPCs existentes da cadeia também ficaram com
`search_path = public, pg_temp`, preservando suas assinaturas, retornos,
segurança e ACLs.

## Gates e testes reais

| Gate | Resultado | Evidência |
|---|---|---|
| Página orquestradora | aprovado localmente | contexts criados em `index.vue` |
| Componentes sem acesso direto a dados | aprovado | `rg` não encontrou `$fetch`, `.rpc(` ou `.from(` em `app/components/programacao_atividades/*.vue` |
| BFF sem leitura direta e sessão server-side | aprovado localmente | BFFs usam `programacaoAtividadesAuth`; nenhum `.from()` na cadeia |
| `user_expandido` server-side | aprovado localmente | mutations usam `requireAuthenticatedUserExpandidoId` |
| Arquivos da Programação | aprovado localmente | `useProgramacaoArquivos` usa apenas BFF específico; sign valida entidade/escopo; upload ignora IDs do cliente; delete valida entidade/escopo/ownership |
| RPC invoker/authenticated | aprovado | conferido no remoto após as migrations |
| `search_path` | aprovado | RPC nova e RPCs existentes conferidas com `public, pg_temp` |
| `git diff --check` | passou | execução real após as alterações |
| `npm --prefix front_end run typecheck` | passou | execução real após a remoção do `usuario_id` do cliente |
| Playwright mockado | passou | 3 testes: três abas, 401 sem sessão e 403 para entidade divergente |
| Playwright real | passou | 1 teste autenticado; três abas sem respostas 5xx e sem erro de hidratação |

Na primeira tentativa, o runner clicou antes da hidratação do Nuxt e o
Chromium também foi bloqueado pelo sandbox do ambiente. O teste foi corrigido
para aguardar `networkidle`; a repetição escalada passou. Isso foi classificado
como problema do teste/ambiente, não como erro funcional da página.

## Roteiro manual pendente

Com as duas migrations aplicadas no remoto, testar com usuário gestor acadêmico:

1. Abrir `/programacao_atividades` diretamente e via menu.
2. Repositório: listar, filtrar, criar/editar/excluir conteúdo e bloco; associar
   e desassociar conteúdo de bloco.
3. Criar conteúdo do tipo avaliação; abrir o modal, carregar perguntas e salvar
   alterações.
4. Em um conteúdo com arquivo, anexar, abrir/assinar e remover usando o mesmo
   usuário gestor; tentar assinar arquivo de outra entidade e remover arquivo
   de outro usuário deve retornar `403`.
5. Distribuição: alternar área/curso/módulo/componente e associar/desassociar
   conteúdo.
6. Currículo: selecionar programa, abrir escopos, adicionar conteúdo, alternar
   visibilidade/destaque e salvar timing.
7. Confirmar que a entidade ativa não pode ser trocada por `id_entidade` de
   outra entidade e que chamadas sem sessão retornam `401`/`403`.
8. Repetir o caminho com usuário sem permissão de gestor para confirmar a
   matriz negativa da RLS.

## Pendências reais

- roteiro manual de CRUD e validação negativa com usuários reais;
- revisão geral do plano-mãe continua aberta.
