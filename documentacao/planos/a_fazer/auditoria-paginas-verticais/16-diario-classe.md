# Auditoria vertical — Diário de Classe

**Rota principal:** `/gestao_frequencia` (compatibilidade legada: `/diario_classe`)
**Data da revisão:** 2026-12-02
**Plano paralelo:** `documentacao/planos/realizados/plano-lote-academico-final.md`
**Escopo:** somente Diário de Classe e os domínios acadêmicos diretamente relacionados.
**Estado:** primeira tela funcional implementada; homologação autenticada pendente.

> Atualização de 2026-12-08: o contrato inicial de frequência, as RPCs de
> leitura/gravação, os BFFs e a primeira página Nuxt foram implementados. A
> migration das RPCs foi aplicada no remoto pelo usuário; a homologação
> autenticada continua pendente.
>
> Atualização posterior: a tela foi aproximada do padrão de Matrículas, com
> sidebar de indicadores, cartões por aluno, fotos retangulares, status
> coloridos por período e busca textual sem dropdown de aluno. A consulta dos
> ids de foto foi isolada na migration incremental
> `20261208170000_diario_fotos_rpc.sql`; ela aguarda aplicação no remoto.
>
> A observação administrativa de cada lançamento foi adicionada na migration
> `20261208180000_aca_diario_observacao.sql`. J/A exigem texto, P/F limpam a
> observação, e a tela usa modal com edição e aplicação opcional aos demais
> períodos. Essa migration também aguarda aplicação no remoto.

> Atualização de 2026-12-08: a primeira fatia do Portal do Aluno foi criada na
> rota `/gestao_faltas`, com abas Diário, Justificativas e Atestados. A leitura
> usa a migration `20261208230000_gestao_faltas_aluno_rpc.sql` e calcula a
> frequência pelo mesmo critério do SPED: carga total do ciclo como denominador
> e somente `F` como falta computada; `J` e `A` continuam visíveis sem aumentar
> o percentual. A homologação com a migration aplicada e sessão de aluno ainda
> está pendente.

## Pré-requisito entregue — períodos do ciclo

Em 2026-12-08, o ciclo passou a registrar `quantidade_periodos` (1 a 4),
com padrão 1 para os ciclos existentes. O campo é editável na aba de Ciclos,
é persistido pela RPC `aca_upsert_ciclo_v1` e será usado para montar os
lançamentos de frequência do Diário de Classe. No seed de testes, “Jornada do
herói” ficou com 1 período (10:00–12:00) e “Fundamentos Roteiro” com 2
períodos (08:00–12:00).

Isso resolve a dependência de configuração do ciclo. As permissões das RPCs e
do registro de frequência estão definidas; justificativas e atestados ficam
para uma etapa posterior.

## Primeiro contrato entregue — tabela base de frequência

Foi criada a migration
`20261208150000_create_aca_diario.sql`, com uma linha por
`id_ciclo + id_matricula + data_aula + periodo`. O registro guarda também o
`id_calendario` da aula, os status compactos `P`, `F`, `J` e `A`, e auditoria
obrigatória por `user_expandido`.

A ausência de registro continua significando “aguardando”. O `id_calendario`
é uma referência de origem e pode ser nulificado se o gerador recriar uma aula;
o lançamento preserva `id_ciclo` e `data_aula` para não perder o histórico.
Na sequência, foram criada a migration
`20261208160000_diario_rpc_ciclo_data.sql` e os BFFs
`/api/diario_classe` (GET/POST), com a migration aplicada no remoto. A leitura valida a existência de uma aula
não cancelada no calendário e aceita filtro opcional por programa, estudante e
busca textual; a gravação valida o ciclo, a matrícula, o calendário, o limite
de períodos e o papel do usuário antes do upsert. A identidade de auditoria é
resolvida por `auth.uid()` → `user_expandido.id`.

A primeira tela Nuxt (`/gestao_frequencia`, aba Diário) consulta os filtros de ciclo, data,
programa, aluno e busca textual, exibe a pauta por período e registra P/F/J/A
por meio do BFF. O fluxo de justificativas/atestados e a homologação autenticada
ficam para as próximas etapas.

## Decisão

O primeiro lote de `/gestao_frequencia` está implementado como uma pauta de
frequência por ciclo e data. A rota usa a cadeia BFF → RPC → banco/RLS e não
mistura a oferta/programa com a identidade da frequência.

Os estados vazios, ausência de aula e registro aguardando já estão previstos na
tela. Ainda falta a homologação autenticada dos perfis e o fluxo de
justificativas/atestados, que permanece fora desta etapa.

## Inventário da entrada do menu

| Evidência | Local | Resultado |
|---|---|---|
| Recurso de permissão | `front_end/app/utils/catalogoPermissoes.ts:25` | `academico/diario_classe` aponta para `/gestao_frequencia` |
| Navegação | `front_end/app/components/global/FullPageMenu.vue:542` | botão navega para `/gestao_frequencia` |
| Permissão de exibição | `FullPageMenu.vue:544` | menu usa `temPermissao('academico', 'diario_classe')` |
| Página Nuxt | `front_end/app/pages/diario_classe/index.vue` | pauta, filtros e lançamento por período implementados |
| Componentes/composables próprios | `front_end/app/composables/diario_classe/useDiarioClasse.ts` | catálogo, consulta e gravação implementados com componentes globais |
| BFF próprio | `front_end/server/api/diario_classe` | GET da pauta, fotos e POST de lançamento com observação criados localmente |
| Callers adicionais | `front_end/app/pages/diario_classe` | usa o composable e os BFFs de frequência |

O botão do menu mantém a permissão como gate de entrada; com a permissão
concedida, a rota já possui implementação local.

## Evidências conceituais e de permissão

Há referências de produto anteriores, complementadas agora pelo contrato de
frequência:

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

O primeiro lote escolhe explicitamente a pauta de frequência. Notas,
atestados/abonos, fechamento e regras de substitutos/auxiliares continuam fora
do escopo atual.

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
estudante. A identidade de negócio continua sendo `user_expandido`; o contrato
local do Diário relaciona a matrícula ao ciclo, à data, ao período e à aula de
calendário sem duplicar programa ou usuário na tabela de frequência.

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
- `aca_diario` para a frequência por matrícula, ciclo, data e período;
- tabelas LMS para conteúdos, avaliações, submissões, respostas e progresso;
- RPCs de calendário, atribuição, autoria LMS, execução LMS e correção docente;
- RPCs locais `aca_get_diario_ciclo_data` e `aca_registrar_diario`, com BFFs
  correspondentes em `/api/diario_classe`.

O contrato inicial de justificativas/atestados do aluno agora existe em
`aca_justificativa_atestado`, `aca_justificativa_atestado_arquivo` e
`aca_justificativa_atestado_diario`; o Portal do Aluno já lista e cria
solicitações, sem ainda expor upload de arquivos nem o painel administrativo de
análise. Fechamento do diário, notas e atividades permanecem fora desta etapa.

## Gates

| Gate | Estado | Evidência/razão |
|---|---|---|
| G0 — escopo e inventário | aprovado | menu, catálogo, páginas, componentes, composables, BFFs, migrations e documentação levantados |
| G1 — página orquestradora/componentização | parcial aprovado | página administrativa e primeira fatia do Portal do Aluno componentizadas; revisão visual autenticada pendente |
| G2 — BFF/sessão/user_expandido | parcial aprovado | GET/POST locais usam entidade autenticada; auditoria vem de `auth.uid()` |
| G3 — RPC invoker/search_path/grants | parcial aprovado | RPCs locais são `SECURITY INVOKER`, têm `search_path` protegido e grants autenticados; observação está na migration incremental |
| G4 — RLS/helpers/matriz allow-deny | parcial aprovado | políticas locais cobrem a escrita administrativa e leitura própria do aluno; homologação dos papéis ainda pendente |
| G5 — typecheck/Playwright | typecheck aprovado | `npm run typecheck` passou; Playwright aguarda sessão autenticada e aula seed |
| G6 — documentação/entrega | aprovado | este relatório e a linha do plano paralelo foram atualizados |

## Próximos passos

Para concluir a homologação e avançar os próximos fluxos:

1. homologar a matriz de acesso: coordenação, docente titular,
   substituto, auxiliar, estudante e sessão sem autenticação;
2. confirmar o escopo dos dados: entidade, programa, ciclo, componente, aula e
   matrícula, incluindo troca de `auth_id` sem abandonar `user_expandido`;
3. especificar operações e estados futuros: abrir/fechar diário, presença, falta,
   justificativa, abono, nota, auditoria, edição retroativa e período;
4. definir se a rota reutiliza calendário/atribuição/LMS ou se terá contrato de
   domínio próprio, evitando duplicar autoria de avaliações e correção docente;
5. validar filtros, estados vazios, paginação e critérios de fechamento com
   dados reais;
6. aplicar e homologar `20261208220000_create_aca_justificativa_atestado.sql` e
   `20261208230000_gestao_faltas_aluno_rpc.sql` com uma sessão real de aluno;
7. depois completar upload em `global_arquivos` e a análise administrativa das
   solicitações (decisão J/A por linha do diário).

## Validação executada

- `git diff --check`: passou após as alterações;
- `npm run typecheck` em `front_end`: passou;
- Playwright: não executado; falta uma sessão autenticada e uma aula seed para
  a matriz funcional;
- as migrations da tabela e das RPCs base foram aplicadas no remoto pelo usuário;
  `20261208170000_diario_fotos_rpc.sql` e
  `20261208180000_aca_diario_observacao.sql` aguardam aplicação.
- `20261208220000_create_aca_justificativa_atestado.sql` e
  `20261208230000_gestao_faltas_aluno_rpc.sql` foram criadas localmente e ainda
  não têm aplicação remota comprovada.

## Roteiro manual pendente

O primeiro teste deverá confirmar acesso direto e via FullPageMenu, consulta de
uma data com aula, estado sem aula e lançamento P/F/J/A. Em seguida, validar
sessão ausente, entidade errada, papel sem permissão, docente atribuído,
coordenação e tentativa de escrita em matrícula inativa.
