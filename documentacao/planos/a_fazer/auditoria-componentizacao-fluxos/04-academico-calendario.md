# Auditoria de componentização por fluxo — Lote 4

**Status:** inventário e análise concluídos; nenhuma refatoração autorizada nesta etapa  
**Data:** 2026-11-30  
**Escopo:** acadêmico, docentes, calendário, calendário de salas, atribuição e calendários públicos relacionados

## Contrato usado

Esta auditoria aplica o contrato definido no README do conjunto de lotes:

> Páginas orquestram; componentes renderizam; composables concentram estado, dados, validações e regras; BFFs mediam; RPCs persistem e aplicam autorização de dados.

O relatório é somente diagnóstico. Não foram alterados código-fonte, endpoints, payloads, RPCs, RLS, migrations ou banco. Não há proposta de remoção de páginas, componentes ou RPCs.

## 1. Rotas e páginas abrangidas

| Rota | Página | Fluxo principal |
|---|---|---|
| /academico_oferta | front_end/app/pages/academico_oferta/index.vue | cadastro da oferta acadêmica: áreas, componentes, módulos, cursos, ciclos e programas |
| /academico_calendario | front_end/app/pages/academico_calendario/index.vue | feriados, eventos e calendário operacional de programas/aulas |
| /docentes | front_end/app/pages/docentes/index.vue | editais, seleção, cadastro/listagem de docentes e currículos |
| /atribuicao | front_end/app/pages/atribuicao/index.vue | atribuição de docentes a componentes de ciclos |
| /calendario-salas | front_end/app/pages/calendario-salas/index.vue | salas, horários e reservas |
| /p/calendario/ciclo/:id | front_end/app/pages/p/calendario/ciclo/[id].vue | calendário público de um ciclo |
| /p/calendario/docente/:id | front_end/app/pages/p/calendario/docente/[id].vue | agenda pública de um docente |

As duas últimas rotas são públicas e deliberadamente não devem receber uma exigência de sessão só por causa da extração de código. O acesso público é parte do contrato dos BFFs correspondentes.

## 2. Resumo executivo

O lote já possui uma boa base de composables em quatro áreas: academico_oferta, calendario, docentes e atribuicao. As páginas /academico_oferta, /academico_calendario e /docentes funcionam principalmente como coordenadoras de abas. O problema principal não é ausência total de composição, mas fronteiras incompletas e inconsistentes:

1. Alguns componentes ainda fazem $fetch e conhecem payloads de persistência.
2. A página de docentes e algumas abas carregam o mesmo dado em mais de um lugar.
3. O contexto entregue às abas de calendário é um objeto amplo e não tipado (ctx: any), cujas Refs são mutadas diretamente pelo template.
4. O calendário de salas tem um composable parcial, enquanto as abas e o modal mantêm seus próprios estados e chamadas BFF.
5. Resolução de id_entidade é repetida em composables e páginas, inclusive com o mesmo UUID fallback fixo.
6. As duas páginas de calendário público são cópias quase literais, diferindo principalmente no tipo de recurso e no texto apresentado.
7. Alguns modais concentram regras de negócio de formulário, seleção, conflito, elegibilidade e persistência, embora já recebam composables por callback.

### Resultado da classificação

- P0: nenhum bloqueio P0 foi comprovado por esta leitura estática.
- P1: chamadas de dados em componentes, duplicação de carregamento, identidade de entidade hardcoded, modais que combinam UI e persistência e páginas públicas duplicadas.
- P2: decomposição visual, tipagem de contextos, redução de any, uniformização de toasts e divisão de composables grandes depois de estabilizar os contratos.

Não foi encontrado useSupabaseClient() nem .rpc() diretamente nas páginas, componentes ou composables de aplicativo deste lote. O acesso de tela é feito por $fetch; as chamadas .rpc() ficam nos BFFs em front_end/server/api. Isso é compatível com a fronteira BFF, mas não elimina a necessidade de retirar a persistência dos componentes.

## 3. Inventário por fluxo

### 3.1 Oferta acadêmica — /academico_oferta

#### Página e componentes

A página academico_oferta/index.vue mantém apenas a lista de abas, a aba ativa e a sincronização com route.query.tab. Ela renderiza:

- OfertaTabAreas.vue
- OfertaTabComponentes.vue
- OfertaTabModulos.vue
- OfertaTabCursos.vue
- OfertaTabCiclos.vue
- OfertaTabProgramas.vue

As abas, em geral, usam composables próprios e abrem modais de CRUD. Os principais componentes auxiliares são:

- áreas: ModalArea.vue, curso/CursoTabAreas.vue;
- componentes: ModalComponente.vue;
- módulos: ModalModulo.vue, modulo/ModuloTabComponentes.vue, modulo/ModuloTabPlanos.vue;
- cursos: ModalCurso.vue, curso/CursoTabAreas.vue, curso/CursoTabGrade.vue;
- ciclos: ModalCiclo.vue, ciclo/CicloTabProgramacao.vue;
- programas: ModalPrograma.vue, programa/ProgramaStepOrigem.vue, ProgramaStepCiclos.vue, ProgramaStepProcessos.vue e ProgramaStepConclusao.vue.

#### Composables e responsabilidades atuais

| Composable | Responsabilidade observada |
|---|---|
| useOfertaCore.ts | resolve entidade ativa e garante sessão/contexto; prioriza empresa com produto academico, depois primeira entidade e company.id |
| useOfertaAreas.ts | lista, abre modal, salva e remove áreas; usa estado de modal e user_expandido_id |
| useOfertaComponentes.ts | CRUD de componentes; estado e callbacks adequados para a aba |
| useOfertaModulos.ts | CRUD de módulos, componentes do módulo e planos de aula |
| useOfertaCursos.ts | CRUD de cursos, áreas internas e grade curso–módulo |
| useOfertaCiclos.ts | CRUD de ciclos, simulação, regras semanais/extras e geração de calendário |
| useOfertaProgramas.ts | lista de programas e cursos disponíveis; estado de abertura/edição |
| useProgramaForm.ts | listas de apoio, ciclos, detecção de overlap, normalização de datas e criação/edição de programas |

#### Chamadas diretas e contratos preservados

Os composables acadêmicos usam, entre outros, estes BFFs:

- /api/academico_oferta/areas, /componentes, /modulos, /cursos, /ciclos;
- /api/academico_oferta/modulo_componente, /curso_modulo, /plano_aula;
- /api/academico_oferta/ciclo_dia_semana, /ciclo_dia_extra, /ciclos/calcular_cronograma e /ciclos/gerar;
- /api/academico_oferta/processos;
- /api/areas, /api/programas, /api/programas/buscar_ciclos_curso, /api/programas/ciclos e /api/programas/criar_com_ciclos.

Os BFFs acadêmicos delegam para RPCs como aca_get_*_paginado, aca_upsert_*, aca_delete_*, aca_get_modulos_do_curso, aca_add_modulo_ao_curso, aca_get_componentes_do_modulo, aca_add_componente_ao_modulo, aca_upsert_plano_de_aula, aca_calcular_cronograma_aulas e aca_gerar_calendario_ciclo. A extração deve manter exatamente os endpoints, nomes de campos, id_entidade, usuario_id/user_expandido e a ordem das operações.

**Exceção relevante:** OfertaTabComponentes.vue reimplementa dentro do componente todo o CRUD que já existe em useOfertaComponentes.ts. Entre as linhas 101–172, a aba mantém lista, loading, modal, confirmação, $fetch GET/POST/DELETE e acesso ao store. Essa é a duplicação mais objetiva do subfluxo.

**Contrato sensível:** useOfertaAreas.ts lista/remove por /api/academico_oferta/areas, mas salva por /api/areas; useOfertaCursos.ts e useProgramaForm.ts também utilizam /api/areas para partes do fluxo. Isto pode ser legado compatível com mais de um caller. Não se deve corrigir para um endpoint único sem comparar os BFFs e seus contratos remotos.

**Fluxos de maior concentração:**

- ModalCiclo.vue possui validação de módulo, data inicial, dias regulares, simulação e condição saldo_minutos === 0 para permitir o salvamento. A gravação é uma sequência de ciclo, regras semanais, extras e geração do calendário em useOfertaCiclos.ts.
- ModalPrograma.vue mantém estado de wizard, valida datas dos processos, impede overlap, cria descrições e prepara o payload de criação/edição. O acesso a dados é delegado ao programaCtx, mas regras de negócio relevantes ainda estão na UI.
- ModalCurso.vue e ModalModulo.vue mantêm estado de subabas, formulários e dependência “salve primeiro o registro principal”; o acesso é delegado ao contexto, mas validações e coordenação de subentidades permanecem no modal.

### 3.2 Calendário acadêmico — /academico_calendario

#### Página e componentes

academico_calendario/index.vue é um orquestrador razoável: define abas, ano, entidade e três contextos:

- CalendarioTabFeriados.vue + ModalFeriado.vue;
- CalendarioTabEventos.vue + ModalEvento.vue;
- CalendarioTabCalendario.vue + ModalAula.vue.

A página chama loadTab() na montagem e ao trocar a aba. O estado de dados fica em:

- useCalendarioCore.ts;
- useCalendarioFeriados.ts;
- useCalendarioEventos.ts;
- useCalendarioCalendario.ts.

#### Chamadas e persistência

- useCalendarioFeriados.ts faz GET/POST/DELETE em /api/calendario/feriados.
- useCalendarioEventos.ts faz GET/POST/DELETE em /api/calendario/eventos.
- useCalendarioCalendario.ts carrega /api/programas e /api/programas/calendario, além de mutar aulas por /api/programas/aula.
- ModalAula.vue chama diretamente /api/programas/opcoes_aula para opções e /api/programas/aula para detalhes/divisão.
- ModalEvento.vue chama diretamente /api/calendario/eventos.
- ModalFeriado.vue chama diretamente /api/calendario/feriados.

Os BFFs de feriados/eventos fazem acesso direto às tabelas por serverSupabaseClient; os BFFs de aulas encaminham RPCs como aca_atualizar_aula_detalhes, aca_dividir_aula, aca_cancelar_aula, aca_mover_aula, aca_reagendar_aula_cancelada e aca_swap_aulas. A extração não pode trocar essa divisão nem transformar uma operação em outra.

#### Fronteira atual

As abas de feriados e eventos recebem ctx: any e acessam diretamente ctx.loading.value, ctx.expandedMonths.value, ctx.showModal.value, ctx.confirmTarget.value e métodos de persistência. A aba de calendário faz o mesmo com viewMode, dragTargetDate, eventsMap, calMonthGrid, showAulaModal e callbacks de drag-and-drop. Não há $fetch nessas abas, mas elas conhecem excessivamente a estrutura reativa do composable.

Os componentes ModalEvento, ModalFeriado e ModalAula têm estado de formulário próprio, o que é aceitável para estado efêmero, porém também conhecem o store, o id_entidade, os payloads BFF e regras de persistência. Eles são candidatos à extração de operações para composables/contextos específicos.

### 3.3 Docentes — /docentes

#### Página, abas e modais

A página cria:

- useDocentesCore.ts para abas e entidade;
- useDocentesEditais.ts;
- useDocentesSelecao.ts;
- useDocentesLista.ts;
- useDocentesCurriculos.ts.

Renderiza DocentesTabEditais, DocentesTabSelecao, DocentesTabDocentes e DocentesTabCurriculos, além de ModalEdital, ModalDocente, ModalVinculosDocente e ModalAvaliarCandidato.

As abas de editais, seleção e currículos renderizam majoritariamente dados do respectivo composable. DocentesTabSelecao.vue e DocentesTabCurriculos.vue ainda alteram diretamente Refs do contexto para paginação/filtros. DocentesTabDocentes.vue é uma exceção maior: além de renderizar, mantém operações de código de verificação, convite, link de autocadastro e valor hora/aula.

#### Chamadas diretas

Os composables usam:

- /api/docentes/editais, /api/docentes/editais-dropdown e /api/docentes/inscricoes;
- /api/docentes/docentes, /api/docentes/componentes e /api/docentes/vinculos;
- /api/docentes/curriculos.

Os componentes ainda chamam diretamente:

- DocentesTabDocentes.vue: /api/docentes/gerar-codigo, /enviar-convite-login, /gerar-convite, /enviar-convite e /valor-hora-aula;
- ModalDocente.vue: ViaCEP externo, /api/docentes/atualizar-dados, /cadastro-completo e /docente-detalhes;
- ModalEdital.vue: /api/docentes/formularios-disponiveis.

Os BFFs correspondentes usam RPCs como aca_get_editais_docente, aca_upsert_edital_docente, aca_get_inscricoes_edital, aca_avaliar_inscricao_docente, aca_get_docentes, aca_toggle_docente, aca_upsert_docente, aca_get_vinculos_docente, aca_upsert_vinculos_docente, aca_criar_docente_completo, aca_get_respostas_usuario, aca_upsert_resposta_form, aca_get_propostas_docente, aca_marcar_visto_proposta, aca_considerar_proposta, aca_gerar_codigo_verificacao, aca_gerar_convite_docente e frm_get_formularios_salvos. Esses nomes e seus payloads devem permanecer invariáveis durante a extração.

#### Duplicação de carregamento

A página carrega a aba inicial em onMounted e repete o carregamento no watch(core.activeTab). Além disso:

- DocentesTabSelecao.vue chama fetchEditaisDropdown() em onMounted, enquanto a página também chama esse método;
- DocentesTabDocentes.vue chama fetchDocentes() em onMounted, enquanto a página chama fetchDocentes() e fetchComponentes();
- DocentesTabCurriculos.vue chama fetchPropostas() em onMounted, enquanto a página também chama fetchPropostas().

O efeito é potencialmente mais de uma requisição ao entrar em uma aba. A correção deve escolher um único dono de inicialização, sem alterar o momento funcional em que os dados ficam disponíveis.

#### Identidade e formulário

ModalDocente.vue concentra os IDs fixos de perguntas globais e o mapeamento de respostas, além do contrato de id_user_expandido. Esses dados precisam ser preservados em uma eventual extração; não devem ser substituídos por auth.users.id. A operação de cadastro/edição deve continuar associada ao usuário expandido.

### 3.4 Atribuição de docentes — /atribuicao

A página é fina: inicializa sessão, cria useAtribuicao() e chama fetchDadosIniciais(). O composable concentra:

- programas, ciclos, docentes, vínculos e seleção de ano/semestre;
- seleção automática de programa;
- filtragem de docentes elegíveis por componente;
- criação/remoção de atribuição;
- atualização otimista do ciclo local;
- contagem de atribuições.

AtribuicaoPage.vue orquestra a modal e os eventos dos cards. AtribuicaoCicloCard.vue é predominantemente renderização. ModalAtribuirDocente.vue mantém busca local, seleção, tipo de atribuição e a regra visual de sugerir titular quando não há titular ou substituto quando já existe.

Chamadas:

- /api/atribuicao GET/POST/DELETE;
- /api/atribuicao/programa GET;
- RPCs BFF: aca_get_programas_com_ciclos, aca_get_docentes_por_entidade, aca_get_modulos_componentes_por_programa, aca_atribuir_docente_ciclo e aca_remover_atribuicao_docente.

A regra de elegibilidade é de domínio e está bem posicionada no composable. A regra de tipo/titularidade está parcialmente na modal e deve ser confirmada contra o contrato do RPC antes de ser movida.

### 3.5 Calendário de salas — /calendario-salas

A página coordena semana, filtro, modal de reserva e grid. CalendarioGrid.vue está próximo do contrato de componente de apresentação: recebe horários/reservas e emite cell-click, mantendo apenas tooltip e helpers visuais.

A fronteira fica inconsistente nas demais peças:

- useCalendarioSalas.ts carrega apenas horários e reservas;
- CalendarioSalasTabSalas.vue mantém lista, modal, CRUD e chamadas de /api/calendario-salas/salas;
- CalendarioSalasTabHorarios.vue mantém lista, modal, CRUD e chamadas de /api/calendario-salas/horarios-lista e /horarios;
- ModalReservaSala.vue carrega eventos/aulas, calcula compatibilidade/conflitos, cria evento rápido, grava reservas em lote e remove por escopo.

Os BFFs usam RPCs acd_get_salas_simples, acd_upsert_sala, acd_delete_sala, acd_get_horarios, acd_upsert_horario, acd_delete_horario, acd_get_salas_horarios, acd_get_reservas_range, acd_upsert_reserva_batch, acd_delete_reserva_sala, acd_get_eventos_range e acd_get_aulas_sem_reserva. O endpoint de criação rápida de evento grava aca_evento diretamente no BFF; essa diferença deve ser preservada.

A página, as abas e o modal também transportam id_entidade e user_expandido_id/userId em payloads. Não se deve substituir esses campos por identidade de autenticação durante a extração.

### 3.6 Calendários públicos

p/calendario/ciclo/[id].vue e p/calendario/docente/[id].vue usam o composable compartilhado `usePublicCalendar`; a página apenas fornece o tipo de recurso, o ID e orquestra o carregamento. O composable chama:

- /api/public/calendario/ciclo?id_ciclo=...;
- /api/public/calendario/docente?id_docente=....

Os BFFs chamam aca_get_calendario_ciclo_publico e aca_get_calendario_docente_publico, retornando { success, ciclo/docente, aulas, message }. O estado de loading/erro, a formatação de data e o carregamento agora estão no composable comum. O retorno público do docente não inclui mais email; a migration local preserva a assinatura JSONB e reduz a exposição de PII.

## 4. Estado, validações e regras acopladas à UI

### Oferta acadêmica

- OfertaTabComponentes.vue mistura UI, store, entidade, CRUD e toast.
- ModalCiclo.vue decide quando simular, quando o saldo de minutos permite salvar e como transformar regras de dias em payload.
- ModalPrograma.vue valida overlap e intervalos de processos, cria descrições por ciclo e controla a sequência do wizard.
- ModalCurso.vue e ModalModulo.vue contêm pré-condições de salvamento e coordenação de subentidades.
- Os demais componentes de etapa (ProgramaStep*, CicloTabProgramacao, CursoTab*, ModuloTab*) estão mais próximos de renderização, embora dependam de objetos any e callbacks amplos.

### Calendário

- CalendarioTab* acessa e muta Refs do contexto diretamente, em vez de receber um view-model tipado e emitir intenções.
- ModalAula.vue concentra opções de aula, docentes/atribuições, validação de divisão e chamadas de persistência.
- ModalEvento.vue e ModalFeriado.vue conhecem o store e montam payloads de persistência.
- A regra de drag-and-drop está no composable, mas a aba de calendário muta dragTargetDate diretamente no template.

### Docentes

- DocentesTabDocentes.vue concentra operações administrativas diferentes: código, convites, link de autocadastro e valor hora/aula.
- ModalDocente.vue mistura máscara de entrada, busca CEP, mapeamento de respostas, criação/edição e carregamento de detalhes.
- ModalEdital.vue carrega formulários disponíveis diretamente, apesar de o salvamento estar no composable da página.
- DocentesTabSelecao.vue e DocentesTabCurriculos.vue controlam filtros/paginação mutando refs do composable.

### Atribuição e salas

- ModalAtribuirDocente.vue contém regra de titular/substituto, que pode ser apenas apresentação ou pode representar política de domínio; precisa ser confirmada no contrato antes de mover.
- AtribuicaoPage.vue mantém um toast próprio em paralelo ao useToast global.
- ModalReservaSala.vue contém cálculo de compatibilidade de horários, detecção de conflito, escolha de escopo de exclusão e construção do lote de reserva; é regra de fluxo, não somente apresentação.

## 5. Duplicações e dependências entre páginas

1. **Componentes e composables acadêmicos:** OfertaTabComponentes.vue duplica useOfertaComponentes.ts. O mesmo domínio tem contextos grandes em useOfertaCursos.ts e useOfertaModulos.ts, que agregam subfluxos distintos.
2. **Inicialização de docentes:** página e abas executam os mesmos fetches; o dono do carregamento precisa ser único.
3. **Resolução de entidade:** useOfertaCore.ts e useCalendarioCore.ts repetem a mesma busca por empresa com produto acadêmico. useDocentesCore.ts, /atribuicao e /calendario-salas mantêm o mesmo fallback fixo 00ca60ea-6667-482d-8a96-09b877707b08.
4. **Contexto reativo amplo:** as abas de calendário usam ctx: any; as páginas de docentes e modais acadêmicos usam contextos tipados, mas ainda expõem muitas refs e funções internas.
5. **Calendário público:** as duas páginas são cópias com pequenas diferenças de entidade, endpoint e rótulos.
6. **Calendário de salas:** useCalendarioSalas.ts e os componentes do mesmo domínio possuem responsabilidades sobrepostas, sem um único dono de salas, horários, reservas e opções.
7. **Identidade do usuário:** vários payloads aceitam usuario_id, user_id ou id_user_expandido, dependendo do BFF. A extração deve documentar a assinatura real de cada endpoint, não uniformizar nomes por conveniência.
8. **Endpoints de áreas:** há uso simultâneo de /api/areas e /api/academico_oferta/areas. Pode ser compatibilidade legada; não é seguro consolidar sem revisão.
9. **Recarregamentos pós-save:** composables e componentes frequentemente chamam novamente o fetch após salvar, enquanto a página também reage a troca de aba. O comportamento de invalidação precisa ser mantido e depois centralizado.

## 6. Classificação P0/P1/P2

### P0 — nenhum confirmado

Não foi encontrado, nesta auditoria estática, um defeito que justifique P0. Também não foi encontrado uso direto de useSupabaseClient ou .rpc no cliente deste lote. A classificação deverá ser revista se a auditoria de BFF/RLS demonstrar que algum endpoint do lote aceita acesso incompatível com a tela.

### P1 — corrigir antes de uma refatoração ampla

| Alvo | Motivo |
|---|---|
| OfertaTabComponentes.vue | CRUD e $fetch dentro do componente, duplicando useOfertaComponentes |
| ModalCiclo.vue + useOfertaCiclos.ts | wizard com regra de simulação, saldo e sequência de quatro operações; risco de mudança de contrato |
| ModalPrograma.vue + useProgramaForm.ts | validação de overlap/processos e payload complexo de criação/edição |
| ModalAula.vue, ModalEvento.vue, ModalFeriado.vue | componentes fazem leitura/escrita BFF e montam payloads |
| CalendarioSalasTabSalas.vue, CalendarioSalasTabHorarios.vue, ModalReservaSala.vue | CRUD/opções/conflitos/reservas em lote diretamente na UI |
| DocentesTabDocentes.vue | operações administrativas, convites, código e valor hora/aula diretamente no componente |
| ModalDocente.vue e ModalEdital.vue | leitura/escrita BFF e integração externa dentro de modais |
| páginas/abas de /docentes | carregamento duplicado em página e componentes |
| /atribuicao, /docentes e /calendario-salas | fallback fixo de entidade e resolução de contexto duplicada |
| páginas públicas de calendário | $fetch na página e duplicação estrutural entre ciclo/docente |

### P2 — segunda onda, após os contratos estarem estáveis

| Alvo | Motivo |
|---|---|
| CalendarioTabFeriados.vue, CalendarioTabEventos.vue, CalendarioTabCalendario.vue | ctx: any, mutação direta de refs e componentes grandes; não fazem fetch diretamente |
| ModalCurso.vue, ModalModulo.vue e etapas de programa/ciclo | decomposição de wizard e validações locais depois da extração dos dados |
| AtribuicaoPage.vue e ModalAtribuirDocente.vue | estado efêmero da modal, toast local e regra de tipo a confirmar |
| CalendarioGrid.vue | atualmente bem separado; apenas tipar view-model e helpers se houver ganho real |
| composables agregados de cursos/módulos | separar subfluxos apenas se a redução de acoplamento justificar o custo |
| padronização de any, view-models e formatação de datas | melhoria de contrato, sem alterar comportamento |

## 7. Fronteiras de extração propostas

Estas propostas são fronteiras de trabalho, não autorização de implementação.

### Lote 4A — oferta acadêmica

1. Tornar useOfertaComponentes o único dono de listagem, save, delete e estado de modal da aba de componentes. OfertaTabComponentes.vue deve apenas consumir o contexto, sem mudar /api/academico_oferta/componentes nem seu payload.
2. Manter useOfertaCore como fonte temporária da entidade, mas comparar depois com useCalendarioCore antes de criar um contexto compartilhado. A definição de entidade acadêmica deve continuar priorizando o produto academico.
3. Separar, se necessário, os subfluxos de useOfertaCursos e useOfertaModulos em contextos menores: curso/áreas/grade e módulo/componentes/planos. A assinatura dos endpoints deve ser copiada para tipos/serviços, não reescrita.
4. Extrair a validação de domínio de ModalCiclo e ModalPrograma para composables de formulário/wizard, mantendo no componente somente campos, navegação e emits.
5. Preservar a sequência ciclo → dias da semana → dias extras → geração do calendário. Não transformar a sequência em uma chamada nova nem remover a possibilidade de erro parcial sem uma decisão de backend.
6. Preservar id_user_expandido, usuario_id, id_entidade, os endpoints /api/areas e /api/academico_oferta/areas exatamente até o contrato ser revisado.

### Lote 4B — calendário acadêmico

1. Manter useCalendarioFeriados, useCalendarioEventos e useCalendarioCalendario como donos dos dados e da invalidação.
2. Mover as operações BFF de ModalFeriado e ModalEvento para os respectivos contextos ou composables de formulário, sem alterar o acesso direto às tabelas existente nos BFFs.
3. Ampliar o contexto de aula, ou criar useCalendarioAula, para opções, detalhes, divisão, cancelamento e reagendamento. CalendarioTabCalendario.vue deve receber um view-model tipado e emitir intenções de interação.
4. Substituir ctx: any gradualmente por interfaces que exponham apenas dados e ações necessários a cada aba. Não expor refs internas indiscriminadamente.
5. Manter as regras de drag-and-drop no composable; o componente deve informar evento de UI, data alvo e item selecionado.

### Lote 4C — salas e reservas

1. Definir um único dono para salas, horários, reservas e opções auxiliares, provavelmente um contexto composto por subcomposables.
2. Retirar $fetch de CalendarioSalasTabSalas.vue, CalendarioSalasTabHorarios.vue e ModalReservaSala.vue sem mudar endpoints, campos, escopo de exclusão ou payload de reserva em lote.
3. Manter no domínio a compatibilidade de janela, conflitos e os três escopos de remoção (horario, periodo, dia); não reduzi-los a uma validação visual.
4. Centralizar a resolução de entidade e remover o fallback fixo somente depois de confirmar como o usuário seleciona a empresa ativa.

### Lote 4D — docentes

1. Escolher página ou aba como único dono de inicialização; a alternativa recomendada é a página coordenar o fetch e as abas apenas renderizarem/emitirem filtros.
2. Criar um contexto de operações administrativas do docente para código, convite, autocadastro e valor hora/aula, mantendo id_entidade, id_docente, id_user_expandido e respostas atuais.
3. Criar um composable de formulário de docente para máscaras, ViaCEP, IDs de perguntas, carregamento de detalhes e montagem das respostas. O mapeamento de perguntas globais deve permanecer idêntico.
4. Criar um composable/contexto para formulários disponíveis do edital, sem fazer a modal conhecer o BFF.
5. Transformar filtros e paginação em ações tipadas (setFiltro, setPagina, selecionarEdital) em vez de a template mutar refs públicas.
6. Centralizar id_entidade; não substituir user_expandido_id por auth_id.

### Lote 4E — atribuição e calendários públicos

1. Manter useAtribuicao como dono de elegibilidade e mutações. Extrair somente o estado efêmero da modal se isso reduzir o acoplamento; validar antes a regra titular/substituto.
2. Reutilizar um componente visual/composable de calendário público com modo ciclo/docente, mantendo os dois endpoints, parâmetros e modelos de resposta separados.
3. Manter os BFFs públicos e suas RPCs públicas como exceção controlada de acesso anônimo; a extração de UI não deve adicionar sessão nem alterar o retorno mínimo.

## 8. Critérios de aceite

### Contrato e segurança

- Nenhum endpoint, método HTTP, query param, campo de body, resposta ou nome de RPC é alterado.
- A extração não introduz useSupabaseClient, .rpc ou acesso direto a tabela no navegador.
- BFFs continuam recebendo a sessão/contexto atual; nenhuma autorização passa a depender de botão, aba ou papel apenas visual.
- id_entidade, usuario_id, user_id e id_user_expandido permanecem conforme a assinatura de cada endpoint.
- O calendário público continua acessível sem login e continua usando apenas os retornos públicos das RPCs.
- Não há remoção destrutiva de RPC, componente, página ou endpoint.

### Comportamento

- /academico_oferta conserva abas, query tab, CRUD, confirmação de exclusão e wizard de programa/ciclo.
- /academico_calendario conserva filtros por ano, expansão de meses, CRUD de feriados/eventos, drag-and-drop e modal de aula.
- /docentes faz cada carregamento necessário uma vez, conserva filtros/paginação, convites, códigos, formulários e currículos.
- /atribuicao conserva seleção de ano/programa, elegibilidade, tipos de atribuição e atualização após salvar/remover.
- /calendario-salas conserva salas, horários, filtros, reservas, conflitos e escopos de exclusão.
- Os dois calendários públicos conservam loading, erro, formatação de data e diferenças de ciclo/docente.

### Qualidade

- npm run typecheck passa.
- Testes de smoke autenticados continuam aprovados para os perfis que cobrem os fluxos.
- Há testes manuais ou E2E para pelo menos: criar/editar/excluir um registro por domínio, entidade inválida/sem contexto, permissão negada, duplicidade, erro de BFF, reserva conflitante, atribuição titular/substituto e abertura pública dos calendários.
- O relatório de implementação registra a lista exata de arquivos e os contratos conferidos antes de qualquer commit.

## 9. Riscos e ordem recomendada

| Risco | Consequência | Mitigação |
|---|---|---|
| mudar o endpoint legado de áreas | regressão em callers antigos | manter os dois caminhos até comparar BFFs e callers |
| duplicar ou eliminar fetch durante a troca de dono | dados stale ou excesso de requisições | instrumentar/testar inicialização de cada aba |
| mover regra de calendário para UI/composable errado | calendário gerado ou aula alterada incorretamente | preservar payload e ordem; testar simulação, geração e drag-and-drop |
| trocar id_user_expandido por auth ID | quebra do contrato de identidade do projeto | manter identidade expandida em todos os payloads |
| mudar autorização ao extrair modal | exposição ou bloqueio indevido | manter BFF/RPC/RLS como autoridade e testar papel/entidade |
| fundir calendários públicos por semelhança visual | campos incorretos ou exposição de dados | modelo discriminado e dois BFFs preservados |
| centralizar entidade sem entender o contexto | chamadas contra empresa errada | primeiro inventariar seleção de entidade e produtos da sessão |

**Ordem recomendada para implementação posterior:**

1. corrigir a duplicação objetiva de OfertaTabComponentes usando o composable existente;
2. definir o dono único do carregamento de /docentes;
3. extrair operações diretas dos componentes de salas e dos modais de calendário;
4. extrair operações administrativas e formulário de docentes;
5. tipar os contextos de calendário e decompor os wizards acadêmicos;
6. unificar visualmente os calendários públicos somente depois de validar os dois contratos.

Nenhuma dessas etapas autoriza alteração de banco, RPC, RLS, migration, remoção de legado ou push.

## 10. Conclusão da auditoria

O lote não está “não componentizado”; ele já possui uma arquitetura parcial e útil. O trabalho necessário é completar a separação de responsabilidades sem apagar compatibilidade: componentes ainda são donos de algumas operações BFF, páginas e abas carregam dados duplicadamente e certos composables expõem contexto reativo demais.

A próxima decisão deve aprovar um sublote de implementação com escopo disjunto. A recomendação é começar por OfertaTabComponentes.vue e pelo dono de carregamento de /docentes, porque são correções pequenas e evidentes que reduzem duplicação sem exigir mudança de contrato. Os modais de calendário/salas e os wizards acadêmicos devem seguir somente após a conferência dos payloads e permissões dos respectivos BFFs.
