# Plano de Migração — Design System Editorial (`base-02` / `wide-02`)

> **Objetivo:** Migrar todas as páginas internas do EduClick do layout legado (`base.vue` / `wide.vue`) para o novo **Design System Editorial** (Light `#FAF9F5` + Dark azulado `#13131a` + branding dinâmico da entidade), executando **1 agente por página** com revisão centralizada.

---

## 1. Modelos Canônicos (LEIA ANTES DE COMEÇAR)

Todo agente encarregado de migrar uma página **DEVE ler primeiro** estes arquivos-modelo:

1. **Contrato do Design System:**
   - `.agents/skills/padrao-design-ui/SKILL.md`
   - `front_end/app/assets/css/editorial.css`
2. **Modelo 1 — Layout com Sidebar (`base-02`):**
   - Layout: `front_end/app/layouts/base-02.vue`
   - Página: `front_end/app/pages/matriculas/index.vue`
   - Lista + Filtros + Mobile: `front_end/app/components/matriculas/MatriculasList.vue`
   - Sidebar KPIs: `front_end/app/components/matriculas/MatriculasDashboardSidebar.vue`
   - Modais: `MatriculasModalDetalhes.vue` e `MatriculasModalInativar.vue`
3. **Modelo 2 — Layout Wide Full-Width (`wide-02`):**
   - Layout: `front_end/app/layouts/wide-02.vue`
   - Página: `front_end/app/pages/formularios/index.vue`
   - Lista + Builder com Drag & Drop preservado: `FormulariosTabConfiguracoes.vue`
   - Cards + Modal de formulário: `FormulariosTabPerguntas.vue` e `ModalPergunta.vue`

---

## 2. Primitivos Globais Disponíveis (`front_end/app/components/global/`)

Todos são auto-importados pelo Nuxt (não precisa importar manualmente):

| Componente | Uso obrigatório | Observações |
|---|---|---|
| `<EdDropdown>` | Substitui **todo** `<select>` nativo | `variant="inline"` (dentro de barra de filtros) ou `variant="outlined"` (avulso em formulários/modais). Exceção: selects micro internos que dependam de `Event` nativo de composable legado. |
| `<EdTabs>` | Abas principais e sub-abas | No `#header-tabs` do layout (desktop no header, mobile sobe para o corpo automaticamente). Use prop `compact` para sub-abas dentro de modais. |
| `<EdModal>` | Casca de **todo** modal | Props: `modelValue`, `title`, `eyebrow`, `eyebrowTone`, `subtitle`, `size="sm\|md\|lg"`, `closeButtonClass` (default `ds-modal-close-btn`). Slots: `#eyebrow-extra`, `#default`, `#footer`. Fecha com `Esc` e clique fora. |
| `<EdPagination>` | Paginação de listas | Sempre ancorada no rodapé (`shrink-0 mt-auto`) abaixo da área rolável interna. |
| `<EdStatusPill>` | Badges de status com dot | `variant="success\|warning\|danger\|neutral"`, `label`, `dot`. |
| `<EdBarChart>` | Gráfico de barras horizontal na sidebar | Props: `title`, `subtitle?`, `items: EdBarChartItem[]` (`label`, `value`, `secondaryText?`, `tone?`), `maxValue?`, `emptyText?`. |

### Utilitários & Impressão Editorial
- **Relatórios PDF Editoriais (`front_end/app/utils/editorialPdf.ts`)**: `printEditorialReport(opts)` / `buildEditorialReportHtml(opts)` — gera relatório HTML editorial com branding dinâmico da entidade (`--color-primary`) + KPIs + barras + tabelas e abre impressão/PDF via `<iframe>` oculto (sem bibliotecas pesadas no bundle).
- **Classes utilitárias globais (`editorial.css`)**:
- **Botões:** `.ed-btn-primary`, `.ed-btn-secondary`, `.ed-btn-danger`, `.ed-icon-btn`
- **Tipografia:** `.ed-font-headline` (`Raleway`), `.ed-label-md` (`Geist Mono 12px`), `.ed-label-sm` (`Geist Mono 11px`) — sempre usar `tabular-nums` em números, datas e contadores.
- **Estados / Scroll:** `.ed-scrollbar`, `.ed-skeleton`, `.ed-spinner`

---

## 3. Roteiro Passo a Passo para o Agente (Siga na Ordem)

### Passo 0 — Diagnóstico antes de editar
1. Leia a página alvo (`front_end/app/pages/<rota>/...`), TODOS os componentes em `front_end/app/components/<modulo>/` e TODOS os composables em `front_end/app/composables/<modulo>/`.
2. Verifique se existem testes E2E em `front_end/tests/e2e/` que tocam nessa rota. **Anote todos os seletores usados pelos testes** (`getByTitle`, `getByRole`, `getByText`, `.ds-modal-close-btn`, etc.) — **NÃO quebre nenhum deles**.
3. Liste explicitamente:
   - Quais **modais** existem na página.
   - Quais **mecânicas interativas / animações** existem (drag-and-drop, timeline, accordion, player, calendário, filtros, sidebars internas, etc.).
   - Se a página usa **sidebar** (`base-02`) ou **largura cheia** (`wide-02`).

### Passo 1 — Trocar o Layout preservando proporções
- Troque `definePageMeta({ layout: "base" })` (ou `"wide"`) por `definePageMeta({ layout: false })` e envolva o template em `<NuxtLayout name="base-02">` ou `<NuxtLayout name="wide-02">`.
- **Proporções obrigatórias:**
  - **Nunca** encolha a página com `max-w-7xl` se o layout `base-02` / `wide-02` já usa `w-full px-4 sm:px-8` — respeite exatamente a largura cheia do layout.
  - Em `base-02`, a grid principal já é `.ed-workspace-grid` (`minmax(0, 1fr) minmax(300px, 380px)` no desktop).
  - Em listas paginadas no `base-02`, **mantenha a rolagem interna**: filtros (`shrink-0`), lista (`flex-1 min-h-0 lg:overflow-y-auto ed-scrollbar`), e `<EdPagination>` fixa no bottom (`shrink-0 mt-auto`).
  - Se houver abas principais, passe-as via `<template #header-tabs><EdTabs ... /></template>`.
  - Se houver botão de ação principal em páginas `wide-02` (ex: "+ Novo ..."), passe-o via `<template #header-actions>`.
  - **REGRA DA SIDEBAR (Primeira vs. Segunda Natureza):** Ações primárias/centrais onde a página orbita (ex: `+ Nova Área`, `+ Nova Sala`, `+ Novo Horário`, `+ Novo Feriado`, `+ Novo Evento`, `+ Novo Edital`, `+ Cadastrar Docente`, filtros principais) **DEVEM ficar no workspace principal (`#default`)** visíveis no desktop e no mobile (no mesmo modelo de `OfertaTabAreas.vue`), **NUNCA na sidebar**. A `#sidebar` do `base-02` recebe **exclusivamente elementos de segunda natureza**: relatórios/PDF, KPIs, gráficos `<EdBarChart>`, contadores e alertas.

### Passo 2 — Cores, Light Mode, Dark Azulado e Branding Dinâmico
- **PROIBIDO** usar cores hardcoded de fundo/texto/borda (`#13131a`, `#fff`, `bg-div-15`, `text-secondary`, `bg-primary/10`, `rounded-2xl`, `shadow-2xl`, etc.).
- Use **exclusivamente** os tokens `--ed-*` de `editorial.css`:
  - Fundo de card: `var(--ed-card-bg)`
  - Sub-blocos / inputs mock: `var(--ed-surface-low)`
  - Hover de superfície: `var(--ed-surface-container)`
  - Bordas sutis: `var(--ed-outline-variant)` | Borda hover/forte: `var(--ed-on-surface)` / `var(--ed-border-strong)`
  - Texto principal: `var(--ed-on-surface)` | Secundário: `var(--ed-on-surface-variant)`
  - Acento da marca (herda `--color-primary` da entidade): `var(--ed-secondary)`, `var(--ed-secondary-container)`, `var(--ed-on-secondary-container)`.
- Teste mentalmente (ou no browser) **ambos os temas**: Light (`#FAF9F5`) e Dark azulado (`#13131a`), garantindo contraste legível em textos, badges, inputs e botões de perigo (`.ed-btn-danger`).

### Passo 3 — Modais (Checklist Interno)
Para **cada modal** da página:
1. Garanta que o modal seja renderizado **dentro** do `<NuxtLayout name="base-02">` ou `<NuxtLayout name="wide-02">` (para herdar `.ed-shell` e `--ed-*`).
2. Migre a casca para `<EdModal>` (mantendo `closeButtonClass="ds-modal-close-btn"` se houver teste E2E).
3. Dentro do modal:
   - Use seções numeradas (`01 / ...`, `02 / ...`) com divisória `1px solid var(--ed-outline-variant)` quando houver múltiplos blocos.
   - Troque `<select>` por `<EdDropdown variant="outlined">`.
   - Troque sub-abas por `<EdTabs compact>`.
   - Estilize `<input>` e `<textarea>` com `border: 1px solid var(--ed-outline-variant) !important; background-color: var(--ed-surface-lowest) !important; color: var(--ed-on-surface) !important; border-radius: 4px;` (lembre-se que `style.css` tem regras globais `!important` para inputs!).
   - Verifique se os dados exibidos vêm em formato objeto ou primitivo (evite `[object Object]`).
   - Preserve 100% dos emits, validações, loadings, toasts e chamadas de API.

### Passo 4 — Preservação de Mecânicas e Animações (REGRA DE OURO)
- **NÃO remova nem simplifique** mecânicas de negócio ou interações existentes:
  - Drag-and-drop (`draggable`, `@dragstart`, `@dragover`, `@dragleave`, `@drop`, zonas visuais `split-left/right`, `drop-slot`).
  - Transições/animações de LMS, players, acordeões, expansão de aulas/módulos, cronômetros, progresso visual.
  - Gráficos/grids de calendário, alocação de salas, conflitos de horário, arrastar/selecionar períodos.
  - Upload/preview de arquivos R2 (`/api/r2/sign`, `/api/r2/upload`).
- **Apenas estilize** essas mecânicas usando os tokens `--ed-*` e a geometria editorial (`2px`/`4px`), preservando a estrutura DOM e os event handlers que fazem a mecânica funcionar.

### Passo 5 — Responsividade Mobile
- Confirme que no `< md` / `< lg`:
  - Não existe overflow horizontal (`min-w-0`, `truncate`, grids empilhando para `1fr`).
  - Barras com 3+ filtros seguem o padrão recolhível (`Busca + botão FILTROS` no mobile, igual a `MatriculasList.vue`).
  - Sidebar do `base-02` já recolhe automaticamente para o drawer com pull-tab `< KPI` — não duplique lógica de drawer na página.

### Passo 6 — Validação Obrigatória antes de Entregar
1. Rode `NUXT_TELEMETRY_DISABLED=1 npm --prefix front_end run build` — **tem que passar com exit code 0**.
2. Se houver teste E2E da página, verifique que todos os seletores e fluxos foram preservados.
3. Entregue ao revisor um resumo curto listando: arquivos alterados, modais migrados, mecânicas preservadas e qualquer pendência de RPC/KPI (se aplicável).

---

## 4. Inventário de Páginas e Ondas de Migração

### Concluídas (Modelos, Lote 1 e Lote 2)
- [x] **`/matriculas`** — Layout `base-02` + RPC `aca_get_matriculas_dashboard` + `MatriculasList` + `MatriculasDashboardSidebar` + `MatriculasModalDetalhes` + `MatriculasModalInativar`
- [x] **`/formularios`** — Layout `wide-02` + `FormulariosTabPerguntas` + `ModalPergunta` + `FormulariosTabConfiguracoes` (Lista + Builder com Drag & Drop)
- [x] **`/processos`** — Layout `base-02` + RPC `aca_get_processos_dashboard` + `/api/processos/dashboard` + `ProcessosDashboardSidebar` (`EdBarChart` funil/áreas + PDF editorial + processos abertos) + `ProcessosTabInscritos` + `ProcessosModalDetalhes` + `ProcessosModalAvaliar`
- [x] **`/docentes`** — Layout `base-02` + RPC `aca_get_docentes_dashboard` + `/api/docentes/dashboard` + `DocentesDashboardSidebar` (`EdBarChart` por componente + PDF contatos/docentes; ações primárias na barra principal) + 4 tabs (`Editais`, `Seleção`, `Docentes`, `Currículos`) + 4 modais + 3 sub-modais
- [x] **`/academico_oferta`** — Layout `base-02` + RPC `aca_get_oferta_dashboard` + `/api/academico_oferta/dashboard` + `OfertaDashboardSidebar` (grade 3x2 clicável + `EdBarChart` áreas/programas + PDF oferta/processos abertos) + 6 tabs (`Áreas`, `Componentes`, `Módulos`, `Cursos`, `Ciclos`, `Programas`) + 6 modais + `OfertaModalConfirmacao`
- [x] **`/atribuicao`** — Layout `base-02` + RPC `aca_get_atribuicao_dashboard` + `/api/atribuicao/dashboard` + `AtribuicaoDashboardSidebar` (cobertura, papéis, `EdBarChart` docente/programa + PDF Escala Docente) + `AtribuicaoPage` + `AtribuicaoCicloCard` + `ModalAtribuirDocente`
- [x] **`/academico_calendario`** — Layout `base-02` + RPC `aca_get_calendario_dashboard` + `/api/calendario/dashboard` + `CalendarioDashboardSidebar` (`EdBarChart` aulas/programa, próximos marcos + PDF; ano e Novo Feriado/Evento na barra principal) + `CalendarioTabFeriados`/`Eventos` (timelines preservadas) + `CalendarioTabCalendario` (Drag & Drop e mensal/semanal preservados) + 3 modais
- [x] **`/calendario-salas`** — Layout `base-02` + RPC `acd_get_salas_dashboard` + `/api/calendario-salas/dashboard` + `SalasDashboardSidebar` (ocupação/turno `EdBarChart` + PDF Agenda de Reservas; Nova Sala/Horário na barra principal) + `CalendarioSalasTabSalas`/`Horarios` + `CalendarioGrid` (grade sticky + hover tooltip preservados) + `ModalReservaSala`
- [x] **`/programacao_atividades`** — Layout `base-02` + RPC `aca_get_programacao_dashboard` + `/api/programacao_atividades/dashboard` + `ProgAtividadesDashboardSidebar` (KPIs repositório/blueprint, `EdBarChart` blocos/níveis, guia + PDF) + splits animados + árvore 4 níveis + `ConteudoRow` + wizard multi-step + `UploadMini` compatível com LMS legado
- [x] **`/produtos`** — Layout `base-02` + RPC `com_get_produtos_dashboard` + `/api/comercial/produtos-dashboard` + `ProdutosDashboardSidebar` (KPIs catálogo/vendas, `EdBarChart` ofertas por programa, PDF) + árvore Programa→Produto→Ofertas + `ModalProduto` / `ModalOferta` com `--ed-*`
- [x] **`/configuracoes/pagamento`** — Layout `base-02` + `PagamentoDashboardSidebar` (resumo conta/ambiente + guia editorial Stripe Connect) + `ConfigGatewayStatus` sem duplicações
- [x] **`/meus-cursos`** — Layout `base-02` + `MeusCursosDashboardSidebar` (KPIs matrículas/investimento + PDF + guia rápido) + cards editoriais interativos preservando acesso direto ao LMS
- [x] **`/meus-processos`** — Layout `base-02` + `MeusProcessosDashboardSidebar` (KPIs inscrições/aprovações/matrículas + `EdBarChart` + guia + PDF) + cards editoriais com etapas Dados/Docs/Candidatura + `EdPagination` + `ProcessosModalDetalhes` no layout
- [x] **`/portal-docente/entregas`** — Layout `base-02` + `DocenteEntregasSidebar` (KPIs conteúdos/pendentes/corrigidas + progresso + `EdBarChart` + guia + PDF) + splits animados 3 níveis preservados + `DocenteConteudosLista` / `DocenteEntregasLista` / `DocenteCorrecao` com `--ed-*`
- [x] **`/minhas_atividades`** — Layout `base-02` + `MinhasAtividadesSidebar` (KPIs progresso/prazos + barra % + `EdBarChart` tipo + índice escopo + guia + PDF) + filtros de primeira natureza em `#default` + transições `card-enter` / `lms-view` / `lms-reader` + `ConteudoMaterial` / `ConteudoAtividade` / `ConteudoAvaliacao` (modo prova fullscreen e timer preservados)

---

### Todas as Páginas Internas (Ondas 1–3) Concluídas 🎉
Todas as 15 rotas internas planejadas foram migradas para `base-02` / `wide-02`.

---

### Fora do Escopo Inicial (Páginas Públicas / Auth / Landing / Teste)
Migrar somente após aprovação das Ondas 1–3:
- `auth/*` (`login`, `cadastro`, `recuperar_senha`, `trocar_senha`)
- `checkout/*`, `oferta.vue`, `trabalhe-conosco.vue`, `inscricao-edital/[id].vue`, `cadastro-docente/[token].vue`, `form/*`, `p/calendario/*`
- `index.vue` (landing/dashboard inicial), `mensagem.vue`, `teste-layout.vue`, `test.vue`

---

## 5. Checklist do Revisor (Critérios de Aprovação)

Ao revisar a entrega de cada agente, verificar:
1. [ ] Página usa `base-02` ou `wide-02` (não mexe no `base.vue` / `wide.vue` legado).
2. [ ] Zero cores hardcoded quebrando Light Mode (`#FAF9F5`) ou Dark Azulado (`#13131a`).
3. [ ] Branding dinâmico (`--ed-secondary` / `--color-primary`) respeitado.
4. [ ] Primitivos `EdDropdown`, `EdTabs`, `EdModal`, `EdPagination`, `EdStatusPill` usados onde aplicável.
5. [ ] Proporções respeitadas (`w-full`, sem `max-w` estreito artificial, paginação fixa no bottom em listas paginadas, ações primárias sempre no workspace principal `#default` e **nunca** escondidas na `#sidebar`).
6. [ ] Modo mobile funcional (sem overflow horizontal, filtros recolhíveis quando houver 3+ selects, abas fora do header).
7. [ ] Todas as mecânicas, animações, modais e seletores de testes E2E preservados.
8. [ ] `npm --prefix front_end run build` passou com exit code `0`.
