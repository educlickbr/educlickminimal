# Auditoria vertical — `/academico_oferta`

**Página alvo:** `front_end/app/pages/academico_oferta/index.vue`  
**Rota:** `/academico_oferta`  
**Data da auditoria:** 30/11/2026  
**Escopo desta etapa:** inventário e verificação. Não houve alteração de código-fonte, migration, escrita no banco, commit ou push.

## 1. Resultado executivo

A página funciona como uma orquestradora fina das seis áreas do módulo de oferta acadêmica:

```text
página
  → tabs e modais/wizards
    → composables
      → BFFs Nuxt
        → RPCs ou leituras diretas
          → tabelas acadêmicas e user_expandido
            → RLS e helpers/claims
              → testes ainda necessários
```

O fluxo está parcialmente aderente ao contrato. A maior parte das RPCs modernas verificadas remotamente está como `SECURITY INVOKER` e concedida a `authenticated`, mas ainda existem lacunas importantes antes de autorizar qualquer patch:

- a identidade de auditoria é enviada pelo cliente como `usuario_id`/`p_usuario_id`, sem confirmação de que o RPC derive o ator da sessão;
- há BFFs que acessam tabelas diretamente e não fazem uma checagem explícita de sessão no handler;
- a seleção da entidade ativa possui fallback para a primeira entidade/empresa;
- existem dois contratos para áreas e uma duplicação concreta no tab de componentes;
- nenhuma das funções alvo possui `search_path` fixado na configuração da função;
- `nxt_upsert_area` é uma exceção confirmada, com grants para `anon` e `service_role`;
- a atualização de ciclos é uma sequência de chamadas independentes, com possibilidade de estado parcial;
- ainda faltam testes allow/deny por sessão, papel e entidade.

Não foi confirmado nenhum risco P0 nesta leitura. Há riscos P1 que impedem considerar a página plenamente encerrada e riscos P2 de componentização, manutenção e cobertura de testes.

## 2. Evidência confirmada

### 2.1 Página, rota, tabs e sessão

`front_end/app/pages/academico_oferta/index.vue`:

- usa `definePageMeta({ layout: "base" })`;
- não declara middleware de autenticação próprio;
- lê `route.query.tab` e aceita `areas`, `componentes`, `modulos`, `cursos`, `ciclos` e `programas`;
- quando o valor é inválido ou ausente, inicia em `areas`;
- altera a tab com `router.replace`, preservando os demais parâmetros da query;
- renderiza somente a tab ativa com `v-if`.

O `v-if` é relevante: ao trocar de tab, o componente anterior é desmontado e o novo é montado. Como cada tab dispara sua leitura em `onMounted`, voltar para uma tab faz nova leitura.

A proteção global observada é `front_end/app/middleware/permissao.global.ts`:

1. não atua durante SSR;
2. inicializa a sessão por `store.initSession()`;
3. se não houver usuário, deixa o módulo Supabase tratar o redirecionamento de login;
4. resolve a rota pelo catálogo de permissões;
5. redireciona para `store.rota_inicial` ou `/` quando a permissão está ausente.

`front_end/app/utils/catalogoPermissoes.ts` mapeia `/academico_oferta` para a ilha `academico` e o botão `oferta_cursos`. O menu também oculta o acesso quando `store.temPermissao("academico", "oferta_cursos")` é falso.

O `app store` carrega `/api/me` e mantém `entidades`, `entidade_ativa`, `papeis`, `permissoes`, `is_admin` e `user_expandido_id`. A permissão de administrador é tratada como ampla no cliente, mas a autorização real das operações precisa continuar sendo garantida pelo servidor, RPCs e RLS.

### 2.2 Componentes e composição

| Área | Componente da tab | Composables principais | Componentes filhos relevantes |
|---|---|---|---|
| Áreas | `OfertaTabAreas.vue` | `useOfertaCore`, `useOfertaAreas` | `ModalArea.vue` |
| Componentes | `OfertaTabComponentes.vue` | `useOfertaCore`, `useAppStore` e `$fetch` direto | `ModalComponente.vue` |
| Módulos | `OfertaTabModulos.vue` | `useOfertaCore`, `useOfertaModulos` | `ModalModulo.vue`, `ModuloTabComponentes.vue`, `ModuloTabPlanos.vue` |
| Cursos | `OfertaTabCursos.vue` | `useOfertaCore`, `useOfertaCursos` | `ModalCurso.vue`, `CursoTabAreas.vue`, `CursoTabGrade.vue` |
| Ciclos | `OfertaTabCiclos.vue` | `useOfertaCore`, `useOfertaCiclos` | `ModalCiclo.vue`, `CicloTabProgramacao.vue` |
| Programas | `OfertaTabProgramas.vue` | `useOfertaCore`, `useOfertaProgramas`, `useProgramaForm` | `ModalPrograma.vue`, quatro etapas do wizard |

Os wizards de programa são:

- `ProgramaStepOrigem.vue`;
- `ProgramaStepCiclos.vue`;
- `ProgramaStepProcessos.vue`;
- `ProgramaStepConclusao.vue`.

Os relacionamentos internos estão representados por:

- curso → áreas e grade de módulos;
- módulo → componentes e planos de aula;
- ciclo → programação/calendário;
- programa → origem, ciclos, processos seletivos e conclusão.

### 2.3 Dono de cada leitura e mutação

| Domínio | Leitura | Mutação | Dono observado | Momento |
|---|---|---|---|---|
| Entidade | entidades e empresa no store | nenhuma nesta página | `useOfertaCore` + `app store` | ao montar/garantir contexto |
| Áreas | `/api/academico_oferta/areas` | `/api/areas` para salvar; `/api/academico_oferta/areas` para excluir | `useOfertaAreas` | `onMounted`; salvar/excluir pelo modal |
| Componentes | `/api/academico_oferta/componentes` | mesmo endpoint via `$fetch` direto | `OfertaTabComponentes` | `onMounted`; modal/exclusão |
| Módulos | `/api/academico_oferta/modulos` e componentes disponíveis | `/api/academico_oferta/modulos` | `useOfertaModulos` | `onMounted`; modal |
| Componentes do módulo | `/api/academico_oferta/modulo_componente?id_modulo=...` | mesmo recurso para adicionar/remover | `useOfertaModulos` e `ModuloTabComponentes` | ao abrir/selecionar módulo |
| Planos de aula | `/api/academico_oferta/plano_aula?id_modulo=...` | mesmo recurso para salvar/excluir | `useOfertaModulos` e `ModuloTabPlanos` | ao abrir módulo; modal |
| Cursos | `/api/academico_oferta/cursos` e módulos disponíveis | `/api/academico_oferta/cursos` | `useOfertaCursos` | `onMounted`; modal |
| Áreas do curso | `/api/areas` | `/api/areas` | `useOfertaCursos` | ao abrir/editar curso |
| Grade do curso | `/api/academico_oferta/curso_modulo?id_curso=...` | mesmo recurso para adicionar/remover | `useOfertaCursos` e `CursoTabGrade` | ao abrir/editar curso |
| Ciclos | `/api/academico_oferta/ciclos` e módulos disponíveis | `/api/academico_oferta/ciclos` | `useOfertaCiclos` | `onMounted`; modal |
| Simulação | nenhuma persistência | `/api/academico_oferta/ciclos/calcular_cronograma` | `useOfertaCiclos` | durante preenchimento do ciclo |
| Dias do ciclo | `/api/academico_oferta/ciclo_dia_semana` e `ciclo_dia_extra` | gravação dos dois recursos | `useOfertaCiclos` | durante salvamento |
| Calendário do ciclo | resposta de geração | `/api/academico_oferta/ciclos/gerar` | `useOfertaCiclos` | depois do ciclo e dos dias |
| Programas | `/api/programas` e cursos disponíveis | `useProgramaForm` via `/api/programas` ou `/api/programas/criar_com_ciclos` | `useOfertaProgramas` + `useProgramaForm` | `onMounted`; wizard/modal |
| Ciclos do curso/programa | `/api/programas/buscar_ciclos_curso`, `/api/programas/ciclos` | nenhuma | `useProgramaForm` | origem do programa/edição |
| Processos seletivos | `/api/academico_oferta/processos` | enviados no payload de programa | `useProgramaForm` e `ModalPrograma` | edição/criação do programa |

As mutações enviam `store.user_expandido_id` como `usuario_id` em vários caminhos. O fluxo não usa o `auth.users.id` para gravar diretamente as relações acadêmicas; as FKs remotas apontam para `public.user_expandido(id)`, o que é compatível com o modelo de identidade expandida. O problema pendente é a confiança no valor recebido do cliente, tratado na seção de riscos.

### 2.4 BFFs, callers, payloads e respostas

Os BFFs relevantes usam `serverSupabaseClient(event)` e chamam o Supabase com o cliente ligado à requisição. Não foi encontrado uso de `serverSupabaseUser` ou uma validação explícita de sessão em cada handler.

#### Áreas

- `GET /api/academico_oferta/areas`: `aca_list_areas(p_id_entidade, p_pagina, p_limite)`;
- `POST /api/areas`: `nxt_upsert_area(p_id, p_nome_area, p_descricao, p_id_entidade, p_criado_por)`;
- `DELETE /api/academico_oferta/areas`: `aca_delete_area(p_id, p_id_entidade)`.

Esse é um contrato dividido: leitura e exclusão estão no namespace `academico_oferta`, mas o salvamento usado por `useOfertaAreas` e pelos subfluxos de curso passa por `/api/areas`.

#### Componentes

- GET chama `aca_get_componentes_paginado`, tentando assinaturas atuais e legadas;
- se todas falham, cai para leitura direta de `aca_componente` com filtro por entidade e paginação;
- POST chama `aca_upsert_componente`;
- DELETE chama `aca_delete_componente`.

O fallback aceita variantes com `p_id_empresa` e configurações antigas. Isso mantém compatibilidade, mas torna o contrato efetivo difícil de provar sem remover a ambiguidade.

#### Cursos, módulos e relacionamentos

- cursos: `aca_get_cursos_paginado`, `aca_upsert_curso`, `aca_delete_curso`;
- módulos: `aca_get_modulos_paginado`, `aca_upsert_modulo`, `aca_delete_modulo`;
- curso–módulo: `aca_get_modulos_do_curso`, `aca_add_modulo_ao_curso`, `aca_remove_modulo_do_curso`;
- módulo–componente: `aca_get_componentes_do_modulo`, `aca_add_componente_ao_modulo`, `aca_remove_componente_do_modulo`;
- planos: `aca_get_planos_por_modulo`, `aca_upsert_plano_de_aula`, `aca_delete_plano_de_aula`.

Os GETs de relacionamento recebem apenas o ID do curso ou módulo em vários casos. As escritas recebem `id_entidade` nos métodos de adição, mas as remoções não recebem a entidade.

#### Ciclos e calendários

- GET de ciclos usa `aca_get_ciclos_do_programa` quando há programa; no caso geral faz leitura direta de `aca_ciclo` com módulo aninhado;
- POST chama `aca_upsert_ciclo_v1`;
- DELETE chama `aca_delete_ciclo`;
- simulação chama `aca_calcular_cronograma_aulas`;
- geração chama `aca_gerar_calendario_ciclo`;
- dias da semana e dias extras fazem leitura/gravação direta das tabelas correspondentes.

O POST dos dias exclui os dias existentes e depois insere os novos. A verificação observada não interrompe explicitamente o fluxo quando a exclusão falha antes de inserir.

#### Programas e wizard

- lista: `aca_get_programas_paginado`;
- edição: `aca_upsert_programa`;
- criação com ciclos: `aca_create_programas_lote`;
- ciclos do curso: leitura direta de `aca_curso_modulo` e `aca_ciclo`;
- ciclos já vinculados: leitura direta de `aca_ciclo_programa`;
- processos seletivos: leitura direta de `aca_processo_seletivo`.

As respostas são majoritariamente repassadas do RPC. Componentes e módulos normalizam paginação para campos como `pagina_atual`, `qtd_paginas`, `qtd_total` e `itens`; relacionamentos retornam envelopes como `{ success, itens }`; os dias são mapeados para o formato usado pela interface.

### 2.5 RPCs, assinaturas e segurança remota

Foi consultado o Supabase MCP somente com consultas de leitura. A fotografia remota encontrada foi:

| Grupo | Assinatura chamada pelos BFFs | Segurança/grant observado |
|---|---|---|
| Áreas | `aca_list_areas`, `aca_delete_area`, `nxt_upsert_area` | as duas primeiras invoker/authenticated; `nxt_upsert_area` é exceção com `anon` e `service_role` |
| Componentes | `aca_get_componentes_paginado`, `aca_upsert_componente`, `aca_delete_componente` | invoker; `authenticated` |
| Módulos | `aca_get_modulos_paginado`, `aca_upsert_modulo`, `aca_delete_modulo` | invoker; `authenticated` |
| Cursos | `aca_get_cursos_paginado`, `aca_upsert_curso`, `aca_delete_curso` | invoker; `authenticated` |
| Curso–módulo | `aca_get_modulos_do_curso`, `aca_add_modulo_ao_curso`, `aca_remove_modulo_do_curso` | invoker; `authenticated` |
| Módulo–componente | `aca_get_componentes_do_modulo`, `aca_add_componente_ao_modulo`, `aca_remove_componente_do_modulo` | invoker; `authenticated` |
| Planos | `aca_get_planos_por_modulo`, `aca_upsert_plano_de_aula`, `aca_delete_plano_de_aula` | invoker; `authenticated` |
| Ciclos | `aca_get_ciclos_do_programa`, `aca_upsert_ciclo_v1`, `aca_delete_ciclo` | invoker; `authenticated`; `aca_upsert_ciclo_v1` possui sobrecarga legada |
| Calendário | `aca_calcular_cronograma_aulas`, `aca_gerar_calendario_ciclo` | invoker; `authenticated` |
| Programas | `aca_get_programas_paginado`, `aca_upsert_programa`, `aca_create_programas_lote` | invoker; `authenticated`; há múltiplas sobrecargas |

Constatações remotas comuns:

- as funções alvo verificadas estão como `SECURITY INVOKER`;
- não foi encontrado `service_role` nas RPCs modernas do fluxo;
- as funções alvo estão concedidas a `authenticated`;
- não há configuração local de `search_path` nas funções verificadas (`proconfig = null`);
- há sobrecargas de `aca_create_programas_lote`, `aca_upsert_programa`, `aca_upsert_ciclo_v1` e `aca_upsert_curso`;
- as definições de mutação recebem `p_usuario_id` e gravam esse valor em `criado_por`/`modificado_por`, mas as definições consultadas não derivam o ator de `auth.uid()` nem validam explicitamente a correspondência com o usuário da sessão;
- `aca_get_componentes_paginado` faz `LEFT JOIN public.user_expandido` para fornecer nome do criador;
- `aca_get_planos_por_modulo` filtra explicitamente pelo módulo, não pela entidade; a proteção complementar depende da RLS da tabela.

### 2.6 Tabelas, identidade e auditoria

As tabelas envolvidas no fluxo são:

- `public.aca_area`;
- `public.aca_componente`;
- `public.aca_modulo`;
- `public.aca_curso`;
- `public.aca_curso_modulo`;
- `public.aca_modulo_componente`;
- `public.aca_plano_de_aula`;
- `public.aca_ciclo`;
- `public.aca_ciclo_dia_semana`;
- `public.aca_ciclo_dia_extra`;
- `public.aca_ciclo_programa`;
- `public.aca_programa`;
- `public.aca_processo_seletivo`;
- `public.aca_calendario`;
- `public.user_expandido`;
- `public.user_entidades`.

As FKs remotas confirmadas mostram o seguinte:

- `criado_por` e `modificado_por` das entidades acadêmicas apontam para `public.user_expandido(id)`;
- `id_entidade` aponta para `public.user_entidades(id)`;
- `user_expandido.id_user` aponta para `auth.users.id`;
- os relacionamentos acadêmicos têm FKs coerentes entre curso, área, módulo, componente, ciclo, programa, processo e calendário.

Isso confirma o contrato de identidade expandida para os dados de domínio: o vínculo acadêmico não deve ser trocado por `auth.users.id` diretamente. A sessão pode fornecer o `auth.users.id`, mas o ator de domínio precisa ser resolvido ao `user_expandido.id` correto.

### 2.7 RLS e helpers

As tabelas acadêmicas verificadas estão com RLS habilitada. As policies usam, em geral, claims do JWT como papel e lista de entidades, além de condições por `id_entidade`. Foi confirmada a existência de políticas para áreas, componentes, cursos, módulos, relacionamentos, ciclos, programas, processos, calendário e planos.

Exemplos observados:

- `aca_area` possui política de gestão para `authenticated`, exigindo papel administrativo/acadêmico e presença da entidade no claim;
- `aca_plano_de_aula` possui política `ALL` condicionada a papel administrativo/acadêmico e entidade do claim;
- `aca_calendario` possui leitura por entidade relacionada ao ciclo e política de alteração por entidade;
- `user_expandido` restringe SELECT ao próprio vínculo `id_user = auth.jwt()->>'sub'`, com operações administrativas separadas.

As policies são majoritariamente declaradas para `public`, mas as expressões exigem claims de papel/entidade. O papel efetivo dos grants das RPCs continua sendo `authenticated`; não se deve confundir uma policy declarada para `public` com autorização irrestrita.

Ainda não foram executados cenários negativos controlados com usuários de papéis e entidades diferentes. Portanto, não é possível afirmar apenas pela inspeção que todos os caminhos diretos e todos os relacionamentos negam corretamente acesso cruzado.

## 3. Hipóteses, bloqueios e pontos que não devem ser inferidos

### 3.1 Bloqueios para considerar a página encerrada

1. **Allow/deny real ainda não testado.** Falta executar a mesma leitura e mutação com sessão ausente, usuário autenticado sem permissão acadêmica, usuário com outra entidade e usuário autorizado na entidade correta.
2. **Ator de auditoria não comprovadamente derivado da sessão.** O cliente envia `usuario_id`; a FK garante existência de um `user_expandido`, mas não prova que ele pertence ao usuário autenticado.
3. **Leituras diretas ainda não foram validadas por cenário de entidade.** O BFF de ciclos, processos e alguns relacionamentos usa consultas diretas com escopo de entidade ausente ou parcial.
4. **Contratos sobrecarregados.** As múltiplas assinaturas de programas/ciclos/cursos e o fallback de componentes não permitem declarar uma única assinatura efetiva sem uma revisão específica de callers e versões.
5. **A autorização remota não foi modificada nesta etapa.** Nenhum grant, policy, função ou `search_path` foi alterado.

### 3.2 Riscos P0/P1/P2

#### P0

- Nenhum P0 confirmado pela evidência disponível.

#### P1

- **P1 — Identidade de auditoria confiada ao payload:** mutações aceitam `p_usuario_id`/`usuario_id` vindo do cliente. Isso pode gerar `criado_por` ou `modificado_por` incorreto se a RPC não validar a sessão. O componente de interface não é solução para esse problema de autorização.
- **P1 — Grant legado de área:** `nxt_upsert_area(uuid,text,text,uuid,uuid)` ainda possui grant para `anon` e `service_role`. É uma exceção confirmada e deve ser tratada com inventário de callers antes de qualquer remoção.
- **P1 — `search_path` não fixado:** as funções verificadas têm `proconfig = null`. Mesmo com nomes qualificados em parte das definições, o hardening do contrato precisa ser avaliado RPC por RPC.
- **P1 — BFFs sem autenticação explícita:** os handlers usam cliente Supabase, mas não validam explicitamente a sessão no próprio handler. Isso depende da combinação de grant, RLS e comportamento do cliente, especialmente nos caminhos de leitura direta.
- **P1 — Escopo de entidade implícito:** `useOfertaCore` pode cair para a primeira entidade ou `company.id`; alguns GETs de relacionamento e processos não recebem entidade. Em ambiente multi-entidade isso merece bloqueio até teste e definição do contrato.
- **P1 — Ciclo salvo em várias etapas:** ciclo, dias, extras e geração são chamadas independentes. Uma falha intermediária pode deixar o ciclo sem dias, com dias antigos removidos ou sem calendário coerente.

#### P2

- **P2 — Duplicação de componente:** `OfertaTabComponentes.vue` implementa GET/POST/DELETE diretamente, embora exista `useOfertaComponentes.ts` com o mesmo domínio.
- **P2 — Contrato de áreas dividido:** `useOfertaAreas` salva por `/api/areas`, mas lê/exclui por `/api/academico_oferta/areas`; os subfluxos de curso repetem o endpoint legado.
- **P2 — Fallback de compatibilidade excessivo:** o GET de componentes tenta várias assinaturas e termina em leitura direta de tabela, dificultando observabilidade e evolução.
- **P2 — Tabs com carregamento repetido:** o uso de `v-if` desmonta e remonta a tab, repetindo leituras ao retornar.
- **P2 — Paginação sem correspondente claro na interface:** os BFFs usam limites 20/100, mas a página não expõe uma estratégia de paginação/busca completa para todos os domínios.
- **P2 — Modais grandes:** os modais de programa, ciclo, módulo e curso concentram parte relevante de estado e orquestração; é uma oportunidade de desacoplamento, não um problema de autorização.

## 4. Recomendações, sem implementação nesta etapa

1. Definir um único resolvedor de ator de domínio: sessão → `auth.users.id` → `user_expandido.id`, preservando o modelo de usuário expandido. O servidor deve ser a fonte do valor de auditoria, sem trocar as FKs de domínio para `auth.users.id`.
2. Fazer uma revisão isolada de `nxt_upsert_area`, seus callers reais e a necessidade dos grants `anon`/`service_role`. Não remover legado sem mapear os dois sistemas que compartilham o banco.
3. Revisar RPC por RPC para fixar `search_path` e manter referências qualificadas, com comparação de assinatura e retorno antes/depois.
4. Testar explicitamente sessão ausente, papel incorreto, entidade incorreta, entidade correta e administrador. O teste deve cobrir tanto RPC quanto os BFFs com leitura direta.
5. Resolver a seleção de entidade em `useOfertaCore` sem fallback silencioso para entidade arbitrária; a regra deve ser explícita e compatível com o store.
6. Escolher `useOfertaComponentes` como dono do domínio de componentes, preservando os endpoints atuais até uma mudança contratual deliberada.
7. Revisar atomicidade do salvamento de ciclo e dos dias antes de mudar a implementação; a correção não deve apagar dados de outros sistemas consumidores.
8. Manter as sobrecargas e endpoints legados até haver matriz de callers, testes e plano de transição documentado.

## 5. Roteiro Playwright proposto

Este roteiro foi especificado, mas não foi criado nem executado nesta etapa.

### 5.1 Pré-condições

- usar ambiente de teste/staging;
- autenticar com uma conta gestora da entidade acadêmica;
- reutilizar `front_end/tests/e2e/auth.setup.ts` e o `front_end/playwright.config.ts` existentes;
- não usar credenciais em código-fonte;
- registrar respostas 401, 403, 404 e 5xx.

### 5.2 Caminho autorizado de leitura

1. Abrir `/academico_oferta?tab=areas` com sessão autenticada.
2. Confirmar que não há redirecionamento para login ou página inicial.
3. Confirmar a chamada de lista de áreas e resposta de sucesso.
4. Navegar por `componentes`, `modulos`, `cursos`, `ciclos` e `programas` pela query/tab.
5. Confirmar que cada tab monta e que suas leituras esperadas ocorrem.
6. Abrir os subfluxos de curso, módulo, ciclo e programa sem salvar dados.
7. Confirmar que uma tab desmontada não deixa chamadas ou erros de console tardios.
8. Reabrir uma tab e registrar que a nova leitura é intencional e não uma duplicação inesperada.

### 5.3 Caminhos negativos

- sem sessão: rota e BFF devem negar ou redirecionar conforme o contrato de autenticação;
- usuário autenticado sem `academico/oferta_cursos`: menu e rota devem negar;
- usuário autorizado em entidade A tentando consultar entidade B: resposta vazia/negada conforme o contrato, nunca dados de B;
- mutação com `usuario_id` pertencente a outro usuário: deve ser rejeitada ou substituída pelo ator da sessão;
- chamada direta aos BFFs sem cookie/token: não pode alcançar dados protegidos;
- remoção de relacionamento com ID de outra entidade: deve ser negada pela combinação RPC/RLS.

Os casos negativos exigem fixtures ou contas reais controladas. Sem isso, o resultado deve ser registrado como bloqueio, não como sucesso inferido.

## 6. Roteiro manual para validação do usuário

1. Entrar com a conta gestora da empresa de teste.
2. Abrir `/academico_oferta` e verificar as seis tabs.
3. Em cada tab, verificar carregamento, estado vazio, erro de rede e retorno à tab anterior.
4. Em cursos, abrir áreas e grade de módulos.
5. Em módulos, abrir componentes e planos de aula.
6. Em ciclos, abrir programação, simular calendário e conferir o fluxo de dias.
7. Em programas, avançar pelo wizard sem concluir gravação durante a primeira rodada.
8. Repetir a navegação com uma entidade diferente e confirmar que nenhuma informação da primeira entidade aparece.
9. Após autorização específica para mutações, criar um registro de teste, conferir `criado_por`/`modificado_por` como `user_expandido`, editar, excluir e verificar o comportamento de falha intermediária.
10. Registrar para cada operação: rota, endpoint, status HTTP, RPC, entidade, usuário e resultado visual.

## 7. Critério para a próxima etapa

A página não deve ser marcada como concluída nem mover este relatório para realizados enquanto os seguintes itens não tiverem evidência:

- matriz de callers e assinaturas remotas fechada para todas as sobrecargas;
- allow/deny executado com sessão, papel e entidade;
- regra de ator `user_expandido` confirmada no servidor;
- exceção de `nxt_upsert_area` deliberada e documentada, sem apagar legado;
- `search_path` e grants revisados por RPC;
- consistência do fluxo de ciclo analisada;
- roteiro Playwright e roteiro manual executados;
- qualquer migration futura revisada separadamente antes de aplicação.

## 8. Arquivos alterados

Somente este relatório foi criado:

- `documentacao/planos/a_fazer/auditoria-paginas-verticais/04-academico-oferta.md`

Nenhum arquivo de código, migration, banco remoto, commit ou push foi alterado nesta etapa.

