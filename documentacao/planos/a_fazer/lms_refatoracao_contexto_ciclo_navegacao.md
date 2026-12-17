# Plano — Refatoração do contexto do aluno no LMS

> Este plano nasce da conferência do EduClick com o padrão já amadurecido no
> SPED. Ele é pré-requisito para a evolução segura da avaliação, mas não cria
> uma avaliação nova por si só.

**Status:** implementação local e migrations aplicadas ao remoto; smoke E2E e
conferência visual autenticada concluídos. Permanecem apenas os cenários de
aceite ainda não exercitados.

**Referências comparadas:**

- [Programação de Atividades do SPED](/dados/Documentos/dev/nuxt/sped/documentacao/paginas/app_pages_programacao_atividades.md)
- [Minhas Atividades do SPED](/dados/Documentos/dev/nuxt/sped/documentacao/paginas/app_pages_minhas_atividades.md)
- [LMS EduClick](../../paginas/lms.md)
- [Minhas Atividades EduClick](../../paginas/minhas_atividades.md)
- [Plano de avaliação](avaliacao/plano_avaliacoes_pacotes_lms.md)

## 1. Motivo da refatoração

O LMS atual mistura três perspectivas diferentes:

1. o blueprint pedagógico reutilizável;
2. a aplicação do blueprint em um ciclo/programa;
3. a navegação simplificada que o aluno precisa receber.

Essa mistura produziu o problema observado no aluno de teste: o módulo possui
conteúdo, mas a estrutura consumida pelo aluno retorna os módulos vazios por
causa do acesso à tabela administrativa `aca_curso_modulo`. O lote então não
carrega o escopo do módulo. Ao clicar em uma aula, o código descobre o módulo
indiretamente e o carrega, fazendo o material aparecer somente depois do clique.

O problema não é a data passada da aula. É a resolução incompleta do contexto.

## 2. Modelo conceitual aprovado

~~~text
Conteúdo do repositório
        │
        ├── Distribuição no módulo (blueprint reutilizável)
        │       └── herdada por ciclos que usam esse módulo
        │
        └── Operação específica
                ├── programa
                ├── ciclo
                └── aula
~~~

### 2.1 Distribuição no módulo

Um conteúdo distribuído no módulo é uma regra de blueprint. Ele pode aparecer
em várias iterações/programas que reutilizam esse módulo.

### 2.2 Conteúdo exclusivo do ciclo

Um conteúdo injetado diretamente no ciclo pertence somente àquele ciclo e ao
programa que o utiliza. Outro programa que reutilize o mesmo módulo não recebe
esse conteúdo automaticamente.

### 2.3 Conteúdo específico da aula

Um conteúdo injetado na aula é ainda mais específico. Ele só aparece naquela
aula lógica, sem alterar a herança do módulo ou do ciclo.

### 2.4 Visão do aluno

O aluno não precisa conhecer a diferença administrativa entre módulo e ciclo.
Sua visão deve ser o resultado consolidado:

~~~text
conteúdos herdados do módulo
+ conteúdos específicos do programa
+ conteúdos específicos do ciclo
+ conteúdos específicos da aula
- exceções desativadas naquele contexto
~~~

Quando houver conflito, a precedência deve ser explícita:

~~~text
aula > ciclo > programa > módulo/distribuição
~~~

A origem pode ser exibida no admin, mas não precisa aparecer para o aluno.

## 3. Separação entre aula e calendário

O padrão de referência do SPED distingue:

- **aula lógica:** unidade pedagógica que pode receber conteúdo;
- **calendário:** ocorrência com data e horário.

Uma aula lógica pode existir sem ocorrência de calendário, ser assíncrona ou
ter várias ocorrências. A ausência de calendário deve aparecer como “sem
agenda”; não deve ser interpretada automaticamente como aula assíncrona.

### Decisão para esta frente

- Para a avaliação, o pacote deve poder ser associado ao ciclo sem depender de
  uma ocorrência de calendário.
- A separação completa entre aula lógica e ocorrência de calendário fica como
  evolução do modelo acadêmico, caso `aca_calendario` ainda represente os dois
  conceitos no EduClick.
- Enquanto a separação não existir, o sistema não pode usar a ausência de uma
  ocorrência como motivo para esconder conteúdo do ciclo.

## 4. Contrato do aluno

O aluno deve receber uma estrutura derivada da própria matrícula:

~~~text
matrícula → programa → ciclos do programa → módulo de cada ciclo
~~~

Não devemos depender diretamente da leitura do aluno sobre a tabela
administrativa `aca_curso_modulo` para montar a árvore.

### 4.1 Estrutura recomendada

A RPC própria do aluno deve retornar, conforme o modelo atual:

- programa;
- componentes relevantes;
- ciclos do programa;
- aulas associadas aos ciclos;
- formato pedagógico da aula, quando disponível;
- informação de agenda sem transformar agenda em requisito de existência.

Os módulos podem permanecer como metadado interno do ciclo, mas não precisam
ser uma pasta visível ao aluno.

### 4.2 Contrato implementado localmente

A implementação mantém a RPC administrativa intacta e cria contratos próprios
para o portal:

- `lms_get_curriculo_estrutura_aluno(programa, entidade, matrícula)` valida a
  matrícula e deriva módulos/componentes pelos ciclos do programa;
- `lms_get_conteudos_do_aluno_lote_contexto(...)` preserva o lote atual e
  acrescenta a herança `módulo/componente → ciclo`, sem copiar conteúdo
  operacional de um ciclo para outro;
- `lms_get_conteudos_do_aluno_contexto(...)` mantém o formato individual
  compatível, mas delega à mesma resolução do lote;
- `lms_aluno_componentes_programa(...)` é um helper `SECURITY DEFINER` mínimo,
  com `search_path` protegido, usado somente porque a RLS administrativa não
  expõe `aca_modulo_componente`/`aca_componente` ao aluno.

O BFF e o composable do aluno já apontam para esses contratos. O caminho de
erro não cai silenciosamente na RPC legada: o dashboard informa a falha e pode
ser refeito quando a UI de retry for conectada.

### 4.3 Escopos do consumo

Para o aluno, os escopos prioritários devem ser:

- `programa`;
- `componente`;
- `ciclo`;
- `aula` ou `calendario`, enquanto a aula lógica ainda não existir.

O escopo `modulo` deve permanecer principalmente administrativo. Quando o
consumo consulta um ciclo, ele resolve o `id_modulo` do ciclo e incorpora os
conteúdos distribuídos naquele módulo.

## 5. Navegação e estados da interface

### 5.1 O que aparece

- conteúdos diretos do programa;
- componentes com conteúdo próprio;
- ciclos que tenham conteúdo direto ou aulas descendentes com conteúdo;
- aulas que tenham conteúdo.

### 5.2 O que não aparece

- pastas vazias sem conteúdo;
- aulas sem conteúdo, quando a árvore estiver em modo filtrado por conteúdo;
- módulos administrativos que só servem para explicar a origem da herança.

### 5.3 Estados que não podem ser confundidos

| Estado | Comportamento |
|---|---|
| Ainda carregando | Exibir carregamento; não apresentar zero definitivo |
| Conteúdo vazio | Exibir vazio somente após resposta bem-sucedida |
| Erro do escopo | Manter o ramo visível e oferecer retry |
| Prazo encerrado | Manter o conteúdo visível, bloqueado e identificado |
| Aula sem calendário | Manter a aula; exibir “sem agenda” |
| Conteúdo herdado | Mostrar normalmente ao aluno; origem detalhada fica no admin |

### 5.4 Dashboard

O dashboard não precisa ser removido. Ele deve:

- contar somente dados de escopos carregados com sucesso;
- aguardar o carregamento inicial antes de apresentar os totais como finais;
- indicar carregamento ou erro quando a consolidação ainda não terminou;
- deduplicar conteúdos que apareçam em mais de um escopo.

O lote atual do EduClick pode ser preservado como transporte. O que deve mudar
é a lista de escopos e a semântica de resolução do ciclo; não é necessário
copiar cegamente o carregamento concorrente do SPED.

## 6. Impactos previstos

### Banco e RPCs

- criar ou adaptar uma RPC específica de estrutura do aluno, sem reutilizar
  cegamente a RPC administrativa;
- validar matrícula e programa no contexto do aluno;
- fazer a resolução de conteúdos do ciclo incluir a distribuição do módulo;
- preservar conteúdo injetado diretamente no ciclo;
- manter a precedência entre herança, overrides e conteúdo local;
- manter `SECURITY INVOKER` como padrão;
- usar helpers somente para decisões de autorização ou contexto que precisem
  evitar recursão de RLS;
- não liberar genericamente `aca_curso_modulo` para o aluno apenas para corrigir
  a árvore.

Tabelas envolvidas na investigação:

- `aca_matricula`;
- `aca_programa`;
- `aca_ciclo_programa`;
- `aca_ciclo`;
- `aca_modulo`;
- `aca_curso_modulo`;
- `aca_modulo_componente`;
- `aca_calendario`;
- `lms_distribuicao`;
- `lms_conteudo_operacional`.

RPCs a conferir com `pg_get_functiondef` remoto antes de alterar:

- `lms_get_curriculo_estrutura`;
- `lms_get_conteudos_do_aluno`;
- `lms_get_conteudos_do_aluno_lote`;
- `lms_get_programas_do_aluno`;
- helpers `app_current_user_has_program`, `app_current_user_has_module` e
  equivalentes de ciclo.

### BFF

- `/api/minhas_atividades/estrutura` deve chamar o contrato específico do
  aluno;
- `/api/minhas_atividades/conteudos` e `/conteudos-lote` devem aceitar os
  escopos definidos para consumo;
- validação de matrícula, entidade e programa continua no servidor;
- o BFF permanece fino, sem resolver herança relacional por conta própria.

### Front-end

- `useMinhasAtividades` deve construir chaves por ciclo, não por módulo
  administrativo;
- `carregarTodosConteudos` deve aguardar ou expor claramente o estado de carga;
- a árvore deve ocultar a distinção módulo/ciclo quando ela não ajudar o aluno;
- `irParaEscopo` não deve carregar um módulo oculto como efeito colateral de
  clicar em uma aula;
- filtros, resumo e árvore devem usar a mesma coleção consolidada;
- conteúdo encerrado permanece na lista e não vira ausência.

## 7. O que é pré-requisito da avaliação

Obrigatório antes de avançar o pacote de avaliação:

1. ciclo reconhecido como contexto acadêmico do aluno;
2. conteúdo herdado do módulo aparecendo no ciclo;
3. conteúdo exclusivo de ciclo não propagando para outro programa;
4. avaliação associável ao ciclo sem depender de calendário;
5. estrutura do aluno correta mesmo quando a RLS não expõe relações
   administrativas;
6. dashboard sem contadores parciais apresentados como definitivos;
7. testes de reuso do mesmo módulo em dois programas/ciclos.

## 8. O que fica para depois

- criar uma entidade de aula lógica separada de `aca_calendario`, se ainda for
  necessário no modelo acadêmico;
- múltiplas ocorrências de calendário para a mesma aula;
- formatos pedagógicos presenciais, síncronos e assíncronos completos;
- pré-requisitos contextuais avançados;
- notificações, vídeos e recursos avançados do padrão SPED;
- navegação automática para o próximo conteúdo;
- relatórios agregados por componente/ciclo.

## 9. Testes de aceite

- [ ] Um conteúdo distribuído no módulo aparece nos dois ciclos que reutilizam
  o módulo.
- [ ] Um conteúdo injetado somente no ciclo A não aparece no ciclo B.
- [ ] Um override desativado no ciclo/programa remove somente aquele contexto.
- [ ] Um conteúdo ligado diretamente à aula aparece apenas naquela aula.
- [ ] Um ciclo sem calendário continua visível se possui conteúdo.
- [ ] Uma aula sem conteúdo não aparece na árvore filtrada, mas continua na
  estrutura administrativa.
- [ ] Uma aula encerrada continua visível com status encerrado/bloqueado.
- [ ] Um aluno não matriculado não recebe estrutura nem conteúdos do programa.
- [ ] O mesmo questionário usado em programas diferentes não mistura
  submissões, tentativas ou resultados.
- [ ] O dashboard só consolida totais depois de respostas válidas ou informa
  carregamento/erro.
- [ ] O fluxo de avaliação consegue localizar o questionário pelo ciclo sem
  exigir uma ocorrência de calendário.

### Evidências locais desta etapa

- Migration: [`20261216150000_lms_aluno_contexto_ciclo.sql`](../../../supabase/migrations/20261216150000_lms_aluno_contexto_ciclo.sql)
- Fixture SQL: [`refatoracao_fixture.sql`](../../../tests/lms_contexto/refatoracao_fixture.sql)
- Validação SQL: [`validacao_refatoracao.sql`](../../../tests/lms_contexto/validacao_refatoracao.sql)
- Smoke E2E: [`minhas-atividades.aluno.smoke.spec.ts`](../../../front_end/tests/e2e/minhas-atividades.aluno.smoke.spec.ts)

As definições remotas consultadas com `pg_get_functiondef` incluem as RPCs
existentes e as novas funções do contexto do aluno:
`lms_get_curriculo_estrutura_aluno`,
`lms_get_conteudos_do_aluno_contexto`,
`lms_get_conteudos_do_aluno_lote_contexto` e o helper
`lms_matricula_autorizada`.

## 10. Fechamento do gate local

- Implementado localmente: RPCs próprias do aluno, helper mínimo de componentes,
  BFF por matrícula, lote por ciclo, herança módulo/componente → ciclo, árvore
  visível por ciclos e smoke com asserções de escopos.
- Verificado: `git diff --check` e `npm --prefix front_end run typecheck` passam.
- Aplicado no remoto: `20261216090000`, `20261216110000`,
  `20261216130000_lms_matricula_autorizacao_helper` e
  `20261216150000_lms_aluno_contexto_ciclo`.
- Validado com a conta real `aluno@educlick.com.br`: os 7 testes Playwright
  passaram, incluindo estrutura por matrícula, lote sem chamadas individuais,
  BFF sem sessão/entidade divergente e proteção do gabarito.
- Validado no fluxo visual real, sem mocks: após a consolidação do lote, a tela
  mostra `MATERIAIS (1)`, dois ciclos, o material `Conteúdo Roteiro Geral` no
  primeiro ciclo e o item na aula de 13/04/2026. Não foi necessário seed.
- Próximo gate: executar os cenários restantes de aceite, especialmente ciclo
  sem calendário, aula encerrada e questionário compartilhado em contextos
  distintos.

