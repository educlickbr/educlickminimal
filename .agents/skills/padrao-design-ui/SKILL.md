---
name: padrao-design-ui
description: Padrão obrigatório de Design System UI — EduClick. Carregue esta skill sempre que for criar ou editar componentes de interface.
---

# 🎨 Design System — EduClick Editorial (`base-02` / `wide-02`)

Este documento define o padrão visual obrigatório para **novas páginas, migrações e componentes de UI** do EduClick. Referência arquitetural completa e inventário de rotas: `documentacao/arquitetura/design_system.md`.

> **Estado da migração:** todas as **15 páginas internas**, `/`, `/auth/*` e `/mensagem` já usam o **Design System Editorial** (`.ed-shell` em `front_end/app/assets/css/editorial.css`). Apenas 10 rotas públicas de fluxo (oferta/checkout, editais, formulário público, calendários públicos) ainda usam visual legado e devem seguir este padrão quando migradas. A landing da **ENSI** (`components/landing/ensi/`) permanece preservada até ajustes dedicados.

---

## 🧱 Layouts Padrão (`base-02`, `wide-02` e `EdAuthShell`)

Toda página interna usa `definePageMeta({ layout: false })` envolvendo o conteúdo em:
- **`<NuxtLayout name="base-02">`** — páginas com **sidebar de KPIs/gráficos/exportação** (14 das 15 rotas internas: `/matriculas`, `/processos`, `/docentes`, `/academico_oferta`, `/academico_calendario`, `/calendario-salas`, `/atribuicao`, `/programacao_atividades`, `/produtos`, `/configuracoes/pagamento`, `/meus-cursos`, `/meus-processos`, `/minhas_atividades`, `/portal-docente/entregas`).
- **`<NuxtLayout name="wide-02">`** — páginas **full-width** sem sidebar externa, com `#header-actions` opcional (ex.: `/formularios`).
- **`<EdAuthShell>`** — páginas de autenticação e confirmação (`/auth/login`, `/auth/cadastro`, `/auth/recuperar_senha`, `/auth/trocar_senha`, `/mensagem`).

```vue
<script setup lang="ts">
definePageMeta({ layout: false });
</script>

<template>
    <NuxtLayout name="base-02">
        <template #header-tabs>
            <EdTabs v-model="activeTab" :options="tabs" />
        </template>

        <template #default>
            <!-- PRIMEIRA NATUREZA: ações primárias (+ Nova/Criar), busca, filtros, lista/grid rolável + EdPagination no fundo -->
            <!-- Modais sempre DENTRO do layout para herdar os tokens --ed-* -->
        </template>

        <template #sidebar>
            <!-- SEGUNDA NATUREZA (sem moldura externa): blocos .ed-aside-box apenas com resumo, exportação/PDF, KPIs, EdBarChart e marcos -->
        </template>
    </NuxtLayout>
</template>
```

### Regra de Ouro — Papel do Miolo vs. Papel da Sidebar
- **Miolo (`#default`) — Primeira Natureza:** Todo controle central em torno do qual a página opera (botões primários como `+ Nova Área`, `+ Nova Sala`, `+ Novo Horário`, `+ Novo Feriado`, `+ Novo Evento`, `+ Novo Edital`, `+ Cadastrar Docente`, busca, filtros `EdDropdown`, lista/grade e `EdPagination`) **DEVE ficar visível no miolo** tanto no desktop quanto no mobile — **nunca** escondido dentro do drawer da sidebar nem duplicado com `lg:hidden`.
- **Sidebar (`#sidebar`) — Segunda Natureza:** Reservada **exclusivamente** a elementos analíticos, informativos e de exportação: painel resumo, exportação/PDF (`editorialPdf.ts`), KPIs grandes (`.ed-kpi-number`), grids compactos (`.ed-mini-3grid`), gráficos (`<EdBarChart>`), próximos marcos e dicas. Em hipótese alguma coloque criação/cadastro de entidades na sidebar.

### Sidebar Sem Moldura Externa
- No `base-02.vue`, a coluna `<aside>` de `.ed-workspace-grid` (`minmax(0, 1fr)` + `minmax(300px, 380px)`) **não tem borda, fundo próprio nem caixa envolvente externa**.
- Os blocos internos `.ed-aside-box` repousam diretamente sobre o mesmo canvas `--ed-surface` do miolo para manter unidade visual contínua entre painel e workspace.

### Guardrails Responsivos e Herança de Tokens
1. **Desktop (`lg+`)**: shell em `lg:h-screen lg:overflow-hidden`; filtros fixos (`shrink-0`), lista com rolagem interna (`flex-1 min-h-0 lg:overflow-y-auto ed-scrollbar`) e `<EdPagination>` ancorada no rodapé (`shrink-0 mt-auto`). `#header-tabs` fica no header ao lado da marca.
2. **Mobile (`< lg`)**: `#header-tabs` sobe para o topo do miolo em largura total; `#sidebar` recolhe para `.ed-mobile-drawer` pela direita (`Esc`, backdrop, botão de gráfico no header ou aba fixa `< KPI` na borda direita); filtros recolhíveis em `< md` (**Busca + botão `FILTROS`**).
3. **Modais e Portais**: mantenha `<EdModal>` dentro do `<NuxtLayout>`; se algum tooltip/popover precisar de `Teleport` ou sair da árvore `.ed-shell`, envolva-o explicitamente com `class="ed-shell" :data-ed-theme="store.isDark ? 'dark' : 'light'"`.

---

## 🎨 Paleta de Cores (Tokens `--ed-*`)

Fonte única: `front_end/app/assets/css/editorial.css`. **Nunca** usar cores hardcoded (`text-white`, `bg-[#0a0a0c]`, `#8b5cf6` fixo, `rgba(255,255,255,*)`).

| Papel | Light (`data-ed-theme="light"`) | Dark Azulado (`data-ed-theme="dark"`) | Token CSS |
|---|---|---|---|
| Fundo da página | `#FAF9F5` | `#13131a` | `--ed-surface` |
| Campos (`input`) / rebaixado | `#FFFFFF` | `#0e0e14` | `--ed-surface-lowest` |
| Superfície cards / header | `#FFFFFF` | `#181822` | `--ed-card-bg` / `--ed-header-bg` |
| Superfície baixa / sub-blocos | `#F5F4F0` | `#181822` | `--ed-surface-low` |
| Superfície container / hover | `#EFEEEA` | `#1f1f2d` | `--ed-surface-container` |
| Texto principal | `#1B1C1A` | `#E8E6F0` | `--ed-on-surface` |
| Texto secundário | `#444748` | `#A8A6BC` | `--ed-on-surface-variant` |
| Borda sutil / divisória | `#C4C7C7` | `#2c2c40` | `--ed-outline-variant` |
| Borda forte / foco | `#1B1C1A` | `#464666` | `--ed-border-strong` |
| Primária (botão / tab ativa) | `#1B1C1A` / `#FFFFFF` | `#E8E6F0` / `#13131a` | `--ed-primary` / `--ed-on-primary` |
| Acento (cor da entidade) | `var(--color-primary)` (branding dinâmico) | `color-mix(in srgb, var(--ed-brand) 72%, #fff)` | `--ed-secondary` / `--ed-secondary-container` |
| Sucesso / Alerta / Erro | `#14532D` / `#78350F` / `#BA1A1A` | `#86EFAC` / `#FDE68A` / `#FCA5A5` | `--ed-success` / `--ed-warning` / `--ed-error` |

---

## 🔤 Tipografia, Geometria e Inputs (`.ed-input`)

- **Display / Headlines / KPIs:** `Raleway` (`--ed-font-display`, `.ed-font-headline`)
- **Corpo / Títulos de card:** `Geist` (`--ed-font-body`)
- **Labels / Badges / Datas / Tabs / Dropdowns:** `Geist Mono` em caixa alta (`--ed-font-mono`, `.ed-label-md` `12px`, `.ed-label-sm` `11px`, sempre `tabular-nums` para números e datas)
- **Bordas nítidas:** `2px` em badges/tabs/paginação, `4px` em cards/botões/modais/inputs — **sem** `rounded-xl`/`rounded-2xl`, sem gradientes decorativos, sem botões de ação escondidos com `opacity: 0` e sem emojis em rótulos de botão.
- **Inputs (`.ed-input`):** definidos globalmente em `editorial.css` sob `:where(.ed-shell) .ed-input` com `width: 100%`, `padding: 11px 14px`, moldura `1px solid` visível vazia ou preenchida e proteção global contra fundo amarelo/oliva de `:-webkit-autofill`. Use também `.ed-input--with-icon` (com ícone interno à direita) e `.ed-textarea`.

---

## 🧩 Primitivos Globais (`app/components/global/`)

Auto-importados pelo Nuxt sem prefixo:

1. **`<EdDropdown>`** — Dropdown editorial (`Geist Mono` uppercase, `variant="inline" | "outlined"`, `Esc` + clique fora). **Usar sempre no lugar de `<select>` nativo.**
2. **`<EdTabs>`** — Abas segmentadas (`modelValue`, `options: { key, label }[]`, `compact` para sub-abas).
3. **`<EdModal>`** — Casca padrão de modal (`modelValue`, `title`, `eyebrow`, `eyebrowTone`, `subtitle`, `size="sm" | "md" | "lg"`, `#eyebrow-extra`, `#default`, `#footer`).
4. **`<EdPagination>`** — Paginação ancorada no rodapé (`pagina`, `totalPaginas`, `@change`), responsiva (`‹ ANT` / `PRÓX ›`).
5. **`<EdStatusPill>`** — Badge de status com dot (`label`, `variant="success" | "warning" | "danger" | "neutral"`, `dot`).
6. **`<EdBarChart>`** — Gráfico de barras horizontais editorial para sidebars (`title`, `subtitle?`, `items: EdBarChartItem[]`, `maxValue?`, `emptyText?`).
7. **`<FullPageMenu>`** — Menu fullscreen alinhado em `px-4 sm:px-8`: `01 / Acadêmico` no topo ocupando **3 colunas** (`--ed-menu-well` ~20% mais escuro) e `02 / Comercial`, `03 / Portal do Aluno`, `04 / Portal Docente` abaixo alinhados às mesmas calhas verticais.

### Utilitários e Classes Globais
- **`front_end/app/utils/editorialPdf.ts`** (`printEditorialReport`, `buildEditorialReportHtml`)
- Botões: `.ed-btn-primary`, `.ed-btn-secondary`, `.ed-btn-danger`, `.ed-icon-btn`
- Inputs & Estados: `.ed-input`, `.ed-input--with-icon`, `.ed-textarea`, `.ed-skeleton`, `.ed-spinner`, `.ed-scrollbar`

---

## 📋 Referências Canônicas de Implementação

- **Listagem padrão + Sidebar analítica sem moldura:** `front_end/app/layouts/base-02.vue` · `pages/matriculas/index.vue` · `components/matriculas/MatriculasList.vue` · `MatriculasDashboardSidebar.vue` · `MatriculasModalDetalhes.vue`
- **Full-width builder (`wide-02`):** `front_end/app/layouts/wide-02.vue` · `pages/formularios/index.vue`
- **Auth & Inputs:** `components/auth/EdAuthShell.vue` · `pages/auth/login.vue`
- **Menu & Landing:** `components/global/FullPageMenu.vue` · `pages/index.vue` · `components/landing/institucional/*`
