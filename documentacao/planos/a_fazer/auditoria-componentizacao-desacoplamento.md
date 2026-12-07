# Auditoria de componentização e desacoplamento do front-end

**Status:** inventário por fluxos concluído e revisado; implementação pendente
**Data do inventário:** 2026-11-30  
**Escopo:** `front_end/app/pages`, `front_end/app/components` e `front_end/app/composables`

## Objetivo

Verificar se o front-end segue o contrato arquitetural definido no projeto:

> Páginas orquestram. Componentes renderizam. Composables contêm lógica. BFFs medeiam. RPCs executam.

Esta etapa é somente diagnóstico. Nenhuma página, componente ou composable foi refatorado como consequência deste inventário.

## Critérios usados

- Página pode inicializar sessão, selecionar o fluxo, compor componentes e conectar composables.
- Componente deve se concentrar em apresentação, eventos de UI, `props`, `emits` e `v-model`.
- Composable deve concentrar estado reativo, chamadas de dados, filtros, validações e regras do fluxo.
- BFF deve mediar o acesso do navegador ao domínio e ao banco.
- Chamada direta de `$fetch`, `useSupabaseClient` ou `.rpc()` em página/componente é candidata à extração, mas não é autorização para alterar o contrato automaticamente.
- Componentes grandes sem acesso direto a dados ainda podem exigir decomposição visual, mas ficam depois dos casos que misturam UI e dados.

Referências:

- [`front_end.md`](../../arquitetura/front_end.md)
- [`guia_refatoracao_desacoplamento.md`](../../arquitetura/guia_refatoracao_desacoplamento.md)
- [`servidor_ssr_bff.md`](../../arquitetura/servidor_ssr_bff.md)

## Panorama quantitativo

| Área | Resultado |
|---|---:|
| Linhas em páginas | 7.029 |
| Linhas em componentes | 24.941 |
| Páginas com `<script setup>` | 33 |
| Componentes com `<script setup>` | 98 |
| Páginas com acesso direto a dados | 16 |
| Componentes com acesso direto a dados | 22 |
| Páginas com estado/lifecycle local | 29 |
| Componentes com estado/lifecycle local | 60 |
| Composables catalogados | aproximadamente 69 |

Esses números identificam concentração e risco de acoplamento; não representam, sozinhos, defeito funcional.

## Classificação geral

### Já seguem bem o padrão

Há exemplos de páginas que funcionam principalmente como orquestradores:

- `front_end/app/pages/academico_oferta/index.vue`
- `front_end/app/pages/academico_calendario/index.vue`
- `front_end/app/pages/docentes/index.vue`

Elas usam composables por domínio e deixam a maior parte da UI nos componentes. Ainda assim, devem ser reavaliadas depois das extrações prioritárias para garantir que não exista lógica duplicada escondida em handlers.

### Conformidade parcial

São fluxos que já usam composables, mas ainda mantêm chamadas, validações ou regras de negócio na página:

- `front_end/app/pages/form/[tipo_proc]/[tipo_cand]/[area_id]/[programa_id].vue`
- `front_end/app/pages/produtos/index.vue`
- `front_end/app/pages/inscricao-edital/[id].vue`

### Candidatos prioritários à extração

São arquivos em que a mesma unidade mistura template, estado, chamadas de dados e regras de fluxo.

#### P0 — identidade e fluxos críticos

- `front_end/app/pages/auth/login.vue`
- `front_end/app/pages/auth/cadastro.vue`
- `front_end/app/pages/auth/recuperar_senha.vue`
- `front_end/app/pages/auth/trocar_senha.vue`
- `front_end/app/pages/inscricao-edital/[id].vue`
- `front_end/app/pages/form/[tipo_proc]/[tipo_cand]/[area_id]/[programa_id].vue`

Observação: `useAuth.ts` já existe, mas as páginas de autenticação ainda acessam diretamente `useSupabaseClient` e endpoints BFF. O primeiro objetivo deve ser definir o contrato do composable de autenticação e migrar sem mudar o comportamento público dos fluxos.

`inscricao-edital/[id].vue` concentra autenticação, carregamento do edital, configuração de formulário, filtragem/deduplicação, fallback de entidade, validação, etapas e submissão. É o maior caso de lógica de fluxo em página e deve ser dividido por responsabilidades antes de qualquer extração mecânica.

Na página do formulário, a maior parte do domínio já está em composables, mas checkout, carregamento de ofertas, validação e coordenação de pagamento continuam inline. O candidato natural é um composable de checkout/coordenação do fluxo, preservando os endpoints e o formato dos dados.

#### P1 — componentes com acesso direto a dados

- `front_end/app/components/docentes/DocentesTabDocentes.vue`
- `front_end/app/components/calendario-salas/ModalReservaSala.vue`
- `front_end/app/components/calendario/ModalAula.vue`
- `front_end/app/components/academico_oferta/OfertaTabComponentes.vue`
- `front_end/app/components/calendario-salas/CalendarioSalasTabHorarios.vue`
- `front_end/app/components/calendario-salas/CalendarioSalasTabSalas.vue`
- `front_end/app/components/calendario/ModalEvento.vue`
- `front_end/app/components/calendario/ModalFeriado.vue`
- `front_end/app/components/docentes/ModalDocente.vue`
- `front_end/app/components/docentes/ModalEdital.vue`
- `front_end/app/components/matriculas/MatriculasModalDetalhes.vue`
- `front_end/app/components/processos/ProcessosModalAvaliar.vue`
- `front_end/app/components/processos/ProcessosModalDetalhes.vue`
- `front_end/app/components/produtos/ModalOferta.vue`
- `front_end/app/components/programacao_atividades/ConteudoRow.vue`
- `front_end/app/components/programacao_atividades/DocenteEntregasPage.vue`
- `front_end/app/components/programacao_atividades/ModalProgAtividadesConteudo.vue`
- `front_end/app/components/programacao_atividades/ProgAtividadesTabCurriculo.vue`
- `front_end/app/components/programacao_atividades/UploadArquivo.vue`
- `front_end/app/components/programacao_atividades/UploadMini.vue`
- `front_end/app/components/landing/ensi/LandingCursos.vue`
- `front_end/app/components/landing/institucional/LandingFormulario.vue`

Nota de progresso: no fechamento vertical de `/calendario-salas`, as chamadas BFF
e as regras do modal foram extraídas localmente para
`useCalendarioSalas.ts` e `useCalendarioSalaReserva.ts`. Os itens ainda aparecem
na lista histórica até a validação funcional e a consolidação final do lote.

Os casos de calendário, docentes e processos devem ser tratados por domínio. Os componentes podem continuar emitindo eventos e abrindo modais, mas a leitura/escrita, carregamento e regras de autorização devem ter um único dono no composable ou na página orquestradora.

Uploads de R2 merecem um composable próprio de ciclo de arquivo. A extração deve preservar assinatura, cancelamento, tratamento de erro e invalidação de dados; não deve apenas mover linhas para outro arquivo.

#### P2 — componentes grandes sem acesso direto a dados detectado

Estes arquivos não foram classificados como violação direta do contrato de dados, mas concentram muita UI ou orquestração e devem entrar numa segunda onda:

- `front_end/app/components/global/FullPageMenu.vue` — 1.030 linhas
- `front_end/app/components/formularios/FormulariosTabConfiguracoes.vue` — 971 linhas
- `front_end/app/components/docentes/DocentesTabDocentes.vue` — 750 linhas; também é P1 por acesso direto a dados
- `front_end/app/components/academico_oferta/ModalPrograma.vue` — 614 linhas
- `front_end/app/components/programacao_atividades/ModalProgAtividadesConteudo.vue` — 598 linhas; também é P1
- `front_end/app/components/calendario/CalendarioTabCalendario.vue` — 571 linhas
- `front_end/app/components/academico_oferta/ModalCiclo.vue` — 541 linhas
- `front_end/app/components/programacao_atividades/ProgAtividadesTabCurriculo.vue` — 509 linhas; também é P1
- `front_end/app/components/produtos/ModalOferta.vue` — 490 linhas; também é P1
- `front_end/app/components/academico_oferta/ModalModulo.vue` — 476 linhas
- `front_end/app/components/produtos/ProdutosTabLista.vue` — 456 linhas
- `front_end/app/components/academico_oferta/ciclo/CicloTabProgramacao.vue` — 432 linhas
- `front_end/app/components/calendario-salas/ModalReservaSala.vue` — 427 linhas; também é P1
- `front_end/app/components/calendario/ModalAula.vue` — 424 linhas; também é P1
- `front_end/app/components/docentes/ModalDocente.vue` — 408 linhas; também é P1

`FullPageMenu.vue`, por exemplo, precisa primeiro de uma revisão de responsabilidade e não de uma extração automática: tamanho por si só não prova que a lógica esteja no lugar errado.

## Mapa de chamadas diretas em páginas

As 16 páginas abaixo foram identificadas com `$fetch`, `useSupabaseClient` ou `.rpc()` dentro do arquivo:

```text
front_end/app/pages/auth/cadastro.vue
front_end/app/pages/auth/login.vue
front_end/app/pages/auth/recuperar_senha.vue
front_end/app/pages/auth/trocar_senha.vue
front_end/app/pages/cadastro-docente/[token].vue
front_end/app/pages/form/[tipo_proc]/[tipo_cand]/[area_id]/[programa_id].vue
front_end/app/pages/form/sucesso.vue
front_end/app/pages/inscricao-edital/[id].vue
front_end/app/pages/matriculas/index.vue
front_end/app/pages/meus-cursos/index.vue
front_end/app/pages/oferta.vue
front_end/app/pages/p/calendario/ciclo/[id].vue
front_end/app/pages/p/calendario/docente/[id].vue
front_end/app/pages/produtos/index.vue
front_end/app/pages/test.vue
front_end/app/pages/trabalhe-conosco.vue
```

Nem toda chamada é necessariamente indevida. Páginas públicas de bootstrap, sucesso ou teste podem ter exceções justificadas. Cada uma deve ser validada contra o contrato BFF e contra o fluxo existente antes de ser movida.

## Plano de execução proposto

### Lote A — autenticação e identidade

1. Comparar os quatro fluxos de `auth/*` com o contrato atual de `useAuth.ts`.
2. Definir operações que pertencem ao composable: sessão, login, cadastro, recuperação, troca de senha e vinculação.
3. Migrar uma tela por vez, mantendo respostas, mensagens e redirecionamentos.
4. Testar sessão deslogada, sessão autenticada, erro de credencial e retorno do OAuth.

### Lote B — inscrição e formulário

1. Separar carregamento/configuração, estado de etapas, validação e submissão em composables com contratos explícitos.
2. Extrair checkout e ofertas somente depois de confirmar os endpoints BFF e tipos retornados.
3. Manter a página como coordenadora do fluxo e os componentes como renderizadores.
4. Cobrir recarregamento, entidade/domínio, inscrição duplicada e pagamento.

### Lote C — componentes acadêmicos e de calendário

1. Começar por `ModalReservaSala.vue`, `ModalAula.vue` e `DocentesTabDocentes.vue`.
2. Criar ou completar composables por domínio, sem duplicar estado entre pai e filho.
3. Deixar no componente apenas interação visual, props, emits e estado efêmero de apresentação.
4. Repetir o padrão para processos, matrículas, ofertas e programação de atividades.

### Lote D — decomposição visual e contratos

1. Dividir componentes grandes por subaba, estágio ou bloco autocontido.
2. Reduzir `provide/inject` a contextos de domínio bem tipados; não criar um túnel global de estado.
3. Refinar `props` e `emits` para que os componentes não dependam de objetos de contexto excessivamente amplos.
4. Só depois avaliar a remoção de código duplicado ou de composables obsoletos.

## Critérios de aceite para cada lote

- Nenhuma mudança de endpoint, RPC, payload ou permissão sem revisão explícita do contrato.
- `npm run typecheck` passa.
- Fluxo funcional do lote é testado manualmente ou por testes existentes.
- Não há chamada direta nova de dados em página/componente.
- O composable tem responsabilidade clara e não depende de roteamento de forma indevida.
- A página resultante continua legível como orquestrador.
- O componente resultante não passa a conhecer detalhes de BFF, RPC, token ou persistência.
- A documentação do lote registra arquivos alterados, riscos e evidências.

## Decisão pendente

O inventário por fluxos e a revisão consolidada estão em
[`auditoria-componentizacao-fluxos/README.md`](./auditoria-componentizacao-fluxos/README.md)
e [`auditoria-componentizacao-fluxos/06-revisao-dos-inventarios.md`](./auditoria-componentizacao-fluxos/06-revisao-dos-inventarios.md).

Este inventário ainda não autoriza implementação ampla. A próxima etapa é
fechar as matrizes de contrato e, depois, aprovar um sublote disjunto. A
recomendação inicial é escolher entre a extração controlada de recuperação de
senha ou a centralização do dono de carregamento em `OfertaTabComponentes` e
`/docentes`, sempre preservando os contratos existentes.
