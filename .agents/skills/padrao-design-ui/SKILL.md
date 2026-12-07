---
name: padrao-design-ui
description: Padrão obrigatório de Design System UI — EduClick. Carregue esta skill sempre que for criar ou editar componentes de interface.
---

# 🎨 Design System — EduClick Editorial (`base-02`)

Este documento define o padrão visual obrigatório para **novas páginas, migrações e componentes de UI** do EduClick.

> **Migração gradual:** páginas ainda não migradas continuam usando `layouts/base.vue` sem interferência. Todos os tokens editoriais vivem isolados sob `.ed-shell` em `front_end/app/assets/css/editorial.css`.

---

## 🧱 Layouts Padrão (`base-02` e `wide-02`)

Toda página migrada deve usar `definePageMeta({ layout: false })` envolvendo o conteúdo em:
- **`<NuxtLayout name="base-02">`** — páginas com **sidebar de KPIs/gráficos/ações** (ex: `/matriculas`, `/processos`, `/docentes`, `/academico_oferta`).
- **`<NuxtLayout name="wide-02">`** — páginas **full-width** sem sidebar externa, com `#header-actions` opcional (ex: `/formularios`, calendários, LMS/builders).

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
            <!-- Ações primárias (Nova/Criar/Filtros) + Lista/Grid rolável + EdPagination -->
            <!-- Modais dentro do layout para herdar os tokens --ed-* -->
        </template>

        <template #sidebar>
            <!-- SOMENTE segunda natureza: painel resumo, exportação/PDF, KPIs, gráficos, marcos -->
        </template>
    </NuxtLayout>
</template>
```

### Regra de Ouro — Primeira vs. Segunda Natureza (Workspace vs. Sidebar)
- **Workspace principal (`#default`) — Primeira Natureza:** Todo controle central do fluxo em torno do qual a página orbita (botões de criação/ação primária como `+ Nova Área`, `+ Nova Sala`, `+ Novo Horário`, `+ Novo Feriado`, `+ Novo Evento`, `+ Novo Edital`, `+ Cadastrar Docente`, busca e filtros) **DEVE ficar visível na barra/área principal** — tanto no desktop quanto no mobile, nunca escondido dentro do drawer da sidebar nem duplicado com `lg:hidden`.
- **Sidebar (`#sidebar`) — Segunda Natureza:** Reservada **exclusivamente** a elementos secundários e analíticos: KPIs, gráficos (`<EdBarChart>`), contadores, próximos marcos, instruções e botões de exportação/relatório PDF. Nunca coloque ações primárias de criação/cadastro na sidebar.

### Guardrails Responsivos (Obrigatórios)
1. **Desktop (`lg+`)**:
   - Shell travado em `h-screen overflow-hidden`.
   - Grid `.ed-workspace-grid`: `minmax(0, 1fr)` (conteúdo) + `minmax(300px, 380px)` (sidebar sem moldura externa).
   - **Rolagem interna**: filtros fixos no topo (`shrink-0`), lista de cards com rolagem interna (`flex-1 min-h-0 lg:overflow-y-auto ed-scrollbar`), e `<EdPagination>` sempre ancorada no bottom (`shrink-0 mt-auto`) logo acima do footer.
   - `#header-tabs` renderiza no header superior ao lado da marca.
2. **Mobile (`< lg`)**:
   - Header simplificado: apenas `E` + `EDUCLICK` à esquerda; botões **Tema**, **Indicadores (KPIs)** e **Menu** à direita.
   - `#header-tabs` sai automaticamente do header e sobe para o topo da área principal em largura total.
   - `#sidebar` recolhe para um **drawer deslizante pela direita** com backdrop e `Esc`, acessível pelo botão no header ou pela **aba semitransparente lateral (`< KPI`)** na borda direita.
   - **Filtros recolhíveis (`< md`)**: primeira linha com **Busca + botão `FILTROS`** (com contador de filtros ativos); os `EdDropdown` expandem logo abaixo ao tocar.

---

## 🎨 Paleta de Cores (Tokens `--ed-*`)

Fonte única: `front_end/app/assets/css/editorial.css`. **Nunca** usar cores hardcoded quando existir token.

| Papel | Light (`data-ed-theme="light"`) | Dark Azulado (`data-ed-theme="dark"`) | Token CSS |
|---|---|---|---|
| Fundo da página | `#FAF9F5` | `#13131a` | `--ed-surface` |
| Superfície cards / header | `#FFFFFF` | `#181822` | `--ed-card-bg` / `--ed-header-bg` |
| Superfície baixa / sub-blocos | `#F5F4F0` | `#181822` | `--ed-surface-low` |
| Superfície container / hover | `#EFEEEA` | `#1f1f2d` | `--ed-surface-container` |
| Texto principal | `#1B1C1A` | `#E8E6F0` | `--ed-on-surface` |
| Texto secundário | `#444748` | `#A8A6BC` | `--ed-on-surface-variant` |
| Borda sutil / divisória | `#C4C7C7` | `#2c2c40` | `--ed-outline-variant` |
| Borda forte / foco / modal | `#1B1C1A` | `#464666` | `--ed-border-strong` |
| Primária (botão / tab ativa) | `#1B1C1A` / `#FFFFFF` | `#E8E6F0` / `#13131a` | `--ed-primary` / `--ed-on-primary` |
| Acento (cor da entidade) | `var(--color-primary)` (branding dinâmico) | `color-mix(var(--color-primary) 72%, #fff)` | `--ed-secondary` / `--ed-secondary-container` |
| Sucesso | `#14532D` / `#DCFCE7` | `#86EFAC` / `#133929` | `--ed-success` / `--ed-success-container` |
| Alerta | `#78350F` / `#FEF3C7` | `#FDE68A` / `#3D2712` | `--ed-warning` / `--ed-warning-container` |
| Erro | `#BA1A1A` / `#FFDAD6` | `#FCA5A5` / `#45161B` | `--ed-error` / `--ed-error-container` |

---

## 🔤 Tipografia e Geometria

- **Display / Headlines / KPIs:** `Raleway` (`--ed-font-display`, `.ed-font-headline`)
- **Corpo / Títulos de card:** `Geist` (`--ed-font-body`)
- **Labels / Badges / Datas / Tabs / Dropdowns:** `Geist Mono` em caixa alta (`--ed-font-mono`, `.ed-label-md` `12px`, `.ed-label-sm` `11px`, sempre `tabular-nums` para números e datas)
- **Bordas:** nítidas (`2px` em badges/tabs/paginação, `4px` em cards/botões/modais/inputs) — sem `rounded-2xl`, sem gradientes pesados e sem sombras difusas.

---

## 🧩 Primitivos Globais (`app/components/global/`)

Todos são auto-importados pelo Nuxt sem prefixo:

1. **`<EdDropdown>`** — Dropdown editorial (`Geist Mono` uppercase, `variant="inline" | "outlined"`, fecha no `Esc` e clique fora). **Usar sempre no lugar de `<select>` nativo.**
2. **`<EdTabs>`** — Abas segmentadas (`modelValue`, `options: { key, label }[]`, `compact` para sub-abas dentro de modais).
3. **`<EdModal>`** — Casca padrão de modal editorial (`modelValue`, `title`, `eyebrow`, `eyebrowTone`, `subtitle`, `size="sm" | "md" | "lg"`, slots `#eyebrow-extra`, `#default`, `#footer`). Fecha no `Esc` e no clique do backdrop.
4. **`<EdPagination>`** — Paginação ancorada no rodapé (`pagina`, `totalPaginas`, `@change`), responsiva (`‹ ANT` / `PRÓX ›` no mobile).
5. **`<EdStatusPill>`** — Badge de status com dot (`label`, `variant="success" | "warning" | "danger" | "neutral"`, `dot`).
6. **`<EdBarChart>`** — Gráfico de barras horizontais editorial para sidebars (`title`, `subtitle?`, `items: EdBarChartItem[]`, `maxValue?`, `emptyText?`).

### Utilitários Editoriais
- **`front_end/app/utils/editorialPdf.ts`** (`printEditorialReport`, `buildEditorialReportHtml`) — Impressão/exportação PDF editorial via `<iframe>` oculto com `@media print`, branding da entidade (`--color-primary`), KPIs, barras e tabelas.

### Classes utilitárias globais (`editorial.css`)
- Botões: `.ed-btn-primary`, `.ed-btn-secondary`, `.ed-btn-danger`, `.ed-icon-btn`
- Estados: `.ed-skeleton`, `.ed-spinner`, `.ed-scrollbar`

---

## 📋 Referência de Implementação

Consulte a vertical de **Matrículas** como referência canônica do padrão:
- Layout: `front_end/app/layouts/base-02.vue`
- Página: `front_end/app/pages/matriculas/index.vue`
- Lista + Filtros: `front_end/app/components/matriculas/MatriculasList.vue`
- Sidebar KPIs: `front_end/app/components/matriculas/MatriculasDashboardSidebar.vue`
- Modais: `MatriculasModalDetalhes.vue` e `MatriculasModalInativar.vue`
