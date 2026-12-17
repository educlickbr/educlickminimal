# Design System — EduClick Editorial (`base-02`)

> **Referência arquitetural canônica da interface do EduClick.**  
> Aplica-se a **todas as novas páginas**, migrações e componentes internos/públicos do sistema.  
> Guias complementares: [`.agents/skills/projeto-educlick/SKILL.md`](../../.agents/skills/projeto-educlick/SKILL.md) (entrada obrigatória de trabalho para agentes) · [`front_end.md`](./front_end.md) (pipeline, BFF, composables e mapa de rotas) · [`plano-tema-claro-escuro.md`](../planos/realizados/plano-tema-claro-escuro.md) (registro histórico da fase legada concluída).

> **⚠️ Migração gradual:** As **16 páginas internas**, a **landing institucional EduClick (`/`)**, as **4 telas de autenticação (`/auth/*`)** e `/mensagem` já operam no **Design System Editorial** (`.ed-shell` em [`front_end/app/assets/css/editorial.css`](../../front_end/app/assets/css/editorial.css)). Páginas públicas ainda não migradas (checkout/oferta, editais, formulário público e calendários públicos) preservam estilos antigos isoladamente e deverão adotar este padrão ao serem convertidas. A landing específica da **ENSI** (`components/landing/ensi/`) permanece inalterada por decisão de produto até ajustes dedicados.

---

## Sumário

- [1. Princípios Editoriais](#1-princípios-editoriais)
- [2. Layouts Padrão e Regra de Ouro (Miolo vs. Sidebar)](#2-layouts-padrão-e-regra-de-ouro-miolo-vs-sidebar)
  - [2.1 `base-02` vs. `wide-02`](#21-base-02-vs-wide-02)
  - [2.2 Papel do Miolo (`#default`) vs. Papel da Sidebar (`#sidebar`)](#22-papel-do-miolo-default-vs-papel-da-sidebar-sidebar)
  - [2.3 Sidebar Sem Moldura Externa](#23-sidebar-sem-moldura-externa)
  - [2.4 Guardrails Responsivos e Rolagem Interna](#24-guardrails-responsivos-e-rolagem-interna)
- [3. Paleta de Cores, Temas e Multi-Tenancy (`--ed-*`)](#3-paleta-de-cores-temas-e-multi-tenancy---ed-)
- [4. Tipografia e Geometria](#4-tipografia-e-geometria)
- [5. Inputs, Formulários e Autofill (`.ed-input`)](#5-inputs-formulários-e-autofill-ed-input)
- [6. Botões, Cards, Filtros e Estados](#6-botões-cards-filtros-e-estados)
- [7. Primitivos Globais (`Ed*`), Menu e Fluxos Externos](#7-primitivos-globais-ed-menu-e-fluxos-externos)
- [8. Inventário Atualizado das Páginas](#8-inventário-atualizado-das-páginas)
- [9. Checklist Obrigatório para Novas Páginas](#9-checklist-obrigatório-para-novas-páginas)
- [10. Histórico de Revisão](#10-histórico-de-revisão)

---

## 1. Princípios Editoriais

1. **Dois temas nativos com alto contraste (sem preto puro):**
   - **Light Editorial (claro):** papel off-white quente (`#FAF9F5`), superfícies puras (`#FFFFFF`), tintas carvão (`#1B1C1A`) e bordas nítidas.
   - **Dark Azulado EduClick (escuro):** fundo azulado profundo (`#13131a`), cards `#181822`, campos rebaixados `#0e0e14`, texto `#E8E6F0` e divisórias `#2c2c40` / `#464666`. Nunca usar `#000000` nem `bg-[#0a0a0c]` legado em novas telas.
2. **Acento cromático dinâmico por entidade (`--ed-brand` → `--ed-secondary`):**
   - Toda cor de destaque acompanha o branding da instituição (`user_entidades.cor_principal` via `--color-primary`).
   - **Nunca hardcodar violeta** (`#8b5cf6`, `#7c3aed`, `#a78bfa`) ou branco/escuro fixo (`text-white`, `bg-white/5`, `rgba(255,255,255,*)`). Usar sempre os tokens `--ed-*`.
3. **Geometria nítida (`2px` / `4px`), sem gradientes decorativos nem blur excessivo:**
   - Badges, pills de status/contagem, abas (`.ed-tab-btn`) e botões de paginação usam `border-radius: 2px`.
   - Cards, botões de ação, inputs, modais e containers estruturais usam `border-radius: 4px`.
   - Evitar `rounded-xl`, `rounded-2xl`, gradientes em botões/barras e sombras difusas pesadas.
4. **Ações visíveis e texto limpo:**
   - Botões de edição/exclusão/detalhes em cards usam botões nítidos `.ed-act-btn` sempre visíveis no layout (nunca escondidos com `opacity: 0` apenas no hover).
   - Botões usam rótulo textual claro (e ícone funcional Phosphor `@nuxt/icon` quando apropriado) — **nunca** emojis decorativos em labels de botão.
5. **Escopo isolado em `.ed-shell`:**
   - Todo CSS do Design System Editorial vive em [`front_end/app/assets/css/editorial.css`](../../front_end/app/assets/css/editorial.css) sob `.ed-shell` para conviver com páginas públicas legadas sem vazamento visual.

---

## 2. Layouts Padrão e Regra de Ouro (Miolo vs. Sidebar)

Toda página interna migrada define `definePageMeta({ layout: false })` e envolve o conteúdo em `<NuxtLayout name="base-02">` ou `<NuxtLayout name="wide-02">`.

### 2.1 `base-02` vs. `wide-02`

| Layout | Quando usar | Slots disponíveis | Exemplos reais |
|---|---|---|---|
| **`base-02.vue`** | Telas com workspace principal + painel lateral de indicadores, resumo ou exportação | `#header-tabs`, `#default` (miolo), `#sidebar` (painel lateral) | `/matriculas`, `/processos`, `/academico_oferta`, `/academico_calendario`, `/calendario-salas`, `/atribuicao`, `/docentes`, `/programacao_atividades`, `/produtos`, `/configuracoes/pagamento`, `/meus-cursos`, `/meus-processos`, `/minhas_atividades`, `/portal-docente/entregas` |
| **`wide-02.vue`** | Telas *full-width* onde toda a área útil pertence a construtores/matrizes sem coluna analítica lateral | `#header-tabs`, `#header-actions`, `#default` | `/formularios` (Banco de Perguntas e Construtor de Formulários) |

> **Observação:** Em `base-02.vue`, o slot `#sidebar` é opcional (se omitido, `.ed-workspace-grid` deixa de ser aplicado e `#default` ocupa 100% da largura). Ainda assim, quando a tela não tiver painel lateral por decisão de produto, prefira **`wide-02`** para aproveitar também `#header-actions`.

### 2.2 Papel do Miolo (`#default`) vs. Papel da Sidebar (`#sidebar`)

> **Regra de Ouro (decisão consolidada após revisão arquitetural):** durante as primeiras ondas de migração houve confusão em colocar botões primários de criação dentro da `#sidebar` (onde desapareciam dentro do drawer no mobile). Essa mistura foi desfeita e **nunca** deve ser repetida.

| Área | Natureza | O que DEVE conter | O que é PROIBIDO conter |
|---|---|---|---|
| **Miolo (`#default`)** | **Primeira Natureza** (fluxo operacional central) | Tudo em torno do qual a página orbita: botões de criação/ação primária (`+ Nova Área`, `+ Nova Sala`, `+ Novo Horário`, `+ Novo Feriado`, `+ Novo Evento`, `+ Novo Edital`, `+ Cadastrar Docente`, `+ Novo Produto`), barra de busca, filtros estruturados (`EdDropdown`), sub-abas de contexto, listagens/grids/calendários/árvores, modais e `<EdPagination>` ancorada no rodapé. Visível integralmente no desktop **e** no mobile. | Esconder controles centrais fora do fluxo principal. |
| **Sidebar (`#sidebar`)** | **Segunda Natureza** (analítica, síntese e utilitários) | Painel de contexto + botão de exportação/relatório PDF (`editorialPdf.ts`), KPIs grandes (`.ed-kpi-number`), grids compactos de contagem (`.ed-mini-3grid`), gráficos `<EdBarChart>`, próximos marcos/prazos, resumo de pedidos/entregas, instruções curtas de funcionamento e filtros auxiliares de leitura específicos do painel (quando aplicável ao leitor LMS/Entregas). | Botões primários de criação/cadastro (`+ Novo...`), filtros obrigatórios que impeçam operar a lista no mobile sem abrir o drawer, ou duplicações com `lg:hidden`. |

### 2.3 Sidebar Sem Moldura Externa

- No desktop (`min-width: 1024px`), `base-02.vue` organiza o conteúdo em `.ed-workspace-grid` (`grid-template-columns: minmax(0, 1fr) minmax(300px, 380px)` com `gap: 32px` em `sm+`).
- A coluna `<aside>` do slot `#sidebar` **não possui moldura externa** — isto é, **sem `border` envolvente, sem `background` próprio de coluna e sem `padding` externo que a isole em uma "caixa lateral"** (como acontecia no legado `base.vue`).
- Os blocos internos da sidebar (`.ed-aside-box` — fundo `var(--ed-card-bg)`, borda `1px solid var(--ed-aside-border)`, `border-radius: 4px`) repousam diretamente sobre o mesmo canvas `--ed-surface` do miolo, fazendo com que a sidebar pareça parte contínua da mesma composição moderna.

```html
<!-- Padrão correto em base-02.vue -->
<main class="flex-1 min-h-0 w-full px-4 sm:px-8 py-4 sm:py-8 flex flex-col">
  <div class="ed-workspace-grid flex-1 min-h-0 gap-4 sm:gap-8">
    <!-- Miolo (Primeira Natureza): filtros + lista rolável + EdPagination no bottom -->
    <div class="flex flex-col gap-4 sm:gap-6 min-w-0 min-h-0 lg:h-full">
      <slot />
    </div>

    <!-- Sidebar Sem Moldura Externa (Segunda Natureza): blocos .ed-aside-box direto no canvas -->
    <aside class="hidden lg:flex flex-col gap-6 min-w-0 min-h-0 lg:h-full lg:overflow-y-auto ed-scrollbar">
      <slot name="sidebar" />
    </aside>
  </div>
</main>
```

### 2.4 Guardrails Responsivos e Rolagem Interna

1. **Desktop (`lg+`):**
   - Shell travado na viewport via `.ed-shell--locked` (`html:has(.ed-shell--locked)` e `body:has(.ed-shell--locked)` travam o scroll externo em `100dvh; overflow: hidden`) combinado com `grid-template-rows: minmax(0, 1fr)` em `.ed-workspace-grid` — garantindo que o header e o footer compactado permaneçam sempre visíveis e nunca surja rolagem dupla externa.
   - **Regra obrigatória de flex/grid aninhado:** todo wrapper intermediário dentro do miolo que envolva uma área rolável deve carregar `min-h-0` (e `flex-1 min-h-0 lg:overflow-y-auto ed-scrollbar` no container da lista). Em cards expansíveis ou acordeons dentro do miolo (ex.: `AtribuicaoCicloCard.vue`), o corpo rolável deve usar `flex: 1 1 0%; min-height: 0;` e cabeçalhos fixos `flex-shrink: 0`.
   - Os controles de filtro/ação no topo do miolo ficam fixos (`shrink-0`), apenas a área de lista/conteúdo rola internamente, e `<EdPagination>` permanece ancorada no fundo (`shrink-0 mt-auto`) logo acima do footer.
   - `#header-tabs` renderiza na barra superior direita da marca com divisor vertical esquerdo (`.ed-header-tabs-wrap`).
2. **Mobile (`< lg`):**
   - Shell volta para `min-h-screen` fluido (rolagem natural da página no mobile).
   - Header simplificado: apenas logo/avatar (`E`) + `EDUCLICK` à esquerda e botões de **Tema**, **Indicadores** (`ph:chart-bar-bold`, quando houver `#sidebar`) e **Menu** à direita.
   - `#header-tabs` sai automaticamente do header superior e aparece no topo do miolo em largura total.
   - `#sidebar` recolhe para o drawer lateral direito (`.ed-mobile-drawer`, fecha com `Esc` e backdrop), acessível tanto pelo ícone de gráfico no header quanto pela aba flutuante fixa na borda direita (`.ed-kpi-edge-handle`, rótulo vertical `KPI`).
   - **Filtros recolhíveis em `< md`:** em listas filtráveis (como `MatriculasList.vue`), a primeira linha exibe **Busca + botão `FILTROS`** (com badge numérico dos filtros ativos) e expande os `<EdDropdown>` logo abaixo ao tocar.

---

## 3. Paleta de Cores, Temas e Multi-Tenancy (`--ed-*`)

Fonte única: [`front_end/app/assets/css/editorial.css`](../../front_end/app/assets/css/editorial.css). O tema é controlado pelo atributo `:data-ed-theme="store.isDark ? 'dark' : 'light'"` aplicado na raiz `.ed-shell`.

| Papel | Light (`data-ed-theme="light"`) | Dark Azulado (`data-ed-theme="dark"`) | Token CSS |
|---|---|---|---|
| Fundo da página (canvas) | `#FAF9F5` | `#13131a` | `--ed-surface` |
| Fundo rebaixado / campos (`input`) | `#FFFFFF` | `#0e0e14` | `--ed-surface-lowest` |
| Superfície baixa / sub-blocos | `#F5F4F0` | `#181822` | `--ed-surface-low` |
| Superfície container / hover | `#EFEEEA` | `#1f1f2d` | `--ed-surface-container` |
| Superfície alta | `#E9E8E4` | `#28283a` | `--ed-surface-high` |
| Cards / Header | `#FFFFFF` | `#181822` | `--ed-card-bg` / `--ed-header-bg` |
| Texto principal | `#1B1C1A` | `#E8E6F0` | `--ed-on-surface` |
| Texto secundário / subtítulos | `#444748` | `#A8A6BC` | `--ed-on-surface-variant` |
| Placeholder / texto mudo | `#747878` | `#74728a` | `--ed-outline` |
| Borda sutil / divisória | `#C4C7C7` | `#2c2c40` | `--ed-outline-variant` |
| Borda forte / cards sidebar / header light | `#1B1C1A` | `#464666` (`--ed-aside-border: #2c2c40`) | `--ed-border-strong` / `--ed-aside-border` |
| Ação primária (botão / tab ativa) | `#1B1C1A` / `#FFFFFF` | `#E8E6F0` / `#13131a` | `--ed-primary` / `--ed-on-primary` |
| Acento cromático da entidade | `var(--color-primary, #4E45D5)` | `color-mix(in srgb, var(--ed-brand) 72%, #fff)` | `--ed-brand` → `--ed-secondary` |
| Container do acento | `color-mix(--ed-brand 14%, #fff)` | `color-mix(--ed-brand 26%, #181822)` | `--ed-secondary-container` |
| Sucesso | `#14532D` / `#DCFCE7` | `#86EFAC` / `#133929` | `--ed-success` / `--ed-success-container` |
| Atenção / Pendente | `#78350F` / `#FEF3C7` | `#eeb949` / `color-mix(#eeb949 18%, #181822)` | `--ed-warning` / `--ed-warning-container` |
| Erro / Destrutivo | `#BA1A1A` / `#FFDAD6` | `#FCA5A5` / `#45161B` | `--ed-error` / `--ed-error-container` (`--ed-error-solid`) |
| Overlay de modais/drawers | `rgba(27, 28, 26, 0.45)` | `rgba(8, 8, 14, 0.72)` | `--ed-overlay` |

### Regras de Tema, Multi-Tenancy e Modais
- **Precedência de tema:** `localStorage.theme` (escolha manual no toggle) **>** `user_entidades.tema` (padrão da entidade) **>** `'dark'` (fallback).
- **Fluxo público/auth vs. autenticado:** telas públicas/auth usam `useTemaEntidade().aplicarTemaDaEntidadePublica()` (`/api/entidade/dominio`); layouts autenticados usam `store.initTheme()` + `store.initSession()` (`useAppStore`). Em dev local, `EDUCLICK_FALLBACK_ENTIDADE_ID` seleciona a entidade padrão.
- **Herança obrigatória de tokens em modais e portais:** mantenha `<EdModal>` e modais customizados **dentro** de `<NuxtLayout>` para herdar `.ed-shell` e `--ed-*`. Quando um tooltip/popover precisar usar `position: fixed` ou `<Teleport to="body">`, aplique `class="ed-shell"` e `:data-ed-theme="store.isDark ? 'dark' : 'light'"` diretamente no elemento teleportado (exemplo: `CalendarioGrid.vue`).
- **`color-scheme` isolado:** `editorial.css` força `color-scheme: light !important` / `dark !important` em `input, select, textarea` dentro de `.ed-shell` para evitar que o `color-scheme: dark` global de `style.css` quebre datepickers e campos no modo claro.

---

## 4. Tipografia e Geometria

Fontes carregadas pelos shells editoriais (`base-02.vue`, `wide-02.vue`, `EdAuthShell.vue`, `FullPageMenu.vue`, `pages/index.vue`): **Raleway** (700/800), **Geist** (400/500/600/700) e **Geist Mono** (400/500/600).

| Token / Classe | Família | Uso obrigatório |
|---|---|---|
| `--ed-font-display` / `.ed-font-headline` | `Raleway` | Títulos de página/seção, marca, avatar textual, números grandes de KPI (`36px/42px`, `font-weight: 700`) |
| `--ed-font-body` | `Geist` | Corpo de texto, subtítulos, títulos de card, botões e texto dentro de inputs (`14px / 20px`) |
| `--ed-font-mono` / `.ed-label-md` (`12px`) / `.ed-label-sm` (`11px`) | `Geist Mono` | Eyebrows (`01 / AUTENTICAÇÃO`), labels de campo em caixa alta, badges, tabs, dropdowns, contadores, atalhos `<kbd>`, paginação e rodapé |
| `tabular-nums` (Tailwind) | — | **Obrigatório** em toda contagem, nota, carga horária, preço, data, horário e numeração de página |

---

## 5. Inputs, Formulários e Autofill (`.ed-input`)

Todos os campos de entrada dentro de `.ed-shell` são padronizados globalmente em [`editorial.css`](../../front_end/app/assets/css/editorial.css) para garantir **moldura sutil visível** (tanto quando o campo está vazio quanto preenchido), **espaçamento interno confortável** e **neutralização do preenchimento nativo do navegador**:

- **Classe base (`.ed-input` via `:where(.ed-shell) .ed-input`):**
  - `display: block; width: 100%; box-sizing: border-box;` (garante 100% de largura inclusive quando o `<input>` está dentro de um `<div class="relative">` para botão de olho em senhas).
  - `padding: 11px 14px;` (altura total `44px` alinhada ao botão `.ed-btn-primary`, evitando texto colado às bordas).
  - `border-radius: 4px;`
  - Moldura `1px solid`: `color-mix(in srgb, var(--ed-border-strong) 65%, var(--ed-outline-variant))` (fallback `var(--ed-border-strong)`), separando o campo `--ed-surface-lowest` do card `--ed-card-bg` nos modos Claro e Escuro.
  - Estados: `:hover` escurece/clareia a borda para `--ed-border-strong`; `:focus` / `:focus-visible` aplica borda `--ed-secondary` + halo discreto de `2px`; `:disabled` reduz opacidade e usa `--ed-surface-low`.
- **Variantes globais:**
  - `.ed-input--with-icon`: adiciona `padding-right: 42px` para botões internos à direita (ex.: mostrar/ocultar senha em `/auth/*`).
  - `.ed-textarea`: `min-height: 96px; resize: vertical; line-height: 1.5;`.
- **Neutralização de Autofill (`.ed-shell :is(input, textarea, select):-webkit-autofill` e `.ed-shell .ed-input:-webkit-autofill`):**
  - Anula o fundo amarelo/oliva nativo via `box-shadow: 0 0 0 1000px var(--ed-surface-lowest) inset !important;`, fixa `-webkit-text-fill-color: var(--ed-on-surface) !important;`, `caret-color: var(--ed-on-surface)` e **preserva a moldura `1px`** (e destaque `--ed-secondary` no `:focus`) mesmo após autofill automático.
- **Baixa especificidade intencional:** O uso de `:where(.ed-shell) .ed-input` mantém especificidade `(0,1,0)`, permitindo que componentes com `<style scoped>` (ex.: `.ed-menu-search` em `FullPageMenu.vue`, `.ed-input--search` em buscas com ícone à esquerda, `.ed-code-input` em `login.vue` ou `!w-20` em campos numéricos) ajustem dimensões pontuais sem perder moldura, tema nem proteção de autofill.
- **Não redeclarar `.ed-input` em `<style scoped>`:** nunca copie blocos legados `.ed-input { border: ... !important; padding: ... }` para novos componentes ou modais — isso sobrescreve a moldura `1px`, o padding `11px 14px` (altura `44px`) e o foco `--ed-secondary` globais de `editorial.css`. Quando precisar apenas de um ajuste pontual (ex.: altura de textarea), crie uma classe modificadora própria (ex.: `.ed-etapa-textarea { min-height: 72px; }`).
- **Dropdowns:** Usar **`<EdDropdown>`** em todo filtro/seleção de interface (evitar `<select>` nativo no Design System Editorial).

### Armadilhas de CSS Proibidas em `<style scoped>`
- **Nunca usar `:global(.ed-shell[data-ed-theme="..."])` dentro de `<style scoped>`:** no compilador do Vue 3, combinar `:global(...)` com o seletor raiz do tema pode emitir uma regra global vazando `background-color` ou cor para `.ed-shell` em **todas as rotas** durante a navegação SPA. Toda variação entre claro e escuro deve ser expressa por tokens `--ed-*` definidos centralmente em `editorial.css`.
- **Nunca declarar `display: flex` / `grid` / `block` em classe `<style scoped>` sobre elemento com visibilidade responsiva Tailwind (`md:hidden`, `lg:hidden`):** o CSS scoped vence a especificidade das utilidades do Tailwind e faz elementos mobile aparecerem duplicados no desktop. Use `flex md:hidden` diretamente nas classes do template ou proteja a regra com `@media`.

---

## 6. Botões, Cards, Filtros e Estados

- **Botões globais (`editorial.css`):**
  - `.ed-btn-primary`: sólido (`--ed-primary` / `--ed-on-primary`); no `:hover` assume o acento da entidade (`--ed-secondary` / `--ed-on-secondary`). `border-radius: 4px`.
  - `.ed-btn-secondary`: fundo `--ed-surface-lowest`, borda `--ed-border-strong`, texto `--ed-on-surface`.
  - `.ed-btn-danger`: ação destrutiva sólida `--ed-error-solid` com texto branco.
  - `.ed-icon-btn`: quadrado `36×36px`, `border-radius: 4px`, borda `--ed-outline-variant`.
- **Filtros estruturados (`.ed-filter-box`):** caixa branca (`#FFFFFF`) no claro / `#181822` no escuro, borda `1px solid var(--ed-outline-variant)` (ou `--ed-border-strong`), `border-radius: 4px`, dividindo campos internamente com divisórias sutis (`1px`) em grid responsivo.
- **Cards de lista (`.ed-card`):** `background-color: var(--ed-card-bg); border: 1px solid var(--ed-outline-variant); border-radius: 4px;`. Hover discreto em `border-color: var(--ed-on-surface);` (sem salto agressivo de sombra nem barra violeta escondida).
- **Empty states, skeletons e carregamento:** `.ed-skeleton` (pulso suave com `border-radius: 2px`), `.ed-spinner` (`24px`, borda `--ed-outline-variant`, topo `--ed-secondary`) e box com borda tracejada (`1px dashed var(--ed-outline-variant)`).

### Padrão de Modais com Sub-abas e Sub-CRUD (`EdModal` + `EdTabs compact`)
Quando um modal gerenciar sub-entidades em abas internas (ex.: `ModalModulo` + `ModuloTabPlanos`, `ModalCurso` + `CursoTabGrade`, `ModalCiclo` + `CicloTabProgramacao` / `CicloTabEtapas`):
- **Abas internas:** usar `<EdTabs compact />` no topo do corpo do `<EdModal>` (exibindo contadores entre parênteses quando houver itens, ex.: `Etapas (2)`).
- **Seções numeradas:** dividir o conteúdo da aba em blocos numerados (`01 / ...` para o formulário de criação/edição e `02 / ...` para a listagem) com marcador quadrado `.ed-step-num` (`26×26px`, `border-radius: 2px`, fundo `--ed-secondary-container` no bloco ativo e `--ed-surface-container` no bloco de listagem).
- **Subpainel de formulário (`.ed-subpanel`):** fundo `--ed-surface-low`, borda `1px solid var(--ed-outline-variant)`, `border-radius: 4px`, `padding: 16px`, usando `.ed-input` / `.ed-textarea` globais e `<EdDropdown variant="outlined">`.
- **Linhas de sub-itens:** fundo `--ed-card-bg`, borda `1px solid var(--ed-outline-variant)`, `border-radius: 4px`, barra de acento lateral `border-left: 3px solid var(--ed-secondary)` (ou `--ed-outline-variant` + opacidade reduzida quando inativo), `<EdStatusPill>` para status e botões `.ed-mini-btn` (`28–30px`, `border-radius: 2px`) **sempre visíveis** à direita.
- **Entidade pai ainda não salva:** se a sub-entidade exigir um `id` persistido do pai, renderizar `.ed-empty-box` tracejada explicando o pré-requisito e oferecendo botão de retorno direto para a aba principal.
- **Persistência independente (não atômica):** quando a aba salvar sub-itens por endpoint próprio (separado do botão principal do `#footer` do modal), exibir uma nota informativa discreta (`.ed-info-strip`) deixando claro que as ações da aba são gravadas de forma independente do rodapé.

---

## 7. Primitivos Globais (`Ed*`), Menu e Fluxos Externos

Todos os componentes em [`front_end/app/components/global/`](../../front_end/app/components/global/) são auto-importados pelo Nuxt sem prefixo:

| Componente / Utilitário | Função e contrato principal |
|---|---|
| **`<EdDropdown>`** | Dropdown customizado (`modelValue`, `options: { value, label }[]`, `placeholder?`, `ariaLabel?`, `variant?: "inline" \| "outlined"`, `disabled?`). Fecha com `Esc` e clique fora. |
| **`<EdTabs>`** | Abas segmentadas (`modelValue`, `options: { key, label }[]`, `ariaLabel?`, `compact?` para sub-abas em modais/cards). |
| **`<EdModal>`** | Casca padrão de modal (`modelValue`, `title`, `eyebrow?`, `eyebrowTone?: "secondary" \| "error" \| "muted"`, `subtitle?`, `size?: "sm" \| "md" \| "lg"`, slots `#eyebrow-extra`, `#default`, `#footer`). Fecha no `Esc` e no backdrop. |
| **`<EdPagination>`** | Paginação ancorada ao fundo da área principal (`pagina`, `totalPaginas`, `ariaLabel?`, `@change`). Responsiva (`‹ ANT` / `PRÓX ›` no mobile). |
| **`<EdStatusPill>`** | Pill de status com `2px` radius e dot opcional (`label`, `variant?: "success" \| "warning" \| "danger" \| "neutral"`, `dot?`). |
| **`<EdBarChart>`** | Gráfico horizontal para sidebars (`title`, `subtitle?`, `items: EdBarChartItem[]`, `maxValue?`, `emptyText?`). |
| **`<FullPageMenu>`** | Menu principal fullscreen (`isOpen?`, `isStatic?`). Masthead alinhado em `px-4 sm:px-8` com a identidade `EduClick` + entidade/papel alinhados à esquerda no desktop; busca (`/` para focar, `ESC` para fechar). **Grid assimétrico de 4 ilhas:** `01 / Acadêmico` no topo ocupando **3 colunas no desktop** (`lg:grid-cols-3`, 1 coluna no mobile) com **cabeçalho e fundo do bloco (`--ed-menu-well`) ~20% mais escuros** que os itens; abaixo, **3 colunas alinhadas pixel a pixel às calhas internas de Acadêmico**: `02 / Comercial`, `03 / Portal do Aluno` e `04 / Portal Docente` (1 coluna cada, cabeçalho levemente escurecido). |
| **`<EdAuthShell>`** | Shell das rotas de autenticação e status (`eyebrow?`, `entityName?`, `backTo?`, `backLabel?`). Grid sutil de fundo + topbar minimalista (voltar, logo adaptada Light/Dark via invert no claro, badge da entidade, toggle de tema) + card centralizado `.ed-auth-card` com barra de acento superior `--ed-secondary` (`3px`). |
| **`LandingInstitucional/*`** | Capa institucional EduClick em `pages/index.vue` (`EduclickHome`, `EduclickBgClassroom`, `EduclickSubpageShell`, `EduclickContatoSheet`, `EduclickCaseSpedSheet` + rotas diretas `/para-quem`, `/nosso-jeito`, `/so-no-educlick`, `/sob-medida`, `/sp-escola-de-danca`, `/contato`; `/blog` preservado oculto para ativação futura). |
| **`utils/editorialPdf.ts`** | `printEditorialReport` / `buildEditorialReportHtml` — exportação de relatórios PDF via `<iframe>` oculto com `@media print`, acento da entidade, KPIs, barras e tabelas. |

---

## 8. Inventário Atualizado das Páginas

### ✅ Páginas Migradas para o Design System Editorial (22 rotas)

#### Áreas Internas (`base-02` e `wide-02`) — 16 rotas concluídas

| Rota | Orquestrador | Layout | Componentes Principais / Sidebar |
|---|---|---|---|
| `/academico_oferta` | `pages/academico_oferta/index.vue` | `base-02` | Abas `OfertaTab*`, modais `ModalArea/Componente/Modulo/Curso/Ciclo/Programa`, sub-abas `CicloTabProgramacao/Etapas`, sidebar `OfertaDashboardSidebar` |
| `/formularios` | `pages/formularios/index.vue` | `wide-02` | `FormulariosTabPerguntas`, `FormulariosTabConfiguracoes`, `#header-actions` (+ Nova Pergunta / + Novo Formulário) |
| `/processos` | `pages/processos/index.vue` | `base-02` | `ProcessosTabInscritos`, modais `ProcessosModalDetalhes/Avaliar`, `ProcessosDashboardSidebar` |
| `/matriculas` | `pages/matriculas/index.vue` | `base-02` | **`MatriculasList` (referência canônica)**, `MatriculasModalDetalhes/Inativar`, `MatriculasDashboardSidebar` |
| `/docentes` | `pages/docentes/index.vue` | `base-02` | `DocentesTabDocentes/Curriculos/Editais/Selecao`, modais de docente/edital/vínculos/avaliação, `DocentesDashboardSidebar` |
| `/academico_calendario` | `pages/academico_calendario/index.vue` | `base-02` | `CalendarioTabFeriados/Eventos/Calendario`, modais `ModalFeriado/Evento/Aula`, `CalendarioDashboardSidebar` |
| `/calendario-salas` | `pages/calendario-salas/index.vue` | `base-02` | `CalendarioGrid`, `CalendarioSalasTabSalas/Horarios`, `ModalReservaSala`, `SalasDashboardSidebar` |
| `/atribuicao` | `pages/atribuicao/index.vue` | `base-02` | `AtribuicaoPage`, `AtribuicaoCicloCard`, `ModalAtribuirDocente`, `AtribuicaoDashboardSidebar` |
| `/diario_classe` | `pages/diario_classe/index.vue` | `base-02` | Frequência mobile-first por ciclo/data/período, modal de justificativa/abono, `DiarioClasseDashboardSidebar` |
| `/programacao_atividades` | `pages/programacao_atividades/index.vue` | `base-02` | `ProgAtividadesTabRepositorio/Distribuicao/Curriculo`, `ModalProgAtividades*`, `ProgAtividadesDashboardSidebar` |
| `/produtos` | `pages/produtos/index.vue` | `base-02` | `ProdutosTabLista` (Programa → Produto → Oferta), `ModalProduto`, `ModalOferta`, `ProdutosDashboardSidebar` |
| `/configuracoes/pagamento` | `pages/configuracoes/pagamento.vue` | `base-02` | `ConfigGatewayStatus`, `PagamentoDashboardSidebar` |
| `/meus-processos` | `pages/meus-processos/index.vue` | `base-02` | Listagem de inscrições do aluno, modal de detalhes, `MeusProcessosDashboardSidebar` |
| `/meus-cursos` | `pages/meus-cursos/index.vue` | `base-02` | Grid de cursos adquiridos, `MeusCursosDashboardSidebar` |
| `/minhas_atividades` | `pages/minhas_atividades/index.vue` | `base-02` | `MinhasAtividadesPage`, `ConteudoArvore/Lista/Linha/Material/Atividade/Avaliacao`, `MinhasAtividadesSidebar` |
| `/portal-docente/entregas` | `pages/portal-docente/entregas.vue` | `base-02` | `DocenteEntregasPage`, `DocenteConteudosLista`, `DocenteEntregasLista`, `DocenteCorrecao`, `DocenteEntregasSidebar` |

#### Páginas Externas / Auth / Status — 6 rotas concluídas

| Rota | Orquestrador | Shell | Observações |
|---|---|---|---|
| `/` | `pages/index.vue` | `.ed-shell` / `<FullPageMenu>` | Para EduClick institucional usa `LandingInstitucional/*`; quando autenticado sem `rota_inicial` específica exibe `<FullPageMenu isStatic />`; tenant ENSI mantém `EnsiLanding` |
| `/auth/login` | `pages/auth/login.vue` | `<EdAuthShell>` | Login + verificação de e-mail por código de 6 dígitos (`.ed-code-input`) + definição inicial de senha |
| `/auth/cadastro` | `pages/auth/cadastro.vue` | `<EdAuthShell>` | Autocadastro com validação e branding da entidade |
| `/auth/recuperar_senha` | `pages/auth/recuperar_senha.vue` | `<EdAuthShell>` | Redefinição via link de recuperação |
| `/auth/trocar_senha` | `pages/auth/trocar_senha.vue` | `<EdAuthShell>` | Alteração de senha com autenticação ativa |
| `/mensagem` | `pages/mensagem.vue` | `<EdAuthShell>` | Tela de confirmação / mensagens pós-envio e pós-cadastro |

---

### ⏳ Páginas Pendentes de Migração Editorial

| Bloco | Rotas / Arquivos | Estado Atual |
|---|---|---|
| **Catálogo & Checkout Público** | `/oferta` (`pages/oferta.vue`, `components/oferta/*`), `/checkout/[slug]` (`pages/checkout/[slug].vue`, `CheckoutResumo.vue`), `/checkout/sucesso` (`pages/checkout/sucesso.vue`) | Layout `false` legado dark (`bg-background` / `bg-[#0a0a0c]` / `rounded-xl`) |
| **Editais & Cadastro Docente Público** | `/trabalhe-conosco` (`pages/trabalhe-conosco.vue`), `/inscricao-edital/[id]` (`pages/inscricao-edital/[id].vue`), `/cadastro-docente/[token]` (`pages/cadastro-docente/[token].vue`) | Layout `false` legado (`bg-[#0a0a0c]` / `rounded-xl`) |
| **Formulário Público de Inscrição** | `/form/[tipo_proc]/[tipo_cand]/[area_id]/[programa_id]` (`pages/form/.../[programa_id].vue`), `/form/sucesso` (`pages/form/sucesso.vue`) | Layout `false` legado (`bg-[#0a0a0c]`) |
| **Calendários Públicos Compartilhados** | `/p/calendario/ciclo/[id]`, `/p/calendario/docente/[id]` | Layout `false` legado (`bg-slate-950`) |
| **Landing Tenant ENSI (reservada)** | `components/landing/ensi/*` (renderizado em `pages/index.vue` para tenant ENSI) | Preservado intencionalmente até ajustes específicos solicitados pelo usuário |
| **Páginas de Teste Dev (não produto)** | `pages/test.vue`, `pages/teste-layout.vue` (usa `layout: 'base'` legado) | Rotas internas de teste |

---

## 9. Checklist Obrigatório para Novas Páginas

Antes de considerar uma nova página ou migração concluída, o agente/desenvolvedor **deve verificar todos os itens**:

- [ ] **Layout correto:** `definePageMeta({ layout: false })` + `<NuxtLayout name="base-02">` (quando houver `#sidebar`) ou `wide-02` (quando full-width).
- [ ] **Separação Miolo vs. Sidebar respeitada:** botões primários de criação (`+ Novo/Nova...`), busca, filtros e paginação estão **no miolo (`#default`)**, visíveis tanto no desktop quanto no mobile — **nunca** dentro de `#sidebar`.
- [ ] **Sidebar sem moldura externa:** nenhum wrapper externo com borda/fundo ao redor de `#sidebar`; usar blocos `.ed-aside-box` diretos sobre `--ed-surface`, contendo apenas KPIs, gráficos `<EdBarChart>`, exportação PDF e resumos.
- [ ] **Tokens `--ed-*` nos dois temas:** zero `text-white`, `bg-white/*`, `bg-[#0a0a0c]`, `border-white/*` ou violeta `#8b5cf6`/`#7c3aed` hardcoded. Testado conceitualmente no Claro e no Escuro com acento dinâmico.
- [ ] **Inputs e Selects Editoriais:** inputs usando `.ed-input` (e `.ed-textarea` / `.ed-input--with-icon`) **sem redeclarar `.ed-input` em `<style scoped>`**, respeitando moldura `1px` vazia/preenchida e proteção de autofill de `editorial.css`; seleções usando `<EdDropdown>`.
- [ ] **CSS Scoped seguro:** zero `:global(.ed-shell[...])` em `<style scoped>` e zero `display: flex/grid` em classe scoped competindo com `md:hidden` / `lg:hidden`.
- [ ] **Geometria e Tipografia:** raios `2px`/`4px` (sem `rounded-xl`/`rounded-2xl`), `Raleway` para headlines/KPIs, `Geist` para corpo, `Geist Mono` uppercase + `tabular-nums` para labels/contadores/datas.
- [ ] **Modais e Portais com `.ed-shell`:** `<EdModal>` dentro do `<NuxtLayout>`, fechando no `Esc` e backdrop; modais com sub-abas seguindo o padrão `EdTabs compact` + `.ed-subpanel` + seções numeradas.
- [ ] **Responsividade completa (`< lg` e `< md`) e lock desktop:** `min-h-0` em wrappers intermediários para preservar `.ed-shell--locked` sem rolagem dupla no desktop; no mobile, `#header-tabs` no topo e sidebar acessível pelo drawer `.ed-mobile-drawer` (`KPI` e botão do header).
- [ ] **Verificação técnica:** `NUXT_TELEMETRY_DISABLED=1 npm --prefix front_end run typecheck` e `build` passando com código `0`.

---

## 10. Histórico de Revisão

| Data | Descrição |
|---|---|
| 2026-12-11 | **Consolidação pós-auditoria para agentes:** documentadas armadilhas proibidas de `<style scoped>` (`:global()`, conflito `display` vs. `md:hidden`, proibição de redeclarar `.ed-input`), padrão de modais com sub-abas/sub-CRUD (`EdTabs compact`, `.ed-subpanel`, entidade pai não salva e persistência independente), mecanismo real de `.ed-shell--locked` (`grid-template-rows: minmax(0, 1fr)` + `min-h-0`), atualização de `--ed-warning` Dark (`#eeb949`), inclusão de `/diario_classe` no inventário (22 rotas) e remoção do link obsoleto para `padrao-design-ui`. |
| 2026-12-07 | **Reescrita completa para o Design System Editorial (`base-02` / `wide-02` / `editorial.css`):** documentados tokens dual-theme (`#FAF9F5` claro + `#13131a` escuro), acento dinâmico por entidade (`--ed-brand` → `--ed-secondary`), regra de ouro **Miolo vs. Sidebar** e **Sidebar sem moldura externa**, contrato global de `.ed-input` + autofill, `<FullPageMenu>`, `<EdAuthShell>`, primitivos `Ed*` e inventário atualizado das 21 rotas migradas e 10 públicas pendentes. Plano legado `plano-tema-claro-escuro.md` movido para `documentacao/planos/realizados/`. |
| 2026-08-26 | Versão anterior (legado `EduClick UI Premium` / `base.vue` / `style.css`), agora substituída pelo contrato Editorial. |
