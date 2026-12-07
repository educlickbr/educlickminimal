# Auditoria vertical — Avaliações

**Rota pretendida:** `/avaliacoes`  
**Data da revisão:** 2026-12-02  
**Plano paralelo:** `documentacao/planos/realizados/plano-lote-academico-final.md`  
**Estado:** bloqueada por ausência de página e de contrato funcional suficiente; nenhuma implementação foi inventada.

## Decisão

Não é seguro implementar `/avaliacoes` neste lote. A rota aparece no catálogo
de permissões e no `FullPageMenu`, mas não existe uma página Nuxt, nem um
composable, conjunto de componentes ou BFF próprio que definam o que essa
entrada deve fazer.

Criar uma tela agora exigiria inventar pelo menos público-alvo, permissões,
filtros, estados, UX e contrato de dados. Isso poderia conflitar com três
fluxos LMS já existentes e com o fluxo de avaliação de inscrições. Portanto,
esta página fica registrada como bloqueio real, sem placeholder e sem alteração
de menu, RPC, tabela, RLS ou migration.

## Inventário da entrada do menu

| Evidência | Local | Resultado |
|---|---|---|
| Recurso de permissão | `front_end/app/utils/catalogoPermissoes.ts:24` | `academico/avaliacoes` aponta para `/avaliacoes` |
| Navegação | `front_end/app/components/global/FullPageMenu.vue:511` | botão navega para `/avaliacoes` |
| Permissão | `FullPageMenu.vue:513` | exibe o botão quando `temPermissao('academico', 'avaliacoes')` |
| Página Nuxt | `front_end/app/pages/` | nenhum `avaliacoes/index.vue` encontrado |
| Rota em callers | `front_end/`, documentação | nenhuma navegação adicional ou contrato da rota encontrado |

O `disabled:opacity-50` usado no botão é apenas uma classe visual; não
desabilita a navegação. Assim, usuários autorizados podem chegar a uma rota
para a qual não há implementação local.

## Domínios relacionados encontrados

### 1. Administração/autoria de avaliações

Este é um subfluxo já pertencente à página `/programacao_atividades`, não uma
página `/avaliacoes` independente:

```text
/programacao_atividades
  → useProgAtividadesRepositorio
  → ModalProgAtividadesConteudo / abas e componentes de repositório
  → /api/programacao_atividades/avaliacao
  → lms_get_avaliacao_completa / lms_upsert_avaliacao_completa
  → lms_conteudo, lms_avaliacao, lms_pergunta,
    lms_resposta_possivel
```

Callers locais confirmados:

- `front_end/app/pages/programacao_atividades/index.vue`
- `front_end/app/composables/programacao_atividades/useProgAtividadesRepositorio.ts`
- `front_end/app/components/programacao_atividades/ModalProgAtividadesConteudo.vue`
- `front_end/server/api/programacao_atividades/avaliacao.get.ts`
- `front_end/server/api/programacao_atividades/avaliacao.post.ts`

O contrato já documentado é criar/editar uma avaliação vinculada a um
`lms_conteudo`, substituir perguntas/alternativas e configurar ordem,
ambiente seguro e autoavaliação. Reutilizá-lo numa nova página sem definir o
novo caso de uso poderia duplicar autoria e causar divergência de estado.

### 2. Execução da avaliação pelo aluno

Este é outro fluxo já pertencente a `/minhas_atividades`:

```text
/minhas_atividades
  → useMinhasAtividades
  → ConteudoAvaliacao.vue
  → /api/minhas_atividades/avaliacao
    /iniciar /finalizar
  → lms_get_avaliacao_para_aluno
    lms_iniciar_submissao_avaliacao
    lms_finalizar_submissao_avaliacao
  → lms_submissao_avaliacao, lms_resposta_aluno,
    lms_progresso_aluno
```

Esse fluxo é de matrícula própria, timer, perguntas sem gabarito, tentativa e
entrega. Ele não fornece contrato para uma página administrativa chamada
`/avaliacoes`.

### 3. Correção pelo docente

Há ainda o portal docente, em `/portal-docente/entregas`, que consulta
conteúdos e entregas LMS e grava correções por RPC. Ele é um fluxo de correção
de submissões, não uma especificação da rota do menu acadêmico.

### 4. Avaliação de inscrição

`/processos` possui `ProcessosModalAvaliar.vue` e `aca_avaliar_inscricao`.
Esse domínio é processo seletivo e não deve ser confundido com avaliação LMS.

## Tabelas, RPCs, RLS e grants relacionados

### Tabelas LMS encontradas

- `lms_conteudo` — conteúdo base com `tipo = 'avaliacao'`;
- `lms_avaliacao` — configuração 1:1 do conteúdo;
- `lms_pergunta` — perguntas;
- `lms_resposta_possivel` — alternativas, inclusive gabarito;
- `lms_submissao_avaliacao` — tentativas/matrículas;
- `lms_resposta_aluno` — respostas entregues;
- `lms_progresso_aluno` — conclusão do aluno;
- `user_expandido`/`aca_matricula` — identidade de negócio e vínculo do aluno.

### RPCs encontradas

| Fluxo | RPCs |
|---|---|
| Autoria/gestão | `lms_get_avaliacao_completa`, `lms_upsert_avaliacao_completa` |
| Aluno | `lms_get_avaliacao_para_aluno`, `lms_iniciar_submissao_avaliacao`, `lms_finalizar_submissao_avaliacao` |
| Docente | `lms_list_conteudos_entregas_docente`, `lms_list_entregas_conteudo`, `lms_get_entrega_detalhe`, `lms_salvar_correcao` |

As definições locais dessas RPCs usam `SECURITY INVOKER`. As migrations locais
de grants do lote LMS registram execução para `authenticated`, sem introduzir
`service_role` como contrato de aplicação. Isso é evidência do domínio
existente, não uma autorização para criar uma nova tela ou para afirmar que o
estado remoto foi revalidado nesta auditoria.

As policies locais relevantes separam gestor por entidade, estudante com
matrícula própria e acesso ao gabarito somente no fluxo administrativo/docente.
Qualquer nova rota teria de definir explicitamente qual dessas matrizes usa;
não há como escolher isso apenas pelo nome “Avaliações”.

## Gates

| Gate | Estado | Evidência/razão |
|---|---|---|
| G0 — escopo e inventário | aprovado | menu, catálogo, rotas, callers e três cadeias LMS levantados |
| G1 — página orquestradora/componentização | bloqueado | não existe página nem contrato visual para revisar |
| G2 — BFF/sessão/user_expandido | não aplicável à rota | não existe BFF próprio; os BFFs existentes pertencem a outros fluxos |
| G3 — RPC invoker/search_path/grants | não aplicável à rota | não foi criada nem alterada RPC |
| G4 — RLS/helpers/matriz allow-deny | bloqueado por especificação | o público e a operação da rota não foram definidos |
| G5 — typecheck/Playwright | não executado | nenhum código foi alterado e não há página para testar |
| G6 — documentação/entrega | aprovado | este relatório e a linha do plano paralelo foram atualizados |

## O que falta para destravar

É necessária uma especificação mínima antes de qualquer implementação:

1. definir se `/avaliacoes` é painel de gestão/autoria, diário de notas,
   correção docente, relatório ou outra coisa;
2. definir os papéis autorizados e a matriz negativa: gestor/docente/aluno,
   entidade própria, outra entidade, sem sessão;
3. definir se a página deve reutilizar autoria de
   `/programacao_atividades`, correção de `/portal-docente/entregas` ou criar
   um contrato distinto;
4. definir filtros, ações, estados vazios, paginação e o que pode exibir
   gabarito/notas;
5. somente depois mapear a cadeia page → composable → BFF → RPC → RLS e
   decidir se há necessidade de migration local.

## Testes

- `git diff --check`: passou após este relatório; nenhuma alteração de código
  foi feita.
- `npm --prefix front_end run typecheck`: não aplicável, pois não houve código
  alterado.
- Playwright: não executado; a rota não possui página implementada.
- Nenhum `db push`, SQL remoto, commit ou push foi realizado.

## Roteiro/requisito manual pendente

Não há roteiro funcional honesto para `/avaliacoes` enquanto o contrato não for
definido. O teste mínimo futuro deverá começar por abrir a rota diretamente e
pelo FullPageMenu, confirmar o papel autorizado, e então validar cada operação
da matriz aprovada — inclusive negações para sessão ausente, entidade errada e
papel sem permissão.

