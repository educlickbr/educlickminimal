# Auditoria vertical — Diário de Classe

**Rota pretendida:** `/diario_classe`
**Data da revisão:** 2026-12-02
**Plano paralelo:** `documentacao/planos/realizados/plano-lote-academico-final.md`
**Escopo:** somente Diário de Classe e os domínios acadêmicos diretamente relacionados.
**Estado:** bloqueada por ausência de implementação e de contrato funcional suficiente.

## Decisão

Não é seguro implementar `/diario_classe` neste lote. A rota existe como
intenção de produto no catálogo de permissões e no menu, mas não há uma página
Nuxt nem uma cadeia funcional local que defina o que a tela deve fazer.

Criar uma tela agora exigiria inventar público, permissões efetivas, filtros,
estados, operações de frequência/notas, UX e contrato de dados. Isso poderia
conflitar com o calendário acadêmico, a atribuição docente, o LMS e os sistemas
CRM/financeiro que compartilham o banco. Portanto, não foi criado placeholder,
rota, BFF, RPC, tabela, RLS, grant ou migration.

## Inventário da entrada do menu

| Evidência | Local | Resultado |
|---|---|---|
| Recurso de permissão | `front_end/app/utils/catalogoPermissoes.ts:25` | `academico/diario_classe` aponta para `/diario_classe` |
| Navegação | `front_end/app/components/global/FullPageMenu.vue:542` | botão navega para `/diario_classe` |
| Permissão de exibição | `FullPageMenu.vue:544` | menu usa `temPermissao('academico', 'diario_classe')` |
| Página Nuxt | `front_end/app/pages/` | nenhum `diario_classe/index.vue` encontrado |
| Componentes/composables próprios | `front_end/app/components` e `front_end/app/composables` | nenhum conjunto próprio encontrado |
| BFF próprio | `front_end/server/api` | nenhum endpoint de Diário de Classe encontrado |
| Callers adicionais | `front_end/` e documentação | nenhuma cadeia de uso da rota encontrada |

A classe `disabled:opacity-50` do botão é somente visual; ela não impede a
navegação. Assim, quando a permissão for concedida, o usuário pode ser levado a
uma rota que não possui implementação local.

## Evidências conceituais e de permissão

Há referências de intenção, mas não de contrato executável:

- `documentacao/arquitetura/briefing_do_sistema.md` descreve “Diário de Classe
  Inteligente” como frequência automatizada, processamento de atestados e
  abonos de faltas;
- o mesmo briefing agrupa `/academico_calendario` e `/calendario-salas` como
  parte do contexto de diário/agendamento;
- `documentacao/arquitetura/permissoes.md` lista a rota no catálogo e concede o
  recurso ao papel `aca_docente`, junto com `programacao_atividades` e
  `avaliacoes`;
- o plano de permissões repete esse seed de recurso, mas não define operações,
  campos, matriz de leitura/escrita ou estados do Diário de Classe.

Essas referências não permitem escolher se a tela é, por exemplo, uma pauta
de frequência, um diário de notas, uma visão de aulas ministradas, um fluxo de
atestados/abonos, ou um relatório. Também não definem se o papel `aca_docente`
edita somente suas aulas, se a coordenação edita qualquer turma da entidade,
ou como o sistema trata substitutos e auxiliares.

## Domínios diretamente relacionados encontrados

### Calendário e aulas

Existe a cadeia de calendário acadêmico:

```text
/academico_calendario ou /calendario-salas
  → componentes/composables próprios dessas páginas
  → BFFs em /api/calendario e /api/calendario-salas
  → RPCs aca_get_calendario_programa_auth,
    aca_get_feriados_calendario, aca_get_eventos_calendario,
    aca_get_opcoes_aula e acd_get_aulas_sem_reserva
  → aca_calendario, aca_ciclo, aca_ciclo_programa,
    aca_evento, aca_feriado e tabelas de salas
```

Esses contratos descrevem geração, leitura e gestão de calendário/aulas e
salas. Não existe caller local que os use como diário de frequência ou de
notas, e não se deve transformar uma dessas telas em Diário de Classe por
inferência.

### Docentes e atribuição

Existem `aca_docente`, `aca_docente_vinculo` e
`aca_docente_modulo_componente_ciclo`, além da página `/atribuicao` e dos
fluxos de docentes. Eles estabelecem quem pode lecionar ou foi atribuído a um
ciclo/componente, mas não registram presença, falta, abono ou lançamento de
nota de diário.

### Matrículas e identidade

`aca_matricula` e os fluxos de matrículas fornecem o vínculo acadêmico do
estudante. A identidade de negócio deve continuar sendo `user_expandido`, mas
não há contrato que relacione essa matrícula a uma pauta de frequência ou a um
registro de diário.

### LMS, atividades e avaliações

O LMS possui autoria em `/programacao_atividades`, execução em
`/minhas_atividades` e correção em `/portal-docente/entregas`. As tabelas
`lms_submissao_atividade`, `lms_submissao_avaliacao` e seus campos de nota
representam entregas/avaliações LMS; não são um diário de classe e não devem
ser reutilizadas como tal sem decisão de produto.

## Banco local: presença e ausência de contrato

Foram inspecionadas as migrations e definições locais relacionadas a `aca_*`,
`lms_*`, aulas, notas, frequência e presença. Foram encontrados:

- `aca_calendario` para aulas/calendário;
- `aca_ciclo`, `aca_ciclo_programa` e vínculos de docentes para a oferta;
- `aca_matricula` para matrícula;
- tabelas LMS para conteúdos, avaliações, submissões, respostas e progresso;
- RPCs de calendário, atribuição, autoria LMS, execução LMS e correção docente.

Não foi encontrada tabela, tipo, RPC ou migration específica com contrato de:

- chamada/pauta de frequência por aluno e aula;
- presença, falta, justificativa, atestado ou abono;
- lançamento/fechamento de diário ou nota por componente/ciclo;
- permissões específicas de professor titular, substituto, auxiliar e
  coordenação para essas operações.

Logo, não há SQL local seguro para corrigir nem migration de segurança a criar
nesta auditoria. A ausência também impede validar RLS, grants e
`SECURITY INVOKER` para a futura cadeia.

## Gates

| Gate | Estado | Evidência/razão |
|---|---|---|
| G0 — escopo e inventário | aprovado | menu, catálogo, páginas, componentes, composables, BFFs, migrations e documentação levantados |
| G1 — página orquestradora/componentização | bloqueado | não existe página nem contrato visual/funcional para revisar |
| G2 — BFF/sessão/user_expandido | bloqueado por especificação | não existem operações nem público da rota |
| G3 — RPC invoker/search_path/grants | não aplicável à rota | nenhuma RPC nova ou própria do Diário foi encontrada |
| G4 — RLS/helpers/matriz allow-deny | bloqueado por especificação | não se sabe quem lê/escreve frequência/notas nem em qual escopo |
| G5 — typecheck/Playwright | não executado | não houve alteração de código e a página não existe |
| G6 — documentação/entrega | aprovado | este relatório e a linha do plano paralelo foram atualizados |

## O que falta para destravar

É necessária uma especificação mínima antes de qualquer implementação:

1. definir o objetivo da tela: frequência, notas, diário de aulas, atestados e
   abonos, ou uma combinação explícita;
2. definir os atores e a matriz negativa: coordenação, docente titular,
   substituto, auxiliar, estudante e sessão sem autenticação;
3. definir o escopo dos dados: entidade, programa, ciclo, componente, aula e
   matrícula, incluindo troca de `auth_id` sem abandonar `user_expandido`;
4. definir operações e estados: abrir/fechar diário, presença, falta,
   justificativa, abono, nota, auditoria, edição retroativa e período;
5. definir se a rota reutiliza calendário/atribuição/LMS ou se terá contrato de
   domínio próprio, evitando duplicar autoria de avaliações e correção docente;
6. definir filtros, estados vazios, paginação, ações e critérios de fechamento;
7. somente depois mapear page → composable → BFF → RPC → RLS e criar migrations
   locais, se forem realmente necessárias.

## Validação executada

- `git diff --check`: passou após este relatório;
- typecheck: não executado, pois nenhuma alteração de código foi feita;
- Playwright: não executado, pois não existe página implementada;
- nenhum SQL remoto, `db push`, commit ou push foi realizado.

## Roteiro manual pendente

Não há roteiro funcional honesto para `/diario_classe` enquanto o contrato não
for definido. Após a especificação, o primeiro teste deverá confirmar acesso
direto e via FullPageMenu, seguido de uma matriz explícita para sessão ausente,
entidade errada, papel sem permissão, docente titular, substituto/auxiliar,
coordenação e operações de leitura/escrita/fechamento.
